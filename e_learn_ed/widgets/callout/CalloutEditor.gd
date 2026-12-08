 ########################################################################## 
 #  CalloutEditor.gd                                                               # 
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

var style_select: OptionButton
var title_input: LineEdit
var collapsible_check: CheckBox
var preview_panel: PanelContainer
var body_input: TextEdit

func _setup_widget() -> void:
	var vbox := VBoxContainer.new()
	add_child(vbox)

	vbox.add_child(_build_standard_header("Callout Box"))

	var controls := HBoxContainer.new()
	style_select = OptionButton.new()
	for idx in CalloutStyles.PRESETS.keys():
		style_select.add_item(CalloutStyles.PRESETS[idx]["label"], idx)
	style_select.item_selected.connect(_on_style_changed)
	controls.add_child(style_select)

	title_input = LineEdit.new()
	title_input.placeholder_text = "Custom heading (optional)..."
	title_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	controls.add_child(title_input)

	collapsible_check = CheckBox.new()
	collapsible_check.text = "Collapsible (Click to reveal)"
	controls.add_child(collapsible_check)
	vbox.add_child(controls)

	preview_panel = PanelContainer.new()
	vbox.add_child(preview_panel)

	body_input = TextEdit.new()
	body_input.placeholder_text = "Enter callout message..."
	body_input.custom_minimum_size = Vector2(0, 95)
	body_input.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	preview_panel.add_child(body_input)

	_on_style_changed(0)

func _on_style_changed(index: int) -> void:
	var type_id := style_select.get_item_id(index)
	var preset := CalloutStyles.apply_panel_style(preview_panel, type_id)
	body_input.add_theme_color_override("font_color", preset["text_color"])

func get_widget_data() -> Dictionary:
	return {
		"type": widget_type,
		"style": style_select.get_selected_id(),
		"title": title_input.text.strip_edges(),
		"collapsible": collapsible_check.button_pressed,
		"text": body_input.text
	}

func set_widget_data(data: Dictionary) -> void:
	var style_id: int = data.get("style", CalloutStyles.Type.INFO)
	var idx := style_select.get_item_index(style_id)
	if idx != -1:
		style_select.select(idx)
		_on_style_changed(idx)

	title_input.text = data.get("title", "")
	collapsible_check.button_pressed = data.get("collapsible", false)
	body_input.text = data.get("text", "")
