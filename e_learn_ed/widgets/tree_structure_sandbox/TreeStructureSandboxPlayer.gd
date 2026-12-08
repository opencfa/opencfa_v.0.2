 ########################################################################## 
 #  TreeStructureSandboxPlayer.gd                                                               # 
 ########################################################################## 
 #                         This file is part of:                          # 
 #                             Opencfa                                    # 
 #                        https://github.com/opencfa/opencfa              # 
 ########################################################################## 
 # Copyright (c) 2020-present OpenCFA contributors (see AUTHORS.md). # 
 # Copyright (c) 2020-2026 A.S.Sajith.                  # 
 # See license.md for details
  ########################################################################## 


class_name TreeStructureSandboxPlayer
extends BasePlayerBlock

var botanical_view: TreeStructureSandboxEditor.BotanicalViewport
var tree_selector: OptionButton
var tree_count_spin: SpinBox
var scheme_selector: OptionButton
var atmo_selector: OptionButton
var clouds_check: CheckBox
var lighting_check: CheckBox
var bark_tex_check: CheckBox
var leaf_atlas_check: CheckBox
var sliders: Dictionary = {}
var env_sliders: Dictionary = {}
var leaf_color_picker: ColorPickerButton
var bark_color_picker: ColorPickerButton
var _is_syncing: bool = false
var _has_interacted: bool = false
var _is_completed: bool = false
var complete_btn: Button
var status_lbl: Label

