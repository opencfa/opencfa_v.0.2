 ########################################################################## 
 #  poly_main.gd                                                               # 
 ########################################################################## 
 #                         This file is part of:                          # 
 #                             Opencfa                                    # 
 #                        https://github.com/opencfa/opencfa             # 
 ########################################################################## 
 # Copyright (c) 2020-present OpenCFA contributors (see AUTHORS.md). # 
 # Copyright (c) 2020-2026 A.S.Sajith.                  # 
 # See license.md for details
  ########################################################################## 


extends Node2D


@onready var bg_texture = $BackgroundLayer/BGTexture
@onready var mapping_container = $MappingContainer
@onready var paint_canvas = $ForegroundLayer/PaintCanvas


# UI Elements
#$"../../Window/Margin/Tabs/ProjectionMap/ShapeSelector"
@onready var shape_selector = $"../../Window/Margin/Tabs/ProjectionMap/ShapeSelector"
@onready var add_shape_btn = $"../../Window/Margin/Tabs/ProjectionMap/AddShapeBtn"
@onready var build_shape_btn = $"../../Window/Margin/Tabs/ProjectionMap/BuildShapeBtn"
@onready var webcam_btn = $"../../Window/Margin/Tabs/ProjectionMap/WebcamToggleBtn"
@onready var load_texture_btn = $"../../Window/Margin/Tabs/ProjectionMap/LoadTextureBtn"
@onready var texture_dialog = $UILayer/TextureDialog


# Brush UI
@onready var draw_btn = $"../../Window/Margin/Tabs/ProjectionMap/DrawModeToggleBtn"
@onready var edit_strokes_btn = $"../../Window/Margin/Tabs/ProjectionMap/EditStrokesBtn"
@onready var eraser_btn = $"../../Window/Margin/Tabs/ProjectionMap/EraserBtn"
@onready var select_tool_btn =$"../../Window/Margin/Tabs/ProjectionMap/SelectToolBtn"
@onready var delete_btn = $"../../Window/Margin/Tabs/ProjectionMap/DeleteBtn"
@onready var color_picker = $"../../Window/Margin/Tabs/ProjectionMap/ColorPickerBtn"
@onready var brush_selector = $"../../Window/Margin/Tabs/ProjectionMap/BrushSelectorBtn"
@onready var brush_size_slider = $"../../Window/Margin/Tabs/ProjectionMap/BrushSizeSlider"
@onready var brush_dialog = $UILayer/BrushDialog
@onready var load_brush_btn = $"../../Window/Margin/Tabs/ProjectionMap/LoadBrushBtn"

@onready var clear_strokes_btn = $"../../Window/Margin/Tabs/ProjectionMap/ClearStrokesBtn"
@onready var clear_polys_btn = $"../../Window/Margin/Tabs/ProjectionMap/ClearPolysBtn"

var undo_redo := UndoRedo.new()


#var webcam_active : bool = false
var default_bg_texture : Texture2D
var active_polygon : EditablePolygon = null


var is_building_shape : bool = false
var custom_points : PackedVector2Array = []
var is_select_mode : bool = false
var selected_nodes : Array = []
var is_dragging_group : bool = false


var airbrush_tex : GradientTexture2D
var charcoal_tex : NoiseTexture2D


