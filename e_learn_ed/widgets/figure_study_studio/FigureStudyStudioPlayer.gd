 ########################################################################## 
 #  FigureStudyStdioPlayer.gd                                                               # 
 ########################################################################## 
 #                         This file is part of:                          # 
 #                             Opencfa                                    # 
 #                        https://github.com/opencfa/opencfa              # 
 ########################################################################## 
 # Copyright (c) 2020-present OpenCFA contributors (see AUTHORS.md). # 
 # Copyright (c) 2020-2026 A.S.Sajith.                  # 
 # See license.md for details
  ########################################################################## 


extends BasePlayerBlock
class_name FigureStudyStudioPlayer

# Integrated 2D Life-Drawing Sketchpad Canvas (Charcoal, Sanguine Chalk & Eraser)
class LifeSketchpadCanvas extends Control:
	var brush_color: Color = Color(0.14, 0.13, 0.12, 0.85) # Vine Charcoal
	var brush_radius: float = 2.5
	var paper_color: Color = Color(0.95, 0.92, 0.86) # Warm Toned Drawing Paper
	var strokes: Array[Dictionary] = [] # { "points": PackedVector2Array, "color": Color, "radius": float }
	var _current_stroke: PackedVector2Array = []
	var _is_drawing: bool = false

	func _init() -> void:
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		size_flags_vertical = Control.SIZE_EXPAND_FILL
		clip_contents = true
		mouse_default_cursor_shape = Control.CURSOR_CROSS

	func clear_canvas() -> void:
		strokes.clear()
		_current_stroke.clear()
		queue_redraw()

	func undo_stroke() -> void:
		if not strokes.is_empty():
			strokes.pop_back()
			queue_redraw()

	func _gui_input(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				_is_drawing = true
				_current_stroke = PackedVector2Array([event.position])
				queue_redraw()
			elif _is_drawing:
				_is_drawing = false
				if _current_stroke.size() > 0:
					strokes.append({
						"points": _current_stroke.duplicate(),
						"color": brush_color,
						"radius": brush_radius
					})
				_current_stroke.clear()
				queue_redraw()
		elif event is InputEventMouseMotion and _is_drawing:
			_current_stroke.append(event.position)
			queue_redraw()

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), paper_color, true)
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.68, 0.64, 0.58), false, 1.5)

		for st in strokes:
			_draw_polyline_stroke(st["points"], st["color"], st["radius"])
		if _current_stroke.size() > 0:
			_draw_polyline_stroke(_current_stroke, brush_color, brush_radius)

	func _draw_polyline_stroke(pts: PackedVector2Array, col: Color, rad: float) -> void:
		if pts.size() == 1:
			draw_circle(pts[0], rad * 0.5, col)
		elif pts.size() > 1:
			draw_polyline(pts, col, rad, true)


var _data: Dictionary = {}
var _vp_container: SubViewportContainer
var _subviewport: SubViewport
var _cam_pivot: Node3D
var _camera: Camera3D
var _key_light: DirectionalLight3D
var _fill_light: DirectionalLight3D
var _rim_light: DirectionalLight3D
var _world_env: WorldEnvironment
var _model_root: Node3D
var _anim_player: AnimationPlayer
var _overlay_control: Control
var _sketchpad: LifeSketchpadCanvas

# Study Aids & Timer Controls
var _plumb_btn: CheckButton
var _head_grid_btn: CheckButton
var _notan_opt: OptionButton
var _timer_label: Label
var _timer_toggle_btn: Button
var _remaining_seconds: float = 0.0
var _timer_running: bool = false
var _total_timer_seconds: int = 0

# Camera Orbit State
var _cam_yaw: float = 0.35
var _cam_pitch: float = -0.12
var _cam_dist: float = 2.8
var _cam_target: Vector3 = Vector3(0.0, 0.9, 0.0)
var _allow_free_orbit: bool = true
var _is_orbiting: bool = false
var _is_panning: bool = false
var _last_mouse: Vector2 = Vector2.ZERO
var _is_completed: bool = false


