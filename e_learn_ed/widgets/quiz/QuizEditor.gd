 ########################################################################## 
 #  QuizEditor.gd                                                               # 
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

var question_input: LineEdit
var options_container: VBoxContainer

func _setup_widget() -> void:
	var vbox := VBoxContainer.new()
	add_child(vbox)

	vbox.add_child(_build_standard_header("Multiple-Choice Quiz"))

	question_input = LineEdit.new()
	question_input.placeholder_text = "Enter quiz question..."
	vbox.add_child(question_input)

	options_container = VBoxContainer.new()
	vbox.add_child(options_container)

	var btn_add_opt := Button.new()
	btn_add_opt.text = "+ Add Answer Option"
	btn_add_opt.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	btn_add_opt.pressed.connect(func(): _add_option_row("", false))
	vbox.add_child(btn_add_opt)

	# Start with two default rows
	_add_option_row("", true)
	_add_option_row("", false)

func _add_option_row(text: String, is_correct: bool) -> void:
	var row := HBoxContainer.new()

	var cb := CheckBox.new()
	cb.button_pressed = is_correct
	cb.tooltip_text = "Mark as correct answer"

	var edit := LineEdit.new()
	edit.text = text
	edit.placeholder_text = "Option text..."
	edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	var del := Button.new()
	del.text = "-"
	del.pressed.connect(func(): row.queue_free())

	row.add_child(cb)
	row.add_child(edit)
	row.add_child(del)
	options_container.add_child(row)

func get_widget_data() -> Dictionary:
	var opts: Array[Dictionary] = []
	for row in options_container.get_children():
		if row.is_queued_for_deletion():
			continue
		var cb := row.get_child(0) as CheckBox
		var edit := row.get_child(1) as LineEdit
		opts.append({
			"text": edit.text,
			"is_correct": cb.button_pressed
		})
	return {
		"type": widget_type,
		"question": question_input.text,
		"options": opts
	}

func set_widget_data(data: Dictionary) -> void:
	for child in options_container.get_children():
		child.queue_free()
	question_input.text = data.get("question", "")
	for opt in data.get("options", []):
		_add_option_row(opt.get("text", ""), opt.get("is_correct", false))
