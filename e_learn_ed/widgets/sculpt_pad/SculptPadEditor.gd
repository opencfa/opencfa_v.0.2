 ########################################################################## 
 #  SculptPadEditor.gd                                                               # 
 ########################################################################## 
 #                         This file is part of:                          # 
 #                             Opencfa                                    # 
 #                        https://github.com/opencfa/opencfa              # 
 ########################################################################## 
 # Copyright (c) 2020-present OpenCFA contributors (see AUTHORS.md). # 
 # Copyright (c) 2020-2026 A.S.Sajith.                  # 
 # See license.md for details
  ########################################################################## 


extends BaseEditorWidget
class_name SculptPadEditor

const MATCAP_SHADER_CODE := """
shader_type spatial;
render_mode unshaded;

uniform sampler2D matcap_tex : source_color;
uniform vec3 tint_color : source_color = vec3(1.0, 1.0, 1.0);
uniform vec3 light_dir = vec3(0.5, 0.8, 0.4);
uniform float light_boost : hint_range(0.0, 1.5) = 0.25;

void fragment() {
	vec3 view_norm = normalize(NORMAL);
	vec2 uv = view_norm.xy * 0.5 + 0.5;
	uv.y = 1.0 - uv.y;
	vec3 mc = texture(matcap_tex, uv).rgb * tint_color;
	vec3 world_norm = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	float ndotl = max(dot(world_norm, normalize(light_dir)), 0.0);
	ALBEDO = mc * (0.85 + ndotl * light_boost);
}
"""

enum SculptTool { PULL = 0, PUSH = 1, FLATTEN = 2, SMOOTH = 3 }

# UI Controls
var _prompt_edit: LineEdit
var _glb_path_edit: LineEdit
var _matcap_preset_opt: OptionButton
var _matcap_path_edit: LineEdit
var _mesh_selector_opt: OptionButton
var _tool_opt: OptionButton
var _radius_slider: HSlider
var _strength_slider: HSlider
var _light_yaw_slider: HSlider
var _light_pitch_slider: HSlider

# Recording & Replay UI
var _record_btn: Button
var _replay_btn: Button
var _speed_opt: OptionButton
var _step_counter_lbl: Label
var _active_tool_badge: Label
var _tolerance_spin: SpinBox
var _feedback_edit: LineEdit

# 3D Viewport & Scene Nodes
var _viewport_container: SubViewportContainer
var _subviewport: SubViewport
var _cam_pivot: Node3D
var _camera: Camera3D
var _dir_light: DirectionalLight3D
var _model_root: Node3D
var _brush_cursor: MeshInstance3D

# Mesh & Sculpting State
var _mesh_entries: Array[Dictionary] = [] # { "name": String, "node": MeshInstance3D, "base_verts": PackedVector3Array, "base_normals": PackedVector3Array, "work_verts": PackedVector3Array, "indices": PackedInt32Array }
var _active_mesh_idx: int = 0
var _matcap_material: ShaderMaterial

# Undo/Redo & Recording State
var _undo_stack: Array[Array] = []
var _redo_stack: Array[Array] = []
var _is_recording: bool = true
var _recorded_steps: Array[Dictionary] = []
var _is_replaying: bool = false
var _replay_index: int = 0
var _replay_timer: float = 0.0

# Camera & Stroke Interaction
var _cam_yaw: float = 0.5
var _cam_pitch: float = -0.35
var _cam_dist: float = 3.2
var _is_orbiting: bool = false
var _is_panning: bool = false
var _is_sculpting: bool = false
var _last_mouse_pos: Vector2 = Vector2.ZERO
var _stroke_started_snapshot: Array = []

# File Dialogs
var _file_dialog: FileDialog
var _dialog_mode: String = "" # "load_glb", "load_matcap", "export_glb"


func _init() -> void:
	widget_type = "sculpt_pad"


