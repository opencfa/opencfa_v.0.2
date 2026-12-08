 #  nle_editor.gd                                                               # 
 ########################################################################## 
 #                         This file is part of:                          # 
 #                             Opencfa                                    # 
 #                        https://github.com/opencfa/opencfa              # 
 ########################################################################## 
 # Copyright (c) 2020-present OpenCFA contributors (see AUTHORS.md). # 
 # Copyright (c) 2020-2026 A.S.Sajith.                  # 
 # See license.md for details
  ########################################################################## 


#Mouse button won't work inside dome for pck/ But gamepads and keyboards will work.
#

#```
#To make the timeline wait for the user to complete a task inside the loaded .pck or .tscn file, we need to establish a **Signal Contract** between your main timeline player and the mini-games/scenes you are loading.
#Here is the exact workflow: you tell the timeline to pause its automatic timer, and the loaded scene will emit a specific signal when the player wins or finishes the task, telling the timeline to resume.
#### 1. The "Signal Contract" (For your PCK/Scene files)
#Any interactive scene you build to be imported into this tool must include a specific signal at the top of its root script. Let's call it task_completed.
#Here is what the script on the root node of your main.tscn (inside the .pck) should look like:
#```gdscript
#extends Node2D # Or whatever your root node is
#
#
## 1. Define the exact signal the NLE editor will be listening for
#signal task_completed
#
#
#func _on_player_reached_goal() -> void:
	#print("Player finished the task!")
	#
	## 2. Emit the signal to tell the timeline to move on
	#task_completed.emit() 


extends VBoxContainer

@onready var effect_track = $VBoxContainer/TimelineScroll/TrackVBox/EffectTrack
@onready var effect_host = $MainSplit/VBoxMain/PreviewPanel/LensContainer/SubViewportContainer/PlaybackViewport/EffectHost
@onready var fx_btn = $VBoxContainer/Toolbar/BtnAddEffect
var effect_clip_scene = preload("res://m_paint_nle/EffectClip.tscn")
# Preload your shader files (Create these .gdshader files in your project)
var effect_library = {
	1: preload("res://m_paint_nle/shader/effects/chromatic.gdshader"),
	2: preload("res://m_paint_nle/shader/effects/vhs_glitch.gdshader"),
	3: preload("res://m_paint_nle/shader/effects/chromatic.gdshader"),
	4: preload("res://m_paint_nle/shader/effects/vignette.gdshader")
}


@onready var video_track = $VBoxContainer/TimelineScroll/TrackVBox/VideoTrack
@onready var audio_track = $VBoxContainer/TimelineScroll/TrackVBox/AudioTrack
var active_audio_players: Array[AudioStreamPlayer] = []


@onready var scene_host =$MainSplit/VBoxMain/PreviewPanel/LensContainer/SubViewportContainer/PlaybackViewport/SceneHost
@onready var playback_viewport = $MainSplit/VBoxMain/PreviewPanel/LensContainer/SubViewportContainer/PlaybackViewport
@onready var dome_lens = $MainSplit/VBoxMain/PreviewPanel/DomeLens
#@onready var flat_lens = $MainSplit/VBoxMain/PreviewPanel/FlatLens
@onready var toggle_dome = $VBoxContainer/Toolbar/ToggleDom
@onready var lens_conatainer = $MainSplit/VBoxMain/PreviewPanel/LensContainer
var default_text_pos: Vector2
var text_tween: Tween


#@onready var track_container = $VBoxContainer/TimelineScroll/TrackContainer
@onready var file_dialog = $FileDialog

@onready var display_rect = $MainSplit/VBoxMain/PreviewPanel/LensContainer/SubViewportContainer/PlaybackViewport/DisplayRect
#@onready var display_sprite = $MainSplit/VBoxMain/PreviewPanel/LensContainer/SubViewportContainer/PlaybackViewport/DisplayTextureRect
@onready var overlay_text = $MainSplit/VBoxMain/PreviewPanel/LensContainer/SubViewportContainer/PlaybackViewport/Control/OverlayText
#@onready var overlay_text = $MainSplit/VBoxMain/PreviewPanel/LensContainer/SubViewportContainer/PlaybackViewport/OverlayText
@onready var bgm_player = $MainSplit/VBoxMain/PreviewPanel/BGMPlayer
@onready var playback_timer = $PlaybackTimer
@onready var timeline_scroll = $VBoxContainer/TimelineScroll
@onready var vbox_for_timeline = $VBoxContainer

