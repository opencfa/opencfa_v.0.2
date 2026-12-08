
 ########################################################################## 
 #  FigureStudyStdioEditor.gd                                                               # 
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
class_name FigureStudyStudioEditor

# Form & Lesson Config
var _title_edit: LineEdit
var _prompt_edit: TextEdit
var _glb_path_edit: LineEdit
var _pose_anim_opt: OptionButton
var _pose_time_slider: HSlider

# Studio Lighting & Backdrop
var _key_yaw_slider: HSlider
var _key_pitch_slider: HSlider
var _key_energy_slider: HSlider
var _fill_energy_slider: HSlider
var _rim_energy_slider: HSlider
var _backdrop_opt: OptionButton
var _clay_override_check: CheckBox

# Teaching Overlays & Session Timer
var _timer_mode_opt: OptionButton
var _plumb_line_check: CheckBox
var _head_grid_check: CheckBox
var _notan_mode_opt: OptionButton
var _allow_free_orbit_check: CheckBox

# Camera Bookmarks
var _bookmark_name_edit: LineEdit
var _bookmark_list_box: HBoxContainer
var _camera_bookmarks: Array[Dictionary] = []

# 3D Preview Stage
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

# Orbit State
var _cam_yaw: float = 0.35
var _cam_pitch: float = -0.12
var _cam_dist: float = 2.8
var _cam_target: Vector3 = Vector3(0.0, 0.9, 0.0)
var _is_orbiting: bool = false
var _is_panning: bool = false
var _last_mouse: Vector2 = Vector2.ZERO

var _file_dialog: FileDialog


func _init() -> void:
	widget_type = "figure_study_studio"


