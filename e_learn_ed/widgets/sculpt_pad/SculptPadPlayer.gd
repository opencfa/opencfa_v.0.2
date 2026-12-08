 ########################################################################## 
 #  SculptPadPlayer.gd                                                               # 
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
class_name SculptPadPlayer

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
const TOOL_NAMES := ["Pull / Clay Build", "Push / Carve", "Flatten / Scrape", "Smooth"]

var _data: Dictionary = {}
var _viewport_container: SubViewportContainer
var _subviewport: SubViewport
var _cam_pivot: Node3D
var _camera: Camera3D
var _dir_light: DirectionalLight3D
var _model_root: Node3D
var _brush_cursor: MeshInstance3D
var _matcap_material: ShaderMaterial

# UI Controls
var _tool_opt: OptionButton
var _radius_slider: HSlider
var _strength_slider: HSlider
var _replay_btn: Button
var _speed_opt: OptionButton
var _status_badge: Label
var _feedback_panel: PanelContainer
var _feedback_label: Label

# Mesh & Undo State
var _mesh_entries: Array[Dictionary] = []
var _active_mesh_idx: int = 0
var _undo_stack: Array[Array] = []
var _redo_stack: Array[Array] = []

# Replay State
var _recorded_steps: Array = []
var _is_replaying: bool = false
var _replay_index: int = 0
var _replay_timer: float = 0.0

# Camera & Sculpt Input
var _cam_yaw: float = 0.5
var _cam_pitch: float = -0.35
var _cam_dist: float = 3.2
var _is_orbiting: bool = false
var _is_panning: bool = false
var _is_sculpting: bool = false
var _last_mouse_pos: Vector2 = Vector2.ZERO
var _stroke_started_snapshot: Array = []

var _is_completed: bool = false
var _attempts: int = 0


func setup(data: Dictionary) -> void:
	_data = data
	_active_mesh_idx = int(data.get("active_mesh_idx", 0))
	_recorded_steps = data.get("recorded_steps", [])
	add_theme_constant_override("separation", 10)

	# --- Instructions ---
	var prompt_lbl := Label.new()
	prompt_lbl.text = str(data.get("prompt", "Replay the sculpting demonstration, then sculpt the base mesh to match."))
	prompt_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	prompt_lbl.add_theme_font_size_override("font_size", 16)
	add_child(prompt_lbl)

	# --- Replay Bar ---
	var replay_bar := HBoxContainer.new()
	replay_bar.add_theme_constant_override("separation", 8)
	add_child(replay_bar)

	_replay_btn = Button.new()
	_replay_btn.text = "▶ Watch Instructor Demo (%d Steps)" % _recorded_steps.size()
	_replay_btn.disabled = _recorded_steps.is_empty()
	_replay_btn.pressed.connect(_on_toggle_replay)
	replay_bar.add_child(_replay_btn)

	var speed_lbl := Label.new()
	speed_lbl.text = "Speed:"
	replay_bar.add_child(speed_lbl)

	_speed_opt = OptionButton.new()
	_speed_opt.add_item("0.5x", 0)
	_speed_opt.add_item("1.0x", 1)
	_speed_opt.add_item("2.0x", 2)
	_speed_opt.add_item("4.0x", 3)
	_speed_opt.selected = 1
	replay_bar.add_child(_speed_opt)

	var practice_btn := Button.new()
	practice_btn.text = "Start Fresh Sculpt"
	practice_btn.pressed.connect(_on_start_fresh_sculpt)
	replay_bar.add_child(practice_btn)

	_status_badge = Label.new()
	_status_badge.text = "Mode: Sculpting"
	_status_badge.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_status_badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_status_badge.add_theme_color_override("font_color", Color(0.45, 0.88, 1.0))
	replay_bar.add_child(_status_badge)

	# --- Learner Sculpting Toolbar ---
	var tool_bar := HBoxContainer.new()
	tool_bar.add_theme_constant_override("separation", 8)
	add_child(tool_bar)

	var b_lbl := Label.new()
	b_lbl.text = "Brush:"
	tool_bar.add_child(b_lbl)

	_tool_opt = OptionButton.new()
	for i in range(TOOL_NAMES.size()):
		_tool_opt.add_item(TOOL_NAMES[i], i)
	tool_bar.add_child(_tool_opt)

	var r_lbl := Label.new()
	r_lbl.text = "Radius:"
	tool_bar.add_child(r_lbl)

	_radius_slider = HSlider.new()
	_radius_slider.min_value = 0.08
	_radius_slider.max_value = 0.9
	_radius_slider.step = 0.02
	_radius_slider.value = 0.32
	_radius_slider.custom_minimum_size = Vector2(90, 0)
	tool_bar.add_child(_radius_slider)

	var s_lbl := Label.new()
	s_lbl.text = "Strength:"
	tool_bar.add_child(s_lbl)

	_strength_slider = HSlider.new()
	_strength_slider.min_value = 0.01
	_strength_slider.max_value = 0.25
	_strength_slider.step = 0.01
	_strength_slider.value = 0.06
	_strength_slider.custom_minimum_size = Vector2(90, 0)
	tool_bar.add_child(_strength_slider)

	var undo_btn := Button.new()
	undo_btn.text = "Undo"
	undo_btn.pressed.connect(_on_undo)
	tool_bar.add_child(undo_btn)

	var redo_btn := Button.new()
	redo_btn.text = "Redo"
	redo_btn.pressed.connect(_on_redo)
	tool_bar.add_child(redo_btn)

	# --- 3D Viewport ---
	var vp_frame := PanelContainer.new()
	vp_frame.custom_minimum_size = Vector2(0, 360)
	add_child(vp_frame)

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

	var nav_hint := Label.new()
	nav_hint.text = "Controls: Left-Drag on clay to Sculpt | Right-Drag (or Alt+Left-Drag) to Orbit | Middle-Drag to Pan | Scroll to Zoom"
	nav_hint.add_theme_font_size_override("font_size", 12)
	nav_hint.add_theme_color_override("font_color", Color(0.65, 0.72, 0.85))
	add_child(nav_hint)

	# --- Submit & Export Buttons ---
	var action_row := HBoxContainer.new()
	action_row.add_theme_constant_override("separation", 10)
	add_child(action_row)

	var check_btn := Button.new()
	check_btn.text = "Compare & Submit Sculpture"
	check_btn.custom_minimum_size = Vector2(220, 38)
	check_btn.pressed.connect(_on_check_sculpture)
	action_row.add_child(check_btn)

	var export_btn := Button.new()
	export_btn.text = "Download My .GLB"
	export_btn.custom_minimum_size = Vector2(150, 38)
	export_btn.pressed.connect(_on_export_learner_glb)
	action_row.add_child(export_btn)

	# --- Feedback Banner ---
	_feedback_panel = PanelContainer.new()
	_feedback_panel.visible = false
	var fb_style := StyleBoxFlat.new()
	fb_style.bg_color = Color(0.15, 0.18, 0.24)
	fb_style.set_corner_radius_all(6)
	fb_style.set_content_margin_all(12)
	_feedback_panel.add_theme_stylebox_override("panel", fb_style)
	add_child(_feedback_panel)

	_feedback_label = Label.new()
	_feedback_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_feedback_panel.add_child(_feedback_label)

	# Load MatCap, Lighting & Base GLB
	_apply_procedural_matcap(int(data.get("matcap_preset", 0)))
	var mc_path := str(data.get("matcap_path", ""))
	if mc_path != "":
		_load_external_matcap(mc_path)

	var yaw := deg_to_rad(float(data.get("light_yaw", 35.0)))
	var pitch := deg_to_rad(float(data.get("light_pitch", 45.0)))
	_dir_light.rotation = Vector3(-pitch, yaw, 0.0)
	_matcap_material.set_shader_parameter("light_dir", -_dir_light.global_transform.basis.z)
	_update_camera_transform()

	var glb_path := str(data.get("path", ""))
	if glb_path != "":
		_load_external_glb(glb_path)
	else:
		_build_default_sphere_mesh()


func _setup_3d_scene() -> void:
	var world_env := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.10, 0.11, 0.14)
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

	_matcap_material = ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = MATCAP_SHADER_CODE
	_matcap_material.shader = sh


func _build_default_sphere_mesh() -> void:
	for c in _model_root.get_children():
		c.queue_free()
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


