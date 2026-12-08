 ########################################################################## 
 #  sculpt.gd                                                               # 
 ########################################################################## 
 #                         This file is part of:                          # 
 #                             Opencfa                                    # 
 #                        https://github.com/opencfa/opencfa              # 
 ########################################################################## 
 # Copyright (c) 2020-present OpenCFA contributors (see AUTHORS.md). # 
 # Copyright (c) 2020-2026 A.S.Sajith.                  # 
 # See license.md for details
  ########################################################################## 



extends Node3D


enum AppMode { SCULPT, NAVIGATE }
enum BrushTool { PULL, CARVE, SMOOTH }
enum BrushMode { ADD, SUBTRACT }


# Exposed to Inspector
@export var base_glb_scene: PackedScene
@export var matcap_textures: Array[Texture2D] = []

@export var windowtab : TabContainer
# Core Components
var mesh_instance: MeshInstance3D
var array_mesh: ArrayMesh
var mdt: MeshDataTool
var collider: CollisionShape3D
var cam_pivot: Node3D
var camera: Camera3D
var sculpt_material: ShaderMaterial
var undo_redo: UndoRedo


# State & Settings
var current_app_mode: AppMode = AppMode.NAVIGATE #AppMode.SCULPT 
var current_tool: BrushTool = BrushTool.PULL
var current_mode: BrushMode = BrushMode.ADD


var brush_radius: float = 0.2
var brush_strength: float = 0.01
var is_interacting: bool = false
var stroke_start_pos: Vector3
var stroke_normal: Vector3
var stroke_start_arrays: Array


# Dynamic Brush Stamps
var stamp_soft: Image
var stamp_sharp: Image


func _ready() -> void:
	undo_redo = UndoRedo.new()
	_create_brush_stamps()
	_setup_environment()
	_setup_mesh()
	_setup_ui()


func _setup_environment() -> void:
	cam_pivot = Node3D.new()
	add_child(cam_pivot)
	
	camera = Camera3D.new()
	camera.position = Vector3(0, 0, 1.8)
	cam_pivot.add_child(camera)
	
	#var light = DirectionalLight3D.new()
	#light.position = Vector3(5, 5, 5)
	#light.look_at(Vector3.ZERO)
	#add_child(light)


func _setup_mesh() -> void:
	array_mesh = ArrayMesh.new()
	var mesh_loaded_from_glb = false
	
	# 1. Attempt to load the user-assigned GLB scene
	if base_glb_scene:
		var scene_instance = base_glb_scene.instantiate()
		var extracted_mi3d = _find_first_mesh_instance(scene_instance)
		
		if extracted_mi3d and extracted_mi3d.mesh:
			var source_mesh = extracted_mi3d.mesh
			# Ensure it is converted to an ArrayMesh for editing
			if source_mesh is ArrayMesh:
				array_mesh = source_mesh.duplicate(true)
			else:
				var arrays = source_mesh.surface_get_arrays(0)
				array_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
			
			mesh_loaded_from_glb = true
			
		scene_instance.queue_free()
		
	# 2. Fallback to procedural sphere if no GLB is assigned or valid
	if not mesh_loaded_from_glb:
		var sphere = SphereMesh.new()
		sphere.radius = 1.0
		sphere.height = 2.0
		sphere.radial_segments = 128
		sphere.rings = 98
		array_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, sphere.get_mesh_arrays())
	
	# 3. Setup MeshInstance3D and Collision
	mesh_instance = MeshInstance3D.new()
	mesh_instance.mesh = array_mesh
	add_child(mesh_instance)
	
	var static_body = StaticBody3D.new()
	mesh_instance.add_child(static_body)
	collider = CollisionShape3D.new()
	_update_collision()
	static_body.add_child(collider)
	
	# 4. MatCap Shader setup
	var shader = Shader.new()
	shader.code = """
		shader_type spatial;
		render_mode unshaded;
    
		uniform sampler2D matcap_tex : source_color, hint_default_black;
		uniform bool use_texture = false;
    
		void fragment() {
			vec3 view_normal = normalize((VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
			vec2 matcap_uv = view_normal.xy * 0.5 + 0.5;
        
			if (use_texture) {
				ALBEDO = texture(matcap_tex, matcap_uv).rgb;
			} else {
				ALBEDO = vec3(matcap_uv.x, matcap_uv.y, 0.8);
			}
		}
	"""
	sculpt_material = ShaderMaterial.new()
	sculpt_material.shader = shader
	mesh_instance.material_override = sculpt_material


# Recursive function to dig into the GLB tree and find the mesh
func _find_first_mesh_instance(node: Node) -> MeshInstance3D:
	if node is MeshInstance3D:
		return node
	for child in node.get_children():
		var found = _find_first_mesh_instance(child)
		if found: return found
	return null


func _create_brush_stamps() -> void:
	var size = 64
	stamp_soft = Image.create_empty(size, size, false, Image.FORMAT_L8)
	stamp_sharp = Image.create_empty(size, size, false, Image.FORMAT_L8)
	
	for x in range(size):
		for y in range(size):
			var dist = Vector2(x, y).distance_to(Vector2(size/2.0, size/2.0))
			var normalized_dist = clamp(dist / (size/2.0), 0.0, 1.0)
			
			var val_soft = 1.0 - normalized_dist
			stamp_soft.set_pixel(x, y, Color(val_soft, val_soft, val_soft))
			
			var val_sharp = pow(1.0 - normalized_dist, 3.0)
			stamp_sharp.set_pixel(x, y, Color(val_sharp, val_sharp, val_sharp))


func _setup_ui() -> void:
	#var canvas = CanvasLayer.new()
#
	#add_child(canvas)
	#
	#var panel = PanelContainer.new()
	#panel.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	#panel.custom_minimum_size = Vector2(220, 0)
	#canvas.add_child(panel)
	#
	#var margin = MarginContainer.new()
	#margin.add_theme_constant_override("margin_left", 15)
	#margin.add_theme_constant_override("margin_right", 15)
	#margin.add_theme_constant_override("margin_top", 15)
	##panel.add_child(margin)
	#
	var vbox = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 15)
	#margin.add_child(vbox)
	

	
	# Undo / Redo Buttons
	var hbox_undo = HBoxContainer.new()
	var btn_undo = Button.new()
	btn_undo.text = "Undo"
	btn_undo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_undo.pressed.connect(func(): if undo_redo.has_undo(): undo_redo.undo())
	hbox_undo.add_child(btn_undo)
	
	var btn_redo = Button.new()
	btn_redo.text = "Redo"
	btn_redo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_redo.pressed.connect(func(): if undo_redo.has_redo(): undo_redo.redo())
	hbox_undo.add_child(btn_redo)
	vbox.add_child(hbox_undo)
	
	vbox.add_child(HSeparator.new())
	
	var opt_tool = OptionButton.new()
	opt_tool.add_item("Tool: Pull")
	opt_tool.add_item("Tool: Carve")
	opt_tool.add_item("Tool: Smooth")
	opt_tool.item_selected.connect(func(idx): current_tool = idx as BrushTool)
	vbox.add_child(opt_tool)
	
	var opt_addsub = OptionButton.new()
	opt_addsub.add_item("Mix: Add")
	opt_addsub.add_item("Mix: Subtract")
	opt_addsub.item_selected.connect(func(idx): current_mode = idx as BrushMode)
	vbox.add_child(opt_addsub)
	
	vbox.add_child(HSeparator.new())
	
	var opt_matcap = OptionButton.new()
	opt_matcap.add_item("Default (Procedural)")
	for i in range(matcap_textures.size()):
		var tex = matcap_textures[i]
		var item_name = tex.resource_path.get_file().get_basename() if tex else "MatCap " + str(i + 1)
		opt_matcap.add_item(item_name.capitalize())
	opt_matcap.item_selected.connect(_on_matcap_selected)
	vbox.add_child(opt_matcap)
	
	vbox.add_child(HSeparator.new())
	
	var btn_export = Button.new()
	btn_export.text = "Export .GLB"
	btn_export.custom_minimum_size = Vector2(0, 50)
	btn_export.pressed.connect(_export_glb)
	vbox.add_child(btn_export)
	
	vbox.add_child(HSeparator.new())
	var btn_mode = CheckButton.new()
	btn_mode.text = "Mode: Navigate"
	btn_mode.toggled.connect(func(toggled):
		current_app_mode = AppMode.SCULPT if toggled else AppMode.NAVIGATE
		btn_mode.text = "Mode: Sculpt" if toggled else "Mode: Navigate"
	)
	vbox.add_child(btn_mode)
	
	
	_on_matcap_selected(0)
	##################################################
	#Brush sliders for
	#var brush_radius: float = 0.5
	var brush_radius_slider = HSlider.new()
	brush_radius_slider.min_value = 0.05
	brush_radius_slider.max_value = 1.0 #0.5
	brush_radius_slider.step = 0.01
	brush_radius_slider.value = 0.01
	brush_radius_slider.value_changed.connect(_on_brush_radius_slider_changed)
	vbox.add_child(brush_radius_slider)
	#var brush_strength: float = 0.08
	#var brush_strength_slider = HSlider.new()

	vbox.add_child(HSeparator.new())
	
	##################################################
	# Initialize first matcap state
	_on_matcap_selected(0)
	vbox.name = "Sculptor"
	windowtab.add_child(vbox)
