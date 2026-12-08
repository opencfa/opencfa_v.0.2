 ########################################################################## 
 #  ImageCompareEditor.gd                                                               # 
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

var before_label_input: LineEdit
var after_label_input: LineEdit
var orientation_select: OptionButton
var height_spin: SpinBox
var before_preview: TextureRect
var after_preview: TextureRect
var file_dialog: FileDialog

var _before_path: String = ""
var _after_path: String = ""
var _picking_after: bool = false

func _setup_widget() -> void:
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 8)
	add_child(vbox)

	vbox.add_child(_build_standard_header("Before / After Wipe Comparison"))

	# Settings Bar: Orientation + Viewer Height
	var settings_bar := HBoxContainer.new()
	settings_bar.add_theme_constant_override("separation", 10)

	orientation_select = OptionButton.new()
	orientation_select.add_item("Horizontal Wipe (Left / Right)", 0)
	orientation_select.add_item("Vertical Wipe (Top / Bottom)", 1)
	settings_bar.add_child(orientation_select)

	height_spin = SpinBox.new()
	height_spin.prefix = "Height:"
	height_spin.suffix = "px"
	height_spin.min_value = 200
	height_spin.max_value = 900
	height_spin.step = 20
	height_spin.value = 380
	settings_bar.add_child(height_spin)
	vbox.add_child(settings_bar)

	# Side-by-Side Before & After Pickers
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 12)
	vbox.add_child(columns)

	# Left Column: Before Image
	var left_col := VBoxContainer.new()
	left_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	columns.add_child(left_col)

	var btn_before := Button.new()
	btn_before.text = "Browse Before Image..."
	btn_before.pressed.connect(func():
		_picking_after = false
		file_dialog.popup_centered(Vector2i(650, 420))
	)
	left_col.add_child(btn_before)

	before_label_input = LineEdit.new()
	before_label_input.text = "Before"
	before_label_input.placeholder_text = "Before badge label (e.g. Underdrawing)..."
	left_col.add_child(before_label_input)

	before_preview = TextureRect.new()
	before_preview.custom_minimum_size = Vector2(0, 150)
	before_preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	before_preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	left_col.add_child(before_preview)

	# Right Column: After Image
	var right_col := VBoxContainer.new()
	right_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	columns.add_child(right_col)

	var btn_after := Button.new()
	btn_after.text = "Browse After Image..."
	btn_after.pressed.connect(func():
		_picking_after = true
		file_dialog.popup_centered(Vector2i(650, 420))
	)
	right_col.add_child(btn_after)

	after_label_input = LineEdit.new()
	after_label_input.text = "After"
	after_label_input.placeholder_text = "After badge label (e.g. Final Glaze)..."
	right_col.add_child(after_label_input)

	after_preview = TextureRect.new()
	after_preview.custom_minimum_size = Vector2(0, 150)
	after_preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	after_preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	right_col.add_child(after_preview)

	file_dialog = FileDialog.new()
	file_dialog.set_use_native_dialog(true)
	file_dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	file_dialog.access = FileDialog.ACCESS_FILESYSTEM
	file_dialog.filters = PackedStringArray(["*.png, *.jpg, *.jpeg, *.webp ; Image Files"])
	file_dialog.file_selected.connect(_on_file_selected)
	add_child(file_dialog)

func _on_file_selected(path: String) -> void:
	if _picking_after:
		_set_image(path, true)
	else:
		_set_image(path, false)

func _set_image(path: String, is_after: bool) -> void:
	if is_after:
		_after_path = path
	else:
		_before_path = path

	if path != "" and FileAccess.file_exists(path):
		var img := Image.load_from_file(path)
		if img:
			var tex := ImageTexture.create_from_image(img)
			if is_after:
				after_preview.texture = tex
			else:
				before_preview.texture = tex

func get_widget_data() -> Dictionary:
	return {
		"type": widget_type,
		"before_path": _before_path,
		"after_path": _after_path,
		"before_label": before_label_input.text.strip_edges(),
		"after_label": after_label_input.text.strip_edges(),
		"vertical": (orientation_select.selected == 1),
		"height": int(height_spin.value)
	}

func set_widget_data(data: Dictionary) -> void:
	before_label_input.text = data.get("before_label", "Before")
	after_label_input.text = data.get("after_label", "After")
	orientation_select.selected = 1 if data.get("vertical", false) else 0
	height_spin.value = data.get("height", 380)

	var bp: String = data.get("before_path", "")
	var ap: String = data.get("after_path", "")
	if bp != "":
		_set_image(bp, false)
	if ap != "":
		_set_image(ap, true)

func package_assets(data: Dictionary, asset_map: Dictionary) -> void:
	for key in ["before_path", "after_path"]:
		var source_path: String = data.get(key, "")
		if source_path != "" and FileAccess.file_exists(source_path):
			if not asset_map.has(source_path):
				var ext := source_path.get_extension()
				asset_map[source_path] = "assets/media_%d.%s" % [asset_map.size(), ext]
			data[key] = asset_map[source_path]