func setup(data: Dictionary) -> void:
	for child in get_children():
		child.queue_free()

	var hide_gui: bool = bool(data.get("hide_gui", false))
	var prompt_text: String = data.get("prompt", "")
	var challenge_goal: String = data.get("challenge_goal", "")
	var allow_add_trees: bool = bool(data.get("allow_add_trees", true))

	# 1. Exhibition / Installation Mode: Pure canvas, zero UI controls
	if hide_gui:
		botanical_view = TreeStructureSandboxEditor.BotanicalViewport.new()
		botanical_view.custom_minimum_size = Vector2(480, 460)
		_load_scene_state(data)
		botanical_view.env_settings["show_guides"] = false
		add_child(botanical_view)
		_notify_completed(100.0)
		return

	# 2. Interactive Learner Studio Mode
	if not prompt_text.is_empty():
		var prompt_panel := PanelContainer.new()
		var prompt_vbox := VBoxContainer.new()
		prompt_panel.add_child(prompt_vbox)

		var p_lbl := Label.new()
		p_lbl.text = prompt_text
		p_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		prompt_vbox.add_child(p_lbl)

		if not challenge_goal.is_empty():
			var g_lbl := Label.new()
			g_lbl.text = "🎯 Studio Goal: " + challenge_goal
			g_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			g_lbl.add_theme_color_override("font_color", Color(0.55, 0.85, 0.65))
			prompt_vbox.add_child(g_lbl)

		add_child(prompt_panel)

	var workspace := HSplitContainer.new()
	workspace.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	workspace.size_flags_vertical = Control.SIZE_EXPAND_FILL
	workspace.custom_minimum_size = Vector2(0, 445)
	add_child(workspace)

	botanical_view = TreeStructureSandboxEditor.BotanicalViewport.new()
	_load_scene_state(data)
	botanical_view.env_settings["show_guides"] = true
	workspace.add_child(botanical_view)

	# Learner Controls Panel
	var control_panel := PanelContainer.new()
	control_panel.custom_minimum_size = Vector2(355, 0)
	workspace.add_child(control_panel)

	var scroll := ScrollContainer.new()
	control_panel.add_child(scroll)

	var ctrl_vbox := VBoxContainer.new()
	ctrl_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(ctrl_vbox)

	# Camera Zoom & Pan Bar
	var cam_row := HBoxContainer.new()
	ctrl_vbox.add_child(cam_row)
	var cam_lbl := Label.new()
	cam_lbl.text = "🎥 Camera:"
	cam_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cam_row.add_child(cam_lbl)

	var z_in := Button.new()
	z_in.text = "Zoom +"
	z_in.pressed.connect(func():
		botanical_view.set_camera_zoom(float(botanical_view.env_settings.get("cam_zoom", 1.0)) * 1.18)
	)
	cam_row.add_child(z_in)

	var z_out := Button.new()
	z_out.text = "Zoom -"
	z_out.pressed.connect(func():
		botanical_view.set_camera_zoom(float(botanical_view.env_settings.get("cam_zoom", 1.0)) / 1.18)
	)
	cam_row.add_child(z_out)

	var z_reset := Button.new()
	z_reset.text = "Reset"
	z_reset.pressed.connect(func():
		botanical_view.reset_camera()
	)
	cam_row.add_child(z_reset)

	# Grove & Forest Bar
	var grove_row := HBoxContainer.new()
	ctrl_vbox.add_child(grove_row)

	tree_selector = OptionButton.new()
	tree_selector.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tree_selector.item_selected.connect(func(idx: int):
		botanical_view.selected_index = idx
		_sync_learner_controls()
		botanical_view.force_redraw()
	)
	grove_row.add_child(tree_selector)

	if allow_add_trees:
		tree_count_spin = SpinBox.new()
		tree_count_spin.min_value = 1
		tree_count_spin.max_value = 12
		tree_count_spin.custom_minimum_size = Vector2(68, 0)
		tree_count_spin.value_changed.connect(_on_learner_tree_count_changed)
		grove_row.add_child(tree_count_spin)

		var rand_btn := Button.new()
		rand_btn.text = "🌲 Random Forest"
		rand_btn.pressed.connect(_on_learner_random_forest)
		grove_row.add_child(rand_btn)

	# Tree Color Scheme & Textures
	var scheme_row := HBoxContainer.new()
	ctrl_vbox.add_child(scheme_row)
	var s_lbl := Label.new()
	s_lbl.text = "Tree Palette:"
	s_lbl.custom_minimum_size = Vector2(105, 0)
	scheme_row.add_child(s_lbl)

	scheme_selector = OptionButton.new()
	scheme_selector.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for s_name in TreeStructureSandboxEditor.TREE_COLOR_SCHEMES.keys():
		scheme_selector.add_item(s_name)
	scheme_selector.add_item("Custom")
	scheme_selector.item_selected.connect(_on_learner_scheme_selected)
	scheme_row.add_child(scheme_selector)

	var color_row := HBoxContainer.new()
	ctrl_vbox.add_child(color_row)

	var b_lbl := Label.new()
	b_lbl.text = "Bark:"
	color_row.add_child(b_lbl)
	bark_color_picker = ColorPickerButton.new()
	bark_color_picker.custom_minimum_size = Vector2(44, 24)
	bark_color_picker.color_changed.connect(func(c: Color):
		if _is_syncing: return
		botanical_view.trees[botanical_view.selected_index]["bark_color"] = "#" + c.to_html(false)
		botanical_view.trees[botanical_view.selected_index]["color_scheme"] = "Custom"
		scheme_selector.select(scheme_selector.item_count - 1)
		_record_interaction()
	)
	color_row.add_child(bark_color_picker)

	var l_lbl := Label.new()
	l_lbl.text = "Foliage:"
	color_row.add_child(l_lbl)
	leaf_color_picker = ColorPickerButton.new()
	leaf_color_picker.custom_minimum_size = Vector2(44, 24)
	leaf_color_picker.color_changed.connect(func(c: Color):
		if _is_syncing: return
		botanical_view.trees[botanical_view.selected_index]["leaf_color"] = "#" + c.to_html(false)
		botanical_view.trees[botanical_view.selected_index]["color_scheme"] = "Custom"
		scheme_selector.select(scheme_selector.item_count - 1)
		_record_interaction()
	)
	color_row.add_child(leaf_color_picker)

	var tex_toggle_row := HBoxContainer.new()
	ctrl_vbox.add_child(tex_toggle_row)

	bark_tex_check = CheckBox.new()
	bark_tex_check.text = "Bark Texture"
	bark_tex_check.toggled.connect(func(pressed: bool):
		if _is_syncing: return
		botanical_view.trees[botanical_view.selected_index]["use_bark_texture"] = pressed
		_record_interaction()
	)
	tex_toggle_row.add_child(bark_tex_check)

	leaf_atlas_check = CheckBox.new()
	leaf_atlas_check.text = "Leaf Atlas"
	leaf_atlas_check.toggled.connect(func(pressed: bool):
		if _is_syncing: return
		botanical_view.trees[botanical_view.selected_index]["use_leaf_atlas"] = pressed
		_record_interaction()
	)
	tex_toggle_row.add_child(leaf_atlas_check)

	# Branching Angles & Form Sliders
	var form_header := Label.new()
	form_header.text = "🌿 Branching Angles & Foliage"
	ctrl_vbox.add_child(form_header)

	_add_learner_master_spread(ctrl_vbox)
	_add_learner_tree_slider(ctrl_vbox, "left_branch_angle", "Left Angle (°)", 2.0, 75.0, 0.5)
	_add_learner_tree_slider(ctrl_vbox, "right_branch_angle", "Right Angle (°)", 2.0, 75.0, 0.5)
	_add_learner_tree_slider(ctrl_vbox, "trunk_lean", "Trunk Lean (°)", -35.0, 35.0, 0.5)
	_add_learner_tree_slider(ctrl_vbox, "pos_x", "Position (X)", 0.05, 0.95, 0.01)
	_add_learner_tree_slider(ctrl_vbox, "depth", "Branch Levels", 2, 9, 1)
	_add_learner_tree_slider(ctrl_vbox, "trunk_length", "Trunk Height", 35.0, 150.0, 1.0)
	_add_learner_tree_slider(ctrl_vbox, "gravitropism", "Gravity Response", -0.40, 0.40, 0.01)
	_add_learner_tree_slider(ctrl_vbox, "leaf_size", "Leaf Size", 0.0, 22.0, 0.5)
	_add_learner_tree_slider(ctrl_vbox, "leaf_size_variance", "Leaf Size Variance", 0.0, 1.0, 0.05)
	_add_learner_tree_slider(ctrl_vbox, "flexibility", "Flexibility", 0.0, 2.2, 0.05)

	ctrl_vbox.add_child(HSeparator.new())

	# 2D Lighting, Atmosphere & Wind
	var atmo_header := Label.new()
	atmo_header.text = "💡 2D Lighting, Sky & Wind"
	ctrl_vbox.add_child(atmo_header)

	var atmo_row := HBoxContainer.new()
	ctrl_vbox.add_child(atmo_row)
	var a_lbl := Label.new()
	a_lbl.text = "Mood Preset:"
	a_lbl.custom_minimum_size = Vector2(105, 0)
	atmo_row.add_child(a_lbl)

	atmo_selector = OptionButton.new()
	atmo_selector.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for a_name in TreeStructureSandboxEditor.ATMOSPHERE_PRESETS.keys():
		atmo_selector.add_item(a_name)
	atmo_selector.item_selected.connect(func(idx: int):
		if _is_syncing: return
		var a_name := atmo_selector.get_item_text(idx)
		if TreeStructureSandboxEditor.ATMOSPHERE_PRESETS.has(a_name):
			botanical_view.env_settings.merge(TreeStructureSandboxEditor.ATMOSPHERE_PRESETS[a_name], true)
			_sync_learner_controls()
			_record_interaction()
	)
	atmo_row.add_child(atmo_selector)

	var env_toggles := HBoxContainer.new()
	ctrl_vbox.add_child(env_toggles)

	lighting_check = CheckBox.new()
	lighting_check.text = "2D Lighting"
	lighting_check.toggled.connect(func(pressed: bool):
		if _is_syncing: return
		botanical_view.env_settings["lighting_enabled"] = pressed
		_record_interaction()
	)
	env_toggles.add_child(lighting_check)

	clouds_check = CheckBox.new()
	clouds_check.text = "Animated Clouds"
	clouds_check.toggled.connect(func(pressed: bool):
		if _is_syncing: return
		botanical_view.env_settings["clouds_enabled"] = pressed
		_record_interaction()
	)
	env_toggles.add_child(clouds_check)

	_add_learner_env_slider(ctrl_vbox, "sun_light_energy", "Sun Light", 0.0, 2.0, 0.05)
	_add_learner_env_slider(ctrl_vbox, "point_light_energy", "Canopy Light", 0.0, 2.5, 0.05)
	_add_learner_env_slider(ctrl_vbox, "sun_elevation", "Sun Altitude", 0.02, 0.95, 0.01)
	_add_learner_env_slider(ctrl_vbox, "haze_density", "Haze", 0.0, 1.0, 0.02)
	_add_learner_env_slider(ctrl_vbox, "wind_speed", "Wind Speed", 0.0, 3.5, 0.05)
	_add_learner_env_slider(ctrl_vbox, "wind_strength", "Wind Force", 0.0, 0.60, 0.01)
	_add_learner_env_slider(ctrl_vbox, "turbulence", "Turbulence", 0.0, 1.4, 0.05)

	# Footer
	var footer := HBoxContainer.new()
	footer.add_theme_constant_override("separation", 10)
	add_child(footer)

	var snap_btn := Button.new()
	snap_btn.text = "📸 Save Artwork PNG"
	snap_btn.pressed.connect(_on_save_snapshot)
	footer.add_child(snap_btn)

	status_lbl = Label.new()
	status_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	status_lbl.text = "Drag canvas to pan, scroll wheel to zoom. Sculpt your forest & lighting."
	footer.add_child(status_lbl)

	complete_btn = Button.new()
	complete_btn.text = "✓ Complete Artwork"
	complete_btn.pressed.connect(_on_complete_pressed)
	footer.add_child(complete_btn)

	_refresh_tree_dropdown()
	_sync_learner_controls()