func _ready():
	# Pass the UndoRedo manager to the canvas
	paint_canvas.ur_manager = undo_redo


	shape_selector.add_item("Quad")
	shape_selector.add_item("Triangle")
	
	brush_selector.add_item("Solid (No Texture)")
	brush_selector.add_item("Airbrush")
	brush_selector.add_item("Charcoal")
	_generate_procedural_brushes()


	add_shape_btn.pressed.connect(_on_add_shape_pressed)
	build_shape_btn.pressed.connect(_on_build_shape_pressed)
	#webcam_btn.pressed.connect(_on_webcam_toggle_pressed)
	load_texture_btn.pressed.connect(_on_load_texture_pressed)
	texture_dialog.file_selected.connect(_on_texture_file_selected)
	
	draw_btn.pressed.connect(_on_draw_toggle_pressed)
	edit_strokes_btn.pressed.connect(_on_edit_strokes_pressed)
	eraser_btn.pressed.connect(_on_eraser_pressed)
	select_tool_btn.pressed.connect(_on_select_tool_pressed)
	delete_btn.pressed.connect(delete_selected_items)
	
	color_picker.color_changed.connect(_on_color_changed)
	brush_selector.item_selected.connect(_on_brush_selected)
	brush_size_slider.value_changed.connect(_on_brush_size_changed)
	
	load_brush_btn.pressed.connect(_on_load_brush_texture_pressed)
	brush_dialog.file_selected.connect(_on_brush_file_selected)
	
	clear_strokes_btn.pressed.connect(clear_all_strokes)
	clear_polys_btn.pressed.connect(clear_all_polygons)
	
	default_bg_texture = bg_texture.texture


func _generate_procedural_brushes():
	var grad = Gradient.new()
	grad.set_color(0, Color(1, 1, 1, 1))
	grad.set_color(1, Color(1, 1, 1, 0))
	airbrush_tex = GradientTexture2D.new()
	airbrush_tex.gradient = grad
	airbrush_tex.fill = GradientTexture2D.FILL_RADIAL
	airbrush_tex.fill_from = Vector2(0.5, 0.5)
	airbrush_tex.fill_to = Vector2(0.9, 0.9)
	airbrush_tex.width = 64
	airbrush_tex.height = 64


	var noise = FastNoiseLite.new()
	noise.noise_type = FastNoiseLite.TYPE_CELLULAR
	noise.frequency = 0.1
	charcoal_tex = NoiseTexture2D.new()
	charcoal_tex.noise = noise
	charcoal_tex.width = 64
	charcoal_tex.height = 64


# --- SHAPE CREATION ---


func _on_add_shape_pressed():
	var new_poly = EditablePolygon.new()
	new_poly.ur_manager = undo_redo
	var selected_shape = shape_selector.get_item_text(shape_selector.selected)
	
	if selected_shape == "Quad":
		new_poly.polygon = PackedVector2Array([Vector2(100, 100), Vector2(400, 100), Vector2(400, 400), Vector2(100, 400)])
	elif selected_shape == "Triangle":
		new_poly.polygon = PackedVector2Array([Vector2(250, 100), Vector2(400, 400), Vector2(100, 400)])
		
	var placeholder = PlaceholderTexture2D.new()
	placeholder.size = Vector2(500, 500)
	new_poly.texture = placeholder
	new_poly.uv = new_poly.polygon


	undo_redo.create_action("Add Shape")
	undo_redo.add_do_method(mapping_container.add_child.bind(new_poly))
	undo_redo.add_undo_method(mapping_container.remove_child.bind(new_poly))
	undo_redo.commit_action()


func _on_build_shape_pressed():
	is_building_shape = true
	custom_points.clear()
	build_shape_btn.modulate = Color.GREEN
	_clear_selection()
	queue_redraw()


func _finish_custom_shape():
	if custom_points.size() > 2:
		var new_poly = EditablePolygon.new()
		new_poly.ur_manager = undo_redo
		new_poly.polygon = custom_points
		
		var placeholder = PlaceholderTexture2D.new()
		placeholder.size = Vector2(500, 500)
		new_poly.texture = placeholder
		new_poly.uv = custom_points
		
		undo_redo.create_action("Add Custom Shape")
		undo_redo.add_do_method(mapping_container.add_child.bind(new_poly))
		undo_redo.add_undo_method(mapping_container.remove_child.bind(new_poly))
		undo_redo.commit_action()
		active_polygon = new_poly
		
	is_building_shape = false
	custom_points.clear()
	build_shape_btn.modulate = Color.WHITE
	queue_redraw()


# --- TEXTURE LOADING ---


