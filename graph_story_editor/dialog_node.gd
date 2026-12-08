 # dialog_node.gd                                                               # 
 ########################################################################## 
 #                         This file is part of:                          # 
 #                             Opencfa                                    # 
 #                        https://github.com/opencfa/opencfa              # 
 ########################################################################## 
 # Copyright (c) 2020-present OpenCFA contributors (see AUTHORS.md). # 
 # Copyright (c) 2020-2026 A.S.Sajith.                  # 
 # See license.md for details
  ########################################################################## 



extends GraphNode


@onready var character_input: LineEdit = $VBoxContainer/LineEdit
@onready var dialog_input: TextEdit = $VBoxContainer/TextEdit


func _ready() -> void:
		# Setup visual slots (Input left, Output right)
	set_slot(0, true, 0, Color.WHITE, true, 0, Color.WHITE)
		# 1. Create a custom Close Button
	var close_btn = Button.new()
	close_btn.text = "×" # Multiplication sign makes a nice looking X
	close_btn.flat = true # Removes the background box so it looks like an icon
	close_btn.focus_mode = Control.FOCUS_NONE # Prevents the spacebar from triggering it
		
		# 2. Add it to the GraphNode's built-in Title Bar container
	get_titlebar_hbox().add_child(close_btn)
		
		# 3. Connect it directly to the GraphEdit's mass-delete system
	close_btn.pressed.connect(func():
		var graph_edit = get_parent() as GraphEdit
		if graph_edit:
			var nodes_to_delete: Array[StringName] = [StringName(self.name)]
						# This perfectly emulates the user pressing the "Delete" key on this node,
						# triggering the wire-cleanup function we already wrote in editor_main.gd!
			graph_edit.delete_nodes_request.emit(nodes_to_delete)
	)

# Called by the Editor during Save
func get_node_data() -> Dictionary:
	return {
		"type": "DialogNode",
		"position": {"x": position_offset.x, "y": position_offset.y},
		"character": character_input.text,
		"text": dialog_input.text
	}
	
func set_node_data(data: Dictionary) -> void:
	character_input.text = data.get("character", "")
	dialog_input.text = data.get("text", "")