func _load_scene_state(data: Dictionary) -> void:
	botanical_view.trees.clear()
	var saved_trees: Array = data.get("trees", [TreeStructureSandboxEditor.default_tree(0)])
	for t in saved_trees:
		botanical_view.trees.append(t.duplicate(true))
	if botanical_view.trees.is_empty():
		botanical_view.trees.append(TreeStructureSandboxEditor.default_tree(0))

	for item in data.get("items", []):
		var idx: int = int(item.get("tree_index", -1))
		if idx >= 0 and idx < botanical_view.trees.size():
			if item.get("slot") == "bark":
				botanical_view.trees[idx]["bark_texture_path"] = item.get("path", "")
			elif item.get("slot") == "leaf":
				botanical_view.trees[idx]["leaf_atlas_path"] = item.get("path", "")

	if data.has("env_settings"):
		botanical_view.env_settings.merge(data["env_settings"], true)

func _add_learner_master_spread(parent: Control) -> void:
	var row := HBoxContainer.new()
	parent.add_child(row)
	var lbl := Label.new()
	lbl.text = "Branch Spread (°)"
	lbl.custom_minimum_size = Vector2(124, 0)
	row.add_child(lbl)

	var slider := HSlider.new()
	slider.min_value = 4.0
	slider.max_value = 70.0
	slider.step = 0.5
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.value_changed.connect(func(v: float):
		if _is_syncing or botanical_view.trees.is_empty():
			return
		var t: Dictionary = botanical_view.trees[botanical_view.selected_index]
		t["branch_angle"] = v
		t["left_branch_angle"] = v
		t["right_branch_angle"] = v
		_is_syncing = true
		if sliders.has("left_branch_angle"):
			sliders["left_branch_angle"].value = v
		if sliders.has("right_branch_angle"):
			sliders["right_branch_angle"].value = v
		_is_syncing = false
		_record_interaction()
	)
	row.add_child(slider)
	sliders["branch_angle"] = slider