func _setup_widget() -> void:
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 8)
	add_child(vbox)

	vbox.add_child(_build_standard_header("Figure Study Studio (3D Life Drawing)"))

	# --- Lesson Title & Teaching Focus ---
	var title_row := HBoxContainer.new()
	title_row.add_theme_constant_override("separation", 8)
	vbox.add_child(title_row)

	title_row.add_child(_make_label("Studio Session Title:"))
	_title_edit = LineEdit.new()
	_title_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title_edit.text = "Contrapposto Gesture & Chiaroscuro Light Planes"
	title_row.add_child(_title_edit)

	title_row.add_child(_make_label("Pose Timer:"))
	_timer_mode_opt = OptionButton.new()
	_timer_mode_opt.add_item("Untimed Study", 0)
	_timer_mode_opt.add_item("30 sec — Quick Gesture", 30)
	_timer_mode_opt.add_item("2 min — Action & Line of Rhythm", 120)
	_timer_mode_opt.add_item("5 min — Structural Massing", 300)
	_timer_mode_opt.add_item("15 min — Long Value Study", 900)
	_timer_mode_opt.selected = 2
	title_row.add_child(_timer_mode_opt)

	_prompt_edit = TextEdit.new()
	_prompt_edit.custom_minimum_size = Vector2(0, 56)
	_prompt_edit.text = "1. Establish the Plumb Line from the pit of the neck to the weight-bearing foot.\n2. Capture the tilt of the shoulder girdle vs. the pelvic block.\n3. Separate shadow masses from direct light using the 3-Value Notan guide."
	vbox.add_child(_prompt_edit)

	# --- Model & Embedded Pose Loader ---
	var model_row := HBoxContainer.new()
	model_row.add_theme_constant_override("separation", 8)
	vbox.add_child(model_row)

	model_row.add_child(_make_label("Figure .GLB:"))
	_glb_path_edit = LineEdit.new()
	_glb_path_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_glb_path_edit.placeholder_text = "Built-in Studio Mannequin (or load posed human .glb)..."
	_glb_path_edit.editable = false
	model_row.add_child(_glb_path_edit)

	var load_btn := Button.new()
	load_btn.text = "Load Figure .GLB"
	load_btn.pressed.connect(func(): _file_dialog.popup_centered_ratio(0.6))
	model_row.add_child(load_btn)

	model_row.add_child(_make_label("Pose Clip:"))
	_pose_anim_opt = OptionButton.new()
	_pose_anim_opt.custom_minimum_size = Vector2(130, 0)
	_pose_anim_opt.item_selected.connect(_on_pose_clip_selected)
	model_row.add_child(_pose_anim_opt)

	model_row.add_child(_make_label("Frame:"))
	_pose_time_slider = HSlider.new()
	_pose_time_slider.min_value = 0.0
	_pose_time_slider.max_value = 1.0
	_pose_time_slider.step = 0.01
	_pose_time_slider.custom_minimum_size = Vector2(90, 0)
	_pose_time_slider.value_changed.connect(_on_pose_scrubbed)
	model_row.add_child(_pose_time_slider)

	# --- Studio Lighting Controls (Three-Point / Chiaroscuro) ---
	var light_grid := GridContainer.new()
	light_grid.columns = 6
	light_grid.add_theme_constant_override("h_separation", 8)
	light_grid.add_theme_constant_override("v_separation", 6)
	vbox.add_child(light_grid)

	light_grid.add_child(_make_label("Key Azimuth:"))
	_key_yaw_slider = _make_slider(-180.0, 180.0, 1.0, 42.0, func(_v: float): _update_studio_lighting())
	light_grid.add_child(_key_yaw_slider)

	light_grid.add_child(_make_label("Key Elevation:"))
	_key_pitch_slider = _make_slider(-80.0, 80.0, 1.0, 38.0, func(_v: float): _update_studio_lighting())
	light_grid.add_child(_key_pitch_slider)

	light_grid.add_child(_make_label("Key Power:"))
	_key_energy_slider = _make_slider(0.0, 4.0, 0.1, 2.2, func(_v: float): _update_studio_lighting())
	light_grid.add_child(_key_energy_slider)

	light_grid.add_child(_make_label("Fill Shadow:"))
	_fill_energy_slider = _make_slider(0.0, 2.0, 0.05, 0.35, func(_v: float): _update_studio_lighting())
	light_grid.add_child(_fill_energy_slider)

	light_grid.add_child(_make_label("Rim Light:"))
	_rim_energy_slider = _make_slider(0.0, 3.0, 0.1, 0.9, func(_v: float): _update_studio_lighting())
	light_grid.add_child(_rim_energy_slider)

	light_grid.add_child(_make_label("Backdrop:"))
	_backdrop_opt = OptionButton.new()
	_backdrop_opt.add_item("Studio Neutral Grey", 0)
	_backdrop_opt.add_item("Chiaroscuro Charcoal", 1)
	_backdrop_opt.add_item("Gallery Plaster Light", 2)
	_backdrop_opt.item_selected.connect(func(_i: int): _update_studio_lighting())
	light_grid.add_child(_backdrop_opt)

	# --- Artistic Teaching Aids Row ---
	var aids_row := HBoxContainer.new()
	aids_row.add_theme_constant_override("separation", 12)
	vbox.add_child(aids_row)

	_clay_override_check = CheckBox.new()
	_clay_override_check.text = "Matte Plaster Material (Hide Distracting Textures)"
	_clay_override_check.button_pressed = true
	_clay_override_check.toggled.connect(func(_b: bool): _apply_material_mode())
	aids_row.add_child(_clay_override_check)

	_plumb_line_check = CheckBox.new()
	_plumb_line_check.text = "Plumb Line"
	_plumb_line_check.button_pressed = true
	_plumb_line_check.toggled.connect(func(_b: bool): _overlay_control.queue_redraw())
	aids_row.add_child(_plumb_line_check)

	_head_grid_check = CheckBox.new()
	_head_grid_check.text = "8-Head Canon Grid"
	_head_grid_check.button_pressed = true
	_head_grid_check.toggled.connect(func(_b: bool): _overlay_control.queue_redraw())
	aids_row.add_child(_head_grid_check)

	aids_row.add_child(_make_label("Value Study:"))
	_notan_mode_opt = OptionButton.new()
	_notan_mode_opt.add_item("Full Shaded Form", 0)
	_notan_mode_opt.add_item("3-Value Notan (Light/Mid/Shadow)", 1)
	_notan_mode_opt.add_item("2-Tone Silhouette", 2)
	_notan_mode_opt.item_selected.connect(func(_i: int): _apply_material_mode())
	aids_row.add_child(_notan_mode_opt)

	_allow_free_orbit_check = CheckBox.new()
	_allow_free_orbit_check.text = "Allow Student Free Orbit"
	_allow_free_orbit_check.button_pressed = true
	aids_row.add_child(_allow_free_orbit_check)

	# --- 3D Studio Viewport + Teaching Overlay ---
	var vp_panel := PanelContainer.new()
	vp_panel.custom_minimum_size = Vector2(512, 512)
	vbox.add_child(vp_panel)

	_vp_container = SubViewportContainer.new()
	_vp_container.stretch = true
	#_vp_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	#_vp_container.size_flags_vertical = Control.SIZE_EXPAND_FILL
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

	_setup_3d_studio()

	# --- Camera Angle Bookmarks Bar ---
	var bm_row := HBoxContainer.new()
	bm_row.add_theme_constant_override("separation", 8)
	vbox.add_child(bm_row)

	bm_row.add_child(_make_label("Curated Viewpoints:"))
	_bookmark_name_edit = LineEdit.new()
	_bookmark_name_edit.placeholder_text = "e.g. 3/4 Front Gesture"
	_bookmark_name_edit.custom_minimum_size = Vector2(170, 0)
	bm_row.add_child(_bookmark_name_edit)

	var save_bm_btn := Button.new()
	save_bm_btn.text = "+ Bookmark Current Angle"
	save_bm_btn.pressed.connect(_on_add_camera_bookmark)
	bm_row.add_child(save_bm_btn)

	_bookmark_list_box = HBoxContainer.new()
	_bookmark_list_box.add_theme_constant_override("separation", 6)
	_bookmark_list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bm_row.add_child(_bookmark_list_box)

	# FileDialog
	_file_dialog = FileDialog.new()
	_file_dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	_file_dialog.access = FileDialog.ACCESS_FILESYSTEM
	_file_dialog.filters = PackedStringArray(["*.glb, *.gltf ; Human Figure 3D Model"])
	_file_dialog.file_selected.connect(_on_glb_selected)
	add_child(_file_dialog)

	_build_studio_mannequin()
	_update_studio_lighting()
	_update_camera_transform()

	# Add default teaching viewpoints
	_camera_bookmarks = [
		{"name": "3/4 Front", "yaw": 0.42, "pitch": -0.10, "dist": 2.7, "tx": 0.0, "ty": 0.9, "tz": 0.0},
		{"name": "Profile", "yaw": 1.57, "pitch": -0.08, "dist": 2.7, "tx": 0.0, "ty": 0.9, "tz": 0.0},
		{"name": "Back Rhythm", "yaw": 2.85, "pitch": -0.12, "dist": 2.7, "tx": 0.0, "ty": 0.9, "tz": 0.0}
	]
	_rebuild_bookmark_buttons()