func _on_load_texture_pressed():
	if mapping_container.get_child_count() == 0: return
	if active_polygon == null:
		active_polygon = mapping_container.get_child(mapping_container.get_child_count() - 1)
	texture_dialog.popup_centered()


func _on_texture_file_selected(path: String):
	var image = Image.new()
	if image.load(path) == OK:
		if active_polygon:
			active_polygon.update_texture(ImageTexture.create_from_image(image))


# --- WEBCAM ---


func _on_webcam_toggle_pressed():
	#webcam_active = !webcam_active
	#if webcam_active:
		#bg_texture.start_listening()
		#webcam_btn.modulate = Color.GREEN 
	#else:
		#bg_texture.stop_listening()
		#bg_texture.texture = default_bg_texture
		#webcam_btn.modulate = Color.WHITE
		pass


# --- BRUSH TOOLS ---


func _on_color_changed(color: Color): paint_canvas.brush_color = color
func _on_brush_size_changed(value: float): paint_canvas.brush_thickness = value


func _on_brush_selected(index: int):
	var selected = brush_selector.get_item_text(index)
	if selected == "Solid (No Texture)": paint_canvas.brush_texture = null
	elif selected == "Airbrush": paint_canvas.brush_texture = airbrush_tex
	elif selected == "Charcoal": paint_canvas.brush_texture = charcoal_tex


func _on_brush_file_selected(path: String):
	
	var image = Image.new()
	if image.load(path) == OK:
		paint_canvas.brush_texture = ImageTexture.create_from_image(image)
		

func _on_draw_toggle_pressed():
	var is_active = not paint_canvas.is_drawing_mode
	paint_canvas.toggle_draw_mode(is_active)
	_reset_tool_ui()
	if is_active: draw_btn.modulate = Color.GREEN


func _on_edit_strokes_pressed():
	var is_active = not paint_canvas.is_editing_strokes
	paint_canvas.toggle_edit_strokes(is_active)
	_reset_tool_ui()
	if is_active: edit_strokes_btn.modulate = Color.YELLOW


func _on_eraser_pressed():
	var is_active = not paint_canvas.is_eraser_mode
	paint_canvas.toggle_eraser_mode(is_active)
	_reset_tool_ui()
	if is_active: eraser_btn.modulate = Color.RED


func _on_select_tool_pressed():
	is_select_mode = !is_select_mode
	paint_canvas.toggle_draw_mode(false)
	_reset_tool_ui()
	if is_select_mode: select_tool_btn.modulate = Color.CYAN
	else: _clear_selection()


func _reset_tool_ui():
	draw_btn.modulate = Color.WHITE
	edit_strokes_btn.modulate = Color.WHITE
	eraser_btn.modulate = Color.WHITE
	select_tool_btn.modulate = Color.WHITE


# --- SELECTION & INPUT ---


func _unhandled_input(event):
	# Undo / Redo
	if event is InputEventKey and event.pressed:
		if event.is_command_or_control_pressed():
			if event.keycode == KEY_Z:
				if event.shift_pressed: undo_redo.redo()
				else: undo_redo.undo()
			elif event.keycode == KEY_Y:
				undo_redo.redo()
		elif event.keycode == KEY_DELETE:
			delete_selected_items()


	# Shape Building
	if is_building_shape and event is InputEventMouseButton:
		if event.position.y < 50: return 
		if event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			custom_points.append(get_local_mouse_position())
			queue_redraw()
		elif event.button_index == MOUSE_BUTTON_RIGHT and event.pressed:
			_finish_custom_shape()


	# Selecting and Dragging Groups
	if is_select_mode:
		if event is InputEventMouseButton:
			if event.button_index == MOUSE_BUTTON_LEFT:
				if event.pressed:
					var clicked_node = _get_node_under_mouse(event.global_position)
					if clicked_node:
						if Input.is_key_pressed(KEY_SHIFT):
							if clicked_node in selected_nodes: _deselect_node(clicked_node)
							else: _select_node(clicked_node, true)
						else:
							if not clicked_node in selected_nodes:
								_clear_selection()
								_select_node(clicked_node)
						is_dragging_group = true
					else:
						_clear_selection()
				else:
					is_dragging_group = false
					
		elif event is InputEventMouseMotion and is_dragging_group:
			for node in selected_nodes:
				node.global_position += event.relative