func _setup_widget() -> void:
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 8)
	add_child(vbox)

	vbox.add_child(_build_standard_header("SculptPad 3D"))

	# --- Instructions ---
	_prompt_edit = LineEdit.new()
	_prompt_edit.text = "Watch the sculpting replay, then use the clay tools to match the target sculpture."
	_prompt_edit.placeholder_text = "Enter learner instructions..."
	vbox.add_child(_prompt_edit)

	# --- Row 1: GLB Model & Mesh Selection ---
	var file_row := HBoxContainer.new()
	file_row.add_theme_constant_override("separation", 6)
	vbox.add_child(file_row)

	_glb_path_edit = LineEdit.new()
	_glb_path_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_glb_path_edit.placeholder_text = "Default Base Sphere (or load .glb mesh)..."
	_glb_path_edit.editable = false
	file_row.add_child(_glb_path_edit)

	var load_glb_btn := Button.new()
	load_glb_btn.text = "Load .GLB"
	load_glb_btn.pressed.connect(func(): _open_file_dialog("load_glb"))
	file_row.add_child(load_glb_btn)

	var export_glb_btn := Button.new()
	export_glb_btn.text = "Export .GLB"
	export_glb_btn.pressed.connect(func(): _open_file_dialog("export_glb"))
	file_row.add_child(export_glb_btn)

	file_row.add_child(_make_label("Target Mesh:"))
	_mesh_selector_opt = OptionButton.new()
	_mesh_selector_opt.custom_minimum_size = Vector2(130, 0)
	_mesh_selector_opt.item_selected.connect(func(idx: int): _active_mesh_idx = idx)
	file_row.add_child(_mesh_selector_opt)

	# --- Row 2: MatCap & Lighting ---
	var mat_row := HBoxContainer.new()
	mat_row.add_theme_constant_override("separation", 6)
	vbox.add_child(mat_row)

	mat_row.add_child(_make_label("MatCap:"))
	_matcap_preset_opt = OptionButton.new()
	_matcap_preset_opt.add_item("Terracotta Clay", 0)
	_matcap_preset_opt.add_item("Porcelain White", 1)
	_matcap_preset_opt.add_item("Bronze Metal", 2)
	_matcap_preset_opt.add_item("Jade Stone", 3)
	_matcap_preset_opt.item_selected.connect(func(_i: int): _apply_matcap_texture())
	mat_row.add_child(_matcap_preset_opt)

	_matcap_path_edit = LineEdit.new()
	_matcap_path_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_matcap_path_edit.placeholder_text = "Optional custom MatCap image..."
	_matcap_path_edit.editable = false
	mat_row.add_child(_matcap_path_edit)

	var load_mc_btn := Button.new()
	load_mc_btn.text = "MatCap Image..."
	load_mc_btn.pressed.connect(func(): _open_file_dialog("load_matcap"))
	mat_row.add_child(load_mc_btn)

	mat_row.add_child(_make_label("Light Yaw:"))
	_light_yaw_slider = HSlider.new()
	_light_yaw_slider.min_value = -180.0
	_light_yaw_slider.max_value = 180.0
	_light_yaw_slider.value = 35.0
	_light_yaw_slider.custom_minimum_size = Vector2(80, 0)
	_light_yaw_slider.value_changed.connect(func(_v: float): _update_lighting())
	mat_row.add_child(_light_yaw_slider)

	mat_row.add_child(_make_label("Pitch:"))
	_light_pitch_slider = HSlider.new()
	_light_pitch_slider.min_value = -85.0
	_light_pitch_slider.max_value = 85.0
	_light_pitch_slider.value = 45.0
	_light_pitch_slider.custom_minimum_size = Vector2(80, 0)
	_light_pitch_slider.value_changed.connect(func(_v: float): _update_lighting())
	mat_row.add_child(_light_pitch_slider)

	# --- Row 3: Sculpting Brush Toolbar & Undo/Redo ---
	var brush_row := HBoxContainer.new()
	brush_row.add_theme_constant_override("separation", 8)
	vbox.add_child(brush_row)

	brush_row.add_child(_make_label("Brush:"))
	_tool_opt = OptionButton.new()
	_tool_opt.add_item("Pull / Clay Build", SculptTool.PULL)
	_tool_opt.add_item("Push / Carve", SculptTool.PUSH)
	_tool_opt.add_item("Flatten / Scrape", SculptTool.FLATTEN)
	_tool_opt.add_item("Smooth", SculptTool.SMOOTH)
	_tool_opt.item_selected.connect(_on_tool_changed)
	brush_row.add_child(_tool_opt)

	brush_row.add_child(_make_label("Radius:"))
	_radius_slider = HSlider.new()
	_radius_slider.min_value = 0.08
	_radius_slider.max_value = 0.9
	_radius_slider.step = 0.02
	_radius_slider.value = 0.32
	_radius_slider.custom_minimum_size = Vector2(85, 0)
	brush_row.add_child(_radius_slider)

	brush_row.add_child(_make_label("Strength:"))
	_strength_slider = HSlider.new()
	_strength_slider.min_value = 0.01
	_strength_slider.max_value = 0.25
	_strength_slider.step = 0.01
	_strength_slider.value = 0.06
	_strength_slider.custom_minimum_size = Vector2(85, 0)
	brush_row.add_child(_strength_slider)

	var undo_btn := Button.new()
	undo_btn.text = "Undo"
	undo_btn.pressed.connect(_on_undo)
	brush_row.add_child(undo_btn)

	var redo_btn := Button.new()
	redo_btn.text = "Redo"
	redo_btn.pressed.connect(_on_redo)
	brush_row.add_child(redo_btn)

	var reset_mesh_btn := Button.new()
	reset_mesh_btn.text = "Reset Base"
	reset_mesh_btn.pressed.connect(_reset_to_base_mesh)
	brush_row.add_child(reset_mesh_btn)

	# --- 3D Sculpting Viewport ---
	var vp_frame := PanelContainer.new()
	vp_frame.custom_minimum_size = Vector2(0, 340)
	vbox.add_child(vp_frame)

	_viewport_container = SubViewportContainer.new()
	_viewport_container.stretch = true
	_viewport_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_viewport_container.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_viewport_container.gui_input.connect(_on_viewport_gui_input)
	vp_frame.add_child(_viewport_container)

	_subviewport = SubViewport.new()
	_subviewport.own_world_3d = true
	_subviewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_subviewport.msaa_3d = Viewport.MSAA_4X
	_viewport_container.add_child(_subviewport)

	_setup_3d_scene()

	# --- Row 4: Step Recording & Replay Bar ---
	var rec_row := HBoxContainer.new()
	rec_row.add_theme_constant_override("separation", 8)
	vbox.add_child(rec_row)

	_record_btn = Button.new()
	_record_btn.toggle_mode = true
	_record_btn.button_pressed = true
	_record_btn.text = "● Recording Steps"
	_record_btn.toggled.connect(func(pressed: bool):
		_is_recording = pressed
		_record_btn.text = "● Recording Steps" if pressed else "○ Record Paused"
	)
	rec_row.add_child(_record_btn)

	_replay_btn = Button.new()
	_replay_btn.text = "▶ Replay Steps"
	_replay_btn.pressed.connect(_toggle_replay)
	rec_row.add_child(_replay_btn)

	rec_row.add_child(_make_label("Speed:"))
	_speed_opt = OptionButton.new()
	_speed_opt.add_item("0.5x", 0)
	_speed_opt.add_item("1.0x", 1)
	_speed_opt.add_item("2.0x", 2)
	_speed_opt.add_item("4.0x", 3)
	_speed_opt.selected = 1
	rec_row.add_child(_speed_opt)

	var clear_steps_btn := Button.new()
	clear_steps_btn.text = "Clear Steps"
	clear_steps_btn.pressed.connect(func():
		_recorded_steps.clear()
		_update_step_status()
	)
	rec_row.add_child(clear_steps_btn)

	_step_counter_lbl = Label.new()
	_step_counter_lbl.text = "Steps: 0"
	rec_row.add_child(_step_counter_lbl)

	_active_tool_badge = Label.new()
	_active_tool_badge.text = "[Tool: Pull / Clay Build]"
	_active_tool_badge.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_active_tool_badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_active_tool_badge.add_theme_color_override("font_color", Color(0.45, 0.85, 1.0))
	rec_row.add_child(_active_tool_badge)

	# --- Row 5: Grading Tolerance & Feedback ---
	var grade_row := HBoxContainer.new()
	grade_row.add_theme_constant_override("separation", 10)
	vbox.add_child(grade_row)

	grade_row.add_child(_make_label("Match Tolerance:"))
	_tolerance_spin = SpinBox.new()
	_tolerance_spin.min_value = 0.02
	_tolerance_spin.max_value = 0.50
	_tolerance_spin.step = 0.01
	_tolerance_spin.value = 0.12
	grade_row.add_child(_tolerance_spin)

	_feedback_edit = LineEdit.new()
	_feedback_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_feedback_edit.text = "Great sculpting! Your form closely matches the reference model."
	grade_row.add_child(_feedback_edit)

	# --- FileDialog ---
	_file_dialog = FileDialog.new()
	_file_dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	_file_dialog.access = FileDialog.ACCESS_FILESYSTEM
	_file_dialog.file_selected.connect(_on_file_dialog_selected)
	add_child(_file_dialog)

	# Build default high-density base sphere so sculpting works immediately
	_build_default_sphere_mesh()
	_apply_matcap_texture()
	_update_lighting()
	_update_camera_transform()