func _add_learner_tree_slider(parent: Control, key: String, label_text: String, min_v: float, max_v: float, step_v: float) -> void:
	var row := HBoxContainer.new()
	parent.add_child(row)
	var lbl := Label.new()
	lbl.text = label_text
	lbl.custom_minimum_size = Vector2(124, 0)
	row.add_child(lbl)

	var slider := HSlider.new()
	slider.min_value = min_v
	slider.max_value = max_v
	slider.step = step_v
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.value_changed.connect(func(v: float):
		if _is_syncing or botanical_view.trees.is_empty():
			return
		botanical_view.trees[botanical_view.selected_index][key] = int(v) if step_v >= 1.0 else v
		_record_interaction()
	)
	row.add_child(slider)
	sliders[key] = slider

func _add_learner_env_slider(parent: Control, key: String, label_text: String, min_v: float, max_v: float, step_v: float) -> void:
	var row := HBoxContainer.new()
	parent.add_child(row)
	var lbl := Label.new()
	lbl.text = label_text
	lbl.custom_minimum_size = Vector2(124, 0)
	row.add_child(lbl)

	var slider := HSlider.new()
	slider.min_value = min_v
	slider.max_value = max_v
	slider.step = step_v
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.value_changed.connect(func(v: float):
		if _is_syncing:
			return
		botanical_view.env_settings[key] = int(v) if step_v >= 1.0 else v
		_record_interaction()
	)
	row.add_child(slider)
	env_sliders[key] = slider

func _on_learner_scheme_selected(idx: int) -> void:
	if _is_syncing or botanical_view.trees.is_empty():
		return
	var s_name := scheme_selector.get_item_text(idx)
	if not TreeStructureSandboxEditor.TREE_COLOR_SCHEMES.has(s_name):
		return
	var pal: Dictionary = TreeStructureSandboxEditor.TREE_COLOR_SCHEMES[s_name]
	var t: Dictionary = botanical_view.trees[botanical_view.selected_index]
	t["color_scheme"] = s_name
	t["bark_color"] = pal["bark_color"]
	t["tip_color"] = pal["tip_color"]
	t["leaf_color"] = pal["leaf_color"]
	_sync_learner_controls()
	_record_interaction()