func _make_label(txt: String) -> Label:
	var l := Label.new()
	l.text = txt
	return l


func _make_slider(min_v: float, max_v: float, step_v: float, val: float, cb: Callable) -> HSlider:
	var s := HSlider.new()
	s.min_value = min_v
	s.max_value = max_v
	s.step = step_v
	s.value = val
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.value_changed.connect(cb)
	return s


func _setup_3d_studio() -> void:
	_world_env = WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.24, 0.25, 0.27)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.18, 0.19, 0.21)
	_world_env.environment = env
	_subviewport.add_child(_world_env)

	_cam_pivot = Node3D.new()
	_subviewport.add_child(_cam_pivot)

	_camera = Camera3D.new()
	_camera.fov = 38.0 # Classic 50mm-equivalent portrait/figure lens
	_cam_pivot.add_child(_camera)

	_key_light = DirectionalLight3D.new()
	_key_light.shadow_enabled = true
	_subviewport.add_child(_key_light)

	_fill_light = DirectionalLight3D.new()
	_fill_light.light_color = Color(0.78, 0.85, 1.0)
	_subviewport.add_child(_fill_light)

	_rim_light = DirectionalLight3D.new()
	_rim_light.light_color = Color(1.0, 0.95, 0.88)
	_subviewport.add_child(_rim_light)

	# Studio Modeling Stand Pedestal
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


