 #  stage_node.gd                                                               # 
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
@onready var bg_label: Label = $ScrollContainer/MainVBox/BgLabel
@onready var char_list: VBoxContainer = $ScrollContainer/MainVBox/CharacterList


var bg_path: String = ""
var current_target_dict: Dictionary = {}
var current_target_key: String = ""
var current_label_ref: Label = null


func _ready() -> void:
		set_slot(0, true, 0, Color.GOLD, true, 0, Color.GOLD)
		
		# Background Button
		$ScrollContainer/MainVBox/BgButton.pressed.connect(func():
				current_target_key = "bg"
				current_label_ref = bg_label
				file_dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
				file_dialog.clear_filters()
				file_dialog.add_filter("*.png, *.jpg; Images")
				file_dialog.popup_centered(Vector2(600, 400))
		)
		
		# FIX: Explicitly pass an empty dictionary via lambda so Godot doesn't get confused
		$ScrollContainer/MainVBox/AddCharButton.pressed.connect(func(): _add_character_slot({}))
		
		file_dialog.file_selected.connect(_on_file_selected)
		file_dialog.dir_selected.connect(_on_file_selected)
		
		var close_btn = Button.new()
		close_btn.text = "×"
		close_btn.flat = true
		get_titlebar_hbox().add_child(close_btn)
		close_btn.pressed.connect(func():
				var ge = get_parent() as GraphEdit
				if ge: ge.delete_nodes_request.emit([StringName(self.name)])
		)


func _add_character_slot(data: Dictionary) -> void:
		var slot_panel = PanelContainer.new()
		var vbox = VBoxContainer.new()
		slot_panel.add_child(vbox)
		
		# Character Dictionary Data (Safely grab data or default to empty strings)
		var char_data = {
				"base": data.get("base", ""),
				"mouths": data.get("mouths", ""),
				"audio": data.get("audio", ""),
				"rhubarb": data.get("rhubarb", ""),
				"position": data.get("position", "Center")
		}
		slot_panel.set_meta("char_data", char_data) 
		
		# Header & Delete Button
		var header = HBoxContainer.new()
		var title = Label.new()
		title.text = "Character Slot"
		title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var del_btn = Button.new()
		del_btn.text = "Remove"
		del_btn.pressed.connect(func(): slot_panel.queue_free())
		header.add_child(title)
		header.add_child(del_btn)
		vbox.add_child(header)
		
		# Position Dropdown
		var pos_dropdown = OptionButton.new()
		pos_dropdown.add_item("Left")
		pos_dropdown.add_item("Center")
		pos_dropdown.add_item("Right")
		
		# FIX: Safely find the dropdown index, defaulting to Center if something goes wrong
		var valid_positions = ["Left", "Center", "Right"]
		var pos_idx = valid_positions.find(char_data["position"])
		if pos_idx == -1: pos_idx = 1 # Center
		pos_dropdown.select(pos_idx)
		pos_dropdown.item_selected.connect(func(idx): char_data["position"] = pos_dropdown.get_item_text(idx))
		vbox.add_child(pos_dropdown)
		
		# Inline Helper for Character File Buttons
		var add_file_btn = func(btn_text: String, key: String, mode: int, filter: String):
				var btn = Button.new()
				var lbl = Label.new()
				btn.text = btn_text
				lbl.text = char_data[key].get_file() if char_data[key] != "" else "None"
				btn.pressed.connect(func():
						current_target_dict = char_data
						current_target_key = key
						current_label_ref = lbl
						file_dialog.file_mode = mode
						file_dialog.clear_filters()
						if filter != "": file_dialog.add_filter(filter)
						file_dialog.popup_centered(Vector2(600, 400))
				)
				vbox.add_child(btn)
				vbox.add_child(lbl)
				
		add_file_btn.call("Base Pose", "base", FileDialog.FILE_MODE_OPEN_FILE, "*.png, *.jpg; Images")
		add_file_btn.call("Mouths Folder", "mouths", FileDialog.FILE_MODE_OPEN_DIR, "")
		add_file_btn.call("Audio", "audio", FileDialog.FILE_MODE_OPEN_FILE, "*.wav, *.ogg; Audio")
		add_file_btn.call("Rhubarb JSON", "rhubarb", FileDialog.FILE_MODE_OPEN_FILE, "*.json; Data")
		
		char_list.add_child(slot_panel)


# Unified Dialog Handler
func _on_file_selected(path: String) -> void:
		if current_target_key == "bg":
				bg_path = path
		else:
				current_target_dict[current_target_key] = path
				
		if current_label_ref:
				current_label_ref.text = path.get_file() if current_target_key != "mouths" else path.get_base_dir()


# Serialization
func get_node_data() -> Dictionary:
		var characters = []
		for child in char_list.get_children():
				if child.has_meta("char_data"):
						characters.append(child.get_meta("char_data"))
						
		var node_data = {
				"type": "StageNode",
				"position": {"x": position_offset.x, "y": position_offset.y},
				"bg_path": bg_path,
				"characters": characters
		}
		
		# Print to console so we can verify the data is bundling correctly!
		print("Saving StageNode: ", node_data)
		return node_data


func set_node_data(data: Dictionary) -> void:
		bg_path = data.get("bg_path", "")
		bg_label.text = bg_path.get_file() if bg_path != "" else "None"
		
		for char_data in data.get("characters", []):
				# We must pass the untyped dictionary straight into the slot builder
				_add_character_slot(char_data)