func _on_brush_radius_slider_changed(value: float) -> void:
	brush_radius = value

func _on_matcap_selected(idx: int) -> void:
	if idx == 0 or matcap_textures.is_empty():
		sculpt_material.set_shader_parameter("use_texture", false)
	else:
		var tex = matcap_textures[idx - 1]
		if tex:
			sculpt_material.set_shader_parameter("matcap_tex", tex)
			sculpt_material.set_shader_parameter("use_texture", true)


func _input(event: InputEvent) -> void:
	camera.current = true
	if event is InputEventScreenDrag or (event is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)):
		if current_app_mode == AppMode.NAVIGATE:
			_orbit_camera(event.relative)
		elif current_app_mode == AppMode.SCULPT:
			if not is_interacting:
				_start_stroke(event.position)
			else:
				_continue_stroke(event.position)
				
	elif event is InputEventScreenTouch or (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT):
		if event.pressed:
			if current_app_mode == AppMode.SCULPT:
				_start_stroke(event.position)
		else:
			if is_interacting and current_app_mode == AppMode.SCULPT:
				_end_stroke()
	if event.is_action_pressed("sculpt_navigate_cam_toggle"):
		if current_app_mode == AppMode.NAVIGATE:
			current_app_mode = AppMode.SCULPT
		else:
			current_app_mode = AppMode.NAVIGATE


func _orbit_camera(relative_movement: Vector2) -> void:
	var sensitivity = 0.005
	cam_pivot.rotate_y(-relative_movement.x * sensitivity)
	cam_pivot.rotation.x = clamp(cam_pivot.rotation.x - relative_movement.y * sensitivity, -1.5, 1.5)


func _start_stroke(screen_pos: Vector2) -> void:
	var space_state = get_world_3d().direct_space_state
	var ray_origin = camera.project_ray_origin(screen_pos)
	var ray_end = ray_origin + camera.project_ray_normal(screen_pos) * 1000.0
	
	var query = PhysicsRayQueryParameters3D.create(ray_origin, ray_end)
	var result = space_state.intersect_ray(query)
	
	if result:
		is_interacting = true
		stroke_start_pos = result.position
		stroke_normal = result.normal
		# Cache the array state before any modifications for Undo functionality
		stroke_start_arrays = array_mesh.surface_get_arrays(0).duplicate(true)
		_apply_sculpt(result.position)


func _continue_stroke(screen_pos: Vector2) -> void:
	var ray_origin = camera.project_ray_origin(screen_pos)
	var ray_normal = camera.project_ray_normal(screen_pos)
	var drag_plane = Plane(stroke_normal, stroke_start_pos)
	
	var hit_pos = drag_plane.intersects_ray(ray_origin, ray_normal)
	if hit_pos != null:
		_apply_sculpt(hit_pos)


