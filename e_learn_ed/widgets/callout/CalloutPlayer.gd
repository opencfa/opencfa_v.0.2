 ########################################################################## 
 #  CalloutPlayer.gd                                                               # 
 ########################################################################## 
 #                         This file is part of:                          # 
 #                             Opencfa                                    # 
 #                        https://github.com/opencfa/opencfa              # 
 ########################################################################## 
 # Copyright (c) 2020-present OpenCFA contributors (see AUTHORS.md). # 
 # Copyright (c) 2020-2026 A.S.Sajith.                  # 
 # See license.md for details
  ########################################################################## 


extends BasePlayerBlock

signal callout_toggled(is_open: bool)

var _is_collapsible: bool = false
var _is_expanded: bool = true
var _base_heading: String = ""
var _header_btn: Button
var _body_label: RichTextLabel

func setup(data: Dictionary) -> void:
	var panel := PanelContainer.new()
	add_child(panel)

	var inner := VBoxContainer.new()
	inner.add_theme_constant_override("separation", 8)
	panel.add_child(inner)

	_header_btn = Button.new()
	_header_btn.flat = true
	_header_btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	_header_btn.add_theme_font_size_override("font_size", 16)
	inner.add_child(_header_btn)

	_body_label = RichTextLabel.new()
	_body_label.bbcode_enabled = true
	_body_label.fit_content = true
	_body_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	inner.add_child(_body_label)

	var style_id: int = data.get("style", CalloutStyles.Type.INFO)
	var preset := CalloutStyles.apply_panel_style(panel, style_id)

	var custom_title: String = data.get("title", "")
	_base_heading = custom_title if custom_title != "" else preset["label"]

	_body_label.text = data.get("text", "")
	_body_label.add_theme_color_override("default_color", preset["text_color"])
	_header_btn.add_theme_color_override("font_color", preset["text_color"])
	_header_btn.add_theme_color_override("font_hover_color", preset["text_color"])
	_header_btn.add_theme_color_override("font_disabled_color", preset["text_color"])

	_is_collapsible = data.get("collapsible", false)
	if _is_collapsible:
		_is_expanded = false
		_body_label.visible = false
		_header_btn.disabled = false
		_header_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		_header_btn.pressed.connect(_on_header_clicked)
	else:
		_is_expanded = true
		_body_label.visible = true
		_header_btn.disabled = true
		_header_btn.mouse_default_cursor_shape = Control.CURSOR_ARROW

	_update_header_text()

func _on_header_clicked() -> void:

	_is_expanded = not _is_expanded
	_body_label.visible = _is_expanded
	_update_header_text()
	callout_toggled.emit(_is_expanded)
	if _is_expanded:
		if _is_collapsible:
			_notify_completed(100.0)
	

func _update_header_text() -> void:
	if _is_collapsible:
		var arrow := "▼ " if _is_expanded else "▶ "
		_header_btn.text = arrow + _base_heading
	else:
		_header_btn.text = _base_heading