func setup(data: Dictionary) -> void:
	_data = data
	_allow_free_orbit = bool(data.get("allow_free_orbit", true))
	_total_timer_seconds = int(data.get("timer_seconds", 0))
	_remaining_seconds = float(_total_timer_seconds)
	add_theme_constant_override("separation", 10)

	# --- Header & Session Timer ---
	var top_bar := HBoxContainer.new()
	top_bar.add_theme_constant_override("separation", 12)
	add_child(top_bar)

	var title_lbl := Label.new()
	title_lbl.text = str(data.get("title", "Life Drawing Figure Study"))
	title_lbl.add_theme_font_size_override("font_size", 18)
	title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_bar.add_child(title_lbl)

	if _total_timer_seconds > 0:
		_timer_label = Label.new()
		_timer_label.add_theme_font_size_override("font_size", 16)
		_timer_label.add_theme_color_override("font_color", Color(1.0, 0.80, 0.35))
		top_bar.add_child(_timer_label)

		_timer_toggle_btn = Button.new()
		_timer_toggle_btn.text = "▶ Start Pose Timer"
		_timer_toggle_btn.pressed.connect(_on_toggle_timer)
		top_bar.add_child(_timer_toggle_btn)
		_update_timer_display()

	var prompt_lbl := Label.new()
	prompt_lbl.text = str(data.get("prompt", "Observe the figure's gesture, plumb line, and light/shadow masses."))
	prompt_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(prompt_lbl)

	# --- Viewpoints & Sight-Size / Value Study Toolbar ---
	var aids_bar := HBoxContainer.new()
	aids_bar.add_theme_constant_override("separation", 8)
	add_child(aids_bar)

	var bookmarks: Array = data.get("camera_bookmarks", [])
	if not bookmarks.is_empty():
		var v_lbl := Label.new()
		v_lbl.text = "Studio Angles:"
		aids_bar.add_child(v_lbl)
		for bm in bookmarks:
			var btn := Button.new()
			btn.text = str(bm.get("name", "Angle"))
			btn.pressed.connect(func():
				_cam_yaw = float(bm.get("yaw", 0.35))
				_cam_pitch = float(bm.get("pitch", -0.12))
				_cam_dist = float(bm.get("dist", 2.8))
				_cam_target = Vector3(float(bm.get("tx", 0.0)), float(bm.get("ty", 0.9)), float(bm.get("tz", 0.0)))
				_update_camera_transform()
			)
			aids_bar.add_child(btn)

	_plumb_btn = CheckButton.new()
	_plumb_btn.text = "Plumb Line"
	_plumb_btn.button_pressed = bool(data.get("show_plumb", true))
	_plumb_btn.toggled.connect(func(_b: bool): _overlay_control.queue_redraw())
	aids_bar.add_child(_plumb_btn)

	_head_grid_btn = CheckButton.new()
	_head_grid_btn.text = "8-Head Grid"
	_head_grid_btn.button_pressed = bool(data.get("show_head_grid", true))
	_head_grid_btn.toggled.connect(func(_b: bool): _overlay_control.queue_redraw())
	aids_bar.add_child(_head_grid_btn)

	_notan_opt = OptionButton.new()
	_notan_opt.add_item("Full Shaded Form", 0)
	_notan_opt.add_item("3-Value Notan", 1)
	_notan_opt.add_item("2-Tone Silhouette", 2)
	_notan_opt.selected = int(data.get("notan_mode", 0))
	_notan_opt.item_selected.connect(func(_i: int): _apply_material_mode())
	aids_bar.add_child(_notan_opt)

	# --- Split Studio Workspace: Left = 3D Live Model | Right = 2D Sketchpad ---
	var split := HSplitContainer.new()
	split.custom_minimum_size = Vector2(0, 400)
	split.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_child(split)

	# Left Pane: 3D Figure Viewport
	var vp_panel := PanelContainer.new()
	vp_panel.custom_minimum_size = Vector2(512,512)
	#vp_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	split.add_child(vp_panel)

	_vp_container = SubViewportContainer.new()
	_vp_container.stretch = true
	_vp_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_vp_container.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_vp_container.gui_input.connect(_on_vp_gui_input)
	vp_panel.add_child(_vp_container)

	_subviewport = SubViewport.new()
	_subviewport.own_world_3d = true
	_subviewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_subviewport.msaa_3d = Viewport.MSAA_4X
	_vp_container.add_child(_subviewport)

	_overlay_control = Control.new()
	_overlay_control.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay_control.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overlay_control.draw.connect(_draw_teaching_overlays)
	vp_panel.add_child(_overlay_control)

	# Right Pane: Life-Drawing Sketchpad
	var sketch_vbox := VBoxContainer.new()
	#sketch_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sketch_vbox.custom_minimum_size = Vector2(512,512)
	sketch_vbox.add_theme_constant_override("separation", 6)
	#split.add_child(sketch_vbox)

	var draw_tools := HBoxContainer.new()
	draw_tools.add_theme_constant_override("separation", 6)
	#sketch_vbox.add_child(draw_tools)
	#Look below Moved to.....

	var charcoal_btn := Button.new()
	charcoal_btn.text = "Charcoal"
	charcoal_btn.pressed.connect(func():
		_sketchpad.brush_color = Color(0.14, 0.13, 0.12, 0.85)
		_sketchpad.brush_radius = 2.5
	)
	draw_tools.add_child(charcoal_btn)

	var sanguine_btn := Button.new()
	sanguine_btn.text = "Sanguine Chalk"
	sanguine_btn.pressed.connect(func():
		_sketchpad.brush_color = Color(0.65, 0.24, 0.18, 0.82)
		_sketchpad.brush_radius = 3.2
	)
	draw_tools.add_child(sanguine_btn)

	var chalk_white_btn := Button.new()
	chalk_white_btn.text = "White Highlight"
	chalk_white_btn.pressed.connect(func():
		_sketchpad.brush_color = Color(1.0, 0.99, 0.97, 0.85)
		_sketchpad.brush_radius = 4.0
	)
	draw_tools.add_child(chalk_white_btn)

	var eraser_btn := Button.new()
	eraser_btn.text = "Kneaded Eraser"
	eraser_btn.pressed.connect(func():
		_sketchpad.brush_color = _sketchpad.paper_color
		_sketchpad.brush_radius = 12.0
	)
	draw_tools.add_child(eraser_btn)

	var undo_sketch_btn := Button.new()
	undo_sketch_btn.text = "Undo"
	undo_sketch_btn.pressed.connect(func(): _sketchpad.undo_stroke())
	draw_tools.add_child(undo_sketch_btn)

	var clear_sketch_btn := Button.new()
	clear_sketch_btn.text = "New Sheet"
	clear_sketch_btn.pressed.connect(func(): _sketchpad.clear_canvas())
	draw_tools.add_child(clear_sketch_btn)

	_sketchpad = LifeSketchpadCanvas.new()
	sketch_vbox.add_child(_sketchpad)
	
	split.add_child(sketch_vbox)
	# --- Bottom Action Bar ---
	var bottom_bar := HBoxContainer.new()
	bottom_bar.add_theme_constant_override("separation", 10)
	add_child(bottom_bar)

	var orbit_hint := Label.new()
	orbit_hint.text = "3D Model: Drag to Orbit | Scroll to Zoom" if _allow_free_orbit else "Fixed Studio Viewpoint (Use Studio Angle buttons above)"
	orbit_hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	orbit_hint.add_theme_font_size_override("font_size", 12)
	bottom_bar.add_child(orbit_hint)
	
	
	bottom_bar.add_child(draw_tools)

	var export_png_btn := Button.new()
	export_png_btn.text = "Save Sketch (.PNG)"
	export_png_btn.pressed.connect(_on_export_sketch_png)
	bottom_bar.add_child(export_png_btn)

	var complete_btn := Button.new()
	complete_btn.text = "Complete Figure Study ✓"
	complete_btn.custom_minimum_size = Vector2(200, 36)
	complete_btn.pressed.connect(_on_complete_study)
	bottom_bar.add_child(complete_btn)

	# Initialize 3D Scene & Load Model
	_setup_3d_studio()
	if not bookmarks.is_empty():
		var first = bookmarks[0]
		_cam_yaw = float(first.get("yaw", 0.35))
		_cam_pitch = float(first.get("pitch", -0.12))
		_cam_dist = float(first.get("dist", 2.8))
		_cam_target = Vector3(float(first.get("tx", 0.0)), float(first.get("ty", 0.9)), float(first.get("tz", 0.0)))
	_update_camera_transform()

	var glb_path := str(data.get("path", ""))
	if glb_path != "":
		_load_external_glb(glb_path)
	else:
		_build_studio_mannequin()
		_apply_material_mode()


