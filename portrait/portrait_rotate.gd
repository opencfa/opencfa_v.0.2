 #  portrait_rotate.gd                                                               # 
 ########################################################################## 
 #                         This file is part of:                          # 
 #                             Opencfa                                    # 
 #                        https://github.com/opencfa/opencfa              # 
 ########################################################################## 
 # Copyright (c) 2020-present OpenCFA contributors (see AUTHORS.md). # 
 # Copyright (c) 2020-2026 A.S.Sajith.                  # 
 # See license.md for details
  ########################################################################## 



extends MeshInstance3D

var rotate_left: bool
var rotate_right: bool
# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	pass # Replace with function body.


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	if rotate_left:
		rotation.y +=0.01
	if rotate_right:
		rotation.y -=0.01
	pass
	
func _unhandled_input(event: InputEvent) -> void:
	# --- Camera Controls ---
	if event is InputEventMouseButton :
		
	
		if event.button_index == MOUSE_BUTTON_LEFT:
			if rotate_left == true:
				rotate_left = false
			else:
				rotate_left = true
			rotate_right = false
		if event.button_index == MOUSE_BUTTON_RIGHT :
			if rotate_right == true:
				rotate_right = false
			else:
				rotate_right = true
			rotate_left = false

			
	