@onready var btn_play = $VBoxContainer/Toolbar/BtnPlay
@onready var btn_add_clip = $VBoxContainer/Toolbar/BtnAddClip
@onready var btn_audio = $VBoxContainer/Toolbar/BtnAddAudio
@onready var toolbar = $VBoxContainer/Toolbar
@onready var btn_save_timeline = $VBoxContainer/Toolbar/BtnSaveTimeLine
@onready var btn_load_timeline =  $VBoxContainer/Toolbar/BtnLoadTimeline
@onready var btn_stop = $VBoxContainer/Toolbar/BtnStop

@onready var bin_grid = $MainSplit/ProjectBin/BinScroll/BinGrid

@onready var btn_add_to_bin = $MainSplit/ProjectBin/BinToolbar/BtnAddToBin
#$MainSplit/ProjectBin/BinToolbar/BtnAddToBin
@onready var toggle_maximize = $VBoxContainer/Toolbar/ToggleMaximize
#$MainSplit/VBoxMain/Toolbar/ToggleMaximize
@onready var split_container = $MainSplit
@onready var project_bin = $MainSplit/ProjectBin
@onready var preview_panel = $MainSplit/VBoxMain/PreviewPanel


var clip_scene = preload("res://m_paint_nle/TimelineClip.tscn")
var is_playing: bool = false
var current_play_index: int = 0
var timeline_music_path: String = ""

@onready var lbl_total_duration = $VBoxContainer/Toolbar/LblTotalDuration

func _ready() -> void:
	# Calculate duration whenever a node enters/leaves the timeline track
	video_track.child_entered_tree.connect(func(node): _update_total_duration())
	video_track.child_exiting_tree.connect(func(node): _update_total_duration())
	fx_btn.pressed.connect(_add_effect_clip)
		## Toggle Dome Projection
	#toggle_dome.toggled.connect(func(toggled_on: bool):
		#dome_lens.visible = toggled_on
	#)
	#playback_timer.timeout.connect(_play_next_clip)

	
	 # Save the original position of the text for resetting
	await get_tree().process_frame
	default_text_pos = overlay_text.position
	
	file_dialog.file_selected.connect(_on_file_selected)
	btn_add_clip.pressed.connect(func(): _open_file_dialog("clip"))
	btn_audio.pressed.connect(func(): _open_file_dialog("audio"))
	#btn_save_timeline.pressed.connect(func(): _save_timeline_data("user://presentation.json"))
	
	btn_play.pressed.connect(_start_playback)
	btn_stop.pressed.connect(_stop_playback)
	playback_timer.timeout.connect(_play_next_clip)
	
	btn_save_timeline.pressed.connect(func(): _open_file_dialog("save_timeline"))
	btn_load_timeline.pressed.connect(func(): _open_file_dialog("load_timeline"))

	btn_add_to_bin.pressed.connect(func(): _open_file_dialog("bin"))
	
	dome_lens.gui_input.connect(_on_dome_gui_input)
	# ... [Keep existing ready logic] ...
	
	# Send the pristine 2:1 viewport texture to the dome shader
	var mat = dome_lens.material as ShaderMaterial
	if mat:
		dome_lens.visible = toggle_dome.button_pressed
	
		mat.set_shader_parameter("source_texture", playback_viewport.get_texture())
		
		lens_conatainer.visible = !toggle_dome.button_pressed
	# Toggle Dome Projection
	toggle_dome.toggled.connect(func(toggled_on: bool):
		dome_lens.visible = toggled_on
		lens_conatainer.visible =!toggled_on
			# Optionally hide the raw viewport output when the dome is active
		playback_viewport.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	)

# 3. Handle Keyboard and Gamepad inputs for the Dome
func _unhandled_input(event: InputEvent) -> void:
	if is_playing and event.is_action_pressed("ui_cancel"):
		_stop_playback()
		return
	# If dome is on, push all non-mouse inputs (keyboard/joypad) straight to the game
	#if toggle_dome.button_pressed and not (event is InputEventMouse):
	if toggle_dome.button_pressed and not (event is InputEventMouse):
		playback_viewport.push_input(event)
		
#input for dome for pck etc
#func _unhandled_input(event: InputEvent) -> void:
#
	#if is_playing and event.is_action_pressed("ui_cancel"):
		#_stop_playback()
		#return
	#if toggle_dome.button_pressed and not(event is InputEventMouse):
		#playback_viewport.push_input(event)