func _setup_3d_studio() -> void:
	_world_env = WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	var bg_col := Color(0.24, 0.25, 0.27)
	match int(_data.get("backdrop", 0)):
		1: bg_col = Color(0.11, 0.11, 0.13)
		2: bg_col = Color(0.76, 0.75, 0.72)
	env.background_color = bg_col
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.18, 0.19, 0.21)
	_world_env.environment = env
	_subviewport.add_child(_world_env)

	_cam_pivot = Node3D.new()
	_subviewport.add_child(_cam_pivot)

	_camera = Camera3D.new()
	_camera.fov = 38.0
	_cam_pivot.add_child(_camera)

	var yaw := deg_to_rad(float(_data.get("key_yaw", 42.0)))
	var pitch := deg_to_rad(float(_data.get("key_pitch", 38.0)))

	_key_light = DirectionalLight3D.new()
	_key_light.shadow_enabled = true
	_key_light.rotation = Vector3(-pitch, yaw, 0.0)
	_key_light.light_energy = float(_data.get("key_energy", 2.2))
	_subviewport.add_child(_key_light)

	_fill_light = DirectionalLight3D.new()
	_fill_light.light_color = Color(0.78, 0.85, 1.0)
	_fill_light.rotation = Vector3(deg_to_rad(-15.0), yaw + PI * 0.72, 0.0)
	_fill_light.light_energy = float(_data.get("fill_energy", 0.35))
	_subviewport.add_child(_fill_light)

	_rim_light = DirectionalLight3D.new()
	_rim_light.light_color = Color(1.0, 0.95, 0.88)
	_rim_light.rotation = Vector3(deg_to_rad(-25.0), yaw + PI, 0.0)
	_rim_light.light_energy = float(_data.get("rim_energy", 0.9))
	_subviewport.add_child(_rim_light)

	var pedestal := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.65
	cyl.bottom_radius = 0.72
	cyl.height = 0.08
	pedestal.mesh = cyl
	pedestal.position = Vector3(0.0, -0.04, 0.0)
	var ped_mat := StandardMaterial3D.new()
	ped_mat.albedo_color = Color(0.16, 0.17, 0.19)
	pedestal.material_override = ped_mat
	_subviewport.add_child(pedestal)

	_model_root = Node3D.new()
	_subviewport.add_child(_model_root)


