 ########################################################################## 
 #  m_paint.gd                                                               # 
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


@onready var toolbar = $"../Window/Margin/Tabs/MPaint"
@onready var flow_viewport: SubViewport = $FlowViewport
@onready  var display_node:TextureRect  = $Scroll/DisplayImage    #$DisplayImage
@onready  var camera: Camera2D = $Camera2D
#@onready  var debug_overlay: ColorRect = $DebugOvrelay
#@onready var bg =  $FlowViewport/NeutralBackground
@onready var bg =  $FlowViewport/NeutralBackground
@onready var save_dialog: FileDialog = $SaveDialog
@onready var load_dialog: FileDialog = $LoadDialog
@onready var user_image_dialog: FileDialog = $LoadNewImage

@onready var smear_shader: Shader = preload("res://m_paint/shader/smear_brush.gdshader")
#
var base_brush_size: float = 80.0
var max_speed: float = 20.0 #60.0
var zoom_speed: float = 0.01

var is_drawing: bool = false
var is_erasing: bool = false
var is_panning: bool = false
var last_pos: Vector2 = Vector2.ZERO
var active_touch_index: int = -1
#var soft_brush_texture: GradientTexture2D
# Procedural Textures
var soft_brush: GradientTexture2D
var noise_brush: NoiseTexture2D
var current_texture: Texture2D
var brush_opacity: float = 1.0



const CUSTOM_SAVE_PATH: String = "user://artwork.flowmap"
const PNG_EXPORT_PATH: String = "user://flow_export.png"

enum BrushMode { DRAW, ERASE, SMEAR }
var current_mode: BrushMode = BrushMode.DRAW

func _ready() -> void:
	
	_generate_brush_textures()
	_build_ui()
	bg.color  = Color(0.5,0.5,1.0,0.0)
	# 1. Match viewport size to the loaded image
	if display_node and display_node.texture:
		var img_size = display_node.texture.get_size()
		flow_viewport.size = img_size
		
		# Auto-resize the neutral background inside the viewport
		var bg = flow_viewport.get_child(0) as ColorRect
		if bg:
			bg.size = img_size
		
		# Match debug overlay size



	## 2. Generate soft brush
	#soft_brush = GradientTexture2D.new()
	#soft_brush.fill = GradientTexture2D.FILL_LINEAR
	#soft_brush.fill_from = Vector2(0, 0)
	#soft_brush.fill_to = Vector2(0, 1)
	#
	#var grad = Gradient.new()
	#grad.set_color(0, Color(1, 1, 1, 0))
	#grad.set_color(0.5, Color(1, 1, 1, 1))
	#grad.set_color(1, Color(1, 1, 1, 0))
	#soft_brush.gradient = grad


	# 3. Assign flow texture to shaders
	if flow_viewport and display_node:
		var tex = flow_viewport.get_texture()
		if display_node.material:
			display_node.material.set_shader_parameter("flow_map", tex)


	#save_dialog.file_selected.connect(_on_save_file_selected)
	#load_dialog.file_selected.connect(_on_load_file_selected)
	#user_image_dialog.file_selected.connect(_on_user_image_dialog_selected)
func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_paste"):
		if Globals.copied_image  !=null:
			display_node.texture = Globals.copied_image
			
	# --- Camera Controls ---
	if event is InputEventMouseButton:
		# Panning
		if event.button_index == MOUSE_BUTTON_MIDDLE:
			is_panning = event.pressed
		# Zooming
		elif event.button_index == MOUSE_BUTTON_WHEEL_UP:
			camera.zoom += Vector2(zoom_speed, zoom_speed)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			camera.zoom -= Vector2(zoom_speed, zoom_speed)
			camera.zoom = camera.zoom.max(Vector2(0.1, 0.1)) # Prevent zooming into inverted numbers


	elif event is InputEventMouseMotion and is_panning:
		camera.position -= event.relative / camera.zoom
		return # Skip drawing logic while panning


	# --- Drawing Controls ---
	if event is InputEventScreenTouch:
		if event.pressed and active_touch_index == -1:
			active_touch_index = event.index
			is_drawing = true
			#last_pos = get_global_mouse_position()
			#last_pos = display_node.get_local_mouse_position()
			last_pos = display_node._get_texture_mouse_position()
		elif not event.pressed and event.index == active_touch_index:
			active_touch_index = -1
			is_drawing = false
			is_erasing = false


	elif event is InputEventScreenDrag and event.index == active_touch_index:
		var pressure = event.pressure if event.pressure > 0.0 else 1.0
		#_process_stroke(display_node.get_local_mouse_position(), pressure)
		_process_stroke(display_node._get_texture_mouse_position(), pressure)


	elif event is InputEventMouseButton and active_touch_index == -1:
		if event.button_index == MOUSE_BUTTON_LEFT:
			is_drawing = event.pressed
			#if is_drawing: last_pos = get_global_mouse_position()
			#if is_drawing: last_pos = display_node.get_local_mouse_position()
			if is_drawing: last_pos = display_node._get_texture_mouse_position()
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			is_erasing = event.pressed
			#if is_erasing: last_pos = get_global_mouse_position()
			#if is_erasing: last_pos = display_node.get_local_mouse_position()
			if is_erasing: last_pos = display_node._get_texture_mouse_position()

	elif event is InputEventMouseMotion and (is_drawing or is_erasing) and active_touch_index == -1:
		var pressure = event.pressure if event.pressure > 0.0 else 1.0
		#_process_stroke(get_global_mouse_position(), pressure)#display_node.get_local_mouse_position()
		_process_stroke(display_node._get_texture_mouse_position(), pressure)
	elif event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			
			KEY_E:
				export_to_png()
			KEY_S:
				save_dialog.popup_centered()
			KEY_L:
				load_dialog.popup_centered()
			KEY_O:
				user_image_dialog.popup_centered()
			#KEY_L:
				#load_custom_format()