# 4. Handle mathematically warped Mouse inputs for the Dome
func _on_dome_gui_input(event: InputEvent) -> void:
	if event is InputEventMouse:
		# Clone the event so we can edit its coordinates
		var warped_event = event.duplicate()
		var rect_size = dome_lens.size
		
		# Normalize mouse position (0.0 to 1.0)
		var uv = event.position / rect_size
		var aspect = rect_size.y / rect_size.x
		
		# Center UVs and apply aspect ratio correction (matching the shader)
		var centered_uv = uv - Vector2(0.5, 0.5)
		centered_uv.x *= aspect
		
		var zoom = 1.0 # Change this if you altered the zoom uniform in the shader
		var rotation_degrees = -90.0
		
		# Calculate radius distance from center
		var radius = centered_uv.length() * 2.0 / zoom
		
		# Only inject input if the mouse is physically inside the circular projector lens
		if radius <= 1.0:
			var theta = atan2(centered_uv.y, centered_uv.x) + deg_to_rad(rotation_degrees)
			
			# Map polar coordinates back to 2:1 Equirectangular space
			var polar_u = fposmod((theta / TAU) + 0.5, 1.0) # TAU is 2 * PI
			var polar_v = clamp(radius, 0.0, 1.0)
			
			# Convert back to actual pixels for the SubViewport (e.g., 2048x1024)
			var target_pos = Vector2(polar_u * playback_viewport.size.x, polar_v * playback_viewport.size.y)
			
			warped_event.position = target_pos
			warped_event.global_position = target_pos
			
			# Inject the modified mouse event into the hidden viewport
			playback_viewport.push_input(warped_event)
#Enable OS Drag and Drop
#get_viewport().files_dropped.connect(_on_os_files_dropped)
#func _open_file_dialog(mode: String) -> void:
	#if mode == "clip":
		#file_dialog.filters = PackedStringArray(["*.png, *.jpg, *.jpeg ; Images", "*.flowmap ; Flowmap V2 Data", "*.pck, *.tscn ; Godot Scenes"])
	#elif mode == "audio":
		#file_dialog.filters = PackedStringArray(["*.ogg, *.wav, *.mp3 ; Audio Files"])
	#file_dialog.popup_centered(Vector2(600, 400))

# Update the _open_file_dialog function:

func _open_file_dialog(mode: String) -> void:
	file_dialog.set_meta("dialog_mode", mode)
		
	if mode == "save_timeline":
		file_dialog.file_mode = FileDialog.FILE_MODE_SAVE_FILE
		file_dialog.filters = PackedStringArray(["*.json ; Timeline Data"])
	else:
		file_dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
		
	if mode == "clip" or mode == "bin":
		file_dialog.filters = PackedStringArray(["*.png, *.jpg, *.jpeg ; Images", "*.flowmap ; Flowmap V2 Data", "*.pck, *.tscn ; Godot Scenes"])
	elif mode == "audio":
		file_dialog.filters = PackedStringArray(["*.ogg, *.wav, *.mp3 ; Audio Files"])
	elif mode == "load_timeline":
		file_dialog.filters = PackedStringArray(["*.json ; Timeline Data"])
		
		# Store the mode temporarily so _on_file_selected knows what to do
	file_dialog.set_meta("dialog_mode", mode)
	file_dialog.popup_centered(Vector2(600, 400))
	

#func _on_file_selected(path: String) -> void:
	#var ext = path.get_extension().to_lower()
	#match ext:
		#"ogg", "wav", "mp3":
			#timeline_music_path = path
			#print("Audio track set: ", path)
		#"flowmap", "png", "jpg", "jpeg", "pck", "tscn":
			#_create_clip_ui(path, ext)
# Update the _on_file_selected function:
#func _on_file_selected(path: String) -> void:
	#var mode = file_dialog.get_meta("dialog_mode")
	#if mode == "load_timeline":
		#_load_timeline_data(path)
		#return
#
#
	#var ext = path.get_extension().to_lower()
	#match ext:
		#"ogg", "wav", "mp3":
			#timeline_music_path = path
			#print("Audio track set: ", path)
		#"flowmap", "png", "jpg", "jpeg", "pck", "tscn":
			#_create_clip_ui(path, ext)

# Update your file routing logic:

#func _on_file_selected(path: String) -> void:
	#var mode = file_dialog.get_meta("dialog_mode")
	#var ext = path.get_extension().to_lower()
	#print("File selected",path,"| Mode:", mode)
	#if mode == "load_timeline":
		#_load_timeline_data(path)
	#elif mode == "audio":
		#timeline_music_path = path
	#elif mode == "bin":
		#_add_to_project_bin(path, ext)
	#elif mode == "clip":
		#_create_clip_ui(path, ext)