func _get_node_under_mouse(global_mouse_pos: Vector2) -> Node:
	for i in range(mapping_container.get_child_count() - 1, -1, -1):
		var poly = mapping_container.get_child(i)
		var local_pos = poly.get_global_transform().affine_inverse() * global_mouse_pos
		if Geometry2D.is_point_in_polygon(local_pos, poly.polygon): return poly
			
	for i in range(paint_canvas.get_child_count() - 1, -1, -1):
		var stroke = paint_canvas.get_child(i)
		if stroke is EditableStroke:
			var local_pos = stroke.get_global_transform().affine_inverse() * global_mouse_pos
			for point in stroke.points:
				if local_pos.distance_to(point) < stroke.width: return stroke
	return null


func _select_node(node: Node, add_to_group: bool = false):
	if not add_to_group: _clear_selection()
	selected_nodes.append(node)
	if node.has_method("set_selected"): node.set_selected(true)
	if node is EditablePolygon: active_polygon = node


func _deselect_node(node: Node):
	selected_nodes.erase(node)
	if is_instance_valid(node) and node.has_method("set_selected"):
		node.set_selected(false)


func _clear_selection():
	for node in selected_nodes:
		if is_instance_valid(node) and node.has_method("set_selected"):
			node.set_selected(false)
	selected_nodes.clear()


func delete_selected_items():
	if selected_nodes.is_empty(): return
	undo_redo.create_action("Delete Selected Items")
	for node in selected_nodes:
		if is_instance_valid(node):
			var parent = node.get_parent()
			undo_redo.add_do_method(parent.remove_child.bind(node))
			undo_redo.add_undo_method(parent.add_child.bind(node))
			
	undo_redo.add_do_method(self._clear_selection)
	undo_redo.commit_action()
	active_polygon = null


func _draw():
	if is_building_shape and custom_points.size() > 0:
		for i in range(custom_points.size()):
			draw_circle(custom_points[i], 5.0, Color.RED)
			if i > 0: draw_line(custom_points[i-1], custom_points[i], Color.WHITE, 2.0)
		draw_line(custom_points[custom_points.size()-1], get_local_mouse_position(), Color.GRAY, 2.0)
		
func _on_load_brush_texture_pressed():
	print("_on_load_brush_texture_pressed")
	brush_dialog.popup_centered()
	pass
	
func clear_all_strokes():
	print("in clear all strokes")
	var strokes_to_remove = []
	for child in paint_canvas.get_children():
		if child is EditableStroke:
			strokes_to_remove.append(child)
		if strokes_to_remove.is_empty():
			return
	undo_redo.create_action("Clear All Strokes")
	for stroke in strokes_to_remove:
		undo_redo.add_do_method(paint_canvas.remove_child.bind(stroke))
		undo_redo.add_undo_method(paint_canvas.add_child.bind(stroke))
		undo_redo.add_do_method(self._clear_selection)
		undo_redo.commit_action()
func clear_all_polygons():
	var polygons_to_remove = []
	for child in mapping_container.get_children():
		if child is EditablePolygon:
			polygons_to_remove.append(child)
	if polygons_to_remove.is_empty():
		return
	
	undo_redo.create_action("Clear all polygons")
	for poly in polygons_to_remove:
		undo_redo.add_do_method(mapping_container.remove_child.bind(poly))
		undo_redo.add_undo_method(mapping_container.add_child.bind(poly))
		
		undo_redo.add_do_method(self._clear_selection)
		undo_redo.add_do_property(self,"acive_polygon",null)
		undo_redo.commit_action()
				