func export_to_png() -> void:
	var img = flow_viewport.get_texture().get_image()
	img.save_png(PNG_EXPORT_PATH)
	print("PNG exported to: ", PNG_EXPORT_PATH)
	

func _draw_flow_segment(from_pos: Vector2, to_pos: Vector2, delta_pos: Vector2, erase: bool, pressure: float) -> void:
	var encoded_color: Color
	var current_speed = clampf(delta_pos.length() / max_speed, 0.1, 1.0)
	
	#if erase:
		#encoded_color = Color(0.5, 0.5, 0.0, 1.0)
	#else:
		#var dir = delta_pos.normalized()
		#current_speed *= pressure
		#encoded_color = Color(dir.x * 0.5 + 0.5, dir.y * 0.5 + 0.5, current_speed, 1.0)


	var line = Line2D.new()
	line.width = max(base_brush_size * pressure, base_brush_size * 0.2)
	line.texture = soft_brush
	line.texture_mode = Line2D.LINE_TEXTURE_STRETCH
	line.default_color = encoded_color
	line.begin_cap_mode = Line2D.LINE_CAP_ROUND
	line.end_cap_mode = Line2D.LINE_CAP_ROUND
	line.joint_mode = Line2D.LINE_JOINT_ROUND
	
	#####################################################

	if current_mode == BrushMode.SMEAR:
		# Apply the smear shader
		var mat = ShaderMaterial.new()
		mat.shader = smear_shader
		mat.set_shader_parameter("stroke_direction", delta_pos.normalized())
		mat.set_shader_parameter("brush_mask", current_texture)
		line.material = mat
		line.default_color = Color.WHITE
	else:
		# Normal Drawing / Erasing
		#var encoded_color: Color
		if current_mode == BrushMode.ERASE:
			encoded_color = Color(0.5, 0.5, 0.0, brush_opacity)
		else:
			var dir = delta_pos.normalized()
			var speed = clampf(delta_pos.length() / max_speed, 0.1, 1.0)
			speed *= pressure
			encoded_color = Color(dir.x * 0.5 + 0.5, dir.y * 0.5 + 0.5, speed, brush_opacity)
			
		line.default_color = encoded_color
#####################################################
	
	line.add_point(from_pos)
	line.add_point(to_pos)


	flow_viewport.add_child(line)

func _on_brush_size_slider_value_changed(value: float) -> void:
	base_brush_size = value
	pass # Replace with function body.


func _on_speed_slider_value_changed(value: float) -> void:
	max_speed = value
	
	pass # Replace with function body.
	
	
func _stamp_texture_to_viewport(tex: Texture2D) -> void:
	# 1. Clean up old strokes/stamps, protecting the NeutralBackground ColorRect
	for child in flow_viewport.get_children():
		if child is Line2D or child is Sprite2D:
			child.queue_free()
	

	# 2. Command the viewport to clear its buffer
	flow_viewport.render_target_clear_mode = SubViewport.CLEAR_MODE_ONCE


	# 3. Spawn the stamper holding your saved motion data
	var stamper = Sprite2D.new()
	stamper.texture = tex
	stamper.centered = false
	flow_viewport.add_child(stamper)


	# 4. CRITICAL: Wait exactly two frames. 
	# This guarantees the CPU passes the command to the GPU, the viewport clears,
	# and the stamper is successfully drawn into the buffer before we delete it.
	await get_tree().process_frame
	await get_tree().process_frame


	# 5. Delete the stamper; the pixels are now permanently baked into the viewport
	stamper.queue_free()
	flow_viewport.render_target_clear_mode = SubViewport.CLEAR_MODE_NEVER
	
	# 6. Forcefully re-bind the texture to the shader (crucial for fresh app restarts)
	if display_node.material:
		display_node.material.set_shader_parameter("flow_map", flow_viewport.get_texture())
		
	print("Motion data successfully stamped and re-linked.")
	
	
	
