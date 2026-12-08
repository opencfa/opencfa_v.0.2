 #  brushManager.gd                                                               # 
 ########################################################################## 
 #                         This file is part of:                          # 
 #                             Opencfa                                    # 
 #                        https://github.com/opencfa/opencfa              # 
 ########################################################################## 
 # Copyright (c) 2020-present OpenCFA contributors (see AUTHORS.md). # 
 # Copyright (c) 2020-2026 A.S.Sajith.                  # 
 # See license.md for details
  ########################################################################## 


extends Node2D

@export var base_brush_texture: CanvasTexture
@export var base_brush_material: ShaderMaterial
var brush_width: float 
@export var current_thickness: float = 3.0 # Increase this to make paint thicker
@export var colorpicker: ColorPickerButton 
@onready var colorpickerforlight: ColorPickerButton 
@onready var light: DirectionalLight2D
@onready var option : OptionButton

var _current_line: Line2D
var _is_drawing: bool = false
var move_light : bool = false

func _ready() -> void:
	
	brush_width = 60
	colorpicker = $"../../../../Window/Margin/Tabs/Painter/ColorPickerButton"
	colorpickerforlight = $"../../../../Window/Margin/Tabs/Painter/ColorPickerforLight"
	option = $"../../../../Window/Margin/Tabs/Painter/OptionButton"
	light= $DirectionalLight2D

	light.blend_mode =Light2D.BLEND_MODE_SUB
	colorpicker.color = Color(0.659, 0.411, 0.0, 1.0)
	colorpickerforlight.color = Color(0.647, 0.184, 0.914, 1.0)
	
	var co = colorpicker.get_picker()
	co.picker_shape = 1
func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_start_stroke(event.position)
		else:
			_end_stroke()
			
	elif event is InputEventMouseMotion and _is_drawing:
		_current_line.add_point(event.position)


func _start_stroke(pos: Vector2) -> void:
	_is_drawing = true
	_current_line = Line2D.new()
	
	# Critical Line2D Settings for UV mapping
	_current_line.width = brush_width
	_current_line.texture_mode = Line2D.LINE_TEXTURE_STRETCH
	_current_line.joint_mode = Line2D.LINE_JOINT_ROUND
	_current_line.begin_cap_mode = Line2D.LINE_CAP_ROUND
	
	var canvas_tex = CanvasTexture.new() 
	
	
	var normalmap = load("res://paint/vector-shape-circle-stamps-round-260nw-273559382_n_0.jpg")
	
	var diffusemap = load("res://paint/brush1/splash_long.png")
	
	var specularmap = load("res://paint/brush_round1_black_s_0.png")
	canvas_tex.diffuse_texture = diffusemap
	canvas_tex.normal_texture = normalmap
	canvas_tex.specular_texture = specularmap
	canvas_tex.specular_shininess = 1.0

	#canvas_tex.specular_color = Color.DARK_BLUE
	_current_line.texture = canvas_tex
	#_current_line.default_color = Color(0.70,.46,.16,1)
	_current_line.default_color = colorpicker.color
	
	#base_brush_texture = .diffuse_texture = diffusemap

	current_thickness = 3
	# Duplicate the material so we can alter thickness independently per stroke
	if base_brush_material:
		var mat = base_brush_material.duplicate()
		#var mat = load("res://brush1.tres")
		mat.set_shader_parameter("impasto_thickness", current_thickness)
		
		_current_line.material = mat
		
	add_child(_current_line)
	_current_line.add_point(pos)


func _end_stroke() -> void:
	_is_drawing = false
#For replay##########################
	#replay_array.append(_current_line)
	remove_child(_current_line)

	
##################################	
	
func create_material() ->CanvasTexture:
	var br_tex:CanvasTexture = CanvasTexture.new()
	#br_tex.diffuse_texture = load("res://brush1/brush_round1_d_0.png")

	return br_tex
	

func _on_lightenergy_value_changed(value: float) -> void:
		
	light.energy = value
	

func _on_option_button_item_selected(index: int) -> void:
	if option.text  == "Add":
		light.blend_mode = Light2D.BLEND_MODE_ADD
	elif option.text == "Subtract":
		light.blend_mode = Light2D.BLEND_MODE_SUB
	else:
		light.blend_mode = Light2D.BLEND_MODE_MIX


func _on_color_pickerfor_light_color_changed(color: Color) -> void:
	light.color = colorpickerforlight.color



func _on_brushsize_value_changed(value: float) -> void:
	brush_width = value
	
func _on_move_light_toggle_toggled(value: bool) -> void:
	move_light = value
	
	