func _end_stroke() -> void:
	is_interacting = false
	_update_collision()
	
	# Capture the final array state for Redo functionality
	var stroke_end_arrays = array_mesh.surface_get_arrays(0).duplicate(true)
	
	undo_redo.create_action("Sculpt Stroke")
	#undo_redo.add_do_method(self, "_set_mesh_arrays", stroke_end_arrays)
	#undo_redo.add_undo_method(self, "_set_mesh_arrays", stroke_start_arrays)
	# Commit with false so the action isn't immediately played (since we already modified it visually)
	undo_redo.commit_action(false)


func _set_mesh_arrays(arrays: Array) -> void:
	array_mesh.clear_surfaces()
	array_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	_update_collision()


func _apply_sculpt(center: Vector3) -> void:
	mdt = MeshDataTool.new()
	mdt.create_from_surface(array_mesh, 0)
	
	var local_center = mesh_instance.to_local(center)
	var active_stamp = stamp_soft if current_tool != BrushTool.CARVE else stamp_sharp
	var dir_multiplier = 1.0 if current_mode == BrushMode.ADD else -1.0
	
	var new_positions = {}
	
	for i in range(mdt.get_vertex_count()):
		var v = mdt.get_vertex(i)
		var dist = v.distance_to(local_center)
		
		if dist < brush_radius:
			var uv_x = int(clamp((v.x - local_center.x + brush_radius) / (brush_radius * 2.0) * 64, 0, 63))
			var uv_y = int(clamp((v.y - local_center.y + brush_radius) / (brush_radius * 2.0) * 64, 0, 63))
			var stamp_intensity = active_stamp.get_pixel(uv_x, uv_y).r
			
			if current_tool == BrushTool.SMOOTH:
				var edges = mdt.get_vertex_edges(i)
				var neighbor_avg = Vector3.ZERO
				var neighbor_count = 0
				
				for e in edges:
					var v0 = mdt.get_edge_vertex(e, 0)
					var v1 = mdt.get_edge_vertex(e, 1)
					var neighbor_idx = v0 if v1 == i else v1
					neighbor_avg += mdt.get_vertex(neighbor_idx)
					neighbor_count += 1
				
				if neighbor_count > 0:
					neighbor_avg /= float(neighbor_count)
					new_positions[i] = v.lerp(neighbor_avg, brush_strength * stamp_intensity * 4.0)
			else:
				var vertex_normal = mdt.get_vertex_normal(i)
				var displacement = vertex_normal * brush_strength * stamp_intensity * dir_multiplier
				new_positions[i] = v + displacement
			
	if not new_positions.is_empty():
		for i in new_positions:
			mdt.set_vertex(i, new_positions[i])
			
		array_mesh.clear_surfaces()
		mdt.commit_to_surface(array_mesh)
		
		var st = SurfaceTool.new()
		st.create_from(array_mesh, 0)
		st.generate_normals()
		array_mesh.clear_surfaces()
		st.commit(array_mesh)


func _update_collision() -> void:
	var shape = ConcavePolygonShape3D.new()
	shape.set_faces(array_mesh.get_faces())
	collider.shape = shape


func _export_glb() -> void:
	var gltf_doc = GLTFDocument.new()
	var gltf_state = GLTFState.new()
	
	# Create a temporary standalone Node to package the mesh
	var export_node = MeshInstance3D.new()
	export_node.mesh = array_mesh
	export_node.name = "SculptedMesh"
	
	var error = gltf_doc.append_from_scene(export_node, gltf_state)
	if error == OK:
		var filepath = "user://sculpt_export.glb"
		gltf_doc.write_to_filesystem(gltf_state, filepath)
		print("Mesh exported securely to: ", ProjectSettings.globalize_path(filepath))
	else:
		print("Error during GLB export.")
		
	export_node.queue_free()