func _on_save_file_selected(path: String) -> void:
	await RenderingServer.frame_post_draw
	
	var file = FileAccess.open(path, FileAccess.WRITE)
	if file:
		var flow_img = flow_viewport.get_texture().get_image()
		
		var project_data = {
			"magic": "FLOWMAP_V2",
			"flow": {
				"width": flow_img.get_width(),
				"height": flow_img.get_height(),
				"format": flow_img.get_format(),
				"pixel_data": flow_img.get_data()
			}
		}

		#project_data["width"]
		# Capture the underlying artwork if it exists
		if display_node.texture:
			var art_img = display_node.texture.get_image()
			project_data["art"] = {
				"width": art_img.get_width(),
				"height": art_img.get_height(),
				"format": art_img.get_format(),
				"pixel_data": art_img.get_data()
			}
		
		file.store_var(project_data)
		file.close()

func _on_load_file_selected(path: String) -> void:
	var file = FileAccess.open(path, FileAccess.READ)
	if not file: return
	
	var project_data = file.get_var()
	file.close()
	
	
	if typeof(project_data) == TYPE_DICTIONARY:
		# 1. Rebuild and apply the base artwork
		flow_viewport.render_target_update_mode =SubViewport.UPDATE_ALWAYS
		if project_data.get("magic") == "FLOWMAP_V2" and project_data.has("art"):
			var art_data = project_data["art"]
			var art_img = Image.create_from_data(
				art_data["width"], art_data["height"], false,
				art_data["format"], art_data["pixel_data"]
			)
			if art_img and not art_img.is_empty():
				var new_art_tex = ImageTexture.create_from_image(art_img)
				# Await this so the viewport finishes its 2-frame wipe
				await load_new_artwork(new_art_tex)
				
		# 2. Rebuild and stamp the flow map
		# Fallback to older V1 format structure if loading an older file
		var flow_data = project_data["flow"] if project_data.get("magic") == "FLOWMAP_V2" else project_data
		var img_format = flow_data.get("format", Image.FORMAT_RGBA8)
		
		var flow_img = Image.create_from_data(
			flow_data["width"], flow_data["height"], false,
			img_format, flow_data["pixel_data"]
		)
		
		if flow_img and not flow_img.is_empty():
			var flow_tex = ImageTexture.create_from_image(flow_img)
			await _stamp_texture_to_viewport(flow_tex)
			
func load_new_artwork(new_texture: Texture2D) -> void:
	# 1. Apply the new texture to the display node
	display_node.texture = new_texture
	
	# 2. Sync dimensions so the canvas matches the new image precisely
	var img_size = new_texture.get_size()
	
	flow_viewport.size = img_size

		
	# Resize the neutral baseline ColorRect so it covers the new bounds
	var bg = flow_viewport.get_child(0) as ColorRect
	if bg:
		bg.size = img_size
		bg.position = Vector2.ZERO
		#PROBLEM : DO NOT CLEAR HERE
		#bg.color = Color(0.5,0.5,0.0,1.0)


	# 3. Safely destroy lingering strokes/stamps without deleting the ColorRect
	for child in flow_viewport.get_children():
		if child is Line2D or child is Sprite2D:
			child.queue_free()


	# 4. Command the viewport to wipe its buffer
	flow_viewport.render_target_clear_mode = SubViewport.CLEAR_MODE_ONCE
	
	# 5. Await exactly two frames to ensure the GPU flushes and redraws the ColorRect
	await get_tree().process_frame
	await get_tree().process_frame
	
	# 6. Lock the viewport back to Never Clear to resume painting
	flow_viewport.render_target_clear_mode = SubViewport.CLEAR_MODE_NEVER
	print("New artwork loaded and viewport cleared.")
	
func _on_artwork_file_selected(path: String) -> void:
	var img = Image.load_from_file(path)
	if img and not img.is_empty():
		var new_texture = ImageTexture.create_from_image(img)
		load_new_artwork(new_texture)
	else:
		printerr("Failed to load image or image is empty: ", path)