func _build_studio_mannequin() -> void:
	for c in _model_root.get_children():
		c.queue_free()
	var rig := Node3D.new()
	_model_root.add_child(rig)
	_add_limb(rig, Vector3(0.0, 0.92, 0.0), Vector3(0.0, 0.0, 0.12), Vector3(0.16, 0.11, 0.11))
	_add_limb(rig, Vector3(-0.02, 1.24, 0.01), Vector3(-0.05, 0.08, -0.10), Vector3(0.17, 0.20, 0.12))
	_add_limb(rig, Vector3(-0.03, 1.48, 0.02), Vector3(0.0, 0.0, -0.04), Vector3(0.055, 0.08, 0.055))
	_add_limb(rig, Vector3(-0.03, 1.66, 0.03), Vector3(0.06, -0.18, -0.05), Vector3(0.095, 0.12, 0.11))
	_add_limb(rig, Vector3(-0.09, 0.66, 0.0), Vector3(0.02, 0.0, -0.04), Vector3(0.075, 0.24, 0.08))
	_add_limb(rig, Vector3(-0.08, 0.25, -0.02), Vector3(-0.03, 0.0, 0.02), Vector3(0.058, 0.23, 0.062))
	_add_limb(rig, Vector3(0.10, 0.67, 0.05), Vector3(-0.24, 0.0, 0.08), Vector3(0.075, 0.24, 0.08))
	_add_limb(rig, Vector3(0.12, 0.26, 0.12), Vector3(0.18, 0.0, -0.03), Vector3(0.056, 0.23, 0.06))
	_add_limb(rig, Vector3(-0.22, 1.22, 0.0), Vector3(0.08, 0.0, -0.16), Vector3(0.052, 0.17, 0.052))
	_add_limb(rig, Vector3(-0.26, 0.92, 0.05), Vector3(-0.35, 0.0, -0.08), Vector3(0.042, 0.15, 0.042))
	_add_limb(rig, Vector3(0.20, 1.24, -0.02), Vector3(0.12, 0.0, 0.22), Vector3(0.052, 0.17, 0.052))
	_add_limb(rig, Vector3(0.26, 0.96, 0.04), Vector3(-0.45, 0.0, 0.12), Vector3(0.042, 0.15, 0.042))


