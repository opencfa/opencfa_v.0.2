 #  character_node.gd                                                               # 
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


@onready var file_dialog: FileDialog = $FileDialog
@onready var labels = {
	"base": $VBoxContainer/BaseLabel,
	"mouths": $VBoxContainer/MouthLabel,
	"audio": $VBoxContainer/AudioLabel,
	"rhubarb": $VBoxContainer/RhubarbLabel
}


var paths = {"base": "", "mouths": "", "audio": "", "rhubarb": ""}
var current_target: String = ""


func _ready() -> void:

		# Purple slots for character logic
	set_slot(0, true, 0, Color.PLUM, true, 0, Color.PLUM)
		
		# Connect buttons via lambda to pass the target key
	$VBoxContainer/BaseImageBtn.pressed.connect(func(): _open_dialog("base", FileDialog.FILE_MODE_OPEN_FILE))
	$VBoxContainer/MouthFolderBtn.pressed.connect(func(): _open_dialog("mouths", FileDialog.FILE_MODE_OPEN_DIR))
	$VBoxContainer/AudioBtn.pressed.connect(func(): _open_dialog("audio", FileDialog.FILE_MODE_OPEN_FILE))
	$VBoxContainer/RhubarbBtn.pressed.connect(func(): _open_dialog("rhubarb", FileDialog.FILE_MODE_OPEN_FILE))
		
	file_dialog.dir_selected.connect(_on_file_selected)
	file_dialog.file_selected.connect(_on_file_selected)
		
	var close_btn = Button.new()
	close_btn.text = "×" # Multiplication sign makes a nice looking X
	close_btn.flat = true # Removes the background box so it looks like an icon
	close_btn.focus_mode = Control.FOCUS_NONE # Prevents the spacebar from triggering it
			
			# 2. Add it to the GraphNode's built-in Title Bar container
	get_titlebar_hbox().add_child(close_btn)
			
			# 3. Connect it directly to the GraphEdit's mass-delete system
	
		# 3. Connect it directly to the GraphEdit's mass-delete system
	close_btn.pressed.connect(func():
		var graph_edit = get_parent() as GraphEdit
		if graph_edit:
			var nodes_to_delete: Array[StringName] = [StringName(self.name)]
						# This perfectly emulates the user pressing the "Delete" key on this node,
						# triggering the wire-cleanup function we already wrote in editor_main.gd!
			graph_edit.delete_nodes_request.emit(nodes_to_delete)
	)

func _open_dialog(target: String, mode: FileDialog.FileMode) -> void:
	current_target = target
	file_dialog.file_mode = mode
	file_dialog.clear_filters()
		
	if target == "audio": file_dialog.add_filter("*.wav, *.ogg; Audio")
	elif target == "rhubarb": file_dialog.add_filter("*.json; Rhubarb Data")
	elif target == "base": file_dialog.add_filter("*.png, *.jpg; Images")
		
	file_dialog.popup_centered(Vector2(600, 400))


func _on_file_selected(path: String) -> void:
	paths[current_target] = path
	labels[current_target].text = path.get_file() if current_target != "mouths" else path.get_base_dir()


func get_node_data() -> Dictionary:
	return {
		"type": "CharacterNode",
		"position": {"x": position_offset.x, "y": position_offset.y},
		"paths": paths
	}


func set_node_data(data: Dictionary) -> void:
	if data.has("paths"):
		paths = data["paths"]
		for key in paths.keys():
			if paths[key] != "":
				labels[key].text = paths[key].get_file()