#func _on_save_file_selected(path: String) -> void:
	#await  RenderingServer.frame_post_draw
	#var file = FileAccess.open(path, FileAccess.WRITE)
	#if file:
		#var img = flow_viewport.get_texture().get_image()
		#var project_data = {
			#"magic": "FLOWMAP_V1",
			#"width": img.get_width(),
			#"height": img.get_height(),
			#"format": img.get_format(),
			#"pixel_data": img.get_data()
		#}
		#file.store_var(project_data)
		#
		#file.close()
#
#
#func _on_load_file_selected(path: String) -> void:
	#var file = FileAccess.open(path, FileAccess.READ)
	#if file:
		#var project_data = file.get_var()
		#file.close()
		#
		#if typeof(project_data) == TYPE_DICTIONARY and project_data.get("magic") == "FLOWMAP_V1":
			#var img_format = project_data.get("format", Image.FORMAT_RGBA8)
			#
			#var loaded_img = Image.create_from_data(
				#project_data["width"],
				#project_data["height"],
				#false,
				#img_format,
				#project_data["pixel_data"]
			#)
			#if loaded_img and not loaded_img.is_empty():
				#var loaded_tex = ImageTexture.create_from_image(loaded_img)
				#_stamp_texture_to_viewport(loaded_tex)
			#else:
				#print("Error: Reconstructed image is empty")
#
#


# Connect this to your FileDialog's 'file_selected' signal
func _on_artwork_file_selected1(path: String) -> void:
	var img = Image.load_from_file(path)
	if img and not img.is_empty():
		var new_texture = ImageTexture.create_from_image(img)
		load_new_artwork(new_texture)
	else:
		printerr("Failed to load image or image is empty: ", path)


func load_new_artwork1(new_texture: Texture2D) -> void:
	# 1. Apply the new texture to the display node
	display_node.texture = new_texture
	
	# 2. Sync dimensions so the canvas matches the new image precisely
	var img_size = new_texture.get_size()
	flow_viewport.size = img_size
	

		
	# Resize the neutral baseline ColorRect so it covers the new bounds
	var bg = flow_viewport.get_child(0) as ColorRect
	if bg:
		bg.size = img_size


	# 3. Safely destroy lingering strokes/stamps without deleting the ColorRect
	for child in flow_viewport.get_children():
		if child is Line2D or child is Sprite2D:
			child.queue_free()


	# 4. Command the viewport to wipe its buffer
	flow_viewport.render_target_clear_mode = SubViewport.CLEAR_MODE_ONCE
	
	# 5. Await exactly two frames to ensure the GPU flushes and redraws the ColorRect
	await get_tree().process_frame
	await get_tree().process_frame
	
	# 6. Lock the viewport back to Never Clear to resume painting
	flow_viewport.render_target_clear_mode = SubViewport.CLEAR_MODE_NEVER
	print("New artwork loaded and viewport cleared.")


	
func _generate_brush_textures() -> void:
	# Soft Brush
	soft_brush = GradientTexture2D.new()
	soft_brush.fill = GradientTexture2D.FILL_RADIAL
	soft_brush.fill_from = Vector2(0.5, 0.5)
	soft_brush.fill_to = Vector2(1.0, 0.5)
	var grad = Gradient.new()
	grad.set_color(0, Color.WHITE)
	grad.set_color(1, Color(1, 1, 1, 0))
	soft_brush.gradient = grad
	
	# Noise Brush
	noise_brush = NoiseTexture2D.new()
	var noise = FastNoiseLite.new()
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX
	noise.frequency = 0.05
	noise_brush.noise = noise
	
	current_texture = soft_brush
	#current_texture = noise_brush


