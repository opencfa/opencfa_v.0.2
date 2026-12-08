########################################################################## 
 #  PaintCanvas.gd                                                              # 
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


var ur_manager : UndoRedo
var is_drawing_mode : bool = false
var is_editing_strokes : bool = false
var is_eraser_mode : bool = false
var is_pen_down : bool = false


var current_stroke : EditableStroke
var brush_color : Color = Color.WHITE
var brush_texture : Texture2D = null
var brush_thickness : float = 15.0


var drag_threshold : float = 15.0 
var last_mouse_pos : Vector2


func _ready():
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func toggle_draw_mode(enabled: bool):
	is_drawing_mode = enabled
	is_editing_strokes = false
	is_eraser_mode = false
	_update_children_edit_mode()
	mouse_filter = Control.MOUSE_FILTER_STOP if is_drawing_mode else Control.MOUSE_FILTER_IGNORE


func toggle_eraser_mode(enabled: bool):
	is_eraser_mode = enabled
	is_drawing_mode = false
	is_editing_strokes = false
	_update_children_edit_mode()
	mouse_filter = Control.MOUSE_FILTER_STOP if is_eraser_mode else Control.MOUSE_FILTER_IGNORE


func toggle_edit_strokes(enabled: bool):
	is_editing_strokes = enabled
	is_drawing_mode = false
	is_eraser_mode = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE 
	_update_children_edit_mode()


func _update_children_edit_mode():
	for child in get_children():
		if child is EditableStroke:
			child.set_editing(is_editing_strokes)


func _gui_input(event):
	if is_eraser_mode and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		var local_mouse = get_local_mouse_position()
		for stroke in get_children():
			if stroke is EditableStroke:
				for pt in stroke.points:
					if local_mouse.distance_to(pt) < stroke.width + 10.0:
						if ur_manager:
							ur_manager.create_action("Erase Stroke")
							ur_manager.add_do_method(self.remove_child.bind(stroke))
							ur_manager.add_undo_method(self.add_child.bind(stroke))
							ur_manager.commit_action()
						break
		return


	if not is_drawing_mode: return
	
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			is_pen_down = true
			last_mouse_pos = get_local_mouse_position()
			
			current_stroke = EditableStroke.new()
			current_stroke.default_color = brush_color
			current_stroke.width = brush_thickness
			current_stroke.texture = brush_texture
			add_child(current_stroke)
			
			current_stroke.add_smoothed_point(last_mouse_pos)
		else:
			is_pen_down = false
			if ur_manager and current_stroke and current_stroke.points.size() > 1:
				ur_manager.create_action("Draw Stroke")
				ur_manager.add_do_reference(current_stroke) 
				ur_manager.add_undo_method(self.remove_child.bind(current_stroke))
				ur_manager.commit_action(false) 


	elif event is InputEventMouseMotion and is_pen_down:
		var current_pos = get_local_mouse_position()
		if current_pos.distance_to(last_mouse_pos) > drag_threshold:
			current_stroke.add_smoothed_point(current_pos)
			last_mouse_pos = current_pos
