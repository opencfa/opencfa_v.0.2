
 #  graph_edit.gd                                                               # 
 ########################################################################## 
 #                         This file is part of:                          # 
 #                             Opencfa                                    # 
 #                        https://github.com/opencfa/opencfa              # 
 ########################################################################## 
 # Copyright (c) 2020-present OpenCFA contributors (see AUTHORS.md). # 
 # Copyright (c) 2020-2026 A.S.Sajith.                  # 
 # See license.md for details
  ########################################################################## 


extends GraphEdit


const NODE_SCENES = {
	"DialogNode": preload("res://graph_story_editor/Editor/nodes/dialog_node.tscn"),
	"MediaNode": preload("res://graph_story_editor/Editor/nodes/media_node.tscn"),
	"ShaderEffectNode": preload("res://graph_story_editor/Editor/nodes/shader_node.tscn")
}


func _can_drop_data(at_position: Vector2, data: Variant) -> bool:
	return typeof(data) == TYPE_DICTIONARY and data.has("type") and data["type"] == "graph_node"


func _drop_data(at_position: Vector2, data: Variant) -> void:
	var node_scene = NODE_SCENES.get(data["node_type"])
	if not node_scene: return
	
	var new_node = node_scene.instantiate() as GraphNode
	add_child(new_node)
	
	# Convert screen drop position to GraphEdit canvas position
	var canvas_position = (at_position + scroll_offset) / zoom
	new_node.position_offset = canvas_position