func _build_ui() -> void:
	var panel = PanelContainer.new()
	panel.position = Vector2(20, 20)
	add_child(panel)
	
	var vbox = VBoxContainer.new()
	panel.add_child(vbox)
	
	# Mode Buttons (Replace text with SVG paths in your actual project)
	var hbox = HBoxContainer.new()
	vbox.add_child(hbox)
	
	var btn_draw = Button.new()
	btn_draw.text = "🖌️ Draw"
	btn_draw.pressed.connect(func(): current_mode = BrushMode.DRAW)
	
	#hbox.add_child(btn_draw)
	toolbar.add_child(btn_draw)
	
	var btn_smear = Button.new()
	btn_smear.text = "💧 Smear"
	btn_smear.pressed.connect(func(): current_mode = BrushMode.SMEAR)
	#hbox.add_child(btn_smear)
	toolbar.add_child(btn_smear)
	
	var btn_erase = Button.new()
	btn_erase.text = "🧽 Erase"
	btn_erase.pressed.connect(func(): current_mode = BrushMode.ERASE)
	#hbox.add_child(btn_erase)
	toolbar.add_child(btn_erase)

	# Size Slider
	var size_slider = HSlider.new()
	size_slider.min_value = 10.0
	size_slider.max_value = 200.0
	size_slider.value = base_brush_size
	
	size_slider.value_changed.connect(func(v): base_brush_size = v)
	
	#vbox.add_child(Label.new().set_text("Brush Size"))
	#vbox.add_child(size_slider)
	var lbl: Label = Label.new()
	lbl.set_text("  Brush Size")
	toolbar.add_child(lbl)
	size_slider.custom_minimum_size.x =100.0
	toolbar.add_child(size_slider)
	# Opacity/Flow Slider
	var opacity_slider = HSlider.new()
	opacity_slider.min_value = 0.1
	opacity_slider.max_value = 1.0
	opacity_slider.step = 0.1
	opacity_slider.value = brush_opacity
	opacity_slider.value_changed.connect(func(v): brush_opacity = v)
	opacity_slider.custom_minimum_size.x =100.0
	#vbox.add_child(Label.new().set_text("Brush Flow"))
	var lbl_brush_flow = Label.new()
	lbl_brush_flow.text = "  Brush Strength"
	#vbox.add_child(lbl_brush_flow)
	#vbox.add_child(opacity_slider)
	toolbar.add_child(lbl_brush_flow)
	toolbar.add_child(opacity_slider)
func _process_stroke(current_pos: Vector2, pressure: float) -> void:
	#func _process_stroke(from_pos: Vector2, to_pos: Vector2, delta_pos: Vector2) -> void:
	var delta_pos = current_pos - last_pos
	if delta_pos.length() > 2.0:
		_draw_flow_segment(last_pos, current_pos, delta_pos, is_erasing, pressure)
		last_pos = current_pos
		
func _on_user_image_dialog_selected(path: String) -> void:
	
	var img = Image.load_from_file(path)
	var tex = ImageTexture.create_from_image(img)
	#flow_viewport.size = img.get_size()
	#display_node.size  = flow_viewport.size 

##############################################################################
	bg.color  = Color(0.5,0.5,1.0,0.0)
	# 1. Match viewport size to the loaded image
	if display_node and display_node.texture:
		display_node.texture = tex
		var img_size = tex.get_size()
		flow_viewport.size = img_size
		for child in flow_viewport.get_children():
			if child is Line2D or child is Sprite2D:
				child.queue_free()
				flow_viewport.render_target_clear_mode = SubViewport.CLEAR_MODE_ONCE
				
				#Wait for two frames for making sure 
				#await get_tree().process_frame
				#await get_tree().process_frame
				
		# Auto-resize the neutral background inside the viewport
		bg = flow_viewport.get_child(0) as ColorRect
		if bg:
			bg.size = img_size
			bg.color  = Color(0.5,0.5,1.0,0.0)
			
		# Match debug overlay size


	flow_viewport.render_target_clear_mode = SubViewport.CLEAR_MODE_NEVER
				
	## 2. Generate soft brush
	#soft_brush = GradientTexture2D.new()
	#soft_brush.fill = GradientTexture2D.FILL_LINEAR
	#soft_brush.fill_from = Vector2(0, 0)
	#soft_brush.fill_to = Vector2(0, 1)
	#
	#var grad = Gradient.new()
	#grad.set_color(0, Color(1, 1, 1, 0))
	#grad.set_color(0.5, Color(1, 1, 1, 1))
	#grad.set_color(1, Color(1, 1, 1, 0))
	#soft_brush.gradient = grad


	## 3. Assign flow texture to shaders
	#if flow_viewport and display_node:
		##var tex = flow_viewport.get_texture()
		#if display_node.material:
			#display_node.material.set_shader_parameter("flow_map", tex)
		#if debug_overlay and debug_overlay.material:
			#debug_overlay.material.set_shader_parameter("flow_map", tex)

#############################################################################
	#The following can be used to store the texture as resource.
	#to avoid problems in mobile file systems and load as resource from there.
	#var STORAGE_PATH = "res://img/"
	#var file_name = path.get_file().get_basename() + ".res"
	#var destination = STORAGE_PATH + file_name
	#ResourceSaver.save(tex, destination)

	#print("saved as" + destination)


	#display_node.texture = load(destination)
	pass
	
#func _on_artwork_file_selected(path: String) -> void:
	#var img = Image.load_from_file(path)
	#if img and not img.is_empty():
		#var new_texture = ImageTexture.create_from_image(img)
		#load_new_artwork(new_texture)
	#else:
		#printerr("Failed to load image or image is empty: ", path)