func _register_mesh_instances(instances: Array[MeshInstance3D]) -> void:
	_mesh_entries.clear()
	for mi in instances:
		if mi.mesh == null or mi.mesh.get_surface_count() == 0:
			continue
		var src_arrays := mi.mesh.surface_get_arrays(0)
		var arr_mesh := ArrayMesh.new()
		arr_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, src_arrays)
		mi.mesh = arr_mesh
		mi.material_override = _matcap_material

		var verts: PackedVector3Array = src_arrays[Mesh.ARRAY_VERTEX]
		var indices: PackedInt32Array = src_arrays[Mesh.ARRAY_INDEX]
		_mesh_entries.append({
			"node": mi,
			"base_verts": verts.duplicate(),
			"work_verts": verts.duplicate(),
			"indices": indices
		})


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
		aabb = box if first else aabb.merge(box)
		first = false
	var max_dim := maxf(aabb.size.x, maxf(aabb.size.y, aabb.size.z))
	if max_dim > 0.001:
		var scale_f := 2.0 / max_dim
		_model_root.scale = Vector3.ONE * scale_f
		_model_root.position = -aabb.get_center() * scale_f


func _apply_procedural_matcap(preset: int) -> void:
	var size := 128
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var base_col := Color(0.82, 0.45, 0.34)
	var spec_col := Color(1.0, 0.92, 0.85)
	match preset:
		1: base_col = Color(0.88, 0.90, 0.93)
		2: base_col = Color(0.68, 0.52, 0.32)
		3: base_col = Color(0.32, 0.65, 0.52)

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
			img.set_pixel(x, y, (base_col * (0.28 + diff * 0.72) + spec_col * (spec + rim)).clamp())

	_matcap_material.set_shader_parameter("matcap_tex", ImageTexture.create_from_image(img))


func _update_camera_transform() -> void:
	_cam_pivot.rotation = Vector3(_cam_pitch, _cam_yaw, 0.0)
	_camera.position = Vector3(0.0, 0.0, _cam_dist)


# --- Replay Demonstration ---
func _on_toggle_replay() -> void:
	if _is_replaying:
		_is_replaying = false
		_replay_btn.text = "▶ Watch Instructor Demo (%d Steps)" % _recorded_steps.size()
		_status_badge.text = "Mode: Sculpting"
		return
	if _recorded_steps.is_empty():
		return
	_reset_to_base_mesh()
	_replay_index = 0
	_replay_timer = 0.0
	_is_replaying = true
	_replay_btn.text = "■ Stop Demo"


func _on_start_fresh_sculpt() -> void:
	_is_replaying = false
	_replay_btn.text = "▶ Watch Instructor Demo (%d Steps)" % _recorded_steps.size()
	_reset_to_base_mesh()
	_undo_stack.clear()
	_redo_stack.clear()
	_feedback_panel.visible = false
	_status_badge.text = "Mode: Your Turn to Sculpt!"


func _process(delta: float) -> void:
	if not _is_replaying:
		return
	var speed_mult = [0.5, 1.0, 2.0, 4.0][_speed_opt.selected]
	_replay_timer += delta * speed_mult
	var step_interval := 0.04
	while _replay_timer >= step_interval and _replay_index < _recorded_steps.size():
		_replay_timer -= step_interval
		var st: Dictionary = _recorded_steps[_replay_index]
		var p: Array = st["pos"]
		var n: Array = st["norm"]
		var tool_id := int(st["tool"])
		_status_badge.text = "Demo Step %d/%d — Tool: %s" % [_replay_index + 1, _recorded_steps.size(), TOOL_NAMES[clampi(tool_id, 0, TOOL_NAMES.size() - 1)]]
		_apply_sculpt_dab(int(st.get("mesh_idx", 0)), tool_id, Vector3(p[0], p[1], p[2]), Vector3(n[0], n[1], n[2]), float(st["radius"]), float(st["strength"]))
		_replay_index += 1

	if _replay_index >= _recorded_steps.size():
		_is_replaying = false
		_replay_btn.text = "▶ Replay Demo Again"
		_status_badge.text = "Demo Complete! Click 'Start Fresh Sculpt' to try it yourself."


# --- Sculpting & Viewport Input ---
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
			elif not _is_replaying:
				if event.pressed:
					_is_sculpting = true
					_stroke_started_snapshot = _capture_snapshot()
					_try_sculpt_at(event.position)
				elif _is_sculpting:
					_is_sculpting = false
					_undo_stack.append(_stroke_started_snapshot)
					_redo_stack.clear()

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
				_try_sculpt_at(event.position)


func _raycast_active_mesh(screen_pos: Vector2) -> Dictionary:
	if _mesh_entries.is_empty():
		return {}
	var idx := clampi(_active_mesh_idx, 0, _mesh_entries.size() - 1)
	var entry := _mesh_entries[idx]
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
		return {"local_pos": hit_point, "local_normal": hit_normal, "world_pos": mi.global_transform * hit_point}
	return {}


