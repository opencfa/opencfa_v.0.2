########################################################################## 
 #  TimelineEditor.gd                                                              # 
 ########################################################################## 
 #                         This file is part of:                          # 
 #                             Opencfa                                    # 
 #                        https://github.com/opencfa/opencfa             # 
 ########################################################################## 
 # Copyright (c) 2020-present OpenCFA contributors (see AUTHORS.md). # 
 # Copyright (c) 2020-2026 A.S.Sajith.                  # 
 # See license.md for details
  ########################################################################## 


extends BaseEditorWidget

var title_input: LineEdit
var allow_compare_check: CheckBox
var height_spin: SpinBox
var entries_container: VBoxContainer
var file_dialog: FileDialog

var _active_image_row: PanelContainer = null

func _setup_widget() -> void:
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 8)
	add_child(vbox)

	vbox.add_child(_build_standard_header("Historical Timeline & Stylistic Evolution Strip"))

	# Top Settings Row
	var top_bar := HBoxContainer.new()
	top_bar.add_theme_constant_override("separation", 10)
	vbox.add_child(top_bar)

	title_input = LineEdit.new()
	title_input.placeholder_text = "Timeline title (e.g. Stylistic Evolution of Buddhist Iconography)..."
	title_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_bar.add_child(title_input)

	allow_compare_check = CheckBox.new()
	allow_compare_check.text = "Enable Side-by-Side Era Compare"
	allow_compare_check.button_pressed = true
	top_bar.add_child(allow_compare_check)

	height_spin = SpinBox.new()
	height_spin.prefix = "Artwork Height:"
	height_spin.suffix = "px"
	height_spin.min_value = 200
	height_spin.max_value = 700
	height_spin.step = 20
	height_spin.value = 300
	top_bar.add_child(height_spin)

	entries_container = VBoxContainer.new()
	entries_container.add_theme_constant_override("separation", 8)
	vbox.add_child(entries_container)

	var btn_add := Button.new()
	btn_add.text = "+ Add Timeline Era / Milestone"
	btn_add.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	btn_add.pressed.connect(func(): _add_milestone_row("", "", "", "", "", ""))
	vbox.add_child(btn_add)

	file_dialog = FileDialog.new()
	file_dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	file_dialog.access = FileDialog.ACCESS_FILESYSTEM
	file_dialog.filters = PackedStringArray(["*.png, *.jpg, *.jpeg, *.webp ; Image Files"])
	file_dialog.file_selected.connect(_on_image_selected)
	add_child(file_dialog)

	# Start with two default milestones
	_add_milestone_row("Period 1", "Early Phase", "School / Movement", "Medium / Provenance", "", "")
	_add_milestone_row("Period 2", "Mature Phase", "School / Movement", "Medium / Provenance", "", "")