# --- Articulated 8-Head Proportion Studio Mannequin (Contrapposto Pose) ---
func _build_studio_mannequin() -> void:
	for c in _model_root.get_children():
		c.queue_free()
	_anim_player = null
	_pose_anim_opt.clear()
	_pose_anim_opt.add_item("Contrapposto Default", 0)

	var rig := Node3D.new()
	rig.name = "StudioMannequin"
	_model_root.add_child(rig)

	# Anatomical forms scaled to 1.80m (8 heads of 0.225m each)
	# Pelvis (tilted for contrapposto)
	_add_limb_part(rig, Vector3(0.0, 0.92, 0.0), Vector3(0.0, 0.0, 0.12), Vector3(0.16, 0.11, 0.11))
	# Ribcage / Thorax (counter-tilted)
	_add_limb_part(rig, Vector3(-0.02, 1.24, 0.01), Vector3(-0.05, 0.08, -0.10), Vector3(0.17, 0.20, 0.12))
	# Neck & Cranium
	_add_limb_part(rig, Vector3(-0.03, 1.48, 0.02), Vector3(0.0, 0.0, -0.04), Vector3(0.055, 0.08, 0.055))
	_add_limb_part(rig, Vector3(-0.03, 1.66, 0.03), Vector3(0.06, -0.18, -0.05), Vector3(0.095, 0.12, 0.11))

	# Weight-bearing Right Leg
	_add_limb_part(rig, Vector3(-0.09, 0.66, 0.0), Vector3(0.02, 0.0, -0.04), Vector3(0.075, 0.24, 0.08))
	_add_limb_part(rig, Vector3(-0.08, 0.25, -0.02), Vector3(-0.03, 0.0, 0.02), Vector3(0.058, 0.23, 0.062))

	# Relaxed Left Leg (bent forward)
	_add_limb_part(rig, Vector3(0.10, 0.67, 0.05), Vector3(-0.24, 0.0, 0.08), Vector3(0.075, 0.24, 0.08))
	_add_limb_part(rig, Vector3(0.12, 0.26, 0.12), Vector3(0.18, 0.0, -0.03), Vector3(0.056, 0.23, 0.06))

	# Arms
	_add_limb_part(rig, Vector3(-0.22, 1.22, 0.0), Vector3(0.08, 0.0, -0.16), Vector3(0.052, 0.17, 0.052))
	_add_limb_part(rig, Vector3(-0.26, 0.92, 0.05), Vector3(-0.35, 0.0, -0.08), Vector3(0.042, 0.15, 0.042))
	_add_limb_part(rig, Vector3(0.20, 1.24, -0.02), Vector3(0.12, 0.0, 0.22), Vector3(0.052, 0.17, 0.052))
	_add_limb_part(rig, Vector3(0.26, 0.96, 0.04), Vector3(-0.45, 0.0, 0.12), Vector3(0.042, 0.15, 0.042))

	_apply_material_mode()


func _add_limb_part(parent: Node3D, pos: Vector3, rot: Vector3, radii: Vector3) -> void:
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


func _on_glb_selected(path: String) -> void:
	_glb_path_edit.text = path
	_load_glb_figure(path)


func _load_glb_figure(path: String) -> void:
	if path == "" or not FileAccess.file_exists(path):
		return
	var gltf := GLTFDocument.new()
	var state := GLTFState.new()
	if gltf.append_from_file(path, state) == OK:
		var scene_root := gltf.generate_scene(state)
		if scene_root == null:
			return
		for c in _model_root.get_children():
			c.queue_free()
		_model_root.add_child(scene_root)
		_normalize_figure_to_studio(scene_root)
		_discover_animations(scene_root)
		_apply_material_mode()


