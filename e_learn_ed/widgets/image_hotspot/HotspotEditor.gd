 ########################################################################## 
 #  HotspotEditor.gd                                                               # 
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

var preview_tex_rect: TextureRect
var pin_overlay: Control
var pins_list: VBoxContainer
var height_spin: SpinBox
var file_dialog: FileDialog

var _image_path: String = ""
var _pins: Array[Dictionary] = [] # [{ "x": float, "y": float, "title": String, "note": String }]

func _setup_widget() -> void:
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 8)
	add_child(vbox)

	vbox.add_child(_build_standard_header("Interactive Artwork Hotspots (Click Image to Add Pin)"))

	# Top Toolbar
	var toolbar := HBoxContainer.new()
	toolbar.add_theme_constant_override("separation", 10)

	var btn_load := Button.new()
	btn_load.text = "Browse Artwork..."
	btn_load.pressed.connect(func(): file_dialog.popup_centered(Vector2i(650, 420)))
	toolbar.add_child(btn_load)

	var hint_lbl := Label.new()
	hint_lbl.text = "Click anywhere on the image below to place a numbered pin."
	hint_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	toolbar.add_child(hint_lbl)

	height_spin = SpinBox.new()
	height_spin.prefix = "Player Height:"
	height_spin.suffix = "px"
	height_spin.min_value = 240
	height_spin.max_value = 900
	height_spin.step = 20
	height_spin.value = 420
	toolbar.add_child(height_spin)
	vbox.add_child(toolbar)

	# Interactive Image Canvas
	var canvas_frame := PanelContainer.new()
	vbox.add_child(canvas_frame)

	preview_tex_rect = TextureRect.new()
	preview_tex_rect.custom_minimum_size = Vector2(0, 280)
	preview_tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	preview_tex_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	preview_tex_rect.mouse_default_cursor_shape = Control.CURSOR_CROSS
	preview_tex_rect.gui_input.connect(_on_preview_gui_input)
	#preview_tex_rect.resized.connect(_redraw_editor_pins)
	canvas_frame.add_child(preview_tex_rect)

	pin_overlay = Control.new()
	pin_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pin_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	preview_tex_rect.add_child(pin_overlay)

	# List of Editable Pin Annotations
	pins_list = VBoxContainer.new()
	pins_list.add_theme_constant_override("separation", 6)
	vbox.add_child(pins_list)

	file_dialog = FileDialog.new()
	file_dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	file_dialog.access = FileDialog.ACCESS_FILESYSTEM
	file_dialog.filters = PackedStringArray(["*.png, *.jpg, *.jpeg, *.webp ; Image Files"])
	file_dialog.file_selected.connect(_load_artwork)
	add_child(file_dialog)
	preview_tex_rect.resized.connect(_redraw_editor_pins)
	
func _load_artwork(path: String) -> void:
	_image_path = path
	if path != "" and FileAccess.file_exists(path):
		var img := Image.load_from_file(path)
		if img:
			preview_tex_rect.texture = ImageTexture.create_from_image(img)
			call_deferred("_redraw_editor_pins")

func _on_preview_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		if not preview_tex_rect.texture:
			return
		var rect := _get_displayed_image_rect(preview_tex_rect)
		if not rect.has_point(event.position):
			return

		var norm_x := clampf((event.position.x - rect.position.x) / rect.size.x, 0.0, 1.0)
		var norm_y := clampf((event.position.y - rect.position.y) / rect.size.y, 0.0, 1.0)

		_sync_pin_text_from_ui()
		_pins.append({
			"x": snappedf(norm_x, 0.001),
			"y": snappedf(norm_y, 0.001),
			"title": "Detail #%d" % (_pins.size() + 1),
			"note": ""
		})
		_rebuild_pins_ui()

func _sync_pin_text_from_ui() -> void:
	var rows := pins_list.get_children()
	for i in range(mini(rows.size(), _pins.size())):
		var t_edit: LineEdit = rows[i].get_meta("title_edit")
		var n_edit: LineEdit = rows[i].get_meta("note_edit")
		_pins[i]["title"] = t_edit.text
		_pins[i]["note"] = n_edit.text

func _rebuild_pins_ui() -> void:
	for child in pins_list.get_children():
		child.queue_free()

	for i in range(_pins.size()):
		var pin := _pins[i]
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)

		var num_lbl := Label.new()
		num_lbl.text = "#%d (%.0f%%, %.0f%%)" % [i + 1, pin["x"] * 100.0, pin["y"] * 100.0]
		num_lbl.custom_minimum_size = Vector2(115, 0)
		row.add_child(num_lbl)

		var title_edit := LineEdit.new()
		title_edit.text = pin.get("title", "")
		title_edit.placeholder_text = "Focal point title..."
		title_edit.custom_minimum_size = Vector2(180, 0)
		row.add_child(title_edit)

		var note_edit := LineEdit.new()
		note_edit.text = pin.get("note", "")
		note_edit.placeholder_text = "Critique / art history annotation (BBCode supported)..."
		note_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(note_edit)

		var del_btn := Button.new()
		del_btn.text = "✕"
		del_btn.add_theme_color_override("font_color", Color(0.9, 0.3, 0.3))
		var idx := i
		del_btn.pressed.connect(func():
			_sync_pin_text_from_ui()
			_pins.remove_at(idx)
			_rebuild_pins_ui()
		)
		row.add_child(del_btn)

		row.set_meta("title_edit", title_edit)
		row.set_meta("note_edit", note_edit)
		pins_list.add_child(row)

	call_deferred("_redraw_editor_pins")

func _redraw_editor_pins() -> void:
	for child in pin_overlay.get_children():
		child.queue_free()

	if not preview_tex_rect.texture:
		return
	var rect := _get_displayed_image_rect(preview_tex_rect)

	for i in range(_pins.size()):
		var pin := _pins[i]
		var badge := Label.new()
		badge.text = str(i + 1)
		badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		badge.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		badge.size = Vector2(26, 26)

		var sb := StyleBoxFlat.new()
		sb.bg_color = Color("#e11d48")
		sb.border_color = Color.WHITE
		sb.set_border_width_all(2)
		sb.set_corner_radius_all(13)
		badge.add_theme_stylebox_override("normal", sb)
		badge.add_theme_color_override("font_color", Color.WHITE)
		badge.add_theme_font_size_override("font_size", 13)

		var px = rect.position.x + (pin["x"] * rect.size.x) - 13.0
		var py = rect.position.y + (pin["y"] * rect.size.y) - 13.0
		badge.position = Vector2(px, py)
		pin_overlay.add_child(badge)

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
	_sync_pin_text_from_ui()
	return {
		"type": widget_type,
		"path": _image_path,
		"height": int(height_spin.value),
		"pins": _pins.duplicate(true)
	}

func set_widget_data(data: Dictionary) -> void:
	height_spin.value = data.get("height", 420)
	_pins.clear()
	for p in data.get("pins", []):
		_pins.append(p.duplicate(true))

	var path: String = data.get("path", "")
	if path != "":
		_load_artwork(path)
	_rebuild_pins_ui()

func package_assets(data: Dictionary, asset_map: Dictionary) -> void:
	var source_path: String = data.get("path", "")
	if source_path == "" or not FileAccess.file_exists(source_path):
		return
	if not asset_map.has(source_path):
		var ext := source_path.get_extension()
		asset_map[source_path] = "assets/media_%d.%s" % [asset_map.size(), ext]
	data["path"] = asset_map[source_path]