func _on_save_btn_pressed() -> void:
	
	save_dialog.popup_centered()
	print("save")
	pass # Replace with function body.


func _on_load_btn_pressed() -> void:
	load_dialog.popup_centered()
	print("load")
	pass # Replace with function body.



func _on_pngsave_pressed() -> void:
	export_to_png()
	pass # Replace with function body.





#
#
#extends Control
#@onready var toolbar =$VBox/HBox
#@onready var flow_viewport = $FlowViewport
#@onready  var display_node:TextureRect  = $VBox/Scroll/DisplayImage
#@onready var bg =  $FlowViewport/NeutralBackground
#@onready var camera = $Camera2D
#@onready var save_dialog: FileDialog = $SaveDialog
#@onready var load_dialog: FileDialog = $LoadDialog
#@onready var load_new_image_dialog: FileDialog = $LoadNewImage
#var is_drawing: bool = false
#var is_erasing: bool = false
#var is_panning: bool = false
#var max_speed: float = 20.0 #60.0
#var zoom_speed: float = 0.01
#
#var last_pos: Vector2 = Vector2.ZERO
#var active_touch_index: int = -1
#
#enum BrushMode { DRAW, ERASE, SMEAR }
#var current_mode: BrushMode = BrushMode.DRAW
#var base_brush_size: float = 80.0
#var soft_brush: GradientTexture2D
#var brush_opacity: float = 1.0
#
#var noise_brush: NoiseTexture2D
#var current_texture: Texture2D
#
#
#
##const CUSTOM_SAVE_PATH: String = "user://artwork.flowmap"
#const PNG_EXPORT_PATH: String = "user://flow_export.png"
#
#@onready var smear_shader: Shader = preload("res://shader/smear_brush.gdshader")
## Called when the node enters the scene tree for the first time.
#func _ready() -> void:
	#_generate_brush_textures() 
	#_build_ui()
	#
	#bg.color  = Color(0.5,0.5,1.0,0.0)
	## 1. Match viewport size to the loaded image
	#if display_node and display_node.texture:
		#var img_size = display_node.texture.get_size()
		#flow_viewport.size = img_size
		#
		## Auto-resize the neutral background inside the viewport
		#bg = flow_viewport.get_child(0) as ColorRect
		#if bg:
			#bg.size = img_size
			#
#
#
#
	### 2. Generate soft brush
	##soft_brush = GradientTexture2D.new()
	##soft_brush.fill = GradientTexture2D.FILL_LINEAR
	##soft_brush.fill_from = Vector2(0, 0)
	##soft_brush.fill_to = Vector2(0, 1)
	##
	##var grad = Gradient.new()
	##grad.set_color(0, Color(1, 1, 1, 0))
	##grad.set_color(0.5, Color(1, 1, 1, 1))
	##grad.set_color(1, Color(1, 1, 1, 0))
	##soft_brush.gradient = grad
#
#
	## 3. Assign flow texture to shaders
	#if flow_viewport and display_node:
		#var tex = flow_viewport.get_texture()
		#if display_node.material:
			#display_node.material.set_shader_parameter("flow_map", tex)
		#
	#pass # Replace with function body.
#
#
## Called every frame. 'delta' is the elapsed time since the previous frame.
#func _process(delta: float) -> void:
	#pass
	#
#func _on_brush_size_slider_value_changed(value: float) -> void:
	#base_brush_size = value
	#pass # Replace with function body.
#
#
#func _on_speed_slider_value_changed(value: float) -> void:
	#max_speed = value
	#
#func _generate_brush_textures() -> void:
	## Soft Brush
	#soft_brush = GradientTexture2D.new()
	#soft_brush.fill = GradientTexture2D.FILL_RADIAL
	#soft_brush.fill_from = Vector2(0.5, 0.5)
	#soft_brush.fill_to = Vector2(1.0, 0.5)
	#var grad = Gradient.new()
	#grad.set_color(0, Color.WHITE)
	#grad.set_color(1, Color(1, 1, 1, 0))
	#soft_brush.gradient = grad
	#
	## Noise Brush
	#noise_brush = NoiseTexture2D.new()
	#var noise = FastNoiseLite.new()
	#noise.noise_type = FastNoiseLite.TYPE_SIMPLEX
	#noise.frequency = 0.05
	#noise_brush.noise = noise
	#
	#current_texture = soft_brush
	##current_texture = noise_brush
#
#func _on_save_btn_pressed() -> void:
	#save_dialog.popup_centered()
	#pass # Replace with function body.