func _on_file_selected(path: String) -> void:
	#var mode = file_dialog.get_meta("dialog_mode")
	#var ext = path.get_extension().to_lower()
	#
	#if mode == "load_timeline":
		#_load_timeline_data(path)
	#elif mode == "bin":
		#_add_to_project_bin(path, ext)
	#elif ext in ["ogg", "mp3"]:
		#_create_audio_clip_ui(path)
	#elif ext in ["flowmap", "png", "jpg", "jpeg", "pck", "tscn"]:
		#_create_clip_ui(path, ext)
		#
		#
#
	## We reuse your existing clip scene, but style it for audio
	#var clip_node = clip_scene.instantiate()
	#audio_track.add_child(clip_node)
	#
	## Pass a generic audio icon or placeholder instead of a video thumbnail
	#var audio_icon = PlaceholderTexture2D.new()
	#audio_icon.size = Vector2(128, 72)
	#clip_node.setup(path, audio_icon, 5.0)
	#
	## Hide the text overlay input since audio doesn't need on-screen text
	#clip_node.overlay_input.hide()
	var mode = file_dialog.get_meta("dialog_mode")
	var ext = path.get_extension().to_lower()
	
	if mode == "save_timeline":
		_save_timeline_data(path)
	elif mode == "load_timeline":
		_load_timeline_data(path)
	elif mode == "audio":
		_create_audio_clip_ui(path)
	elif mode == "bin":
		_add_to_project_bin(path, ext)
	elif mode == "clip":
		_create_clip_ui(path, ext)
	
func _add_to_project_bin(path: String, ext: String) -> void:
	print("Generating bin item for:",path)
	var thumbnail = null
	if ext in ["png", "jpg", "jpeg"]:
		var img = Image.load_from_file(path)
		if img:
			img.resize(128, 72,Image.INTERPOLATE_BILINEAR)
			thumbnail = ImageTexture.create_from_image(img)
	elif ext == "flowmap":
		thumbnail = _extract_flowmap_thumbnail(path)
		
	var bin_item = TextureRect.new()
	bin_item.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bin_item.custom_minimum_size = Vector2(100, 56)
	bin_item.texture = thumbnail if thumbnail else PlaceholderTexture2D.new()
	bin_item.tooltip_text = path.get_file()
	
	# Attach a dynamic drag script to the item
	var script = GDScript.new()
	script.source_code = """
extends TextureRect
var file_path = ""
func _get_drag_data(at_position: Vector2) -> Variant:
	var preview = TextureRect.new()
	preview.texture = texture
	preview.expand_mode = EXPAND_IGNORE_SIZE
	preview.custom_minimum_size = size
	preview.modulate.a = 0.7
	var control = Control.new()
	control.add_child(preview)
	preview.position = -preview.custom_minimum_size / 2.0
	set_drag_preview(control)
	return {"type": "bin_file", "path": file_path}
	"""
	script.reload()
	bin_item.set_script(script)
	bin_item.set("file_path", path)
	#double click to add to timeline
	bin_item.gui_input.connect(func(event:InputEvent):
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.double_click:
			
			print("bin item double clicked",path)
			_create_clip_ui(path,path.get_extension().to_lower()))
	bin_grid.add_child(bin_item)
	#toolbar.add_child(bin_item)
	#print("successfully added")
	
	
func _create_clip_ui(path: String, ext: String) -> void:
	var thumbnail: Texture2D = null
	
	if ext in ["png", "jpg", "jpeg"]:
		var img = Image.load_from_file(path)
		if img:
			img.resize(128, 72, Image.INTERPOLATE_BILINEAR)
			thumbnail = ImageTexture.create_from_image(img)
			
	elif ext == "flowmap":
		thumbnail = _extract_flowmap_thumbnail(path)
		
	var clip_node = clip_scene.instantiate()
	
	video_track.add_child(clip_node)
	clip_node.setup(path, thumbnail)
	clip_node.duration_box.value_changed.connect(func(new_val): _update_total_duration())
	# Listen for when the user manually changes the SpinBox value
	
	


func _extract_flowmap_thumbnail(path: String) -> Texture2D:
	var file = FileAccess.open(path, FileAccess.READ)
	if not file: return null
	var data = file.get_var()
	file.close()
	
	if typeof(data) == TYPE_DICTIONARY and data.get("magic") == "FLOWMAP_V2" and data.has("art"):
		var art_data = data["art"]
		var img = Image.create_from_data(art_data["width"], art_data["height"], false, art_data["format"], art_data["pixel_data"])
		if img and not img.is_empty():
			img.resize(128, 72, Image.INTERPOLATE_BILINEAR)
			return ImageTexture.create_from_image(img)
	return null