func _refresh_tree_dropdown() -> void:
	tree_selector.clear()
	for i in range(botanical_view.trees.size()):
		tree_selector.add_item(botanical_view.trees[i].get("name", "Tree %d" % (i + 1)), i)
	botanical_view.selected_index = clampi(botanical_view.selected_index, 0, maxi(botanical_view.trees.size() - 1, 0))
	tree_selector.select(botanical_view.selected_index)

	if tree_count_spin:
		_is_syncing = true
		tree_count_spin.value = botanical_view.trees.size()
		_is_syncing = false

func _sync_learner_controls() -> void:
	if botanical_view.trees.is_empty():
		return
	_is_syncing = true
	var t: Dictionary = botanical_view.trees[botanical_view.selected_index]
	for key in sliders:
		var fallback: float = float(t.get("branch_angle", 26.0)) if key in ["left_branch_angle", "right_branch_angle"] else 0.0
		sliders[key].value = float(t.get(key, fallback))
	for key in env_sliders:
		env_sliders[key].value = float(botanical_view.env_settings.get(key, 0.0))

	bark_tex_check.button_pressed = bool(t.get("use_bark_texture", true))
	leaf_atlas_check.button_pressed = bool(t.get("use_leaf_atlas", true))
	lighting_check.button_pressed = bool(botanical_view.env_settings.get("lighting_enabled", true))
	clouds_check.button_pressed = bool(botanical_view.env_settings.get("clouds_enabled", true))
	bark_color_picker.color = Color(t.get("bark_color", "#5d4037"))
	leaf_color_picker.color = Color(t.get("leaf_color", "#43a047"))

	var s_name: String = t.get("color_scheme", "Custom")
	var matched := false
	for i in range(scheme_selector.item_count):
		if scheme_selector.get_item_text(i) == s_name:
			scheme_selector.select(i)
			matched = true
			break
	if not matched:
		scheme_selector.select(scheme_selector.item_count - 1)
	_is_syncing = false

func _on_learner_tree_count_changed(new_count: float) -> void:
	if _is_syncing:
		return
	var target := clampi(int(new_count), 1, 12)
	while botanical_view.trees.size() < target:
		botanical_view.trees.append(TreeStructureSandboxEditor.default_tree(botanical_view.trees.size()))
	while botanical_view.trees.size() > target:
		botanical_view.trees.pop_back()
	botanical_view.selected_index = clampi(botanical_view.selected_index, 0, target - 1)
	_refresh_tree_dropdown()
	_sync_learner_controls()
	_record_interaction()

func _on_learner_random_forest() -> void:
	var count := clampi(int(tree_count_spin.value), 1, 12) if tree_count_spin else 5
	if count == 1:
		count = 5
	botanical_view.trees = TreeStructureSandboxEditor.generate_random_forest(count)
	botanical_view.selected_index = 0
	_refresh_tree_dropdown()
	_sync_learner_controls()
	_record_interaction()
	status_lbl.text = "Generated a random forest of %d trees!" % count

func _record_interaction() -> void:
	_has_interacted = true
	botanical_view.force_redraw()

func _on_save_snapshot() -> void:
	var img: Image = await botanical_view.capture_clean_image()
	if OS.has_feature("web"):
		var png_bytes: PackedByteArray = img.save_png_to_buffer()
		var b64 := Marshalls.raw_to_base64(png_bytes)
		var js := """
			(function() {
				const a = document.createElement('a');
				a.href = 'data:image/png;base64,%s';
				a.download = 'my_forest_artwork.png';
				document.body.appendChild(a);
				a.click();
				document.body.removeChild(a);
			})();
		""" % b64
		JavaScriptBridge.eval(js)
		status_lbl.text = "Artwork downloaded as my_forest_artwork.png!"
	else:
		var out_path := OS.get_system_dir(OS.SYSTEM_DIR_PICTURES).path_join("my_forest_artwork.png")
		img.save_png(out_path)
		status_lbl.text = "Saved artwork to: " + out_path

func _on_complete_pressed() -> void:
	if not _has_interacted:
		status_lbl.text = "Try adjusting branching angles, textures, lighting, or camera view first!"
		return
	if not _is_completed:
		_is_completed = true
		complete_btn.text = "✓ Artwork Completed"
		complete_btn.disabled = true
		status_lbl.text = "Great work! Your botanical forest study has been recorded."
		_notify_completed(100.0)