func _make_label(txt: String) -> Label:
	var l := Label.new()
	l.text = txt
	return l


func _setup_3d_scene() -> void:
	var world_env := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.11, 0.12, 0.15)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.35, 0.38, 0.44)
	world_env.environment = env
	_subviewport.add_child(world_env)

	_cam_pivot = Node3D.new()
	_subviewport.add_child(_cam_pivot)

	_camera = Camera3D.new()
	_camera.fov = 42.0
	_cam_pivot.add_child(_camera)

	_dir_light = DirectionalLight3D.new()
	_subviewport.add_child(_dir_light)

	_model_root = Node3D.new()
	_subviewport.add_child(_model_root)

	# Brush preview ring
	_brush_cursor = MeshInstance3D.new()
	var sphere_m := SphereMesh.new()
	sphere_m.radius = 1.0
	sphere_m.height = 2.0
	_brush_cursor.mesh = sphere_m
	var cursor_mat := StandardMaterial3D.new()
	cursor_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	cursor_mat.albedo_color = Color(0.3, 0.85, 1.0, 0.25)
	cursor_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_brush_cursor.material_override = cursor_mat
	_brush_cursor.visible = false
	_subviewport.add_child(_brush_cursor)

	# MatCap ShaderMaterial
	_matcap_material = ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = MATCAP_SHADER_CODE
	_matcap_material.shader = sh