#func _save_timeline_data(save_path: String) -> void:
	#var timeline_data = {
		#"music_path": timeline_music_path,
		#"slides": []
	#}
	#for child in video_track.get_children():
		#if child.has_method("get_clip_data"):
			#timeline_data["slides"].append(child.get_clip_data())
			#
	#var file = FileAccess.open(save_path, FileAccess.WRITE)
	#if file:
		#file.store_string(JSON.stringify(timeline_data, "\t"))
		#file.close()
		#print("Timeline exported to ", save_path)


#func _start_playback() -> void:
	#if track_container.get_child_count() == 0: return
	#is_playing = true
	#current_play_index = 0
	#
	#if timeline_music_path != "" and FileAccess.file_exists(timeline_music_path):
		#var audio_stream = load(timeline_music_path) as AudioStream
		#bgm_player.stream = audio_stream
		#bgm_player.play()
		#
	#_apply_clip(current_play_index)
#func _start_playback() -> void:
	#if track_container.get_child_count() == 0: return
	#is_playing = true
	#current_play_index = 0
	#
	#if toggle_maximize.button_pressed:
		#project_bin.hide()
		#toolbar.hide()
		#timeline_scroll.hide()
		#vbox_for_timeline.hide()
	##if timeline_music_path != "" and FileAccess.file_exists(timeline_music_path):
		##var audio_stream = load(timeline_music_path) as AudioStream
		##bgm_player.stream = audio_stream
		##bgm_player.play()
	#if timeline_music_path != "" and FileAccess.file_exists(timeline_music_path):
		#var ext = timeline_music_path.get_extension().to_lower()
		#var audio_stream: AudioStream = null
		#
		#if ext == "ogg":
			## Native Godot 4 runtime loader for OGG
			#audio_stream = AudioStreamOggVorbis.load_from_file(timeline_music_path)
			#
		#elif ext == "mp3":
			## Manual byte-buffer loading for MP3
			#var file = FileAccess.open(timeline_music_path, FileAccess.READ)
			#if file:
				#audio_stream = AudioStreamMP3.new()
				#audio_stream.data = file.get_buffer(file.get_length())
				#file.close()
		#else:
			#printerr("Unsupported runtime audio format. Please use .ogg or .mp3")
			#
		#if audio_stream:
			#bgm_player.stream = audio_stream
			#bgm_player.play()
		#
	#_apply_clip(current_play_index)
	#
func _stop_playback() -> void:
	#is_playing = false
	#playback_timer.stop()
	#bgm_player.stop()
	
	
	is_playing = false
	playback_timer.stop()
	overlay_text.text = ""
	bgm_player.stop()
	display_rect.texture = null
	# Purge all currently running audio streams
	for player in active_audio_players:
		if is_instance_valid(player):
			player.stop()
			player.queue_free()
	active_audio_players.clear()
	# Restore the UI
	project_bin.show()
	toolbar.show()
	timeline_scroll.show()
	vbox_for_timeline.show()
	
		# Clear active effects
	var mat = effect_host.material as ShaderMaterial
	if mat:
		mat.shader = null
		effect_host.hide()

	for child in scene_host.get_children():
		child.queue_free()
		
		
#func _stop_playback() -> void:
	#is_playing = false
	#playback_timer.stop()
	#bgm_player.stop()
	#overlay_text.text = ""
	#display_sprite.texture = null
	#if display_sprite.material:
		#display_sprite.material.set_shader_parameter("flow_map", null)

func _start_playback() -> void:
	if video_track.get_child_count() == 0: return
	is_playing = true
	current_play_index = 0
	
	if toggle_maximize.button_pressed:
		project_bin.hide()
		toolbar.hide()
		timeline_scroll.hide()
		vbox_for_timeline.hide()
		
	_schedule_audio_track()
	_schedule_effects_track() # <-- Add this
	_apply_clip(current_play_index)
	
func _schedule_audio_track() -> void:
	var accumulate_time: float = 0.0
	
	for clip in audio_track.get_children():
		var data = clip.get_clip_data()
		var duration = data["duration"]
		var path = data["file"]
		
		if duration > 0 and path != "":
			_play_audio_delayed(path, accumulate_time, duration)
			
		accumulate_time += duration


