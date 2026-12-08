########################################################################## 
 #  AccordianEditor.gd                                                              # 
 ########################################################################## 
 #                         This file is part of:                          # 
 #                             Opencfa                                    # 
 #                        https://github.com/opencfa/opencfa               # 
 ########################################################################## 
 # Copyright (c) 2020-present OpenCFA contributors (see AUTHORS.md). # 
 # Copyright (c) 2020-2026 A.S.Sajith.                  # 
 # See license.md for details
  ########################################################################## 


extends BaseEditorWidget

var single_open_check: CheckBox
var start_first_open_check: CheckBox
var items_container: VBoxContainer

func _setup_widget() -> void:
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 8)
	add_child(vbox)

	vbox.add_child(_build_standard_header("Accordion / Expandable Sections"))

	var options_bar := HBoxContainer.new()
	options_bar.add_theme_constant_override("separation", 16)

	single_open_check = CheckBox.new()
	single_open_check.text = "Single-open mode (collapse others when one opens)"
	single_open_check.button_pressed = true
	options_bar.add_child(single_open_check)

	start_first_open_check = CheckBox.new()
	start_first_open_check.text = "Expand first item initially"
	start_first_open_check.button_pressed = true
	options_bar.add_child(start_first_open_check)

	vbox.add_child(options_bar)

	items_container = VBoxContainer.new()
	items_container.add_theme_constant_override("separation", 8)
	vbox.add_child(items_container)

	var btn_add := Button.new()
	btn_add.text = "+ Add Accordion Section"
	btn_add.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	btn_add.pressed.connect(func(): _add_section_row("", ""))
	vbox.add_child(btn_add)

	# Start with two default sections
	_add_section_row("Section 1", "")
	_add_section_row("Section 2", "")

func _add_section_row(header_text: String, body_text: String) -> void:
	var row_panel := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.16, 0.18, 0.21, 0.6)
	sb.border_color = Color(0.3, 0.34, 0.4)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(4)
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	row_panel.add_theme_stylebox_override("panel", sb)

	var row_vbox := VBoxContainer.new()
	row_vbox.add_theme_constant_override("separation", 6)
	row_panel.add_child(row_vbox)

	var top_bar := HBoxContainer.new()
	var title_input := LineEdit.new()
	title_input.text = header_text
	title_input.placeholder_text = "Section heading..."
	title_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	var btn_up := Button.new()
	btn_up.text = "↑"
	btn_up.pressed.connect(func():
		var idx := clampi(row_panel.get_index() - 1, 0, items_container.get_child_count() - 1)
		items_container.move_child(row_panel, idx)
	)

	var btn_down := Button.new()
	btn_down.text = "↓"
	btn_down.pressed.connect(func():
		var idx := clampi(row_panel.get_index() + 1, 0, items_container.get_child_count() - 1)
		items_container.move_child(row_panel, idx)
	)

	var btn_del := Button.new()
	btn_del.text = "✕"
	btn_del.add_theme_color_override("font_color", Color(0.9, 0.3, 0.3))
	btn_del.pressed.connect(func(): row_panel.queue_free())

	top_bar.add_child(title_input)
	top_bar.add_child(btn_up)
	top_bar.add_child(btn_down)
	top_bar.add_child(btn_del)
	row_vbox.add_child(top_bar)

	var body_input := TextEdit.new()
	body_input.text = body_text
	body_input.placeholder_text = "Section content (BBCode supported)..."
	body_input.custom_minimum_size = Vector2(0, 75)
	body_input.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	row_vbox.add_child(body_input)

	row_panel.set_meta("title_input", title_input)
	row_panel.set_meta("body_input", body_input)
	items_container.add_child(row_panel)

func get_widget_data() -> Dictionary:
	var sections: Array[Dictionary] = []
	for row in items_container.get_children():
		if row.is_queued_for_deletion():
			continue
		var t_in: LineEdit = row.get_meta("title_input")
		var b_in: TextEdit = row.get_meta("body_input")
		sections.append({
			"title": t_in.text,
			"content": b_in.text
		})

	return {
		"type": widget_type,
		"single_open": single_open_check.button_pressed,
		"start_first_open": start_first_open_check.button_pressed,
		"items": sections
	}

func set_widget_data(data: Dictionary) -> void:
	for child in items_container.get_children():
		child.queue_free()

	single_open_check.button_pressed = data.get("single_open", true)
	start_first_open_check.button_pressed = data.get("start_first_open", true)

	for item in data.get("items", []):
		_add_section_row(item.get("title", ""), item.get("content", ""))
