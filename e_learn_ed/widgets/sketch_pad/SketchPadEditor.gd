 ########################################################################## 
 #  SketchPadEditor.gd                                                               # 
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
var width_spin: SpinBox
var height_spin: SpinBox
var paper_color_picker: ColorPickerButton
var preset_select: OptionButton
var underlay_label: Label
var underlay_opacity_spin: SpinBox
var underlay_preview: TextureRect
var file_dialog: FileDialog

var _underlay_path: String = ""

func _setup_widget() -> void:
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 8)
	add_child(vbox)

	vbox.add_child(_build_standard_header("Mini Sketch / Thumbnailing Pad"))

	prompt_input = LineEdit.new()
	prompt_input.placeholder_text = "Studio assignment prompt (e.g. Create a quick 2-minute gesture or 3-value composition thumbnail)..."
	vbox.add_child(prompt_input)

	# Row 1: Canvas Dimensions, Paper Tone, Default Brush Medium
	var dim_row := HBoxContainer.new()
	dim_row.add_theme_constant_override("separation", 10)
	vbox.add_child(dim_row)

	width_spin = SpinBox.new()
	width_spin.prefix = "Width:"
	width_spin.suffix = "px"
	width_spin.min_value = 320
	width_spin.max_value = 1600
	width_spin.step = 20
	width_spin.value = 720
	dim_row.add_child(width_spin)

	height_spin = SpinBox.new()
	height_spin.prefix = "Height:"
	height_spin.suffix = "px"
	height_spin.min_value = 240
	height_spin.max_value = 1200
	height_spin.step = 20
	height_spin.value = 440
	dim_row.add_child(height_spin)

	var paper_lbl := Label.new()
	paper_lbl.text = "Paper:"
	dim_row.add_child(paper_lbl)

	paper_color_picker = ColorPickerButton.new()
	paper_color_picker.custom_minimum_size = Vector2(54, 26)
	paper_color_picker.edit_alpha = false
	paper_color_picker.color = Color("#fbf9f5") # Warm sketchbook paper
	dim_row.add_child(paper_color_picker)

	preset_select = OptionButton.new()
	preset_select.add_item("Default Tool: Graphite Pencil", 0)
	preset_select.add_item("Default Tool: Soft Charcoal", 1)
	preset_select.add_item("Default Tool: Fine Ink Pen", 2)
	preset_select.add_item("Default Tool: Broad Value Marker", 3)
	dim_row.add_child(preset_select)

	# Row 2: Optional Tracing Underlay Image
	var underlay_row := HBoxContainer.new()
	underlay_row.add_theme_constant_override("separation", 10)
	vbox.add_child(underlay_row)

	var btn_browse := Button.new()
	btn_browse.text = "Tracing Underlay (Optional)..."
	btn_browse.pressed.connect(func(): file_dialog.popup_centered(Vector2i(650, 420)))
	underlay_row.add_child(btn_browse)

	var btn_clear := Button.new()
	btn_clear.text = "Clear Underlay"
	btn_clear.pressed.connect(func():
		_underlay_path = ""
		underlay_label.text = "No tracing underlay"
		underlay_preview.texture = null
		underlay_preview.visible = false
	)
	underlay_row.add_child(btn_clear)

	underlay_opacity_spin = SpinBox.new()
	underlay_opacity_spin.prefix = "Underlay Opacity:"
	underlay_opacity_spin.suffix = "%"
	underlay_opacity_spin.min_value = 5
	underlay_opacity_spin.max_value = 100
	underlay_opacity_spin.step = 5
	underlay_opacity_spin.value = 25
	underlay_row.add_child(underlay_opacity_spin)

	underlay_label = Label.new()
	underlay_label.text = "No tracing underlay"
	underlay_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	underlay_row.add_child(underlay_label)

	underlay_preview = TextureRect.new()
	underlay_preview.custom_minimum_size = Vector2(0, 140)
	underlay_preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	underlay_preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	underlay_preview.visible = false
	vbox.add_child(underlay_preview)

	file_dialog = FileDialog.new()
	file_dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	file_dialog.access = FileDialog.ACCESS_FILESYSTEM
	file_dialog.filters = PackedStringArray(["*.png, *.jpg, *.jpeg, *.webp ; Image Files"])
	file_dialog.file_selected.connect(_load_underlay)
	add_child(file_dialog)

func _load_underlay(path: String) -> void:
	_underlay_path = path
	underlay_label.text = path.get_file()
	if path != "" and FileAccess.file_exists(path):
		var img := Image.load_from_file(path)
		if img:
			underlay_preview.texture = ImageTexture.create_from_image(img)
			underlay_preview.visible = true

func get_widget_data() -> Dictionary:
	return {
		"type": widget_type,
		"prompt": prompt_input.text.strip_edges(),
		"width": int(width_spin.value),
		"height": int(height_spin.value),
		"paper_color": "#" + paper_color_picker.color.to_html(false),
		"default_brush": preset_select.selected,
		"path": _underlay_path,
		"underlay_opacity": underlay_opacity_spin.value / 100.0
	}

func set_widget_data(data: Dictionary) -> void:
	prompt_input.text = data.get("prompt", "")
	width_spin.value = data.get("width", 720)
	height_spin.value = data.get("height", 440)
	paper_color_picker.color = Color(data.get("paper_color", "#fbf9f5"))
	preset_select.selected = clampi(int(data.get("default_brush", 0)), 0, 3)
	underlay_opacity_spin.value = roundi(float(data.get("underlay_opacity", 0.25)) * 100.0)

	var path: String = data.get("path", "")
	if path != "":
		_load_underlay(path)

func package_assets(data: Dictionary, asset_map: Dictionary) -> void:
	var source_path: String = data.get("path", "")
	if source_path == "" or not FileAccess.file_exists(source_path):
		return
	if not asset_map.has(source_path):
		var ext := source_path.get_extension()
		asset_map[source_path] = "assets/media_%d.%s" % [asset_map.size(), ext]
	data["path"] = asset_map[source_path]