func _add_limb(parent: Node3D, pos: Vector3, rot: Vector3, radii: Vector3) -> void:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 1.0
	sm.height = 2.0
	sm.radial_segments = 28
	sm.rings = 18
	mi.mesh = sm
	mi.position = pos
	mi.rotation = rot
	mi.scale = radii
	parent.add_child(mi)


func _apply_material_mode() -> void:
	var meshes: Array[MeshInstance3D] = []
	_collect_meshes(_model_root, meshes)
	var notan_mode := _notan_opt.selected
	var clay_override := bool(_data.get("clay_override", true))

	for mi in meshes:
		if notan_mode == 2:
			var sil := StandardMaterial3D.new()
			sil.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			sil.albedo_color = Color(0.07, 0.08, 0.09)
			mi.material_override = sil
		elif notan_mode == 1:
			var toon := StandardMaterial3D.new()
			toon.albedo_color = Color(0.84, 0.81, 0.77)
			toon.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
			toon.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
			toon.roughness = 1.0
			mi.material_override = toon
		elif clay_override:
			var plaster := StandardMaterial3D.new()
			plaster.albedo_color = Color(0.83, 0.80, 0.76)
			plaster.roughness = 0.78
			mi.material_override = plaster
		else:
			mi.material_override = null


func _collect_meshes(node: Node, out: Array[MeshInstance3D]) -> void:
	if node is MeshInstance3D:
		out.append(node)
	for c in node.get_children():
		_collect_meshes(c, out)


func _update_camera_transform() -> void:
	_cam_pivot.position = _cam_target
	_cam_pivot.rotation = Vector3(_cam_pitch, _cam_yaw, 0.0)
	_camera.position = Vector3(0.0, 0.0, _cam_dist)
	_overlay_control.queue_redraw()