#
#func _on_save_dialog_file_selected(path: String) -> void:
	#print("write file")
	#pass # Replace with function body.
#
#func _unhandled_input(event: InputEvent) -> void:
	## --- Camera Controls ---
	#if event is InputEventMouseButton:
		## Panning
		#if event.button_index == MOUSE_BUTTON_MIDDLE:
			#is_panning = event.pressed
		## Zooming
		#elif event.button_index == MOUSE_BUTTON_WHEEL_UP:
			#camera.zoom += Vector2(zoom_speed, zoom_speed)
		#elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			#camera.zoom -= Vector2(zoom_speed, zoom_speed)
			#camera.zoom = camera.zoom.max(Vector2(0.1, 0.1)) # Prevent zooming into inverted numbers
#
#
	#elif event is InputEventMouseMotion and is_panning:
		#camera.position -= event.relative / camera.zoom
		#return # Skip drawing logic while panning
#
#
	## --- Drawing Controls ---
	#if event is InputEventScreenTouch:
		#if event.pressed and active_touch_index == -1:
			#active_touch_index = event.index
			#is_drawing = true
			##last_pos = get_global_mouse_position()
			#last_pos = display_node.get_local_mouse_position()
		#elif not event.pressed and event.index == active_touch_index:
			#active_touch_index = -1
			#is_drawing = false
			#is_erasing = false
#
#
	#elif event is InputEventScreenDrag and event.index == active_touch_index:
		#var pressure = event.pressure if event.pressure > 0.0 else 1.0
		#_process_stroke(display_node.get_local_mouse_position(), pressure)
#
#
	#elif event is InputEventMouseButton and active_touch_index == -1:
		#if event.button_index == MOUSE_BUTTON_LEFT:
			#is_drawing = event.pressed
			##if is_drawing: last_pos = get_global_mouse_position()
			#if is_drawing: last_pos = display_node.get_local_mouse_position()
		#elif event.button_index == MOUSE_BUTTON_RIGHT:
			#is_erasing = event.pressed
			##if is_erasing: last_pos = get_global_mouse_position()
			#if is_erasing: last_pos = display_node.get_local_mouse_position()
#
	#elif event is InputEventMouseMotion and (is_drawing or is_erasing) and active_touch_index == -1:
		#var pressure = event.pressure if event.pressure > 0.0 else 1.0
		##_process_stroke(get_global_mouse_position(), pressure)#display_node.get_local_mouse_position()
		#_process_stroke(display_node.get_local_mouse_position(), pressure)
	#elif event is InputEventKey and event.pressed and not event.echo:
		#match event.keycode:
			#KEY_D:
				#print("debug overlay test")
				##if debug_overlay: debug_overlay.visible = not debug_overlay.visible
			#KEY_E:
				#export_to_png()
			#KEY_S:
				#save_dialog.popup_centered()
			#KEY_L:
				#load_dialog.popup_centered()
			#KEY_O:
				#load_new_image_dialog.popup_centered()
			##KEY_L:
				##load_custom_format()
#func _build_ui() -> void:
	#var panel = PanelContainer.new()
	#panel.position = Vector2(20, 20)
	#add_child(panel)
	#
	#var vbox = VBoxContainer.new()
	#panel.add_child(vbox)
	#
	## Mode Buttons (Replace text with SVG paths in your actual project)
	#var hbox = HBoxContainer.new()
	#vbox.add_child(hbox)
	#
	#var btn_draw = Button.new()
	#btn_draw.text = "🖌️ Draw"
	#btn_draw.pressed.connect(func(): current_mode = BrushMode.DRAW)
	#
	##hbox.add_child(btn_draw)
	#toolbar.add_child(btn_draw)
	#
	#var btn_smear = Button.new()
	#btn_smear.text = "💧 Smear"
	#btn_smear.pressed.connect(func(): current_mode = BrushMode.SMEAR)
	##hbox.add_child(btn_smear)
	#toolbar.add_child(btn_smear)
	#
	#var btn_erase = Button.new()
	#btn_erase.text = "🧽 Erase"
	#btn_erase.pressed.connect(func(): current_mode = BrushMode.ERASE)
	##hbox.add_child(btn_erase)
	#toolbar.add_child(btn_erase)