func _build_default_sphere_mesh() -> void:
	_clear_model_root()
	var sm := SphereMesh.new()
	sm.radius = 1.0
	sm.height = 2.0
	sm.radial_segments = 64
	sm.rings = 48

	var arrays := sm.get_mesh_arrays()
	var arr_mesh := ArrayMesh.new()
	arr_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)

	var mi := MeshInstance3D.new()
	mi.name = "BaseClaySphere"
	mi.mesh = arr_mesh
	mi.material_override = _matcap_material
	_model_root.add_child(mi)

	_register_mesh_instances([mi])


func _clear_model_root() -> void:
	for c in _model_root.get_children():
		c.queue_free()
	_mesh_entries.clear()
	_mesh_selector_opt.clear()


func _register_mesh_instances(instances: Array[MeshInstance3D]) -> void:
	_mesh_entries.clear()
	_mesh_selector_opt.clear()

	for i in range(instances.size()):
		var mi := instances[i]
		if mi.mesh == null or mi.mesh.get_surface_count() == 0:
			continue
		# Convert to editable ArrayMesh
		var src_arrays := mi.mesh.surface_get_arrays(0)
		var arr_mesh := ArrayMesh.new()
		arr_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, src_arrays)
		mi.mesh = arr_mesh
		mi.material_override = _matcap_material

		var verts: PackedVector3Array = src_arrays[Mesh.ARRAY_VERTEX]
		var norms: PackedVector3Array = src_arrays[Mesh.ARRAY_NORMAL]
		var indices: PackedInt32Array = src_arrays[Mesh.ARRAY_INDEX]
		if norms.size() != verts.size():
			norms.resize(verts.size())

		_mesh_entries.append({
			"name": mi.name,
			"node": mi,
			"base_verts": verts.duplicate(),
			"base_normals": norms.duplicate(),
			"work_verts": verts.duplicate(),
			"indices": indices
		})
		_mesh_selector_opt.add_item(mi.name, _mesh_entries.size() - 1)

	_active_mesh_idx = 0
	if _mesh_selector_opt.item_count > 0:
		_mesh_selector_opt.selected = 0


func _load_glb_from_path(path: String) -> void:
	if path == "" or not FileAccess.file_exists(path):
		return
	var gltf := GLTFDocument.new()
	var state := GLTFState.new()
	if gltf.append_from_file(path, state) == OK:
		var scene_root := gltf.generate_scene(state)
		if scene_root != null:
			_clear_model_root()
			_model_root.add_child(scene_root)
			var found: Array[MeshInstance3D] = []
			_collect_meshes_recursive(scene_root, found)
			_register_mesh_instances(found)
			_normalize_model_scale()


func _collect_meshes_recursive(node: Node, out: Array[MeshInstance3D]) -> void:
	if node is MeshInstance3D:
		out.append(node)
	for child in node.get_children():
		_collect_meshes_recursive(child, out)


func _normalize_model_scale() -> void:
	var aabb := AABB()
	var first := true
	for entry in _mesh_entries:
		var mi: MeshInstance3D = entry["node"]
		var box := mi.get_aabb()
		if first:
			aabb = box
			first = false
		else:
			aabb = aabb.merge(box)
	var max_dim := maxf(aabb.size.x, maxf(aabb.size.y, aabb.size.z))
	if max_dim > 0.001:
		var scale_f := 2.0 / max_dim
		_model_root.scale = Vector3.ONE * scale_f
		_model_root.position = -aabb.get_center() * scale_f