func _update_brush_cursor(screen_pos: Vector2) -> void:
	var hit := _raycast_active_mesh(screen_pos)
	_brush_cursor.visible = not hit.is_empty()
	if _brush_cursor.visible:
		_brush_cursor.global_position = hit["world_pos"]
		_brush_cursor.scale = Vector3.ONE * _radius_slider.value


func _try_sculpt_at(screen_pos: Vector2) -> void:
	var hit := _raycast_active_mesh(screen_pos)
	if hit.is_empty():
		return
	var idx := clampi(_active_mesh_idx, 0, _mesh_entries.size() - 1)
	_apply_sculpt_dab(idx, _tool_opt.get_selected_id(), hit["local_pos"], hit["local_normal"], _radius_slider.value, _strength_slider.value)


func _apply_sculpt_dab(mesh_idx: int, tool_id: int, center: Vector3, normal: Vector3, radius: float, strength: float) -> void:
	if mesh_idx < 0 or mesh_idx >= _mesh_entries.size():
		return
	var entry := _mesh_entries[mesh_idx]
	var mi: MeshInstance3D = entry["node"]
	var verts: PackedVector3Array = entry["work_verts"]
	var indices: PackedInt32Array = entry["indices"]

	var affected: PackedInt32Array = []
	var avg_pos := Vector3.ZERO
	for i in range(verts.size()):
		if verts[i].distance_to(center) < radius:
			affected.append(i)
			avg_pos += verts[i]
	if affected.is_empty():
		return
	avg_pos /= float(affected.size())

	for idx in affected:
		var v := verts[idx]
		var falloff := pow(1.0 - (v.distance_to(center) / radius), 2.0)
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
		var fn := (verts[i1] - verts[i0]).cross(verts[i2] - verts[i0])
		normals[i0] += fn
		normals[i1] += fn
		normals[i2] += fn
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


func _reset_to_base_mesh() -> void:
	for entry in _mesh_entries:
		entry["work_verts"] = (entry["base_verts"] as PackedVector3Array).duplicate()
		_rebuild_mesh_surface(entry["node"], entry["work_verts"], entry["indices"])


func _capture_snapshot() -> Array:
	var snap := []
	for entry in _mesh_entries:
		snap.append((entry["work_verts"] as PackedVector3Array).duplicate())
	return snap


func _on_undo() -> void:
	if _undo_stack.is_empty():
		return
	_redo_stack.append(_capture_snapshot())
	var prev = _undo_stack.pop_back()
	for i in range(mini(prev.size(), _mesh_entries.size())):
		_mesh_entries[i]["work_verts"] = prev[i]
		_rebuild_mesh_surface(_mesh_entries[i]["node"], prev[i], _mesh_entries[i]["indices"])


func _on_redo() -> void:
	if _redo_stack.is_empty():
		return
	_undo_stack.append(_capture_snapshot())
	var nxt = _redo_stack.pop_back()
	for i in range(mini(nxt.size(), _mesh_entries.size())):
		_mesh_entries[i]["work_verts"] = nxt[i]
		_rebuild_mesh_surface(_mesh_entries[i]["node"], nxt[i], _mesh_entries[i]["indices"])


