 #  media_node.gd                                                               # 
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


@onready var select_button: Button = $VBoxContainer/SelectMediaButton
@onready var path_label: Label = $VBoxContainer/FilePathLabel
@onready var preview_rect: TextureRect = $VBoxContainer/PreviewRect
@onready var file_dialog: FileDialog = $FileDialog


var current_file_path: String = ""


func _ready() -> void:
		# Enable one input port (left) and one output port (right)
	set_slot(0, true, 0, Color.AQUA, true, 0, Color.AQUA)
		
		# Connect UI signals
	select_button.pressed.connect(_on_select_button_pressed)
	file_dialog.file_selected.connect(_on_file_selected)
		
				# 1. Create a custom Close Button
	var close_btn = Button.new()
	close_btn.text = "×" # Multiplication sign makes a nice looking X
	close_btn.flat = true # Removes the background box so it looks like an icon
	close_btn.focus_mode = Control.FOCUS_NONE # Prevents the spacebar from triggering it
		
	   # 2. Add it to the GraphNode's built-in Title Bar container
	get_titlebar_hbox().add_child(close_btn)
		
		# 2. Add it to the GraphNode's built-in Title Bar container

		
		# 3. Connect it directly to the GraphEdit's mass-delete system
	close_btn.pressed.connect(func():
		var graph_edit = get_parent() as GraphEdit
		if graph_edit:
			var nodes_to_delete: Array[StringName] = [StringName(self.name)]
				# This perfectly emulates the user pressing the "Delete" key on this node,
				# triggering the wire-cleanup function we already wrote in editor_main.gd!
			graph_edit.delete_nodes_request.emit(nodes_to_delete)
	)


func _on_select_button_pressed() -> void:
		# Center and pop up the file dialog
	file_dialog.popup_centered(Vector2(600, 400))


func _on_file_selected(path: String) -> void:
	current_file_path = path
	path_label.text = path.get_file() # Show only the file name for clean UI
	_update_preview(path)


func _update_preview(path: String) -> void:
		# Dynamically load the image from the user's OS file system
	if FileAccess.file_exists(path):
		var image = Image.load_from_file(path)
		if image:
			var texture = ImageTexture.create_from_image(image)
			preview_rect.texture = texture
		else:
			path_label.text = "Error loading image"
			preview_rect.texture = null


# Called by the EditorMain script during the JSON save process
func get_node_data() -> Dictionary:
	return {
		"type": "MediaNode",
		"position": {"x": position_offset.x, "y": position_offset.y},
		"file_path": current_file_path
	}
	
func set_node_data(data: Dictionary) -> void:
	var path = data.get("file_path", "")
	if path != "":
		_on_file_selected(path)
