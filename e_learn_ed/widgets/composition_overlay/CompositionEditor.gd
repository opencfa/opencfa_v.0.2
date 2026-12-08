 ########################################################################## 
 #  CompositionEditor.gd                                                               # 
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

var prompt_input: LineEdit
var path_label: Label
var height_spin: SpinBox
var line_color_picker: ColorPickerButton
var allow_student_upload_check: CheckBox

var chk_thirds: CheckBox
var chk_phi: CheckBox
var chk_spiral: CheckBox
var chk_diagonals: CheckBox
var chk_perspective: CheckBox

var preview_tex: TextureRect
var vp_marker: ColorRect
var file_dialog: FileDialog

var _image_path: String = ""
var _vanishing_point: Vector2 = Vector2(0.5, 0.5)

func _setup_widget() -> void:
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 8)
	add_child(vbox)

	vbox.add_child(_build_standard_header("Composition Grid & Golden Ratio Overlay"))

	# Top Toolbar: Browse Image + Color + Height
	var toolbar := HBoxContainer.new()
	toolbar.add_theme_constant_override("separation", 10)
	vbox.add_child(toolbar)

	var btn_browse := Button.new()
	btn_browse.text = "Browse Artwork..."
	btn_browse.pressed.connect(func(): file_dialog.popup_centered(Vector2i(650, 420)))
	toolbar.add_child(btn_browse)

	path_label = Label.new()
	path_label.text = "No image selected"
	path_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	toolbar.add_child(path_label)

	var col_lbl := Label.new()
	col_lbl.text = "Grid Color:"
	toolbar.add_child(col_lbl)

	line_color_picker = ColorPickerButton.new()
	line_color_picker.custom_minimum_size = Vector2(60, 26)
	line_color_picker.edit_alpha = false
	line_color_picker.color = Color("#facc15") # High-visibility gold
	toolbar.add_child(line_color_picker)

	height_spin = SpinBox.new()
	height_spin.prefix = "Height:"
	height_spin.suffix = "px"
	height_spin.min_value = 240
	height_spin.max_value = 900
	height_spin.step = 20
	height_spin.value = 420
	toolbar.add_child(height_spin)

	prompt_input = LineEdit.new()
	prompt_input.placeholder_text = "Analytical prompt (e.g. Toggle the Golden Spiral and Perspective Rays to locate the focal point)..."
	vbox.add_child(prompt_input)

	# Default Active Overlays Row
	var overlays_row := HBoxContainer.new()
	overlays_row.add_theme_constant_override("separation", 14)
	vbox.add_child(overlays_row)

	chk_thirds = CheckBox.new()
	chk_thirds.text = "Rule of Thirds"
	chk_thirds.button_pressed = true
	overlays_row.add_child(chk_thirds)

	chk_phi = CheckBox.new()
	chk_phi.text = "Phi Grid (1:1.618)"
	overlays_row.add_child(chk_phi)

	chk_spiral = CheckBox.new()
	chk_spiral.text = "Golden Spiral"
	overlays_row.add_child(chk_spiral)

	chk_diagonals = CheckBox.new()
	chk_diagonals.text = "Dynamic Diagonals"
	overlays_row.add_child(chk_diagonals)

	chk_perspective = CheckBox.new()
	chk_perspective.text = "Perspective Rays"
	overlays_row.add_child(chk_perspective)

	# Interactive Preview to Set Vanishing Point
	var hint_lbl := Label.new()
	hint_lbl.text = "Tip: Click anywhere on the preview image below to set the 1-Point Perspective vanishing point."
	hint_lbl.add_theme_font_size_override("font_size", 12)
	vbox.add_child(hint_lbl)

	preview_tex = TextureRect.new()
	preview_tex.custom_minimum_size = Vector2(0, 220)
	preview_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	preview_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	preview_tex.mouse_default_cursor_shape = Control.CURSOR_CROSS
	preview_tex.gui_input.connect(_on_preview_gui_input)
	preview_tex.resized.connect(_reposition_vp_marker)
	vbox.add_child(preview_tex)

	vp_marker = ColorRect.new()
	vp_marker.size = Vector2(12, 12)
	vp_marker.color = Color("#ef4444")
	vp_marker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vp_marker.visible = false
	preview_tex.add_child(vp_marker)

	allow_student_upload_check = CheckBox.new()
	allow_student_upload_check.text = "Allow learner to load their own artwork for composition critique"
	allow_student_upload_check.button_pressed = true
	vbox.add_child(allow_student_upload_check)

	file_dialog = FileDialog.new()
	file_dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	file_dialog.access = FileDialog.ACCESS_FILESYSTEM
	file_dialog.filters = PackedStringArray(["*.png, *.jpg, *.jpeg, *.webp ; Image Files"])
	file_dialog.file_selected.connect(_load_image)
	add_child(file_dialog)

