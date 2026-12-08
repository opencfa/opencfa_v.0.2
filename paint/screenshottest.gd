 #  screenshottest.gd                                                               # 
 ########################################################################## 
 #                         This file is part of:                          # 
 #                             Opencfa                                    # 
 #                        https://github.com/opencfa/opencfa              # 
 ########################################################################## 
 # Copyright (c) 2020-present OpenCFA contributors (see AUTHORS.md). # 
 # Copyright (c) 2020-2026 A.S.Sajith.                  # 
 # See license.md for details
  ########################################################################## 



extends Sprite2D


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	#save_webp(path: String, lossy: bool = false, quality: float = 0.75) 
	var img : Image = get_viewport().get_texture().get_image()
	img.save_png("user://test_capture.png")
	pass # Replace with function body.


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass
