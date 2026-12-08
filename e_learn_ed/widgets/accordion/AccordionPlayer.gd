########################################################################## 
 #  AccordianPlayer.gd                                                              # 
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

var _single_open: bool = true
var _entries: Array[Dictionary] = [] # { button, body_panel, title, is_open }

func setup(data: Dictionary) -> void:
	add_theme_constant_override("separation", 6)
	_single_open = data.get("single_open", true)
	var start_first_open: bool = data.get("start_first_open", true)
	var items: Array = data.get("items", [])

	for i in range(items.size()):
		var item: Dictionary = items[i]
		var is_initially_open := (i == 0 and start_first_open)
		_create_drawer(i, item.get("title", "Section %d" % (i + 1)), item.get("content", ""), is_initially_open)

func _create_drawer(idx: int, title_text: String, body_text: String, open_state: bool) -> void:
	var item_vbox := VBoxContainer.new()
	item_vbox.add_theme_constant_override("separation", 0)
	add_child(item_vbox)

	# Header Toggle Button
	var btn := Button.new()
	btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn.add_theme_font_size_override("font_size", 16)
	btn.add_theme_color_override("font_color", Color("#0f172a"))
	btn.add_theme_color_override("font_hover_color", Color("#1d4ed8"))
	btn.add_theme_color_override("font_pressed_color", Color("#1e40af"))

	var header_sb := StyleBoxFlat.new()
	header_sb.bg_color = Color("#e2e8f0")
	header_sb.border_color = Color("#cbd5e1")
	header_sb.set_border_width_all(1)
	header_sb.set_corner_radius_all(6)
	header_sb.content_margin_left = 14
	header_sb.content_margin_right = 14
	header_sb.content_margin_top = 10
	header_sb.content_margin_bottom = 10

	var hover_sb := header_sb.duplicate()
	hover_sb.bg_color = Color("#cbd5e1")

	btn.add_theme_stylebox_override("normal", header_sb)
	btn.add_theme_stylebox_override("hover", hover_sb)
	btn.add_theme_stylebox_override("pressed", hover_sb)
	btn.add_theme_stylebox_override("focus", header_sb)
	item_vbox.add_child(btn)

	# Collapsible Body Panel
	var body_panel := PanelContainer.new()
	body_panel.visible = open_state
	var body_sb := StyleBoxFlat.new()
	body_sb.bg_color = Color("#ffffff")
	body_sb.border_color = Color("#cbd5e1")
	body_sb.border_width_left = 1
	body_sb.border_width_right = 1
	body_sb.border_width_bottom = 1
	body_sb.corner_radius_bottom_left = 6
	body_sb.corner_radius_bottom_right = 6
	body_sb.content_margin_left = 16
	body_sb.content_margin_right = 16
	body_sb.content_margin_top = 14
	body_sb.content_margin_bottom = 14
	body_panel.add_theme_stylebox_override("panel", body_sb)
	item_vbox.add_child(body_panel)

	var rtl := RichTextLabel.new()
	rtl.bbcode_enabled = true
	rtl.fit_content = true
	rtl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rtl.add_theme_color_override("default_color", Color("#1e293b"))
	rtl.add_theme_font_size_override("normal_font_size", 15)
	rtl.text = body_text
	body_panel.add_child(rtl)

	var entry := {
		"button": btn,
		"body_panel": body_panel,
		"title": title_text,
		"is_open": open_state
	}
	_entries.append(entry)
	_refresh_entry_visuals(entry)

	btn.pressed.connect(func(): _on_drawer_clicked(idx))

func _on_drawer_clicked(clicked_idx: int) -> void:
	var target :Dictionary = _entries[clicked_idx]
	var next_state:bool = not target["is_open"]

	if _single_open and next_state:
		for i in range(_entries.size()):
			_entries[i]["is_open"] = (i == clicked_idx)
			_refresh_entry_visuals(_entries[i])
	else:
		target["is_open"] = next_state
		_refresh_entry_visuals(target)

func _refresh_entry_visuals(entry: Dictionary) -> void:
	var open_flag: bool = entry["is_open"]
	var prefix := "▼  " if open_flag else "▶  "
	entry["button"].text = prefix + entry["title"]
	entry["body_panel"].visible = open_flag