func _apply_matcap_texture() -> void:
	var custom_mc := _matcap_path_edit.text
	if custom_mc != "" and FileAccess.file_exists(custom_mc):
		var img := Image.load_from_file(custom_mc)
		if img != null and not img.is_empty():
			_matcap_material.set_shader_parameter("matcap_tex", ImageTexture.create_from_image(img))
			_matcap_material.set_shader_parameter("tint_color", Color.WHITE)
			return

	# Procedural spherical MatCap texture
	var size := 128
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var base_col := Color(0.82, 0.45, 0.34) # Terracotta
	var spec_col := Color(1.0, 0.92, 0.85)
	match _matcap_preset_opt.selected:
		1:
			base_col = Color(0.88, 0.90, 0.93) # Porcelain
		2:
			base_col = Color(0.68, 0.52, 0.32) # Bronze
		3:
			base_col = Color(0.32, 0.65, 0.52) # Jade

	var l_dir := Vector3(-0.45, 0.65, 0.62).normalized()
	for y in range(size):
		for x in range(size):
			var nx := (float(x) / float(size - 1)) * 2.0 - 1.0
			var ny := 1.0 - (float(y) / float(size - 1)) * 2.0
			var r2 := nx * nx + ny * ny
			var nz := sqrt(maxf(0.0, 1.0 - minf(1.0, r2)))
			var n := Vector3(nx, ny, nz).normalized()
			var diff := maxf(0.0, n.dot(l_dir))
			var rim := pow(1.0 - nz, 2.5) * 0.35
			var spec := pow(maxf(0.0, n.reflect(-l_dir).z), 18.0) * 0.45
			var col := base_col * (0.28 + diff * 0.72) + spec_col * (spec + rim)
			img.set_pixel(x, y, col.clamp())

	_matcap_material.set_shader_parameter("matcap_tex", ImageTexture.create_from_image(img))
	_matcap_material.set_shader_parameter("tint_color", Color.WHITE)


func _update_lighting() -> void:
	if _dir_light == null:
		return
	var yaw := deg_to_rad(_light_yaw_slider.value)
	var pitch := deg_to_rad(_light_pitch_slider.value)
	_dir_light.rotation = Vector3(-pitch, yaw, 0.0)
	if _matcap_material != null:
		var dir := -_dir_light.global_transform.basis.z
		_matcap_material.set_shader_parameter("light_dir", dir)


func _update_camera_transform() -> void:
	if _cam_pivot == null or _camera == null:
		return
	_cam_pivot.rotation = Vector3(_cam_pitch, _cam_yaw, 0.0)
	_camera.position = Vector3(0.0, 0.0, _cam_dist)


func _on_tool_changed(idx: int) -> void:
	_active_tool_badge.text = "[Tool: %s]" % _tool_opt.get_item_text(idx)


# --- 3D Viewport Input: Orbit, Pan, Zoom & Sculpting ---
func _on_viewport_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP and event.pressed:
			_cam_dist = clampf(_cam_dist * 0.9, 1.2, 10.0)
			_update_camera_transform()
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN and event.pressed:
			_cam_dist = clampf(_cam_dist * 1.1, 1.2, 10.0)
			_update_camera_transform()
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			_is_orbiting = event.pressed
			_last_mouse_pos = event.position
		elif event.button_index == MOUSE_BUTTON_MIDDLE:
			_is_panning = event.pressed
			_last_mouse_pos = event.position
		elif event.button_index == MOUSE_BUTTON_LEFT:
			if event.alt_pressed:
				_is_orbiting = event.pressed
				_last_mouse_pos = event.position
			else:
				if event.pressed and not _is_replaying:
					_is_sculpting = true
					_stroke_started_snapshot = _capture_all_vertices_snapshot()
					_try_sculpt_at_screen_pos(event.position)
				else:
					if _is_sculpting:
						_is_sculpting = false
						_commit_undo_snapshot(_stroke_started_snapshot)

	elif event is InputEventMouseMotion:
		if _is_orbiting:
			var delta: Vector2 = event.position - _last_mouse_pos
			_last_mouse_pos = event.position
			_cam_yaw -= delta.x * 0.01
			_cam_pitch = clampf(_cam_pitch - delta.y * 0.01, -1.45, 1.45)
			_update_camera_transform()
		elif _is_panning:
			var delta: Vector2 = event.position - _last_mouse_pos
			_last_mouse_pos = event.position
			_cam_pivot.translate_object_local(Vector3(-delta.x * 0.004, delta.y * 0.004, 0.0))
		else:
			_update_brush_cursor(event.position)
			if _is_sculpting and not _is_replaying:
				_try_sculpt_at_screen_pos(event.position)


