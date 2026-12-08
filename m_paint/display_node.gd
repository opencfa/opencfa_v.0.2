 #  display_node.gd                                                               # 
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

#Utility function to offset mouse position because we have 
#ToDo: Let user decide the stretch mode of Display Image
func _get_texture_mouse_position() -> Vector2:
	var local_pos = get_local_mouse_position()
	
	#if stretch_mode == TextureRect.STRETCH_KEEP_CENTERED and texture:
	if texture:
		var empty_space = size - texture.get_size()
		var visual_offset = empty_space/2.0
		return local_pos - visual_offset
			
	return local_pos
