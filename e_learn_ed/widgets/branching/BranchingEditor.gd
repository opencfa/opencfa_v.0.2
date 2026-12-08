 ########################################################################## 
 #  BranchingEditor.gd                                                               # 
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

var prompt_input: LineEdit
var hide_next_check: CheckBox
var choices_container: VBoxContainer
var _available_pages: Array[Dictionary] = [] # [{ "id": String, "title": String }]

func _setup_widget() -> void:
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 8)
	add_child(vbox)

	vbox.add_child(_build_standard_header("Branching Decision / Scenario Path"))

	prompt_input = LineEdit.new()
	prompt_input.placeholder_text = "Decision prompt (e.g. Where would you like to go next?)..."
	vbox.add_child(prompt_input)

	hide_next_check = CheckBox.new()
	hide_next_check.text = "Require learner to pick a branch (locks linear Next button)"
	hide_next_check.button_pressed = true
	hide_next_check.toggled.connect(func(pressed: bool):
		if _required_check:
			_required_check.button_pressed = pressed
	)
	vbox.add_child(hide_next_check)

	choices_container = VBoxContainer.new()
	choices_container.add_theme_constant_override("separation", 6)
	vbox.add_child(choices_container)

	var btn_add := Button.new()
	btn_add.text = "+ Add Branch Option"
	btn_add.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	btn_add.pressed.connect(func(): _add_choice_row("", ""))
	vbox.add_child(btn_add)

func set_available_pages(pages: Array[Dictionary]) -> void:
	_available_pages = pages
	# Refresh existing dropdowns if data was already loaded
	for row in choices_container.get_children():
		var opt_btn: OptionButton = row.get_meta("target_select")
		var saved_id: String = row.get_meta("selected_id", "")
		_populate_page_dropdown(opt_btn, saved_id)

func _add_choice_row(label_text: String, target_page_id: String) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)

	var lbl_edit := LineEdit.new()
	lbl_edit.text = label_text
	lbl_edit.placeholder_text = "Button label (e.g. Review Basics)..."
	lbl_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	var arrow_lbl := Label.new()
	arrow_lbl.text = "→ Jump to:"

	var target_select := OptionButton.new()
	target_select.custom_minimum_size = Vector2(220, 0)
	_populate_page_dropdown(target_select, target_page_id)

	var del_btn := Button.new()
	del_btn.text = "✕"
	del_btn.pressed.connect(func(): row.queue_free())

	row.add_child(lbl_edit)
	row.add_child(arrow_lbl)
	row.add_child(target_select)
	row.add_child(del_btn)

	row.set_meta("label_edit", lbl_edit)
	row.set_meta("target_select", target_select)
	row.set_meta("selected_id", target_page_id)
	choices_container.add_child(row)

func _populate_page_dropdown(opt_btn: OptionButton, selected_page_id: String) -> void:
	opt_btn.clear()
	opt_btn.add_item("-- Select Target Page --", 0)
	opt_btn.set_item_metadata(0, "")

	var select_idx := 0
	for i in range(_available_pages.size()):
		var p: Dictionary = _available_pages[i]
		var item_idx := i + 1
		opt_btn.add_item(p["title"], item_idx)
		opt_btn.set_item_metadata(item_idx, p["id"])
		if p["id"] == selected_page_id:
			select_idx = item_idx

	opt_btn.select(select_idx)

func get_widget_data() -> Dictionary:
	var choices: Array[Dictionary] = []
	for row in choices_container.get_children():
		if row.is_queued_for_deletion():
			continue
		var lbl_edit: LineEdit = row.get_meta("label_edit")
		var target_select: OptionButton = row.get_meta("target_select")
		var target_id: String = str(target_select.get_selected_metadata())
		choices.append({
			"label": lbl_edit.text,
			"target_page_id": target_id
		})

	return {
		"type": widget_type,
		"prompt": prompt_input.text,
		"choices": choices
	}

func set_widget_data(data: Dictionary) -> void:
	for child in choices_container.get_children():
		child.queue_free()

	prompt_input.text = data.get("prompt", "")
	hide_next_check.button_pressed = data.get("required", false)

	for ch in data.get("choices", []):
		_add_choice_row(ch.get("label", ""), ch.get("target_page_id", ""))