#
	## Size Slider
	#var size_slider = HSlider.new()
	#size_slider.min_value = 10.0
	#size_slider.max_value = 200.0
	#size_slider.value = base_brush_size
	#
	#size_slider.value_changed.connect(func(v): base_brush_size = v)
	#
	##vbox.add_child(Label.new().set_text("Brush Size"))
	##vbox.add_child(size_slider)
	#var lbl: Label = Label.new()
	#lbl.set_text("  Brush Size")
	#toolbar.add_child(lbl)
	#size_slider.custom_minimum_size.x =100.0
	#toolbar.add_child(size_slider)
	## Opacity/Flow Slider
	#var opacity_slider = HSlider.new()
	#opacity_slider.min_value = 0.1
	#opacity_slider.max_value = 1.0
	#opacity_slider.step = 0.1
	#opacity_slider.value = brush_opacity
	#opacity_slider.value_changed.connect(func(v): brush_opacity = v)
	#opacity_slider.custom_minimum_size.x =100.0
	##vbox.add_child(Label.new().set_text("Brush Flow"))
	#var lbl_brush_flow = Label.new()
	#lbl_brush_flow.text = "  Brush Flow"
	##vbox.add_child(lbl_brush_flow)
	##vbox.add_child(opacity_slider)
	#toolbar.add_child(lbl_brush_flow)
	#toolbar.add_child(opacity_slider)
					#
#func _process_stroke(current_pos: Vector2, pressure: float) -> void:
	##func _process_stroke(from_pos: Vector2, to_pos: Vector2, delta_pos: Vector2) -> void:
	#var delta_pos = current_pos - last_pos
	#if delta_pos.length() > 2.0:
		#_draw_flow_segment(last_pos, current_pos, delta_pos, is_erasing, pressure)
		#last_pos = current_pos
#
#func export_to_png() -> void:
	#var img = flow_viewport.get_texture().get_image()
	#img.save_png(PNG_EXPORT_PATH)
	#print("PNG exported to: ", PNG_EXPORT_PATH)
	#
#
			#
#func _draw_flow_segment(from_pos: Vector2, to_pos: Vector2, delta_pos: Vector2, erase: bool, pressure: float) -> void:
	#var encoded_color: Color
	#var current_speed = clampf(delta_pos.length() / max_speed, 0.1, 1.0)
	#
	##if erase:
		##encoded_color = Color(0.5, 0.5, 0.0, 1.0)
	##else:
		##var dir = delta_pos.normalized()
		##current_speed *= pressure
		##encoded_color = Color(dir.x * 0.5 + 0.5, dir.y * 0.5 + 0.5, current_speed, 1.0)
#
#
	#var line = Line2D.new()
	#line.width = max(base_brush_size * pressure, base_brush_size * 0.2)
	#line.texture = soft_brush
	#line.texture_mode = Line2D.LINE_TEXTURE_STRETCH
	#line.default_color = encoded_color
	#line.begin_cap_mode = Line2D.LINE_CAP_ROUND
	#line.end_cap_mode = Line2D.LINE_CAP_ROUND
	#line.joint_mode = Line2D.LINE_JOINT_ROUND
	#
	######################################################
#
	#if current_mode == BrushMode.SMEAR:
		## Apply the smear shader
		#var mat = ShaderMaterial.new()
		#mat.shader = smear_shader
		#mat.set_shader_parameter("stroke_direction", delta_pos.normalized())
		#mat.set_shader_parameter("brush_mask", current_texture)
		#line.material = mat
		#line.default_color = Color.WHITE
	#else:
		## Normal Drawing / Erasing
		##var encoded_color: Color
		#if current_mode == BrushMode.ERASE:
			#encoded_color = Color(0.5, 0.5, 0.0, brush_opacity)
		#else:
			#var dir = delta_pos.normalized()
			#var speed = clampf(delta_pos.length() / max_speed, 0.1, 1.0)
			#speed *= pressure
			#encoded_color = Color(dir.x * 0.5 + 0.5, dir.y * 0.5 + 0.5, speed, brush_opacity)
			#
		#line.default_color = encoded_color
######################################################
	#
	#line.add_point(from_pos)
	#line.add_point(to_pos)
#
#
#func _on_load_btn_pressed() -> void:
	#pass # Replace with function body.
############################################################


func _on_load_new_image_file_selected(path: String) -> void:
	
	#$FlowViewport/NeutralBackground.color =Color(0.5,0.5,0.0,1.0)
	#bg.color = Color(0.5,0.5,0.0,1.0)
	_on_artwork_file_selected(path)
	
	#if bg:
		#bg.size = img_size
		#bg.color  = Color(0.5,0.5,1.0,0.0)
		#bg.position = flow_viewport.position
	pass # Replace with function body.


func _on_load_img_pressed() -> void:
	user_image_dialog.popup_centered()

	pass # Replace with function body.
	
#This function is to be used instead of get_local_mouse_position() to counter offset
# of Texture2D. Implemented olly for Texture2D , (check input loop for replacement)
	
