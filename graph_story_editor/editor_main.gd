########################################################################## 
 #  editor_main.gd                                                              # 
 ########################################################################## 
 #                         This file is part of:                          # 
 #                             Opencfa                                    # 
 #                        https://github.com/opencfa/opencfa              # 
 ########################################################################## 
 # Copyright (c) 2020-present OpenCFA contributors (see AUTHORS.md). # 
 # Copyright (c) 2020-2026 A.S.Sajith.                  # 
 # See license.md for details
  ########################################################################## 


extends Control

@onready var graph_edit: GraphEdit = $HBoxContainer/GraphEdit
@onready var preview_button: Button = $HBoxContainer/PanelContainer/VBoxContainer/PreviewButton

@onready var preview_window: Window = $PreviewWindow
@onready var save_button = $HBoxContainer/PanelContainer/VBoxContainer/SaveButton
@onready var load_button = $HBoxContainer/PanelContainer/VBoxContainer/LoadButton
const NODE_PREFABS = {
	"DialogNode": preload("res://graph_story_editor/Editor/nodes/dialog_node.tscn"),
	"MediaNode": preload("res://graph_story_editor/Editor/nodes/media_node.tscn"),
	"ShaderNode": preload("res://graph_story_editor/Editor/nodes/shader_node.tscn"),
	"FlowmapNode": preload("res://graph_story_editor/Editor/nodes/flowmap_node.tscn"),
	"CharacterNode": preload("res://graph_story_editor/Editor/nodes/character_node.tscn"),
	"CompositeStage": preload("res://graph_story_editor/Editor/nodes/stage_node.tscn"),
	"stageNode":preload("res://graph_story_editor/Editor/nodes/stage_node.tscn")
	}
	
	
const VIEWER_SCENE = preload("res://graph_story_editor/Viewer/viewer_main.tscn")
var viewer_instance: Control

	
func _ready() -> void:
		# Enable drop on the GraphEdit
		#graph_edit.set_drop_data_fw.bind(Callable(self, "_can_drop"), Callable(self, "_drop"))
		#graph_edit.connection_request.connect(_on_connection_request)
	graph_edit.set_drag_forwarding(Callable(),_can_drop,_drop)
	graph_edit.connection_request.connect(_on_connection_request)
	# Add this line to handle the Delete key:
	graph_edit.delete_nodes_request.connect(_on_delete_nodes_request)
	# Add this line to listen for drag-to-disconnect events
	graph_edit.disconnection_request.connect(_on_disconnection_request)
	
			# Connect UI buttons
	preview_button.pressed.connect(_on_preview_pressed)
	preview_window.close_requested.connect(preview_window.hide)
	
	save_button.pressed.connect(_on_save_pressed)
	load_button.pressed.connect(_on_load_pressed)
	
	
	
func _can_drop(at_position: Vector2, data: Variant) -> bool:
	return typeof(data) == TYPE_DICTIONARY and data.get("type") == "graph_node"


func _drop(at_position: Vector2, data: Variant) -> void:
	var prefab = NODE_PREFABS.get(data["id"])
	if not prefab: return
		
	var new_node = prefab.instantiate() as GraphNode
	graph_edit.add_child(new_node)
		
		# Convert screen space to GraphEdit canvas space
	var local_pos = graph_edit.get_local_mouse_position()
	new_node.position_offset = (local_pos + graph_edit.scroll_offset) / graph_edit.zoom
	new_node.name = data["id"] + "_" + str(Time.get_ticks_msec())

		# Route the individual node's close button to the mass-delete function
	#new_node.close_request.connect(func(): _on_delete_nodes_request([new_node.name]))
	

func _on_connection_request(from_node: StringName, from_port: int, to_node: StringName, to_port: int) -> void:
	graph_edit.connect_node(from_node, from_port, to_node, to_port)


func save_project(path: String = "user://story.json") -> void:
	var data = {"nodes": {}, "connections": graph_edit.get_connection_list()}
		
	for child in graph_edit.get_children():
		if child is GraphNode and child.has_method("get_node_data"):
			data["nodes"][child.name] = child.get_node_data()
						
	var file = FileAccess.open(path, FileAccess.WRITE)
	file.store_string(JSON.stringify(data, "\t"))
	