func _draw_teaching_overlays() -> void:
	if _camera == null:
		return
	var vp_size := _overlay_control.size
	var head_top_2d := _camera.unproject_position(Vector3(0.0, 1.80, 0.0))
	var feet_bot_2d := _camera.unproject_position(Vector3(0.0, 0.0, 0.0))

	if _plumb_btn.button_pressed:
		_overlay_control.draw_line(Vector2(head_top_2d.x, 12.0), Vector2(head_top_2d.x, vp_size.y - 12.0), Color(0.95, 0.35, 0.35, 0.75), 1.5)

	if _head_grid_btn.button_pressed:
		var total_h := feet_bot_2d.y - head_top_2d.y
		if absf(total_h) > 20.0:
			var left_x := maxf(16.0, head_top_2d.x - absf(total_h) * 0.32)
			var right_x := minf(vp_size.x - 16.0, head_top_2d.x + absf(total_h) * 0.32)
			var landmarks := ["1. Crown", "2. Chin", "3. Chest", "4. Navel", "5. Mid-Point", "6. Thigh", "7. Knee", "8. Calf", "Sole"]
			for i in range(9):
				var y := head_top_2d.y + (float(i) / 8.0) * total_h
				var col := Color(0.35, 0.82, 0.95, 0.65) if i == 4 else Color(0.45, 0.75, 0.90, 0.32)
				_overlay_control.draw_line(Vector2(left_x, y), Vector2(right_x, y), col, 1.0)
				_overlay_control.draw_string(ThemeDB.fallback_font, Vector2(right_x + 4.0, y + 4.0), landmarks[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 10, col)


func _on_vp_gui_input(event: InputEvent) -> void:
	if not _allow_free_orbit:
		return
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP and event.pressed:
			_cam_dist = clampf(_cam_dist * 0.9, 0.8, 7.0)
			_update_camera_transform()
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN and event.pressed:
			_cam_dist = clampf(_cam_dist * 1.1, 0.8, 7.0)
			_update_camera_transform()
		elif event.button_index == MOUSE_BUTTON_LEFT or event.button_index == MOUSE_BUTTON_RIGHT:
			_is_orbiting = event.pressed
			_last_mouse = event.position
		elif event.button_index == MOUSE_BUTTON_MIDDLE:
			_is_panning = event.pressed
			_last_mouse = event.position
	elif event is InputEventMouseMotion:
		if _is_orbiting:
			var d: Vector2 = event.position - _last_mouse
			_last_mouse = event.position
			_cam_yaw -= d.x * 0.01
			_cam_pitch = clampf(_cam_pitch - d.y * 0.01, -1.35, 1.35)
			_update_camera_transform()
		elif _is_panning:
			var d: Vector2 = event.position - _last_mouse
			_last_mouse = event.position
			_cam_target += _cam_pivot.global_transform.basis * Vector3(-d.x * 0.003, d.y * 0.003, 0.0)
			_update_camera_transform()


# --- Timed Gesture Pose Session ---
func _on_toggle_timer() -> void:
	_timer_running = not _timer_running
	_timer_toggle_btn.text = "❚❚ Pause Timer" if _timer_running else "▶ Resume Timer"


func _process(delta: float) -> void:
	if not _timer_running or _total_timer_seconds <= 0:
		return
	_remaining_seconds = maxf(0.0, _remaining_seconds - delta)
	_update_timer_display()
	if _remaining_seconds <= 0.0:
		_timer_running = false
		_timer_toggle_btn.text = "Time Up!"
		_on_complete_study()


func _update_timer_display() -> void:
	if _timer_label == null:
		return
	var secs := ceili(_remaining_seconds)
	_timer_label.text = "Pose Timer: %02d:%02d" % [secs / 60, secs % 60]


func _on_complete_study() -> void:
	if not _is_completed:
		_is_completed = true
		_notify_completed(100.0)


# --- Cross-Platform (Desktop + SCORM 1.2 Web) GLB Loader ---
func _load_external_glb(path: String) -> void:
	if FileAccess.file_exists(path):
		var gltf := GLTFDocument.new()
		var state := GLTFState.new()
		if gltf.append_from_file(path, state) == OK:
			_mount_gltf_figure(gltf, state)
			return

	if OS.has_feature("web") and not path.is_absolute_path():
		var http := HTTPRequest.new()
		add_child(http)
		http.request_completed.connect(func(_res: int, code: int, _hdrs: PackedStringArray, body: PackedByteArray):
			if code == 200 and body.size() > 0:
				var gltf := GLTFDocument.new()
				var state := GLTFState.new()
				if gltf.append_from_buffer(body, "", state) == OK:
					_mount_gltf_figure(gltf, state)
			http.queue_free()
		)
		http.request("./" + path)


func _mount_gltf_figure(gltf: GLTFDocument, state: GLTFState) -> void:
	var scene_root := gltf.generate_scene(state)
	if scene_root == null:
		return
	for c in _model_root.get_children():
		c.queue_free()
	_model_root.add_child(scene_root)

	# Normalize height to 1.80m
	var meshes: Array[MeshInstance3D] = []
	_collect_meshes(scene_root, meshes)
	if not meshes.is_empty():
		var aabb := AABB()
		var first := true
		for m in meshes:
			var box := m.global_transform * m.get_aabb()
			aabb = box if first else aabb.merge(box)
			first = false
		if aabb.size.y > 0.001:
			var s := 1.80 / aabb.size.y
			scene_root.scale = Vector3.ONE * s
			scene_root.position = Vector3(-aabb.get_center().x * s, -aabb.position.y * s, -aabb.get_center().z * s)

	# Apply teacher's chosen pose animation clip & timestamp
	_anim_player = _find_anim_player(scene_root)
	var clip := str(_data.get("pose_clip", ""))
	if _anim_player != null and clip != "" and _anim_player.has_animation(clip):
		_anim_player.play(clip)
		_anim_player.seek(float(_data.get("pose_time", 0.0)), true)
		_anim_player.pause()

	_apply_material_mode()


func _find_anim_player(node: Node) -> AnimationPlayer:
	if node is AnimationPlayer:
		return node
	for c in node.get_children():
		var res := _find_anim_player(c)
		if res != null:
			return res
	return null


# --- Export Student's 2D Life-Drawing Sketch (.PNG) ---
func _on_export_sketch_png() -> void:
	var w := maxi(400, int(_sketchpad.size.x))
	var h := maxi(400, int(_sketchpad.size.y))
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(_sketchpad.paper_color)

	for st in _sketchpad.strokes:
		var pts: PackedVector2Array = st["points"]
		var col: Color = st["color"]
		var rad := maxi(1, int(roundf(float(st["radius"]) * 0.5)))
		for i in range(pts.size() - 1):
			_rasterize_line(img, pts[i], pts[i + 1], col, rad)

	var png_buf := img.save_png_to_buffer()
	if OS.has_feature("web"):
		JavaScriptBridge.download_buffer(png_buf, "figure_study_sketch.png", "image/png")
	else:
		var fd := FileDialog.new()
		fd.file_mode = FileDialog.FILE_MODE_SAVE_FILE
		fd.access = FileDialog.ACCESS_FILESYSTEM
		fd.filters = PackedStringArray(["*.png ; PNG Drawing"])
		fd.current_file = "figure_study_sketch.png"
		fd.file_selected.connect(func(p: String):
			img.save_png(p)
			fd.queue_free()
		)
		add_child(fd)
		fd.popup_centered_ratio(0.6)


func _rasterize_line(img: Image, p0: Vector2, p1: Vector2, col: Color, radius: int) -> void:
	var dist := p0.distance_to(p1)
	var steps := maxi(1, int(ceilf(dist)))
	for s in range(steps + 1):
		var pt := p0.lerp(p1, float(s) / float(steps))
		var cx := int(pt.x)
		var cy := int(pt.y)
		for dy in range(-radius, radius + 1):
			for dx in range(-radius, radius + 1):
				if dx * dx + dy * dy <= radius * radius:
					var px := cx + dx
					var py := cy + dy
					if px >= 0 and py >= 0 and px < img.get_width() and py < img.get_height():
						var existing := img.get_pixel(px, py)
						img.set_pixel(px, py, existing.blend(col))