func _add_milestone_row(date_txt: String, title_txt: String, school_txt: String, medium_txt: String, img_path: String, note_txt: String) -> void:
	var card := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.16, 0.18, 0.21, 0.45)
	sb.border_color = Color(0.35, 0.39, 0.46)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(6)
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	card.add_theme_stylebox_override("panel", sb)

	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 10)
	card.add_child(hbox)

	# Left Column: Artwork Thumbnail + Browse Button
	var img_col := VBoxContainer.new()
	img_col.add_theme_constant_override("separation", 4)
	hbox.add_child(img_col)

	var thumb := TextureRect.new()
	thumb.custom_minimum_size = Vector2(104, 78)
	thumb.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	thumb.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	img_col.add_child(thumb)

	var btn_img := Button.new()
	btn_img.text = "Browse Image..."
	btn_img.pressed.connect(func():
		_active_image_row = card
		file_dialog.popup_centered(Vector2i(650, 420))
	)
	img_col.add_child(btn_img)

	# Center Column: Date, Title, School/Movement, Medium, Comparative Notes
	var fields := VBoxContainer.new()
	fields.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fields.add_theme_constant_override("separation", 6)
	hbox.add_child(fields)

	var line1 := HBoxContainer.new()
	line1.add_theme_constant_override("separation", 8)
	fields.add_child(line1)

	var date_edit := LineEdit.new()
	date_edit.text = date_txt
	date_edit.placeholder_text = "Date / Era (e.g. c. 150 CE)..."
	date_edit.custom_minimum_size = Vector2(160, 0)
	line1.add_child(date_edit)

	var title_edit := LineEdit.new()
	title_edit.text = title_txt
	title_edit.placeholder_text = "Artwork or Milestone Title..."
	title_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line1.add_child(title_edit)

	var line2 := HBoxContainer.new()
	line2.add_theme_constant_override("separation", 8)
	fields.add_child(line2)

	var school_edit := LineEdit.new()
	school_edit.text = school_txt
	school_edit.placeholder_text = "School / Style / Region (e.g. Mathura)..."
	school_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line2.add_child(school_edit)

	var medium_edit := LineEdit.new()
	medium_edit.text = medium_txt
	medium_edit.placeholder_text = "Medium / Provenance (e.g. Red Sandstone)..."
	medium_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line2.add_child(medium_edit)

	var note_edit := TextEdit.new()
	note_edit.text = note_txt
	note_edit.placeholder_text = "Stylistic characteristics, iconography, and historical context (BBCode supported)..."
	note_edit.custom_minimum_size = Vector2(0, 62)
	note_edit.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	fields.add_child(note_edit)

	# Right Column: Move Up/Down & Delete
	var actions := VBoxContainer.new()
	actions.add_theme_constant_override("separation", 4)
	hbox.add_child(actions)

	var btn_up := Button.new()
	btn_up.text = "↑"
	btn_up.pressed.connect(func():
		var idx := clampi(card.get_index() - 1, 0, entries_container.get_child_count() - 1)
		entries_container.move_child(card, idx)
	)
	actions.add_child(btn_up)

	var btn_down := Button.new()
	btn_down.text = "↓"
	btn_down.pressed.connect(func():
		var idx := clampi(card.get_index() + 1, 0, entries_container.get_child_count() - 1)
		entries_container.move_child(card, idx)
	)
	actions.add_child(btn_down)

	var btn_del := Button.new()
	btn_del.text = "✕"
	btn_del.add_theme_color_override("font_color", Color(0.9, 0.3, 0.3))
	btn_del.pressed.connect(func(): card.queue_free())
	actions.add_child(btn_del)

	card.set_meta("thumb", thumb)
	card.set_meta("image_path", img_path)
	card.set_meta("date_edit", date_edit)
	card.set_meta("title_edit", title_edit)
	card.set_meta("school_edit", school_edit)
	card.set_meta("medium_edit", medium_edit)
	card.set_meta("note_edit", note_edit)
	entries_container.add_child(card)

	if img_path != "" and FileAccess.file_exists(img_path):
		_apply_card_image(card, img_path)

func _on_image_selected(path: String) -> void:
	if _active_image_row and is_instance_valid(_active_image_row):
		_apply_card_image(_active_image_row, path)

func _apply_card_image(card: PanelContainer, path: String) -> void:
	card.set_meta("image_path", path)
	var img := Image.load_from_file(path)
	if img:
		var thumb: TextureRect = card.get_meta("thumb")
		thumb.texture = ImageTexture.create_from_image(img)

func get_widget_data() -> Dictionary:
	var items: Array[Dictionary] = []
	for card in entries_container.get_children():
		if card.is_queued_for_deletion():
			continue
		items.append({
			"date": (card.get_meta("date_edit") as LineEdit).text.strip_edges(),
			"title": (card.get_meta("title_edit") as LineEdit).text.strip_edges(),
			"school": (card.get_meta("school_edit") as LineEdit).text.strip_edges(),
			"medium": (card.get_meta("medium_edit") as LineEdit).text.strip_edges(),
			"path": str(card.get_meta("image_path", "")),
			"note": (card.get_meta("note_edit") as TextEdit).text
		})

	return {
		"type": widget_type,
		"title": title_input.text.strip_edges(),
		"allow_compare": allow_compare_check.button_pressed,
		"height": int(height_spin.value),
		"items": items
	}

func set_widget_data(data: Dictionary) -> void:
	for child in entries_container.get_children():
		child.queue_free()

	title_input.text = data.get("title", "")
	allow_compare_check.button_pressed = data.get("allow_compare", true)
	height_spin.value = data.get("height", 300)

	for item in data.get("items", []):
		_add_milestone_row(
			item.get("date", ""),
			item.get("title", ""),
			item.get("school", ""),
			item.get("medium", ""),
			item.get("path", ""),
			item.get("note", "")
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
