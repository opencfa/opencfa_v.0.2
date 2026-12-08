 #  drag_source.gd                                                               # 
 ########################################################################## 
 #                         This file is part of:                          # 
 #                             Opencfa                                    # 
 #                        https://github.com/opencfa/opencfa              # 
 ########################################################################## 
 # Copyright (c) 2020-present OpenCFA contributors (see AUTHORS.md). # 
 # Copyright (c) 2020-2026 A.S.Sajith.                  # 
 # See license.md for details
  ########################################################################## 


extends TextureRect
class_name DragSource


@export var node_type: String = "NodeName"#"DialogNode"#"ShaderNode"


func _get_drag_data(at_position: Vector2) -> Variant:
		var preview = Label.new()
		preview.text = "Placing: " + node_type
		set_drag_preview(preview)
		return {"type": "graph_node", "id": node_type}
