 ########################################################################## 
 #  TypographySandboxEditor.gd                                                               # 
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
class_name TypographySandboxEditor

var _prompt_edit: LineEdit
var _specimen_edit: TextEdit
var _font_style_option: OptionButton
var _font_path_edit: LineEdit
var _show_guides_check: CheckBox

# Reference image ("path") & Font ("font_path")
var _image_path_edit: LineEdit
var _file_dialog: FileDialog
var _active_browse_target: String = "" # "image" or "font"

# Global Typography Controls
var _target_size_spin: SpinBox
var _target_tracking_spin: SpinBox
var _target_leading_spin: SpinBox
var _tolerance_spin: SpinBox

var _start_size_spin: SpinBox
var _start_tracking_spin: SpinBox
var _start_leading_spin: SpinBox

# Interactive Kerning Pairs Authoring
var _pairs_container: VBoxContainer
var _pair_spinboxes: Dictionary = {} # key: "0:W-A" -> SpinBox

var _success_feedback_edit: LineEdit
var _preview_label: Label


func _init() -> void:
	widget_type = "typography_sandbox"


func _setup_widget() -> void:
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	add_child(vbox)

	vbox.add_child(_build_standard_header("Typography & Kerning Sandbox"))

	# --- Prompt & Specimen ---
	var prompt_lbl := Label.new()
	prompt_lbl.text = "Learner Instructions / Prompt:"
	vbox.add_child(prompt_lbl)

	_prompt_edit = LineEdit.new()
	_prompt_edit.text = "Click between letters to select a kerning pair, then drag or use Left/Right arrows to balance negative space."
	vbox.add_child(_prompt_edit)

	var specimen_lbl := Label.new()
	specimen_lbl.text = "Specimen Text (Use classic kerning words like WAVE, AVATAR, Type, To):"
	vbox.add_child(specimen_lbl)

	_specimen_edit = TextEdit.new()
	_specimen_edit.custom_minimum_size = Vector2(0, 62)
	_specimen_edit.text = "WAVE"
	_specimen_edit.text_changed.connect(_on_specimen_changed)
	vbox.add_child(_specimen_edit)

	# --- Font Preset & Custom Font File (.ttf / .otf) ---
	var font_row := HBoxContainer.new()
	font_row.add_theme_constant_override("separation", 8)
	vbox.add_child(font_row)

	font_row.add_child(_make_label("Typeface:"))
	_font_style_option = OptionButton.new()
	_font_style_option.add_item("Sans-Serif Preset", 0)
	_font_style_option.add_item("Serif Preset", 1)
	_font_style_option.add_item("Monospace Preset", 2)
	_font_style_option.item_selected.connect(func(_idx: int): _update_preview())
	font_row.add_child(_font_style_option)

	_font_path_edit = LineEdit.new()
	_font_path_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_font_path_edit.placeholder_text = "Optional custom font (.ttf, .otf)..."
	_font_path_edit.editable = false
	font_row.add_child(_font_path_edit)

	var browse_font_btn := Button.new()
	browse_font_btn.text = "Load Font..."
	browse_font_btn.pressed.connect(func(): _open_browser("font"))
	font_row.add_child(browse_font_btn)

	var clear_font_btn := Button.new()
	clear_font_btn.text = "Clear"
	clear_font_btn.pressed.connect(func():
		_font_path_edit.text = ""
		_update_preview()
	)
	font_row.add_child(clear_font_btn)

	# --- Optional Reference Image ("path") ---
	var img_row := HBoxContainer.new()
	img_row.add_theme_constant_override("separation", 8)
	vbox.add_child(img_row)

	img_row.add_child(_make_label("Reference Image:"))
	_image_path_edit = LineEdit.new()
	_image_path_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_image_path_edit.placeholder_text = "Optional target reference image..."
	_image_path_edit.editable = false
	img_row.add_child(_image_path_edit)

	var browse_img_btn := Button.new()
	browse_img_btn.text = "Browse..."
	browse_img_btn.pressed.connect(func(): _open_browser("image"))
	img_row.add_child(browse_img_btn)

	var clear_img_btn := Button.new()
	clear_img_btn.text = "Clear"
	clear_img_btn.pressed.connect(func(): _image_path_edit.text = "")
	img_row.add_child(clear_img_btn)

	_show_guides_check = CheckBox.new()
	_show_guides_check.text = "Enable Anatomy & Kerning Box Guides by Default"
	_show_guides_check.button_pressed = true
	vbox.add_child(_show_guides_check)

	# --- Global Typography Grid ---
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 6)
	vbox.add_child(grid)

	for h_text in ["Global Parameter", "Initial Value", "Target Value", "Notes"]:
		var h := Label.new()
		h.text = h_text
		h.add_theme_color_override("font_color", Color(0.75, 0.82, 0.95))
		grid.add_child(h)

	grid.add_child(_make_label("Font Size (px):"))
	_start_size_spin = _make_spinbox(18.0, 120.0, 1.0, 56.0)
	grid.add_child(_start_size_spin)
	_target_size_spin = _make_spinbox(18.0, 120.0, 1.0, 56.0)
	_target_size_spin.value_changed.connect(func(_v: float): _update_preview())
	grid.add_child(_target_size_spin)
	grid.add_child(_make_label("Display scale"))

	grid.add_child(_make_label("Tracking (px):"))
	_start_tracking_spin = _make_spinbox(-15.0, 40.0, 0.5, 0.0)
	grid.add_child(_start_tracking_spin)
	_target_tracking_spin = _make_spinbox(-15.0, 40.0, 0.5, 0.0)
	grid.add_child(_target_tracking_spin)
	grid.add_child(_make_label("Uniform spacing"))

	grid.add_child(_make_label("Leading (px):"))
	_start_leading_spin = _make_spinbox(-10.0, 60.0, 1.0, 10.0)
	grid.add_child(_start_leading_spin)
	_target_leading_spin = _make_spinbox(-10.0, 60.0, 1.0, 10.0)
	grid.add_child(_target_leading_spin)
	grid.add_child(_make_label("Line spacing"))

	# --- Kerning Pairs Section ---
	var kern_header := HBoxContainer.new()
	kern_header.add_theme_constant_override("separation", 10)
	vbox.add_child(kern_header)

	var kern_lbl := Label.new()
	kern_lbl.text = "Target Pair Kerning Offsets (px) — Negative tightens diagonal pairs (e.g. W-A, A-V):"
	kern_lbl.add_theme_color_override("font_color", Color(0.85, 0.9, 1.0))
	kern_header.add_child(kern_lbl)

	var rebuild_pairs_btn := Button.new()
	rebuild_pairs_btn.text = "Sync Pairs from Text"
	rebuild_pairs_btn.pressed.connect(func(): _rebuild_pair_editors({}))
	kern_header.add_child(rebuild_pairs_btn)

	var pairs_panel := PanelContainer.new()
	var p_style := StyleBoxFlat.new()
	p_style.bg_color = Color(0.12, 0.13, 0.17)
	p_style.set_border_width_all(1)
	p_style.border_color = Color(0.25, 0.29, 0.38)
	p_style.set_corner_radius_all(6)
	p_style.set_content_margin_all(10)
	pairs_panel.add_theme_stylebox_override("panel", p_style)
	vbox.add_child(pairs_panel)

	_pairs_container = VBoxContainer.new()
	_pairs_container.add_theme_constant_override("separation", 6)
	pairs_panel.add_child(_pairs_container)

	# --- Tolerance & Feedback ---
	var tol_row := HBoxContainer.new()
	tol_row.add_theme_constant_override("separation", 12)
	vbox.add_child(tol_row)

	tol_row.add_child(_make_label("Grading Tolerance (± px):"))
	_tolerance_spin = _make_spinbox(0.5, 15.0, 0.5, 2.0)
	tol_row.add_child(_tolerance_spin)

	var fb_lbl := Label.new()
	fb_lbl.text = "Completion Feedback:"
	vbox.add_child(fb_lbl)

	_success_feedback_edit = LineEdit.new()
	_success_feedback_edit.text = "Spot on! Equalizing the visual volume between diagonal and vertical strokes creates optical harmony."
	vbox.add_child(_success_feedback_edit)

	# --- Live Preview ---
	_preview_label = Label.new()
	_preview_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(_preview_label)

	# FileDialog
	_file_dialog = FileDialog.new()
	_file_dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	_file_dialog.access = FileDialog.ACCESS_FILESYSTEM
	_file_dialog.file_selected.connect(_on_file_selected)
	add_child(_file_dialog)

	# Default diagonal kerning values for "WAVE"
	_rebuild_pair_editors({"0:W-A": -5.0, "1:A-V": -5.0, "2:V-E": -3.0})
	_update_preview()


