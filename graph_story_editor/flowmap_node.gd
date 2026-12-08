 #  flowmap_node.gd                                                               # 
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


@onready var base_btn: Button = $VBoxContainer/BaseImageButton
@onready var base_label: Label = $VBoxContainer/BasePathLabel
@onready var flowmap_btn: Button = $VBoxContainer/FlowmapButton
@onready var flowmap_label: Label = $VBoxContainer/FlowmapPathLabel
@onready var strength_spin: SpinBox = $VBoxContainer/StrengthSpinBox
@onready var speed_spin: SpinBox = $VBoxContainer/SpeedSpinBox
@onready var file_dialog: FileDialog = $FileDialog


var base_path: String = ""
var flowmap_path: String = ""
var current_target: String = "" # Tracks which button opened the dialog


func _ready() -> void:
		set_slot(0, true, 0, Color.ORANGE, true, 0, Color.ORANGE)
		
		base_btn.pressed.connect(func(): _open_dialog("base"))
		flowmap_btn.pressed.connect(func(): _open_dialog("flowmap"))
		file_dialog.file_selected.connect(_on_file_selected)
		#########################################################
		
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

		
		
		
		
		#########################################################
		
		
		
		## Add the custom close button (from our previous Godot 4 setup)
		#var close_btn = Button.new()
		#close_btn.text = "×"
		#close_btn.flat = true
		#get_titlebar_hbox().add_child(close_btn)
		#close_btn.pressed.connect(func():
				#var ge = get_parent() as GraphEdit
				#if ge: ge.delete_nodes_request.emit([StringName(self.name)])
		#)


func _open_dialog(target: String) -> void:
		current_target = target
		file_dialog.popup_centered(Vector2(600, 400))


func _on_file_selected(path: String) -> void:
		if current_target == "base":
				base_path = path
				base_label.text = path.get_file()
		elif current_target == "flowmap":
				flowmap_path = path
				flowmap_label.text = path.get_file()


func get_node_data() -> Dictionary:
		return {
				"type": "FlowmapNode",
				"position": {"x": position_offset.x, "y": position_offset.y},
				"base_path": base_path,
				"flowmap_path": flowmap_path,
				"strength": strength_spin.value,
				"speed": speed_spin.value
		}


func set_node_data(data: Dictionary) -> void:
		base_path = data.get("base_path", "")
		flowmap_path = data.get("flowmap_path", "")
		base_label.text = base_path.get_file() if base_path != "" else "None"
		flowmap_label.text = flowmap_path.get_file() if flowmap_path != "" else "None"
		strength_spin.value = data.get("strength", 0.1)
		speed_spin.value = data.get("speed", 1.0)