func _play_audio_delayed(path: String, delay: float, duration: float) -> void:
	var ext = path.get_extension().to_lower()
	var stream: AudioStream = null
	
	# 1. Load the audio file at runtime
	if ext == "ogg":
		stream = AudioStreamOggVorbis.load_from_file(path)
	elif ext == "mp3":
		var file = FileAccess.open(path, FileAccess.READ)
		if file:
			stream = AudioStreamMP3.new()
			stream.data = file.get_buffer(file.get_length())
			file.close()
			
	if not stream: return


	# 2. Spawn a temporary player for this specific clip
	var player = AudioStreamPlayer.new()
	player.stream = stream
	add_child(player)
	active_audio_players.append(player)
	
	# 3. Wait for this clip's place in the timeline
	if delay > 0:
		await get_tree().create_timer(delay, false).timeout
		
	# Abort if the user clicked stop while we were waiting
	if not is_playing or not is_instance_valid(player):
		if is_instance_valid(player): player.queue_free()
		return
		
	player.play()
	
	# 4. Stop and destroy the player when its duration ends
	await get_tree().create_timer(duration, false).timeout
	if is_instance_valid(player):
		player.stop()
		active_audio_players.erase(player)
		player.queue_free()
		
func _play_next_clip() -> void:
	current_play_index += 1
	if current_play_index < video_track.get_child_count():
		_apply_clip(current_play_index)
	else:
		_stop_playback()


#func _apply_clip(index: int) -> void:
	#var clip_node = track_container.get_child(index)
	#var clip_data = clip_node.get_clip_data()
	#
	#overlay_text.text = clip_data["text"]
	#_decode_media(clip_data["file"])
	#
	#if clip_data["duration"] > 0:
		#playback_timer.start(clip_data["duration"])
func _apply_clip(index: int) -> void:
	var clip_node = video_track.get_child(index)
	var clip_data = clip_node.get_clip_data()
	var duration = clip_data["duration"]
	var effect = clip_data.get("text_effect", 0)
	
	# 1. Decode Media (Images, Flowmaps, PCKs)
	_decode_media(clip_data["file"])
	
	# 2. Reset Text States from any previous animations
	if text_tween and text_tween.is_valid():
		text_tween.kill() # Stop previous animation
		
	overlay_text.text = clip_data["text"]
	overlay_text.modulate.a = 1.0
	overlay_text.visible_ratio = 1.0
	overlay_text.position = default_text_pos
	
	# Only process text animations if there is actually text
	if clip_data["text"].length() > 0 and duration > 0:
		text_tween = create_tween()
		
		match effect:
			0: # NONE (Default)
				overlay_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				
			1: # FADE IN / FADE OUT
				overlay_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				overlay_text.modulate.a = 0.0
				
				# Fade in for 1 second, stay visible, fade out in the last 1 second
				var fade_time = min(1.0, duration * 0.3)
				text_tween.tween_property(overlay_text, "modulate:a", 1.0, fade_time)
				
				if duration > fade_time * 2:
					text_tween.tween_interval(duration - (fade_time * 2))
					text_tween.tween_property(overlay_text, "modulate:a", 0.0, fade_time)
					
			2: # TYPEWRITER
				overlay_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				overlay_text.visible_ratio = 0.0
				
				# Type out over the first 60% of the clip duration
				var type_time = duration * 0.6
				text_tween.tween_property(overlay_text, "visible_ratio", 1.0, type_time)
				
			3: # SCROLL (Marquee)
				overlay_text.autowrap_mode = TextServer.AUTOWRAP_OFF # Force single line
				
				# Calculate screen bounds and text width
				var screen_width = preview_panel.size.x
				var text_width = overlay_text.get_minimum_size().x
				
				# Start off-screen to the right
				overlay_text.position.x = screen_width
				
				# Move completely off-screen to the left over the entire duration
				text_tween.tween_property(overlay_text, "position:x", -text_width, duration)

	# 3. Handle Timing
	if duration > 0:
		playback_timer.start(duration)