func _raycast_active_mesh(screen_pos: Vector2) -> Dictionary:
	if _mesh_entries.is_empty() or _active_mesh_idx >= _mesh_entries.size():
		return {}
	var entry := _mesh_entries[_active_mesh_idx]
	var mi: MeshInstance3D = entry["node"]
	var verts: PackedVector3Array = entry["work_verts"]
	var indices: PackedInt32Array = entry["indices"]

	var ray_orig := _camera.project_ray_origin(screen_pos)
	var ray_dir := _camera.project_ray_normal(screen_pos)
	var inv_xform := mi.global_transform.affine_inverse()
	var local_orig := inv_xform * ray_orig
	var local_dir := (inv_xform.basis * ray_dir).normalized()

	var closest_dist := INF
	var hit_point := Vector3.ZERO
	var hit_normal := Vector3.UP

	for i in range(0, indices.size(), 3):
		var v0 := verts[indices[i]]
		var v1 := verts[indices[i + 1]]
		var v2 := verts[indices[i + 2]]
		var hit = Geometry3D.ray_intersects_triangle(local_orig, local_dir, v0, v1, v2)
		if hit != null:
			var d := local_orig.distance_to(hit)
			if d < closest_dist:
				closest_dist = d
				hit_point = hit
				hit_normal = (v1 - v0).cross(v2 - v0).normalized()

	if closest_dist < INF:
		return {
			"local_pos": hit_point,
			"local_normal": hit_normal,
			"world_pos": mi.global_transform * hit_point
		}
	return {}


func _update_brush_cursor(screen_pos: Vector2) -> void:
	var hit := _raycast_active_mesh(screen_pos)
	if hit.is_empty():
		_brush_cursor.visible = false
	else:
		_brush_cursor.visible = true
		_brush_cursor.global_position = hit["world_pos"]
		_brush_cursor.scale = Vector3.ONE * _radius_slider.value


func _try_sculpt_at_screen_pos(screen_pos: Vector2) -> void:
	var hit := _raycast_active_mesh(screen_pos)
	if hit.is_empty():
		return

	var tool_id := _tool_opt.get_selected_id()
	var radius := _radius_slider.value
	var strength := _strength_slider.value
	var local_pos: Vector3 = hit["local_pos"]
	var local_norm: Vector3 = hit["local_normal"]

	_apply_sculpt_dab(_active_mesh_idx, tool_id, local_pos, local_norm, radius, strength)

	if _is_recording:
		_recorded_steps.append({
			"mesh_idx": _active_mesh_idx,
			"tool": tool_id,
			"pos": [local_pos.x, local_pos.y, local_pos.z],
			"norm": [local_norm.x, local_norm.y, local_norm.z],
			"radius": radius,
			"strength": strength
		})
		_update_step_status()


func _apply_sculpt_dab(mesh_idx: int, tool_id: int, center: Vector3, normal: Vector3, radius: float, strength: float) -> void:
	if mesh_idx < 0 or mesh_idx >= _mesh_entries.size():
		return
	var entry := _mesh_entries[mesh_idx]
	var mi: MeshInstance3D = entry["node"]
	var verts: PackedVector3Array = entry["work_verts"]
	var indices: PackedInt32Array = entry["indices"]

	var affected_indices: PackedInt32Array = []
	var avg_pos := Vector3.ZERO

	for i in range(verts.size()):
		var dist := verts[i].distance_to(center)
		if dist < radius:
			affected_indices.append(i)
			avg_pos += verts[i]

	if affected_indices.is_empty():
		return
	avg_pos /= float(affected_indices.size())

	for idx in affected_indices:
		var v := verts[idx]
		var dist := v.distance_to(center)
		var falloff := pow(1.0 - (dist / radius), 2.0)
		match tool_id:
			SculptTool.PULL:
				verts[idx] = v + normal * (strength * falloff)
			SculptTool.PUSH:
				verts[idx] = v - normal * (strength * falloff)
			SculptTool.FLATTEN:
				var plane_dist := (v - avg_pos).dot(normal)
				verts[idx] = v - normal * (plane_dist * strength * 4.0 * falloff)
			SculptTool.SMOOTH:
				verts[idx] = v.lerp(avg_pos, clampf(strength * 2.5 * falloff, 0.0, 0.8))

	entry["work_verts"] = verts
	_rebuild_mesh_surface(mi, verts, indices)


