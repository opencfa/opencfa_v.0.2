 ########################################################################## 
 #  window_align_right.gd                                                               # 
 ########################################################################## 
 #                         This file is part of:                          # 
 #                             Opencfa                                    # 
 #                        https://github.com/opencfa/opencfa              # 
 ########################################################################## 
 # Copyright (c) 2020-present OpenCFA contributors (see AUTHORS.md). # 
 # Copyright (c) 2020-2026 A.S.Sajith.                  # 
 # See license.md for details
  ########################################################################## 

extends Window
		
func _ready() -> void:
	align_to_right_screen_edge()
	pass # Replace with function body.

func align_to_right_screen_edge():
	# Get the screen the window is currently on
	var current_screen = DisplayServer.window_get_current_screen()
	var screen_size = DisplayServer.window_get_size( current_screen)
	
	# Get the usable screen rectangle (excludes taskbars)
	var screen_pos = DisplayServer.screen_get_position(current_screen)
	
	# Calculate the target X position
	var target_x = screen_pos.x + screen_size.x 
	# Apply the new position, keeping the current Y position
	position = Vector2i(target_x, position.y)
	

		