func _decode_media(path: String) -> void:
	var ext = path.get_extension().to_lower()
		# 1. Clear previous visual states
	display_rect.texture = null
	for child in scene_host.get_children():
		child.queue_free()
		
	# Reset display state
	display_rect.texture = null
	if display_rect.material:
		display_rect.material.set_shader_parameter("flow_map", null)
	
	if ext in ["png", "jpg", "jpeg"]:
		#display_sprite.texture = load(path) # Or Image.load_from_file for external paths
		var img = Image.load_from_file(path)
		if(img):
			display_rect.texture = ImageTexture.create_from_image(img)
			
		#####################################################
	if ext =="pck":
		#var success = ProjectSettings.load_resource_pack(path)
		#if success and ResourceLoader.exists("res://main.tscn"):
			#var scene = load("res://main.tscn").instantiate()
			#scene_host.add_child(scene)
		#else:
			#printerr("Failed to load PCK or missing 'res://main.tscn' inside: ", path)
		var success = ProjectSettings.load_resource_pack(path)
		if success and ResourceLoader.exists("res://main.tscn"):
			var scene = load("res://main.tscn").instantiate()
			scene_host.add_child(scene)
				
				# Check for the contract signal and connect it.
				# Why this signal is necessary: Otherwise the pck or tscn will
				# play for the duration then it yeild to next clip in timeline.
				# So it is necessary to stop the scene for the 
				#user to do interactive tasks in the scene
				
			if scene.has_user_signal("task_completed") or scene.has_signal("task_completed"):
				scene.task_completed.connect(_play_next_clip)
		else:
			printerr("Failed to load PCK or missing 'res://main.tscn' inside: ", path)

	
		if ext =="tscn":
			## Instantiate local scenes directly
			#if ResourceLoader.exists(path):
				#var scene = load(path).instantiate()
				#scene_host.add_child(scene)
			if ResourceLoader.exists(path):
				var scene = load(path).instantiate()
				scene_host.add_child(scene)
				
				# Check for the contract signal and connect it
				if scene.has_user_signal("task_completed") or scene.has_signal("task_completed"):
					scene.task_completed.connect(_play_next_clip)
	#######################################################	
	
	
	
	elif ext == "flowmap":
		var file = FileAccess.open(path, FileAccess.READ)
		if not file: return
		var data = file.get_var()
		file.close()
		
		if typeof(data) == TYPE_DICTIONARY and data.get("magic") == "FLOWMAP_V2":
			if data.has("art"):
				var a_data = data["art"]
				var a_img = Image.create_from_data(a_data["width"], a_data["height"], false, a_data["format"], a_data["pixel_data"])
				display_rect.texture = ImageTexture.create_from_image(a_img)
				
			var f_data = data["flow"]
			var f_img = Image.create_from_data(f_data["width"], f_data["height"], false, f_data.get("format", Image.FORMAT_RGBA8), f_data["pixel_data"])
			if display_rect.material:
				display_rect.material.set_shader_parameter("flow_map", ImageTexture.create_from_image(f_img))


# Add the new Load function:
#func _load_timeline_data(load_path: String) -> void:
	#var file = FileAccess.open(load_path, FileAccess.READ)
	#if not file: return
	#
	#var json_text = file.get_as_text()
	#file.close()
	#
	#var timeline_data = JSON.parse_string(json_text)
	#if typeof(timeline_data) != TYPE_DICTIONARY: return
	#
	## Wipe the current timeline
	#for child in video_track.get_children():
		#child.queue_free()
		#
	#timeline_music_path = timeline_data.get("music_path", "")
	#
	## Rebuild the clips
	#var slides = timeline_data.get("slides", [])
	#for slide in slides:
		#var file_path = slide.get("file", "")
		#var ext = file_path.get_extension().to_lower()
		#
		#var thumbnail: Texture2D = null
		#if ext in ["png", "jpg", "jpeg"]:
			#var img = Image.load_from_file(file_path)
			#if img:
				#img.resize(128, 72, Image.INTERPOLATE_BILINEAR)
				#thumbnail = ImageTexture.create_from_image(img)
		#elif ext == "flowmap":
			#thumbnail = _extract_flowmap_thumbnail(file_path)
			#
		#var clip_node = clip_scene.instantiate()
		#video_track.add_child(clip_node)
		#
		## Inject the saved data back into the UI
		#clip_node.setup(file_path, thumbnail, slide.get("duration", 5.0),slide.get("text_effect", 0))
		#clip_node.overlay_input.text = slide.get("text", "")
		#
	#print("Timeline loaded successfully.")


func _add_effect_clip() -> void:
	var clip_node = effect_clip_scene.instantiate()
	effect_track.add_child(clip_node)
	clip_node.setup(5.0, 0)

#Just like the audio track, we will read the effects track left-to-right and swap the shader on the EffectHost asynchronously.
#Update your playback routing in nle_editor.gd:




func _schedule_effects_track() -> void:
	var accumulate_time: float = 0.0
	
	for clip in effect_track.get_children():
		var data = clip.get_clip_data()
		var duration = data["duration"]
		var effect_idx = data["effect_idx"]
		
		if duration > 0:
			_play_effect_delayed(effect_idx, accumulate_time, duration)
			
		accumulate_time += duration