func _on_delete_nodes_request(nodes: Array[StringName]) -> void:
	for node_name in nodes:
		var node = graph_edit.get_node_or_null(NodePath(node_name))
		if node:
						# 1. Clean up all wires connected to this node
			for conn in graph_edit.get_connection_list():
				if conn["from_node"] == node_name or conn["to_node"] == node_name:
					graph_edit.disconnect_node(conn["from_node"], conn["from_port"], conn["to_node"], conn["to_port"])
						
						# 2. Destroy the node
			node.queue_free()

func _on_disconnection_request(from_node: StringName, from_port: int, to_node: StringName, to_port: int) -> void:
	graph_edit.disconnect_node(from_node, from_port, to_node, to_port)
	

# Helper function to grab current graph state without saving to disk
#func get_serialized_graph() -> Dictionary:
	#var data = {"nodes": {}, "connections": graph_edit.get_connection_list()}
		#
	#for child in graph_edit.get_children():
		#if child is GraphNode and child.has_method("get_node_data"):
			#data["nodes"][child.name] = child.get_node_data()
	#return data
func get_serialized_graph() -> Dictionary:
	var data = {"nodes": {}, "connections": graph_edit.get_connection_list()}
	for child in graph_edit.get_children():
		if child is GraphNode and child.has_method("get_node_data"):
			data["nodes"][child.name] = child.get_node_data()
	return data


func _on_preview_pressed() -> void:
	
	
	var current_data = get_serialized_graph()
	
	###############################################################
	
		 # 1. THE GENERIC CLEANUP: Destroy the old viewer completely
		#If we use this , we can delete the reset_view in viewver_main.gd
		#function completely. Remove it also from load_data and load_story functions.
		# If we prefer to use it, keep adding node data to be cleared inside the function
		#as we create new node types.
		####################
		#Calling  queue_free seems to have a problem.
		#We have go to preview twice to have the Next button again.
		# So reverting to use reset_view
		###################To use uncomment the following two lines.
	#if is_instance_valid(viewer_instance):
		#viewer_instance.queue_free()

	###############################################################
		
		# Instantiate the viewer if it doesn't exist yet
	if not viewer_instance:
		viewer_instance = VIEWER_SCENE.instantiate()
				# Ensure it takes up the full Window
		viewer_instance.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		preview_window.add_child(viewer_instance)
		
		# Show the window and push the fresh data to the Viewer engine
	preview_window.popup_centered()
	viewer_instance.load_from_data(current_data)

func _on_save_pressed() -> void:
	var data = get_serialized_graph()
	var file = FileAccess.open("user://story.json", FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(data, "\t"))
		print("Project saved to user://story.json")


func _on_load_pressed() -> void:
	var file = FileAccess.open("user://story.json", FileAccess.READ)
	if not file:
		print("No save file found!")
		return
				
	var data = JSON.parse_string(file.get_as_text())
	if not data: return
		
		# 1. Clear existing graph
	graph_edit.clear_connections()
	for child in graph_edit.get_children():
		if child is GraphNode:
			child.queue_free()
						
		# 2. Wait one frame for queue_free to finish clearing the old nodes
	await get_tree().process_frame
		
		# 3. Rebuild Nodes
	for node_name in data["nodes"]:
		var node_info = data["nodes"][node_name]
		var prefab = NODE_PREFABS.get(node_info["type"])
		if prefab:
			var new_node = prefab.instantiate() as GraphNode
			new_node.name = StringName(node_name) # Ensure name matches exactly for connections
			graph_edit.add_child(new_node)
						
						# Restore position and custom Close button logic
			new_node.position_offset = Vector2(node_info["position"]["x"], node_info["position"]["y"])
			#new_node.close_request.connect(func(): _on_delete_nodes_request([new_node.name]))
						
						# Restore UI data (Text, Media paths)
			if new_node.has_method("set_node_data"):
				new_node.set_node_data(node_info)
								
		# 4. Rebuild Connections
	for conn in data["connections"]:
		graph_edit.connect_node(conn["from_node"], conn["from_port"], conn["to_node"], conn["to_port"])
	print("Project loaded!")