func _normalize_figure_to_studio(root: Node3D) -> void:
	var meshes: Array[MeshInstance3D] = []
	_collect_meshes(root, meshes)
	if meshes.is_empty():
		return
	var aabb := AABB()
	var first := true
	for m in meshes:
		var box := m.global_transform * m.get_aabb()
		aabb = box if first else aabb.merge(box)
		first = false
	if aabb.size.y > 0.001:
		var scale_f := 1.80 / aabb.size.y
		root.scale = Vector3.ONE * scale_f
		root.position = Vector3(-aabb.get_center().x * scale_f, -aabb.position.y * scale_f, -aabb.get_center().z * scale_f)


func _discover_animations(root: Node) -> void:
	_anim_player = _find_anim_player(root)
	_pose_anim_opt.clear()
	if _anim_player == null:
		_pose_anim_opt.add_item("Static Pose", 0)
		return
	var anims := _anim_player.get_animation_list()
	if anims.is_empty():
		_pose_anim_opt.add_item("Static Pose", 0)
		return
	for i in range(anims.size()):
		_pose_anim_opt.add_item(str(anims[i]), i)
	_on_pose_clip_selected(0)


func _find_anim_player(node: Node) -> AnimationPlayer:
	if node is AnimationPlayer:
		return node
	for c in node.get_children():
		var res := _find_anim_player(c)
		if res != null:
			return res
	return null


func _on_pose_clip_selected(idx: int) -> void:
	if _anim_player == null:
		return
	var anim_name := _pose_anim_opt.get_item_text(idx)
	if _anim_player.has_animation(anim_name):
		var anim := _anim_player.get_animation(anim_name)
		_pose_time_slider.max_value = maxf(0.01, anim.length)
		_pose_time_slider.value = 0.0
		_anim_player.play(anim_name)
		_anim_player.seek(0.0, true)
		_anim_player.pause()


func _on_pose_scrubbed(t: float) -> void:
	if _anim_player != null and _anim_player.assigned_animation != "":
		_anim_player.seek(t, true)


func _apply_material_mode() -> void:
	var meshes: Array[MeshInstance3D] = []
	_collect_meshes(_model_root, meshes)
	var notan_mode := _notan_mode_opt.selected

	for mi in meshes:
		if notan_mode == 2:
			# 2-Tone Silhouette
			var sil := StandardMaterial3D.new()
			sil.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			sil.albedo_color = Color(0.07, 0.08, 0.09)
			mi.material_override = sil
		elif notan_mode == 1:
			# 3-Value Notan Cel-Shaded Light/Shadow Plane Separation
			var toon := StandardMaterial3D.new()
			toon.albedo_color = Color(0.84, 0.81, 0.77)
			toon.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
			toon.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
			toon.roughness = 1.0
			mi.material_override = toon
		elif _clay_override_check.button_pressed:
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


func _update_studio_lighting() -> void:
	if _key_light == null:
		return
	var yaw := deg_to_rad(_key_yaw_slider.value)
	var pitch := deg_to_rad(_key_pitch_slider.value)
	_key_light.rotation = Vector3(-pitch, yaw, 0.0)
	_key_light.light_energy = _key_energy_slider.value

	# Cool soft fill light opposite the key
	_fill_light.rotation = Vector3(deg_to_rad(-15.0), yaw + PI * 0.72, 0.0)
	_fill_light.light_energy = _fill_energy_slider.value

	# Rim light behind figure to separate form from backdrop
	_rim_light.rotation = Vector3(deg_to_rad(-25.0), yaw + PI, 0.0)
	_rim_light.light_energy = _rim_energy_slider.value

	var bg_col := Color(0.24, 0.25, 0.27)
	match _backdrop_opt.selected:
		1: bg_col = Color(0.11, 0.11, 0.13)
		2: bg_col = Color(0.76, 0.75, 0.72)
	_world_env.environment.background_color = bg_col