func _rebuild_mesh_surface(mi: MeshInstance3D, verts: PackedVector3Array, indices: PackedInt32Array) -> void:
	var normals := PackedVector3Array()
	normals.resize(verts.size())
	for i in range(0, indices.size(), 3):
		var i0 := indices[i]
		var i1 := indices[i + 1]
		var i2 := indices[i + 2]
		var face_n := (verts[i1] - verts[i0]).cross(verts[i2] - verts[i0])
		normals[i0] += face_n
		normals[i1] += face_n
		normals[i2] += face_n
	for i in range(normals.size()):
		normals[i] = normals[i].normalized()

	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = normals
	arr[Mesh.ARRAY_INDEX] = indices

	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	mi.mesh = am


# --- Undo / Redo ---
func _capture_all_vertices_snapshot() -> Array:
	var snap := []
	for entry in _mesh_entries:
		snap.append((entry["work_verts"] as PackedVector3Array).duplicate())
	return snap


func _restore_vertices_snapshot(snap: Array) -> void:
	for i in range(mini(snap.size(), _mesh_entries.size())):
		var entry := _mesh_entries[i]
		entry["work_verts"] = (snap[i] as PackedVector3Array).duplicate()
		_rebuild_mesh_surface(entry["node"], entry["work_verts"], entry["indices"])


func _commit_undo_snapshot(before_snap: Array) -> void:
	if before_snap.is_empty():
		return
	_undo_stack.append(before_snap)
	if _undo_stack.size() > 25:
		_undo_stack.pop_front()
	_redo_stack.clear()


func _on_undo() -> void:
	if _undo_stack.is_empty():
		return
	_redo_stack.append(_capture_all_vertices_snapshot())
	var prev = _undo_stack.pop_back()
	_restore_vertices_snapshot(prev)


func _on_redo() -> void:
	if _redo_stack.is_empty():
		return
	_undo_stack.append(_capture_all_vertices_snapshot())
	var nxt = _redo_stack.pop_back()
	_restore_vertices_snapshot(nxt)


func _reset_to_base_mesh() -> void:
	for entry in _mesh_entries:
		entry["work_verts"] = (entry["base_verts"] as PackedVector3Array).duplicate()
		_rebuild_mesh_surface(entry["node"], entry["work_verts"], entry["indices"])


# --- Replay Engine ---
func _toggle_replay() -> void:
	if _is_replaying:
		_is_replaying = false
		_replay_btn.text = "▶ Replay Steps"
		return
	if _recorded_steps.is_empty():
		return
	_reset_to_base_mesh()
	_replay_index = 0
	_replay_timer = 0.0
	_is_replaying = true
	_replay_btn.text = "■ Stop Replay"


func _process(delta: float) -> void:
	if not _is_replaying:
		return
	var speed_mult = [0.5, 1.0, 2.0, 4.0][_speed_opt.selected]
	_replay_timer += delta * speed_mult
	var step_interval := 0.04
	while _replay_timer >= step_interval and _replay_index < _recorded_steps.size():
		_replay_timer -= step_interval
		var st := _recorded_steps[_replay_index]
		var p_arr: Array = st["pos"]
		var n_arr: Array = st["norm"]
		var tool_id := int(st["tool"])
		_active_tool_badge.text = "[Replay Step %d/%d — %s]" % [_replay_index + 1, _recorded_steps.size(), _tool_opt.get_item_text(tool_id)]
		_apply_sculpt_dab(
			int(st.get("mesh_idx", 0)),
			tool_id,
			Vector3(p_arr[0], p_arr[1], p_arr[2]),
			Vector3(n_arr[0], n_arr[1], n_arr[2]),
			float(st["radius"]),
			float(st["strength"])
		)
		_replay_index += 1

	if _replay_index >= _recorded_steps.size():
		_is_replaying = false
		_replay_btn.text = "▶ Replay Steps"
		_update_step_status()


func _update_step_status() -> void:
	_step_counter_lbl.text = "Steps: %d" % _recorded_steps.size()


# --- File Dialogs & .GLB Export ---
func _open_file_dialog(mode: String) -> void:
	_dialog_mode = mode
	if mode == "load_glb":
		_file_dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
		_file_dialog.filters = PackedStringArray(["*.glb, *.gltf ; 3D GLTF Binary"])
	elif mode == "load_matcap":
		_file_dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
		_file_dialog.filters = PackedStringArray(["*.png, *.jpg, *.jpeg, *.webp ; MatCap Image"])
	elif mode == "export_glb":
		_file_dialog.file_mode = FileDialog.FILE_MODE_SAVE_FILE
		_file_dialog.filters = PackedStringArray(["*.glb ; GLTF Binary"])
		_file_dialog.current_file = "sculpted_model.glb"
	_file_dialog.popup_centered_ratio(0.6)