# --- Grading Look-Alike Sculpture ---
func _on_check_sculpture() -> void:
	if _is_replaying:
		_on_toggle_replay()
	_attempts += 1

	var target_all: Array = _data.get("target_vertex_deltas", [])
	var tol := float(_data.get("tolerance", 0.12))

	var total_error := 0.0
	var compared_count := 0

	for m_idx in range(mini(target_all.size(), _mesh_entries.size())):
		var entry := _mesh_entries[m_idx]
		var base_v: PackedVector3Array = entry["base_verts"]
		var work_v: PackedVector3Array = entry["work_verts"]

		# Build map of target deltas for this mesh
		var target_map: Dictionary = {}
		for d_item in target_all[m_idx]:
			target_map[int(d_item[0])] = Vector3(d_item[1], d_item[2], d_item[3])

		for v_idx in range(mini(base_v.size(), work_v.size())):
			var learner_delta := work_v[v_idx] - base_v[v_idx]
			var target_delta: Vector3 = target_map.get(v_idx, Vector3.ZERO)
			if target_delta.length_squared() > 0.0001 or learner_delta.length_squared() > 0.0001:
				total_error += learner_delta.distance_to(target_delta)
				compared_count += 1

	var mean_err := (total_error / float(compared_count)) if compared_count > 0 else 0.0
	var score := roundf(clampf(1.0 - maxf(0.0, mean_err - tol * 0.4) / (tol * 2.5), 0.0, 1.0) * 100.0)

	_feedback_panel.visible = true
	var fb_style := _feedback_panel.get_theme_stylebox("panel") as StyleBoxFlat

	if mean_err <= tol:
		fb_style.bg_color = Color(0.12, 0.28, 0.19)
		_feedback_label.text = "✓ %s (Similarity: %d%%)" % [str(_data.get("feedback", "Sculpture matched!")), int(score)]
		if not _is_completed:
			_is_completed = true
			_notify_completed(maxf(score, 85.0))
	else:
		fb_style.bg_color = Color(0.28, 0.16, 0.16)
		_feedback_label.text = "Keep sculpting! Current form similarity: %d%%. Replay the demo or compare proportions from multiple angles." % int(score)
		if _attempts >= 3 and not _is_completed:
			_is_completed = true
			_notify_completed(score)


# --- Cross-Platform (Desktop + SCORM 1.2 Web) Asset Loaders & GLB Export ---
func _load_external_glb(path: String) -> void:
	if FileAccess.file_exists(path):
		var gltf := GLTFDocument.new()
		var state := GLTFState.new()
		if gltf.append_from_file(path, state) == OK:
			_mount_loaded_gltf(gltf, state)
			return

	if OS.has_feature("web") and not path.is_absolute_path():
		var http := HTTPRequest.new()
		add_child(http)
		http.request_completed.connect(func(_res: int, code: int, _hdrs: PackedStringArray, body: PackedByteArray):
			if code == 200 and body.size() > 0:
				var gltf := GLTFDocument.new()
				var state := GLTFState.new()
				if gltf.append_from_buffer(body, "", state) == OK:
					_mount_loaded_gltf(gltf, state)
			http.queue_free()
		)
		http.request("./" + path)


func _mount_loaded_gltf(gltf: GLTFDocument, state: GLTFState) -> void:
	var scene_root := gltf.generate_scene(state)
	if scene_root == null:
		return
	for c in _model_root.get_children():
		c.queue_free()
	_model_root.add_child(scene_root)
	var found: Array[MeshInstance3D] = []
	_collect_meshes_recursive(scene_root, found)
	_register_mesh_instances(found)
	_normalize_model_scale()


func _load_external_matcap(path: String) -> void:
	if FileAccess.file_exists(path):
		var img := Image.load_from_file(path)
		if img != null and not img.is_empty():
			_matcap_material.set_shader_parameter("matcap_tex", ImageTexture.create_from_image(img))
			return

	if OS.has_feature("web") and not path.is_absolute_path():
		var http := HTTPRequest.new()
		add_child(http)
		http.request_completed.connect(func(_res: int, code: int, _hdrs: PackedStringArray, body: PackedByteArray):
			if code == 200 and body.size() > 0:
				var img := Image.new()
				if img.load_png_from_buffer(body) == OK or img.load_jpg_from_buffer(body) == OK or img.load_webp_from_buffer(body) == OK:
					_matcap_material.set_shader_parameter("matcap_tex", ImageTexture.create_from_image(img))
			http.queue_free()
		)
		http.request("./" + path)


func _on_export_learner_glb() -> void:
	var gltf := GLTFDocument.new()
	var state := GLTFState.new()
	if gltf.append_from_scene(_model_root, state) == OK:
		if OS.has_feature("web"):
			var buf := gltf.generate_buffer(state)
			if buf.size() > 0:
				JavaScriptBridge.download_buffer(buf, "my_sculpture.glb", "model/gltf-binary")
		else:
			var fd := FileDialog.new()
			fd.file_mode = FileDialog.FILE_MODE_SAVE_FILE
			fd.access = FileDialog.ACCESS_FILESYSTEM
			fd.filters = PackedStringArray(["*.glb ; GLTF Binary"])
			fd.current_file = "my_sculpture.glb"
			fd.file_selected.connect(func(p: String):
				gltf.write_to_filesystem(state, p)
				fd.queue_free()
			)
			add_child(fd)
			fd.popup_centered_ratio(0.6)