func _play_effect_delayed(effect_idx: int, delay: float, duration: float) -> void:
	# 1. Wait for this effect's turn
	if delay > 0:
		await get_tree().create_timer(delay, false).timeout
		
	if not is_playing: return
	
	# 2. Apply the chosen shader from the library
	var mat = effect_host.material as ShaderMaterial
	if effect_idx == 0 or not effect_library.has(effect_idx):
		mat.shader = null
		effect_host.hide()
	else:
		mat.shader = effect_library[effect_idx]
		effect_host.show()
	# 3. Wait for the duration, then clear it
	await get_tree().create_timer(duration, false).timeout
	if not is_playing: return
	
	# Only clear it if a new effect hasn't already overwritten it
	if mat.shader == effect_library.get(effect_idx):
		mat.shader = null
		effect_host.hide()

func _save_timeline_data(save_path: String) -> void:

	var timeline_data = {
		"video_track": [],
		"audio_track": [],
		"effect_track": []
	}
	
	# Extract data from all 3 tracks
	for child in video_track.get_children():
		if child.has_method("get_clip_data"):
			timeline_data["video_track"].append(child.get_clip_data())
			
	for child in audio_track.get_children():
		if child.has_method("get_clip_data"):
			timeline_data["audio_track"].append(child.get_clip_data())
			
	for child in effect_track.get_children():
		if child.has_method("get_clip_data"):
			timeline_data["effect_track"].append(child.get_clip_data())
			
	# Write to disk
	var file = FileAccess.open(save_path, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(timeline_data, "\t"))
		file.close()
		print("Timeline successfully saved to: ", save_path)


func _load_timeline_data(load_path: String) -> void:
	var file = FileAccess.open(load_path, FileAccess.READ)
	if not file: return
	var json_text = file.get_as_text()
	file.close()
	
	var data = JSON.parse_string(json_text)
	if typeof(data) != TYPE_DICTIONARY:
		printerr("Failed to parse timeline JSON.")
		return
	
	# 1. Wipe current timeline
	for child in video_track.get_children(): child.queue_free()
	for child in audio_track.get_children(): child.queue_free()
	for child in effect_track.get_children(): child.queue_free()
	
	# Wait one frame for nodes to safely delete
	await get_tree().process_frame
	
	# 2. Rebuild Video Track
	for slide in data.get("video_track", []):
		var path = slide.get("file", "")
		var ext = path.get_extension().to_lower()
		var thumbnail: Texture2D = null
		
		# Generate thumbnail
		if ext in ["png", "jpg", "jpeg"]:
			var img = Image.load_from_file(path)
			if img:
				img.resize(128, 72, Image.INTERPOLATE_BILINEAR)
				thumbnail = ImageTexture.create_from_image(img)
		elif ext == "flowmap":
			thumbnail = _extract_flowmap_thumbnail(path)
			
		var clip_node = clip_scene.instantiate()
		video_track.add_child(clip_node)
		
		# Restore saved data (Path, Thumbnail, Duration, Text Effect index)
		clip_node.setup(path, thumbnail, slide.get("duration", 5.0), slide.get("text_effect", 0))
		clip_node.duration_box.value_changed.connect(func(new_val): _update_total_duration())
		clip_node.overlay_input.text = slide.get("text", "")
		
	# 3. Rebuild Audio Track
	for audio_data in data.get("audio_track", []):
		var clip_node = clip_scene.instantiate()
		audio_track.add_child(clip_node)
		
		var audio_icon = PlaceholderTexture2D.new()
		audio_icon.size = Vector2(128, 72)
		clip_node.setup(audio_data.get("file", ""), audio_icon, audio_data.get("duration", 5.0))
		clip_node.overlay_input.hide()
		
	# 4. Rebuild Effects Track
	for fx_data in data.get("effect_track", []):
		var clip_node = effect_clip_scene.instantiate()
		effect_track.add_child(clip_node)
		clip_node.setup(fx_data.get("duration", 5.0), fx_data.get("effect_idx", 0))
		
	print("Timeline successfully loaded from: ", load_path)
	#_update_total_duration()

func _create_audio_clip_ui(path: String) -> void:
	# We reuse your existing clip scene, but style it for audio
	var clip_node = clip_scene.instantiate()
	audio_track.add_child(clip_node)
	
	# Pass a generic audio icon or placeholder instead of a video thumbnail
	var audio_icon = PlaceholderTexture2D.new()
	audio_icon.size = Vector2(128, 72)
	clip_node.setup(path, audio_icon, 5.0)
	
	# Hide the text overlay input since audio doesn't need on-screen text
	clip_node.overlay_input.hide()
	
func _update_total_duration() -> void:
	# Await one frame in case a clip is currently being deleted so it isn't counted
	await get_tree().process_frame
	
	var total: float = 0.0
	for child in video_track.get_children():
		if child.has_method("get_clip_data"):
			total += child.get_clip_data()["duration"]
			
	lbl_total_duration.text = "Total: %.1f s" % total