func _on_file_dialog_selected(selected_path: String) -> void:
	if _dialog_mode == "load_glb":
		_glb_path_edit.text = selected_path
		_recorded_steps.clear()
		_update_step_status()
		_load_glb_from_path(selected_path)
	elif _dialog_mode == "load_matcap":
		_matcap_path_edit.text = selected_path
		_apply_matcap_texture()
	elif _dialog_mode == "export_glb":
		_export_sculpt_to_glb(selected_path)


func _export_sculpt_to_glb(save_path: String) -> void:
	var gltf := GLTFDocument.new()
	var state := GLTFState.new()
	if gltf.append_from_scene(_model_root, state) == OK:
		if OS.has_feature("web"):
			var buf := gltf.generate_buffer(state)
			if buf.size() > 0:
				JavaScriptBridge.download_buffer(buf, save_path.get_file(), "model/gltf-binary")
		else:
			gltf.write_to_filesystem(state, save_path)


# --- Serialization & Asset Packaging ---
func _serialize_target_deltas() -> Array:
	var all_deltas := []
	for entry in _mesh_entries:
		var base_v: PackedVector3Array = entry["base_verts"]
		var work_v: PackedVector3Array = entry["work_verts"]
		var mesh_deltas := []
		for i in range(mini(base_v.size(), work_v.size())):
			var d := work_v[i] - base_v[i]
			if d.length_squared() > 0.000001:
				mesh_deltas.append([i, snappedf(d.x, 0.0001), snappedf(d.y, 0.0001), snappedf(d.z, 0.0001)])
		all_deltas.append(mesh_deltas)
	return all_deltas


func get_widget_data() -> Dictionary:
	return {
		"type": widget_type,
		"prompt": _prompt_edit.text,
		"path": _glb_path_edit.text,
		"matcap_preset": _matcap_preset_opt.selected,
		"matcap_path": _matcap_path_edit.text,
		"active_mesh_idx": _active_mesh_idx,
		"light_yaw": _light_yaw_slider.value,
		"light_pitch": _light_pitch_slider.value,
		"recorded_steps": _recorded_steps.duplicate(true),
		"target_vertex_deltas": _serialize_target_deltas(),
		"tolerance": _tolerance_spin.value,
		"feedback": _feedback_edit.text
	}


func set_widget_data(data: Dictionary) -> void:
	_prompt_edit.text = str(data.get("prompt", _prompt_edit.text))
	_glb_path_edit.text = str(data.get("path", ""))
	_matcap_preset_opt.selected = int(data.get("matcap_preset", 0))
	_matcap_path_edit.text = str(data.get("matcap_path", ""))
	_light_yaw_slider.value = float(data.get("light_yaw", 35.0))
	_light_pitch_slider.value = float(data.get("light_pitch", 45.0))
	_tolerance_spin.value = float(data.get("tolerance", 0.12))
	_feedback_edit.text = str(data.get("feedback", _feedback_edit.text))

	if _glb_path_edit.text != "" and FileAccess.file_exists(_glb_path_edit.text):
		_load_glb_from_path(_glb_path_edit.text)
	else:
		_build_default_sphere_mesh()

	_active_mesh_idx = int(data.get("active_mesh_idx", 0))
	if _active_mesh_idx < _mesh_selector_opt.item_count:
		_mesh_selector_opt.selected = _active_mesh_idx

	_recorded_steps.clear()
	for st in data.get("recorded_steps", []):
		_recorded_steps.append(st)
	_update_step_status()

	# Reconstruct sculpted state from recorded steps or deltas
	for st in _recorded_steps:
		var p: Array = st["pos"]
		var n: Array = st["norm"]
		_apply_sculpt_dab(int(st.get("mesh_idx", 0)), int(st["tool"]), Vector3(p[0], p[1], p[2]), Vector3(n[0], n[1], n[2]), float(st["radius"]), float(st["strength"]))

	_apply_matcap_texture()
	_update_lighting()


func package_assets(data: Dictionary, asset_map: Dictionary) -> void:
	for key in ["path", "matcap_path"]:
		var local_path: String = str(data.get(key, ""))
		if local_path != "" and FileAccess.file_exists(local_path):
			if not asset_map.has(local_path):
				var ext := local_path.get_extension().to_lower()
				if ext == "":
					ext = "glb" if key == "path" else "png"
				asset_map[local_path] = "assets/media_%d.%s" % [asset_map.size(), ext]
			data[key] = asset_map[local_path]