#extends GraphNode
#
#
#@onready var file_dialog: FileDialog = $FileDialog
#@onready var bg_label: Label = $ScrollContainer/MainVBox/BgLabel
#@onready var char_list: VBoxContainer = $ScrollContainer/MainVBox/CharacterList
#
#
#var bg_path: String = ""
#var current_target_dict: Dictionary = {}
#var current_target_key: String = ""
#var current_label_ref: Label = null
#
#
#func _ready() -> void:
		#set_slot(0, true, 0, Color.GOLD, true, 0, Color.GOLD)
		#
		## 1. Background Button Setup (Completely separated from Dictionaries)
		#$ScrollContainer/MainVBox/BgButton.pressed.connect(func():
				#current_target_key = "bg"
				#current_label_ref = bg_label
				#file_dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
				#file_dialog.clear_filters()
				#file_dialog.add_filter("*.png, *.jpg; Images")
				#file_dialog.popup_centered(Vector2(600, 400))
		#)
		#
		#$ScrollContainer/MainVBox/AddCharButton.pressed.connect(_add_character_slot)
		#file_dialog.file_selected.connect(_on_file_selected)
		#file_dialog.dir_selected.connect(_on_file_selected)
		#
		#var close_btn = Button.new()
		#close_btn.text = "×"
		#close_btn.flat = true
		#get_titlebar_hbox().add_child(close_btn)
	#
		## 3. Connect it directly to the GraphEdit's mass-delete system
	#
		## 3. Connect it directly to the GraphEdit's mass-delete system
		#close_btn.pressed.connect(func():
			#var graph_edit = get_parent() as GraphEdit
			#if graph_edit:
				#var nodes_to_delete: Array[StringName] = [StringName(self.name)]
							## This perfectly emulates the user pressing the "Delete" key on this node,
							## triggering the wire-cleanup function we already wrote in editor_main.gd!
				#graph_edit.delete_nodes_request.emit(nodes_to_delete)
		#)
#
#func _add_character_slot(data: Dictionary = {}) -> void:
		#var slot_panel = PanelContainer.new()
		#var vbox = VBoxContainer.new()
		#slot_panel.add_child(vbox)
		#
		## Character Dictionary Data
		#var char_data = {
				#"base": data.get("base", ""),
				#"mouths": data.get("mouths", ""),
				#"audio": data.get("audio", ""),
				#"rhubarb": data.get("rhubarb", ""),
				#"position": data.get("position", "Center")
		#}
		#slot_panel.set_meta("char_data", char_data) 
		#
		## Header & Delete Button
		#var header = HBoxContainer.new()
		#var title = Label.new()
		#title.text = "Character Slot"
		#title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		#var del_btn = Button.new()
		#del_btn.text = "Remove"
		#del_btn.pressed.connect(func(): slot_panel.queue_free())
		#header.add_child(title)
		#header.add_child(del_btn)
		#vbox.add_child(header)
		#
		## Position Dropdown
		#var pos_dropdown = OptionButton.new()
		#pos_dropdown.add_item("Left")
		#pos_dropdown.add_item("Center")
		#pos_dropdown.add_item("Right")
		#pos_dropdown.select(["Left", "Center", "Right"].find(char_data["position"]))
		#pos_dropdown.item_selected.connect(func(idx): char_data["position"] = pos_dropdown.get_item_text(idx))
		#vbox.add_child(pos_dropdown)
		#
		## Inline Helper for Character File Buttons
		#var add_file_btn = func(btn_text: String, key: String, mode: int, filter: String):
				#var btn = Button.new()
				#var lbl = Label.new()
				#btn.text = btn_text
				#lbl.text = char_data[key].get_file() if char_data[key] != "" else "None"
				#btn.pressed.connect(func():
						#current_target_dict = char_data
						#current_target_key = key
						#current_label_ref = lbl
						#file_dialog.file_mode = mode
						#file_dialog.clear_filters()
						#if filter != "": file_dialog.add_filter(filter)
						#file_dialog.popup_centered(Vector2(600, 400))
				#)
				#vbox.add_child(btn)
				#vbox.add_child(lbl)
				#
		#add_file_btn.call("Base Pose", "base", FileDialog.FILE_MODE_OPEN_FILE, "*.png, *.jpg; Images")
		#add_file_btn.call("Mouths Folder", "mouths", FileDialog.FILE_MODE_OPEN_DIR, "")
		#add_file_btn.call("Audio", "audio", FileDialog.FILE_MODE_OPEN_FILE, "*.wav, *.ogg; Audio")
		#add_file_btn.call("Rhubarb JSON", "rhubarb", FileDialog.FILE_MODE_OPEN_FILE, "*.json; Data")
		#
		#char_list.add_child(slot_panel)
#
#
## Unified Dialog Handler
#func _on_file_selected(path: String) -> void:
		#if current_target_key == "bg":
				#bg_path = path
		#else:
				#current_target_dict[current_target_key] = path
				#
		#if current_label_ref:
				#current_label_ref.text = path.get_file() if current_target_key != "mouths" else path.get_base_dir()
#
#
## Serialization
#func get_node_data() -> Dictionary:
		#var characters = []
		#for child in char_list.get_children():
				#if child.has_meta("char_data"):
						#characters.append(child.get_meta("char_data"))
						#
		#return {
				#"type": "StageNode",
				#"position": {"x": position_offset.x, "y": position_offset.y},
				#"bg_path": bg_path,
				#"characters": characters
		#}
#
#
#func set_node_data(data: Dictionary) -> void:
		#bg_path = data.get("bg_path", "")
		#bg_label.text = bg_path.get_file() if bg_path != "" else "None"
		#
		#for char_data in data.get("characters", []):
				#_add_character_slot(char_data)
