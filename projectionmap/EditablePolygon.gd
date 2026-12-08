 #  EditablePolygon.gd                                                               # 
 ########################################################################## 
 #                         This file is part of:                          # 
 #                             Opencfa                                    # 
 #                        https://github.com/opencfa/opencfa              # 
 ########################################################################## 
 # Copyright (c) 2020-present OpenCFA contributors (see AUTHORS.md). # 
 # Copyright (c) 2020-2026 A.S.Sajith.                  # 
 # See license.md for details
  ########################################################################## 


### 2. EditablePolygon.gd
#Do not attach this to the scene tree. It is instantiated by code.

extends Polygon2D
class_name EditablePolygon


var ur_manager : UndoRedo
var is_selected : bool = false
var dragging_idx : int = -1
var handle_radius : float = 10.0
var handle_color : Color = Color(1, 1, 0, 0.8)


var pre_drag_polygon : PackedVector2Array
var pre_drag_uv : PackedVector2Array


func _ready():
	set_process_input(true)
	
func set_selected(selected: bool):
	is_selected = selected
	queue_redraw()


func update_texture(new_texture: Texture2D):
	texture = new_texture
	if polygon.size() == 0 or texture == null: return
		
	var min_pos = polygon[0]
	var max_pos = polygon[0]
	for p in polygon:
		min_pos.x = min(min_pos.x, p.x)
		min_pos.y = min(min_pos.y, p.y)
		max_pos.x = max(max_pos.x, p.x)
		max_pos.y = max(max_pos.y, p.y)
		
	var shape_size = max_pos - min_pos
	var tex_size = texture.get_size()
	var new_uvs = PackedVector2Array()
	
	for p in polygon:
		var normalized_pos = (p - min_pos) / shape_size
		new_uvs.append(normalized_pos * tex_size)
	uv = new_uvs


func _input(event):
	if not is_selected: return
	
	if event is InputEventMouseButton:
		var local_mouse = get_local_mouse_position()
		
		# DELETE VERTEX (Right-Click)
		if event.button_index == MOUSE_BUTTON_RIGHT and event.pressed:
			for i in range(polygon.size()):
				if local_mouse.distance_to(polygon[i]) < handle_radius:
					if polygon.size() > 3:
						var new_poly = polygon.duplicate()
						var new_uv = uv.duplicate()
						new_poly.remove_at(i)
						if new_uv.size() > i: new_uv.remove_at(i)
						
						if ur_manager:
							ur_manager.create_action("Delete Vertex")
							ur_manager.add_do_property(self, "polygon", new_poly)
							ur_manager.add_do_property(self, "uv", new_uv)
							ur_manager.add_undo_property(self, "polygon", polygon)
							ur_manager.add_undo_property(self, "uv", uv)
							ur_manager.commit_action()
					return
					
		# ADD VERTEX (Shift + Left-Click)
		if event.button_index == MOUSE_BUTTON_LEFT and event.pressed and Input.is_key_pressed(KEY_SHIFT):
			var closest_edge_idx = -1
			var min_dist = 15.0
			for i in range(polygon.size()):
				var p1 = polygon[i]
				var p2 = polygon[(i + 1) % polygon.size()]
				var closest_point = Geometry2D.get_closest_point_to_segment(local_mouse, p1, p2)
				var dist = local_mouse.distance_to(closest_point)
				if dist < min_dist:
					min_dist = dist
					closest_edge_idx = i
			
			if closest_edge_idx != -1:
				var new_poly = polygon.duplicate()
				var new_uv = uv.duplicate()
				new_poly.insert(closest_edge_idx + 1, local_mouse)
				
				if new_uv.size() == polygon.size():
					var u1 = new_uv[closest_edge_idx]
					var u2 = new_uv[(closest_edge_idx + 1) % new_uv.size()]
					new_uv.insert(closest_edge_idx + 1, u1.lerp(u2, 0.5))
				
				if ur_manager:
					ur_manager.create_action("Add Vertex")
					ur_manager.add_do_property(self, "polygon", new_poly)
					ur_manager.add_do_property(self, "uv", new_uv)
					ur_manager.add_undo_property(self, "polygon", polygon)
					ur_manager.add_undo_property(self, "uv", uv)
					ur_manager.commit_action()
				return


		# DRAG VERTEX
		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed and not Input.is_key_pressed(KEY_SHIFT):
				pre_drag_polygon = polygon.duplicate()
				pre_drag_uv = uv.duplicate()
				
				for i in range(polygon.size()):
					if local_mouse.distance_to(polygon[i]) < handle_radius:
						dragging_idx = i
						get_viewport().set_input_as_handled()
						break
			elif not event.pressed and dragging_idx != -1:
				if ur_manager != null:
					ur_manager.create_action("Move Vertex")
					ur_manager.add_do_property(self, "polygon", polygon)
					ur_manager.add_do_property(self, "uv", uv)
					ur_manager.add_undo_property(self, "polygon", pre_drag_polygon)
					ur_manager.add_undo_property(self, "uv", pre_drag_uv)
					ur_manager.commit_action()
				dragging_idx = -1
				
	elif event is InputEventMouseMotion and dragging_idx != -1:
		var new_poly = polygon
		new_poly[dragging_idx] = get_local_mouse_position()
		polygon = new_poly
		queue_redraw()


func _draw():
	if not is_selected: return
	
	# Draw Bounding Box
	if polygon.size() > 0:
		var min_p = polygon[0]
		var max_p = polygon[0]
		for p in polygon:
			min_p.x = min(min_p.x, p.x)
			min_p.y = min(min_p.y, p.y)
			max_p.x = max(max_p.x, p.x)
			max_p.y = max(max_p.y, p.y)
		var pad = handle_radius + 4.0
		var rect = Rect2(min_p.x - pad, min_p.y - pad, (max_p.x - min_p.x) + pad*2, (max_p.y - min_p.y) + pad*2)
		draw_rect(rect, Color.AQUA, false, 2.0)


	# Draw Handles
	for point in polygon:
		draw_circle(point, handle_radius, handle_color)
