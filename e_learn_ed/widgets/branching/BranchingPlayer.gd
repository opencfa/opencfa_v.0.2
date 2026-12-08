 ########################################################################## 
 #  BranchingPlayer.gd                                                               # 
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

func setup(data: Dictionary) -> void:
	var panel := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("#eff6ff")
	sb.border_color = Color("#3b82f6")
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(8)
	sb.content_margin_left = 20
	sb.content_margin_right = 20
	sb.content_margin_top = 18
	sb.content_margin_bottom = 18
	panel.add_theme_stylebox_override("panel", sb)
	add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	panel.add_child(vbox)

	var prompt_lbl := Label.new()
	prompt_lbl.text = data.get("prompt", "Choose your path:")
	prompt_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	prompt_lbl.add_theme_font_size_override("font_size", 17)
	prompt_lbl.add_theme_color_override("font_color", Color("#1e3a8a"))
	vbox.add_child(prompt_lbl)

	var btn_box := VBoxContainer.new()
	btn_box.add_theme_constant_override("separation", 8)
	vbox.add_child(btn_box)

	for ch in data.get("choices", []):
		var label_text: String = ch.get("label", "Continue")
		var target_id: String = ch.get("target_page_id", "")

		var btn := Button.new()
		btn.text = "➜  " + label_text
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.custom_minimum_size = Vector2(0, 40)
		btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		btn.pressed.connect(func():
			_notify_completed(100.0)
			if target_id != "":
				request_jump_to_page.emit(target_id)
		)
		btn_box.add_child(btn)
