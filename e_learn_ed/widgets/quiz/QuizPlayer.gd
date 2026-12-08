 ########################################################################## 
 #  QuizPlayer.gd                                                               # 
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
	sb.bg_color = Color("#ffffff")
	sb.border_color = Color("#cbd5e1")
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(8)
	sb.content_margin_left = 20
	sb.content_margin_right = 20
	sb.content_margin_top = 18
	sb.content_margin_bottom = 18
	panel.add_theme_stylebox_override("panel", sb)
	add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	panel.add_child(vbox)

	var q_lbl := Label.new()
	q_lbl.text = data.get("question", "Question")
	q_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	q_lbl.add_theme_font_size_override("font_size", 17)
	q_lbl.add_theme_color_override("font_color", Color("#0f172a"))
	vbox.add_child(q_lbl)

	var btn_group := ButtonGroup.new()
	var checkboxes: Array[CheckBox] = []

	for opt in data.get("options", []):
		var cb := CheckBox.new()
		cb.text = opt.get("text", "")
		cb.button_group = btn_group
		cb.add_theme_color_override("font_color", Color("#1e293b"))
		cb.add_theme_color_override("font_hover_color", Color("#0f172a"))
		cb.add_theme_color_override("font_pressed_color", Color("#0f172a"))
		cb.set_meta("is_correct", opt.get("is_correct", false))
		vbox.add_child(cb)
		checkboxes.append(cb)

	var submit_btn := Button.new()
	submit_btn.text = "Submit Answer"
	submit_btn.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	vbox.add_child(submit_btn)

	var feedback := Label.new()
	vbox.add_child(feedback)
	######################################
	# Added for persistence###############
	var block_key: String = data.get("_block_key", "")

		# Restore already-completed state from SCORM suspend_data
	if block_key != "" and ScormBridge.is_block_completed(block_key):
			feedback.text = "✓ Completed (Saved in LMS)"
			feedback.add_theme_color_override("font_color", Color("#15803d"))
			for cb in checkboxes:
				cb.disabled = true
				if cb.get_meta("is_correct"):
					cb.button_pressed = true
			submit_btn.disabled = true
			block_completed.emit(block_key)
	#######################################################
	submit_btn.pressed.connect(func():
		var selected := btn_group.get_pressed_button()
		if not selected:
			feedback.text = "Please select an option."
			feedback.add_theme_color_override("font_color", Color("#d97706"))
			return

		if selected.get_meta("is_correct"):
			feedback.text = "Correct!"
			feedback.add_theme_color_override("font_color", Color("#15803d"))
			for cb in checkboxes:
				cb.disabled = true
			submit_btn.disabled = true
			ScormBridge.report_score(100.0, 100.0, true)
			_notify_completed(100.0)
		if block_key != "":
			ScormBridge.record_block_completion(block_key, 100.0)
		else:
			feedback.text = "Incorrect — try again."
			feedback.add_theme_color_override("font_color", Color("#b91c1c"))
	
	)
