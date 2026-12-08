
 #  particle_brush.gd                                                               # 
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


@onready var viewport: SubViewport = $"../SubViewportContainer/SubViewport"
@onready var particles: GPUParticles2D = $"../SubViewportContainer/SubViewport/Node2D/GPUParticles2D2"
@onready var color_picker = $"../Window/VBoxContainer/ColorPickerButton"
@onready var kudukka: Sprite2D = $CanvasLayer/Kudukka
@onready var brush_mat =  $CanvasLayer/SubViewportContainer/SubViewport/GPUParticles2D.process_material as ParticleProcessMaterial
var is_drawing: bool = false
var last_position: Vector2 = Vector2.ZERO


# Brush settings
var base_brush_scale: float = 0.7
#var hdr_bloom_color: #Color = Color(0.604, 0.436, 0.324, 0.2) # Values > 1.0 trigger Bloom
#var hdr_bloom_color: Color = Color(1.0, 1.0, 1.0, 1.0) # Values > 1.0 trigger Bloom
var glow_intensity : float = 1.0

func _ready() -> void:
	particles.modulate = color_picker.color
	# 1. Configure SubViewport for persistent drawing
	viewport.render_target_clear_mode = SubViewport.CLEAR_MODE_NEVER
	viewport.transparent_bg = true
	viewport.disable_3d = true
	# Ensure viewport matches screen size
	viewport.size = get_viewport_rect().size 
	
	# 2. Configure Particles
	particles.emitting = false
	particles.one_shot = false
	particles.lifetime = 0.2 # Short lifetime, viewport keeps the memory!
	#particles.modulate = hdr_bloom_color


func _input(event: InputEvent) -> void:
	# Handle both Mouse and Touch/Stylus presses
	if event is InputEventMouseButton or event is InputEventScreenTouch:
		particles.modulate = color_picker.color
		if event.pressed:
			is_drawing = true
			last_position = event.position
			particles.global_position = event.position
			particles.emitting = true
		else:
			is_drawing = false
			particles.emitting = false


	# Handle Mouse and Touch/Stylus drags
	if event is InputEventMouseMotion or event is InputEventScreenDrag:
		if is_drawing:
			kudukka.position = get_global_mouse_position()
			# Extract pressure (Defaults to 1.0 for standard mouse)
			var pressure: float = 1.0
			if "pressure" in event and event.pressure > 0.0:
				pressure = event.pressure
			
			_draw_smoothed_stroke(event.position, pressure)


func _draw_smoothed_stroke(current_position: Vector2, pressure: float) -> void:
	# 1. Apply Pressure Sensitivity to the particle scale
	var dynamic_scale = base_brush_scale * pressure
	particles.scale = Vector2(dynamic_scale, dynamic_scale)
	
	# 2. Interpolate (Smooth) the gap between the last point and current point
	# If the user moves the pen very fast, we emit particles along the path manually
	var distance = last_position.distance_to(current_position)
	var steps = max(1, int(distance / 5.0)) # A step every 5 pixels
	
	for i in range(steps):
		var t = float(i) / float(steps)
		var smoothed_pos = last_position.lerp(current_position, t)
		
		# Move emitter and force a particle spawn
		particles.global_position = smoothed_pos
		
		# In Godot 4.x, you can force an emission cycle using the particle node
		# Alternatively, relying on the engine's physics interpolation during drag is enough,
		# but manual stepping ensures perfectly smooth curved trails with zero gaps.
		particles.restart() 
	
	last_position = current_position


func _on_h_slider_value_changed(v: float) -> void:
	#brush_mat.scale_min = v; brush_mat.scale_max = v
	base_brush_scale = v
	pass # Replace with function body.
	
#func change_stroke_color(col: Color)->void:
	##var hdr_col = Color(col.r * glow_intensity,col.g * glow_intensity,col.b * glow_intensity,col.a)
	#particles.modulate = col
	##hdr_bloom_color = col

	
	
func _on_amount_slide_value_changed(value: float) -> void:
	particles.amount = value
	pass # Replace with function body.


func _on_speed_scale_value_changed(value: float) -> void:
	particles.speed_scale = value
	pass # Replace with function body.


func _on_explosion_hslide_value_changed(value: float) -> void:
	particles.explosiveness = value
	pass # Replace with function body.


func _on_randomness_hslide_value_changed(value: float) -> void:
	particles.randomness = value
	pass # Replace with function body.


func _on_check_button_toggled(toggled_on: bool) -> void:
	particles.trail_enabled =toggled_on
	
	pass # Replace with function body.


func _on_color_picker_button_color_changed(color: Color) -> void:
	particles.modulate = color_picker.color
	pass # Replace with function body.