func _update_camera_transform() -> void:
	if _cam_pivot == null:
		return
	_cam_pivot.position = _cam_target
	_cam_pivot.rotation = Vector3(_cam_pitch, _cam_yaw, 0.0)
	_camera.position = Vector3(0.0, 0.0, _cam_dist)
	_overlay_control.queue_redraw()


# --- 2D Artistic Proportions & Plumb Line Overlay ---
func _draw_teaching_overlays() -> void:
	if _camera == null:
		return
	var vp_size := _overlay_control.size

	# Project top of head (0, 1.80, 0) and feet (0, 0, 0) into 2D screen space
	var head_top_2d := _camera.unproject_position(Vector3(0.0, 1.80, 0.0))
	var feet_bot_2d := _camera.unproject_position(Vector3(0.0, 0.0, 0.0))

	if _plumb_line_check.button_pressed:
		var plumb_x := head_top_2d.x
		_overlay_control.draw_line(Vector2(plumb_x, 12.0), Vector2(plumb_x, vp_size.y - 12.0), Color(0.95, 0.35, 0.35, 0.75), 1.5)

	if _head_grid_check.button_pressed:
		var total_h := feet_bot_2d.y - head_top_2d.y
		if absf(total_h) > 20.0:
			var left_x := maxf(24.0, head_top_2d.x - absf(total_h) * 0.32)
			var right_x := minf(vp_size.x - 24.0, head_top_2d.x + absf(total_h) * 0.32)
			var landmarks := ["1. Crown", "2. Chin", "3. Nipples", "4. Navel", "5. Pubis (Mid)", "6. Mid-Thigh", "7. Knee", "8. Calf", "Sole"]
			for i in range(9):
				var y := head_top_2d.y + (float(i) / 8.0) * total_h
				var col := Color(0.35, 0.82, 0.95, 0.65) if i == 4 else Color(0.45, 0.75, 0.90, 0.32)
				_overlay_control.draw_line(Vector2(left_x, y), Vector2(right_x, y), col, 1.0)
				_overlay_control.draw_string(ThemeDB.fallback_font, Vector2(right_x + 6.0, y + 4.0), landmarks[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 10, col)


# --- Viewport Camera Navigation ---
func _on_vp_gui_input(event: InputEvent) -> void:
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


# --- Camera Bookmarks ---
func _on_add_camera_bookmark() -> void:
	var bm_name := _bookmark_name_edit.text.strip_edges()
	if bm_name == "":
		bm_name = "Angle %d" % (_camera_bookmarks.size() + 1)
	_camera_bookmarks.append({
		"name": bm_name,
		"yaw": _cam_yaw,
		"pitch": _cam_pitch,
		"dist": _cam_dist,
		"tx": _cam_target.x,
		"ty": _cam_target.y,
		"tz": _cam_target.z
	})
	_bookmark_name_edit.text = ""
	_rebuild_bookmark_buttons()


func _rebuild_bookmark_buttons() -> void:
	for c in _bookmark_list_box.get_children():
		c.queue_free()
	for i in range(_camera_bookmarks.size()):
		var bm := _camera_bookmarks[i]
		var pill := HBoxContainer.new()
		pill.add_theme_constant_override("separation", 2)
		_bookmark_list_box.add_child(pill)

		var jump_btn := Button.new()
		jump_btn.text = str(bm["name"])
		jump_btn.pressed.connect(func():
			_cam_yaw = float(bm["yaw"])
			_cam_pitch = float(bm["pitch"])
			_cam_dist = float(bm["dist"])
			_cam_target = Vector3(float(bm["tx"]), float(bm["ty"]), float(bm["tz"]))
			_update_camera_transform()
		)
		pill.add_child(jump_btn)

		var del_btn := Button.new()
		del_btn.text = "×"
		del_btn.pressed.connect(func():
			_camera_bookmarks.remove_at(i)
			_rebuild_bookmark_buttons()
		)
		pill.add_child(del_btn)


# --- Serialization & Asset Packaging ---
func get_widget_data() -> Dictionary:
	return {
		"type": widget_type,
		"title": _title_edit.text,
		"prompt": _prompt_edit.text,
		"path": _glb_path_edit.text,
		"pose_clip": _pose_anim_opt.get_item_text(_pose_anim_opt.selected) if _pose_anim_opt.item_count > 0 else "",
		"pose_time": _pose_time_slider.value,
		"timer_seconds": _timer_mode_opt.get_selected_id(),
		"key_yaw": _key_yaw_slider.value,
		"key_pitch": _key_pitch_slider.value,
		"key_energy": _key_energy_slider.value,
		"fill_energy": _fill_energy_slider.value,
		"rim_energy": _rim_energy_slider.value,
		"backdrop": _backdrop_opt.selected,
		"clay_override": _clay_override_check.button_pressed,
		"show_plumb": _plumb_line_check.button_pressed,
		"show_head_grid": _head_grid_check.button_pressed,
		"notan_mode": _notan_mode_opt.selected,
		"allow_free_orbit": _allow_free_orbit_check.button_pressed,
		"camera_bookmarks": _camera_bookmarks.duplicate(true)
	}


func set_widget_data(data: Dictionary) -> void:
	_title_edit.text = str(data.get("title", _title_edit.text))
	_prompt_edit.text = str(data.get("prompt", _prompt_edit.text))
	_glb_path_edit.text = str(data.get("path", ""))

	var t_sec := int(data.get("timer_seconds", 120))
	for i in range(_timer_mode_opt.item_count):
		if _timer_mode_opt.get_item_id(i) == t_sec:
			_timer_mode_opt.selected = i

	_key_yaw_slider.value = float(data.get("key_yaw", 42.0))
	_key_pitch_slider.value = float(data.get("key_pitch", 38.0))
	_key_energy_slider.value = float(data.get("key_energy", 2.2))
	_fill_energy_slider.value = float(data.get("fill_energy", 0.35))
	_rim_energy_slider.value = float(data.get("rim_energy", 0.9))
	_backdrop_opt.selected = int(data.get("backdrop", 0))
	_clay_override_check.button_pressed = bool(data.get("clay_override", true))
	_plumb_line_check.button_pressed = bool(data.get("show_plumb", true))
	_head_grid_check.button_pressed = bool(data.get("show_head_grid", true))
	_notan_mode_opt.selected = int(data.get("notan_mode", 0))
	_allow_free_orbit_check.button_pressed = bool(data.get("allow_free_orbit", true))

	if _glb_path_edit.text != "" and FileAccess.file_exists(_glb_path_edit.text):
		_load_glb_figure(_glb_path_edit.text)
		var clip := str(data.get("pose_clip", ""))
		for i in range(_pose_anim_opt.item_count):
			if _pose_anim_opt.get_item_text(i) == clip:
				_pose_anim_opt.selected = i
				_on_pose_clip_selected(i)
		_pose_time_slider.value = float(data.get("pose_time", 0.0))
	else:
		_build_studio_mannequin()

	_camera_bookmarks.clear()
	for bm in data.get("camera_bookmarks", []):
		_camera_bookmarks.append(bm)
	_rebuild_bookmark_buttons()
	if not _camera_bookmarks.is_empty():
		var first := _camera_bookmarks[0]
		_cam_yaw = float(first["yaw"])
		_cam_pitch = float(first["pitch"])
		_cam_dist = float(first["dist"])
		_cam_target = Vector3(float(first["tx"]), float(first["ty"]), float(first["tz"]))

	_update_studio_lighting()
	_apply_material_mode()
	_update_camera_transform()


func package_assets(data: Dictionary, asset_map: Dictionary) -> void:
	var local_path: String = str(data.get("path", ""))
	if local_path != "" and FileAccess.file_exists(local_path):
		if not asset_map.has(local_path):
			var ext := local_path.get_extension().to_lower()
			if ext == "":
				ext = "glb"
			asset_map[local_path] = "assets/media_%d.%s" % [asset_map.size(), ext]
		data["path"] = asset_map[local_path]
