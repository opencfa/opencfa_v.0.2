 #  EditableStroke.gd                                                               # 
 ########################################################################## 
 #                         This file is part of:                          # 
 #                             Opencfa                                    # 
 #                        https://github.com/opencfa/opencfa              # 
 ########################################################################## 
 # Copyright (c) 2020-present OpenCFA contributors (see AUTHORS.md). # 
 # Copyright (c) 2020-2026 A.S.Sajith.                  # 
 # See license.md for details
  ########################################################################## 



### 3. EditableStroke.gd
### Do not attach to scene tree.

extends Line2D
class_name EditableStroke


var curve : Curve2D
var is_editing : bool = false
var is_selected : bool = false
var dragging_idx : int = -1
var handle_radius : float = 8.0


func _init():
	curve = Curve2D.new()
	texture_mode = Line2D.LINE_TEXTURE_TILE
	begin_cap_mode = Line2D.LINE_CAP_ROUND
	end_cap_mode = Line2D.LINE_CAP_ROUND
	joint_mode = Line2D.LINE_JOINT_ROUND
	texture_mode = Line2D.LINE_TEXTURE_STRETCH

func _ready():
	set_process_input(true)


func set_selected(selected: bool):
	is_selected = selected
	queue_redraw()


func add_smoothed_point(pos: Vector2):
	var point_count = curve.get_point_count()
	curve.add_point(pos)
	
	if point_count > 0:
		var prev_idx = point_count - 1
		var p0 = curve.get_point_position(max(0, prev_idx - 1))
		var p1 = curve.get_point_position(prev_idx)
		var p2 = pos
		
		var tangent = (p2 - p0).normalized()
		var distance = p1.distance_to(p2)
		
		curve.set_point_in(prev_idx, -tangent * (distance * 0.25))
		curve.set_point_out(prev_idx, tangent * (distance * 0.25))


	update_line_from_curve()


func update_line_from_curve():
	points = curve.get_baked_points()


func set_editing(editing: bool):
	is_editing = editing
	queue_redraw()


func _input(event):
	if not is_editing and not is_selected: return
	
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				var local_mouse = get_local_mouse_position()
				for i in range(curve.get_point_count()):
					if local_mouse.distance_to(curve.get_point_position(i)) < handle_radius:
						dragging_idx = i
						get_viewport().set_input_as_handled()
						break
			else:
				dragging_idx = -1
				
	elif event is InputEventMouseMotion and dragging_idx != -1:
		curve.set_point_position(dragging_idx, get_local_mouse_position())
		update_line_from_curve()
		queue_redraw()


func _draw():
	if not is_editing and not is_selected: return
	
	# Draw Bounding Box
	if points.size() > 0:
		var min_p = points[0]
		var max_p = points[0]
		for p in points:
			min_p.x = min(min_p.x, p.x)
			min_p.y = min(min_p.y, p.y)
			max_p.x = max(max_p.x, p.x)
			max_p.y = max(max_p.y, p.y)
		var pad = (width / 2.0) + 4.0
		var rect = Rect2(min_p.x - pad, min_p.y - pad, (max_p.x - min_p.x) + pad*2, (max_p.y - min_p.y) + pad*2)
		draw_rect(rect, Color.AQUA, false, 2.0)


	# Draw Handles
	if is_editing or is_selected:
		for i in range(curve.get_point_count()):
			draw_circle(curve.get_point_position(i), handle_radius, Color.MAGENTA)
