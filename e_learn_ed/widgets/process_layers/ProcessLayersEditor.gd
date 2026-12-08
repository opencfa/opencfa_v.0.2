 ########################################################################## 
 #  ProcessLayersEditor.gd                                                               # 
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
var bg_picker: ColorPickerButton
var layers_container: VBoxContainer
var file_dialog: FileDialog

func _setup_widget() -> void:
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 8)
	add_child(vbox)

	vbox.add_child(_build_standard_header("Step-by-Step Layer / Process Stack"))

	# Top Controls: Add Layers, Mode, Backdrop Color, Height
	var toolbar := HBoxContainer.new()
	toolbar.add_theme_constant_override("separation", 10)
	vbox.add_child(toolbar)

	var btn_add := Button.new()
	btn_add.text = "+ Add Layer Images..."
	btn_add.pressed.connect(func(): file_dialog.popup_centered(Vector2i(700, 440)))
	toolbar.add_child(btn_add)

	mode_select = OptionButton.new()
	mode_select.add_item("Mode: Progressive Stage Scrubber", 0)
	mode_select.add_item("Mode: Composite Layer Mixer (Transparent PNGs)", 1)
	toolbar.add_child(mode_select)

	var bg_lbl := Label.new()
	bg_lbl.text = "Canvas:"
	toolbar.add_child(bg_lbl)

	bg_picker = ColorPickerButton.new()
	bg_picker.custom_minimum_size = Vector2(54, 26)
	bg_picker.edit_alpha = false
	bg_picker.color = Color("#f8fafc")
	toolbar.add_child(bg_picker)

	height_spin = SpinBox.new()
	height_spin.prefix = "Height:"
	height_spin.suffix = "px"
	height_spin.min_value = 240
	height_spin.max_value = 900
	height_spin.step = 20
	height_spin.value = 420
	toolbar.add_child(height_spin)

	var hint := Label.new()
	hint.text = "Order layers from bottom (Base / Sketch) to top (Final Highlights)."
	hint.add_theme_font_size_override("font_size", 12)
	vbox.add_child(hint)

	layers_container = VBoxContainer.new()
	layers_container.add_theme_constant_override("separation", 6)
	vbox.add_child(layers_container)

	file_dialog = FileDialog.new()
	file_dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILES
	file_dialog.access = FileDialog.ACCESS_FILESYSTEM
	file_dialog.filters = PackedStringArray(["*.png, *.jpg, *.jpeg, *.webp ; Image Files"])
	file_dialog.files_selected.connect(_on_files_selected)
	add_child(file_dialog)

func _on_files_selected(paths: PackedStringArray) -> void:
	for p in paths:
		var idx := layers_container.get_child_count() + 1
		_add_layer_row(p, "Stage %d: %s" % [idx, p.get_file().get_basename()], "", true, 1.0)

func _add_layer_row(img_path: String, title_text: String, note_text: String, vis: bool, op: float) -> void:
	var row_panel := PanelContainer.new()
	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 10)
	row_panel.add_child(hbox)

	# Thumbnail
	var thumb := TextureRect.new()
	thumb.custom_minimum_size = Vector2(76, 58)
	thumb.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	thumb.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	if img_path != "" and FileAccess.file_exists(img_path):
		var img := Image.load_from_file(img_path)
		if img:
			thumb.texture = ImageTexture.create_from_image(img)
	hbox.add_child(thumb)

	# Stage Title + Studio Commentary
	var fields_vbox := VBoxContainer.new()
	fields_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fields_vbox.add_theme_constant_override("separation", 4)
	hbox.add_child(fields_vbox)

	var top_line := HBoxContainer.new()
	top_line.add_theme_constant_override("separation", 8)
	fields_vbox.add_child(top_line)

	var title_edit := LineEdit.new()
	title_edit.text = title_text
	title_edit.placeholder_text = "Layer / stage title..."
	title_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_line.add_child(title_edit)

	var vis_check := CheckBox.new()
	vis_check.text = "Visible initially"
	vis_check.button_pressed = vis
	top_line.add_child(vis_check)

	var op_spin := SpinBox.new()
	op_spin.prefix = "Opacity:"
	op_spin.suffix = "%"
	op_spin.min_value = 0
	op_spin.max_value = 100
	op_spin.step = 5
	op_spin.value = roundi(op * 100.0)
	top_line.add_child(op_spin)

	var note_edit := LineEdit.new()
	note_edit.text = note_text
	note_edit.placeholder_text = "Studio process notes for this layer (brushes, medium, technique)..."
	fields_vbox.add_child(note_edit)

	# Reorder & Delete
	var btn_up := Button.new()
	btn_up.text = "↑"
	btn_up.pressed.connect(func():
		var idx := clampi(row_panel.get_index() - 1, 0, layers_container.get_child_count() - 1)
		layers_container.move_child(row_panel, idx)
	)

	var btn_down := Button.new()
	btn_down.text = "↓"
	btn_down.pressed.connect(func():
		var idx := clampi(row_panel.get_index() + 1, 0, layers_container.get_child_count() - 1)
		layers_container.move_child(row_panel, idx)
	)

	var btn_del := Button.new()
	btn_del.text = "✕"
	btn_del.add_theme_color_override("font_color", Color(0.9, 0.3, 0.3))
	btn_del.pressed.connect(func(): row_panel.queue_free())

	hbox.add_child(btn_up)
	hbox.add_child(btn_down)
	hbox.add_child(btn_del)

	row_panel.set_meta("image_path", img_path)
	row_panel.set_meta("title_edit", title_edit)
	row_panel.set_meta("note_edit", note_edit)
	row_panel.set_meta("vis_check", vis_check)
	row_panel.set_meta("op_spin", op_spin)
	layers_container.add_child(row_panel)

func get_widget_data() -> Dictionary:
	var items: Array[Dictionary] = []
	for row_panel in layers_container.get_children():
		if row_panel.is_queued_for_deletion():
			continue
		items.append({
			"path": str(row_panel.get_meta("image_path", "")),
			"title": (row_panel.get_meta("title_edit") as LineEdit).text,
			"note": (row_panel.get_meta("note_edit") as LineEdit).text,
			"default_visible": (row_panel.get_meta("vis_check") as CheckBox).button_pressed,
			"default_opacity": (row_panel.get_meta("op_spin") as SpinBox).value / 100.0
		})

	return {
		"type": widget_type,
		"mode": "composite" if mode_select.selected == 1 else "progressive",
		"bg_color": "#" + bg_picker.color.to_html(false),
		"height": int(height_spin.value),
		"items": items
	}

func set_widget_data(data: Dictionary) -> void:
	for child in layers_container.get_children():
		child.queue_free()

	mode_select.selected = 1 if data.get("mode", "progressive") == "composite" else 0
	bg_picker.color = Color(data.get("bg_color", "#f8fafc"))
	height_spin.value = data.get("height", 420)

	for item in data.get("items", []):
		_add_layer_row(
			item.get("path", ""),
			item.get("title", ""),
			item.get("note", ""),
			item.get("default_visible", true),
			float(item.get("default_opacity", 1.0))
		)

func package_assets(data: Dictionary, asset_map: Dictionary) -> void:
	for item: Dictionary in data.get("items", []):
		var source_path: String = item.get("path", "")
		if source_path == "" or not FileAccess.file_exists(source_path):
			continue
		if not asset_map.has(source_path):
			var ext := source_path.get_extension()
			asset_map[source_path] = "assets/media_%d.%s" % [asset_map.size(), ext]
		item["path"] = asset_map[source_path]