func _make_label(text: String) -> Label:
	var lbl := Label.new()
	lbl.text = text
	return lbl


func _make_spinbox(min_val: float, max_val: float, step_val: float, default_val: float) -> SpinBox:
	var sb := SpinBox.new()
	sb.min_value = min_val
	sb.max_value = max_val
	sb.step = step_val
	sb.value = default_val
	sb.custom_minimum_size = Vector2(92, 0)
	return sb


func _open_browser(target: String) -> void:
	_active_browse_target = target
	if target == "font":
		_file_dialog.filters = PackedStringArray(["*.ttf, *.otf, *.woff, *.woff2 ; Font Files"])
	else:
		_file_dialog.filters = PackedStringArray(["*.png, *.jpg, *.jpeg, *.webp ; Image Files"])
	_file_dialog.popup_centered_ratio(0.6)


func _on_file_selected(selected_path: String) -> void:
	if _active_browse_target == "font":
		_font_path_edit.text = selected_path
		_update_preview()
	else:
		_image_path_edit.text = selected_path


func _on_specimen_changed() -> void:
	var existing := _collect_pair_values()
	_rebuild_pair_editors(existing)
	_update_preview()


func _rebuild_pair_editors(saved_pairs: Dictionary) -> void:
	for child in _pairs_container.get_children():
		child.queue_free()
	_pair_spinboxes.clear()

	var text := _specimen_edit.text.replace("\n", " ")
	if text.length() < 2:
		var empty_lbl := Label.new()
		empty_lbl.text = "Enter at least 2 characters in Specimen Text to configure kerning pairs."
		_pairs_container.add_child(empty_lbl)
		return

	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 14)
	flow.add_theme_constant_override("v_separation", 8)
	_pairs_container.add_child(flow)

	for i in range(text.length() - 1):
		var left_ch := text[i]
		var right_ch := text[i + 1]
		if left_ch == " " or right_ch == " ":
			continue

		var pair_key := "%d:%s-%s" % [i, left_ch, right_ch]
		var cell := HBoxContainer.new()
		cell.add_theme_constant_override("separation", 4)
		flow.add_child(cell)

		var badge := Label.new()
		badge.text = "[%s ↔ %s]:" % [left_ch, right_ch]
		badge.add_theme_color_override("font_color", Color(0.55, 0.85, 1.0))
		cell.add_child(badge)

		var sb := _make_spinbox(-30.0, 30.0, 0.5, float(saved_pairs.get(pair_key, 0.0)))
		sb.custom_minimum_size = Vector2(78, 0)
		cell.add_child(sb)
		_pair_spinboxes[pair_key] = sb


func _collect_pair_values() -> Dictionary:
	var out: Dictionary = {}
	for key in _pair_spinboxes.keys():
		var sb: SpinBox = _pair_spinboxes[key]
		if is_instance_valid(sb):
			out[key] = sb.value
	return out


func _update_preview() -> void:
	if _preview_label == null:
		return
	_preview_label.text = "Preview: " + _specimen_edit.text
	_preview_label.add_theme_font_size_override("font_size", clampi(int(_target_size_spin.value), 18, 48))

	var custom_path := _font_path_edit.text
	if custom_path != "" and FileAccess.file_exists(custom_path):
		var ff := FontFile.new()
		if ff.load_dynamic_font(custom_path) == OK:
			_preview_label.add_theme_font_override("font", ff)
			return

	var sys_font := SystemFont.new()
	match _font_style_option.selected:
		0:
			sys_font.font_names = PackedStringArray(["Helvetica Neue", "Arial", "DejaVu Sans", "Sans-Serif"])
		1:
			sys_font.font_names = PackedStringArray(["Georgia", "Times New Roman", "DejaVu Serif", "Serif"])
		2:
			sys_font.font_names = PackedStringArray(["JetBrains Mono", "Consolas", "DejaVu Sans Mono", "Monospace"])
	_preview_label.add_theme_font_override("font", sys_font)


func get_widget_data() -> Dictionary:
	return {
		"type": widget_type,
		"prompt": _prompt_edit.text,
		"specimen_text": _specimen_edit.text,
		"font_style": _font_style_option.selected,
		"font_path": _font_path_edit.text,
		"show_guides": _show_guides_check.button_pressed,
		"path": _image_path_edit.text,
		"start_size": _start_size_spin.value,
		"start_tracking": _start_tracking_spin.value,
		"start_leading": _start_leading_spin.value,
		"target_size": _target_size_spin.value,
		"target_tracking": _target_tracking_spin.value,
		"target_leading": _target_leading_spin.value,
		"target_kerning_pairs": _collect_pair_values(),
		"tolerance": _tolerance_spin.value,
		"feedback": _success_feedback_edit.text
	}


func set_widget_data(data: Dictionary) -> void:
	_prompt_edit.text = str(data.get("prompt", _prompt_edit.text))
	_specimen_edit.text = str(data.get("specimen_text", _specimen_edit.text))
	_font_style_option.selected = int(data.get("font_style", 0))
	_font_path_edit.text = str(data.get("font_path", ""))
	_show_guides_check.button_pressed = bool(data.get("show_guides", true))
	_image_path_edit.text = str(data.get("path", ""))

	_start_size_spin.value = float(data.get("start_size", 56.0))
	_start_tracking_spin.value = float(data.get("start_tracking", 0.0))
	_start_leading_spin.value = float(data.get("start_leading", 10.0))

	_target_size_spin.value = float(data.get("target_size", 56.0))
	_target_tracking_spin.value = float(data.get("target_tracking", 0.0))
	_target_leading_spin.value = float(data.get("target_leading", 10.0))
	_tolerance_spin.value = float(data.get("tolerance", 2.0))
	_success_feedback_edit.text = str(data.get("feedback", _success_feedback_edit.text))

	var saved_pairs: Dictionary = data.get("target_kerning_pairs", {})
	_rebuild_pair_editors(saved_pairs)
	_update_preview()


func package_assets(data: Dictionary, asset_map: Dictionary) -> void:
	for key in ["path", "font_path"]:
		var local_path: String = str(data.get(key, ""))
		if local_path != "" and FileAccess.file_exists(local_path):
			if not asset_map.has(local_path):
				var ext := local_path.get_extension().to_lower()
				if ext == "":
					ext = "ttf" if key == "font_path" else "png"
				asset_map[local_path] = "assets/media_%d.%s" % [asset_map.size(), ext]
			data[key] = asset_map[local_path]
