
 ########################################################################## 
 #  GalleryEditor.gd                                                               # 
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

var mode_select: OptionButton
var height_spin: SpinBox
var slides_container: VBoxContainer
var file_dialog: FileDialog

func _setup_widget() -> void:
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 8)
	add_child(vbox)

	vbox.add_child(_build_standard_header("Image Gallery / Slideshow"))

	# Top Controls: Add Images (Multi-select), Display Mode, Viewer Height
	var controls := HBoxContainer.new()
	controls.add_theme_constant_override("separation", 10)

	var btn_add_files := Button.new()
	btn_add_files.text = "+ Add Images..."
	btn_add_files.pressed.connect(func(): file_dialog.popup_centered(Vector2i(700, 450)))
	controls.add_child(btn_add_files)

	mode_select = OptionButton.new()
	mode_select.add_item("Slideshow Carousel", 0)
	mode_select.add_item("Thumbnail Grid + Lightbox", 1)
	controls.add_child(mode_select)

	height_spin = SpinBox.new()
	height_spin.prefix = "Height:"
	height_spin.suffix = "px"
	height_spin.min_value = 200
	height_spin.max_value = 900
	height_spin.step = 20
	height_spin.value = 360
	controls.add_child(height_spin)

	vbox.add_child(controls)

	slides_container = VBoxContainer.new()
	slides_container.add_theme_constant_override("separation", 6)
	vbox.add_child(slides_container)

	file_dialog = FileDialog.new()
	file_dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILES
	file_dialog.access = FileDialog.ACCESS_FILESYSTEM
	file_dialog.filters = PackedStringArray(["*.png, *.jpg, *.jpeg, *.webp ; Image Files"])
	file_dialog.files_selected.connect(_on_files_selected)
	add_child(file_dialog)

func _on_files_selected(paths: PackedStringArray) -> void:
	for p in paths:
		_add_slide_row(p, "")

func _add_slide_row(image_path: String, caption_text: String) -> void:
	var row_panel := PanelContainer.new()
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row_panel.add_child(row)

	# Thumbnail preview
	var thumb := TextureRect.new()
	thumb.custom_minimum_size = Vector2(72, 54)
	thumb.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	thumb.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	if image_path != "" and FileAccess.file_exists(image_path):
		var img := Image.load_from_file(image_path)
		if img:
			thumb.texture = ImageTexture.create_from_image(img)
	row.add_child(thumb)

	# Filename + Caption input
	var info_vbox := VBoxContainer.new()
	info_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	var file_lbl := Label.new()
	file_lbl.text = image_path.get_file() if image_path != "" else "Missing image"
	file_lbl.add_theme_font_size_override("font_size", 12)
	info_vbox.add_child(file_lbl)

	var cap_input := LineEdit.new()
	cap_input.text = caption_text
	cap_input.placeholder_text = "Slide caption / alt description..."
	info_vbox.add_child(cap_input)
	row.add_child(info_vbox)

	# Reorder & Delete buttons
	var btn_up := Button.new()
	btn_up.text = "↑"
	btn_up.pressed.connect(func():
		var idx := clampi(row_panel.get_index() - 1, 0, slides_container.get_child_count() - 1)
		slides_container.move_child(row_panel, idx)
	)

	var btn_down := Button.new()
	btn_down.text = "↓"
	btn_down.pressed.connect(func():
		var idx := clampi(row_panel.get_index() + 1, 0, slides_container.get_child_count() - 1)
		slides_container.move_child(row_panel, idx)
	)

	var btn_del := Button.new()
	btn_del.text = "✕"
	btn_del.add_theme_color_override("font_color", Color(0.9, 0.3, 0.3))
	btn_del.pressed.connect(func(): row_panel.queue_free())

	row.add_child(btn_up)
	row.add_child(btn_down)
	row.add_child(btn_del)

	row_panel.set_meta("image_path", image_path)
	row_panel.set_meta("caption_input", cap_input)
	slides_container.add_child(row_panel)

func get_widget_data() -> Dictionary:
	var items: Array[Dictionary] = []
	for row_panel in slides_container.get_children():
		if row_panel.is_queued_for_deletion():
			continue
		var cap_in: LineEdit = row_panel.get_meta("caption_input")
		items.append({
			"path": str(row_panel.get_meta("image_path", "")),
			"caption": cap_in.text
		})

	return {
		"type": widget_type,
		"mode": "grid" if mode_select.selected == 1 else "carousel",
		"height": int(height_spin.value),
		"items": items
	}

func set_widget_data(data: Dictionary) -> void:
	for child in slides_container.get_children():
		child.queue_free()

	mode_select.selected = 1 if data.get("mode", "carousel") == "grid" else 0
	height_spin.value = data.get("height", 360)

	for item in data.get("items", []):
		_add_slide_row(item.get("path", ""), item.get("caption", ""))

func package_assets(data: Dictionary, asset_map: Dictionary) -> void:
	for item: Dictionary in data.get("items", []):
		var source_path: String = item.get("path", "")
		if source_path == "" or not FileAccess.file_exists(source_path):
			continue
		if not asset_map.has(source_path):
			var ext := source_path.get_extension()
			asset_map[source_path] = "assets/media_%d.%s" % [asset_map.size(), ext]
		item["path"] = asset_map[source_path]