func _load_image(path: String) -> void:
	_image_path = path
	path_label.text = path.get_file()
	if path != "" and FileAccess.file_exists(path):
		var img := Image.load_from_file(path)
		if img:
			preview_tex.texture = ImageTexture.create_from_image(img)
			vp_marker.visible = true
			call_deferred("_reposition_vp_marker")

func _on_preview_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		if not preview_tex.texture:
			return
		var rect := _get_displayed_image_rect(preview_tex)
		if not rect.has_point(event.position):
			return
		_vanishing_point = Vector2(
			snappedf(clampf((event.position.x - rect.position.x) / rect.size.x, 0.0, 1.0), 0.005),
			snappedf(clampf((event.position.y - rect.position.y) / rect.size.y, 0.0, 1.0), 0.005)
		)
		vp_marker.visible = true
		_reposition_vp_marker()

func _reposition_vp_marker() -> void:
	if not preview_tex or not preview_tex.texture:
		return
	var rect := _get_displayed_image_rect(preview_tex)
	vp_marker.position = rect.position + Vector2(_vanishing_point.x * rect.size.x, _vanishing_point.y * rect.size.y) - Vector2(6, 6)

static func _get_displayed_image_rect(tex_rect: TextureRect) -> Rect2:
	if not tex_rect.texture:
		return Rect2(Vector2.ZERO, tex_rect.size)
	var tex_size := tex_rect.texture.get_size()
	var box_size := tex_rect.size
	if tex_size.x <= 0.0 or tex_size.y <= 0.0 or box_size.x <= 0.0 or box_size.y <= 0.0:
		return Rect2(Vector2.ZERO, box_size)
	var scale := minf(box_size.x / tex_size.x, box_size.y / tex_size.y)
	var drawn_size := tex_size * scale
	var offset := (box_size - drawn_size) * 0.5
	return Rect2(offset, drawn_size)

func get_widget_data() -> Dictionary:
	return {
		"type": widget_type,
		"path": _image_path,
		"prompt": prompt_input.text.strip_edges(),
		"height": int(height_spin.value),
		"line_color": "#" + line_color_picker.color.to_html(false),
		"show_thirds": chk_thirds.button_pressed,
		"show_phi": chk_phi.button_pressed,
		"show_spiral": chk_spiral.button_pressed,
		"show_diagonals": chk_diagonals.button_pressed,
		"show_perspective": chk_perspective.button_pressed,
		"vp_x": _vanishing_point.x,
		"vp_y": _vanishing_point.y,
		"allow_student_upload": allow_student_upload_check.button_pressed
	}

func set_widget_data(data: Dictionary) -> void:
	prompt_input.text = data.get("prompt", "")
	height_spin.value = data.get("height", 420)
	line_color_picker.color = Color(data.get("line_color", "#facc15"))
	chk_thirds.button_pressed = data.get("show_thirds", true)
	chk_phi.button_pressed = data.get("show_phi", false)
	chk_spiral.button_pressed = data.get("show_spiral", false)
	chk_diagonals.button_pressed = data.get("show_diagonals", false)
	chk_perspective.button_pressed = data.get("show_perspective", false)
	_vanishing_point = Vector2(float(data.get("vp_x", 0.5)), float(data.get("vp_y", 0.5)))
	allow_student_upload_check.button_pressed = data.get("allow_student_upload", true)

	var path: String = data.get("path", "")
	if path != "":
		_load_image(path)

func package_assets(data: Dictionary, asset_map: Dictionary) -> void:
	var source_path: String = data.get("path", "")
	if source_path == "" or not FileAccess.file_exists(source_path):
		return
	if not asset_map.has(source_path):
		var ext := source_path.get_extension()
		asset_map[source_path] = "assets/media_%d.%s" % [asset_map.size(), ext]
	data["path"] = asset_map[source_path]
