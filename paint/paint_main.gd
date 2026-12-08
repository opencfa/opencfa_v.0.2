########################################################################## 
 #  paint_main.gd                                                              # 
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
@onready var oil_brush: Node2D = $SubViewportContainer/SubViewport/Node2D
@onready var powder_brush:Node2D = $SubViewportContainer/SubViewport/PowderBrush
@onready var kudukka: Sprite2D = $SubViewportContainer/Kudukka
@onready var bg_color_rect = $"../BgClearRect"
@onready var bg_image_rect = $"../bgImage"
@onready var color_picker_btn = $"../Window/Margin/Tabs/Painter/BgColorPicker"
enum brush { OILBRUSH,POWDERBRUSH}
# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	
	oil_brush.hide()
	powder_brush.hide()
	kudukka.hide()
	bg_color_rect.hide()
	bg_image_rect.hide()
	
	pass # Replace with function body.


		
	
# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass


func _on_oil_brush_1_button_pressed() -> void:
	oil_brush.show()
	powder_brush.hide()
	kudukka.hide()


func _on_particle_brush_1_button_pressed() -> void:
	powder_brush.show()
	kudukka.position = get_local_mouse_position()
	kudukka.show()
	oil_brush.hide()
	


func _on_bg_color_button_toggled(toggled_on: bool) -> void:
	if toggled_on:
		bg_color_rect.show()
		bg_color_rect.modulate = color_picker_btn.color
	else:
		bg_color_rect.hide()
	pass # Replace with function body.

func _on_bg_image_button_pressed() -> void:
	$"../Window/Margin/Tabs/Painter/FileDialog".popup_centered()
	
	
func _on_file_dialog_file_selected(path: String) -> void:
	var img = Image.load_from_file(path)
	var tex = ImageTexture.create_from_image(img)
	bg_image_rect.texture =tex
	bg_image_rect.show()


func _on_bg_image_show_toggled(toggled_on: bool) -> void:
	if toggled_on:
		bg_image_rect.show()
	else:
		bg_image_rect.hide()
	pass # Replace with function body.



	
