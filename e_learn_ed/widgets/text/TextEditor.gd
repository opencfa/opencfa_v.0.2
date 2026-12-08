 ########################################################################## 
 #  TextEditor.gd                                                               # 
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

var text_edit: TextEdit

func _setup_widget() -> void:
	var vbox := VBoxContainer.new()
	add_child(vbox)

	vbox.add_child(_build_standard_header("Text Block (BBCode supported)"))

	text_edit = TextEdit.new()
	text_edit.placeholder_text = "Enter lesson text here (supports [b]bold[/b], [i]italic[/i], etc.)..."
	text_edit.custom_minimum_size = Vector2(0, 130)
	text_edit.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	vbox.add_child(text_edit)

func get_widget_data() -> Dictionary:
	return {
		"type": widget_type,
		"content": text_edit.text
	}

func set_widget_data(data: Dictionary) -> void:
	text_edit.text = data.get("content", "")
