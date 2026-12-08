 ########################################################################## 
 #  lip_sync_player.gd                                                               # 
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


@onready var base_sprite: TextureRect = $BaseSprite
@onready var mouth_sprite: TextureRect = $BaseSprite/MouthSprite
@onready var voice_player: AudioStreamPlayer = $VoicePlayer


var mouth_textures: Dictionary = {}
var rhubarb_cues: Array = []
var is_playing: bool = false


# Rhubarb mouth shapes: A, B, C, D, E, F, G, H, X
func load_character_data(paths: Dictionary) -> void:
		# 1. Load Base Pose
	if FileAccess.file_exists(paths.get("base", "")):
		base_sprite.texture = ImageTexture.create_from_image(Image.load_from_file(paths["base"]))
				
		# 2. Load Mouth Textures (Assumes files are named A.png, B.png, X.png inside the selected folder)
	var mouths_dir = paths.get("mouths", "")
	var shapes = ["A", "B", "C", "D", "E", "F", "G", "H", "X"]
	for shape in shapes:
		var mouth_path = mouths_dir + "/" + shape + ".png"
		if FileAccess.file_exists(mouth_path):
			mouth_textures[shape] = ImageTexture.create_from_image(Image.load_from_file(mouth_path))
						
		# 3. Load Audio
	var audio_path = paths.get("audio", "")
	if FileAccess.file_exists(audio_path):
		var file = FileAccess.open(audio_path, FileAccess.READ)
		var buffer = file.get_buffer(file.get_length())
		var stream = AudioStreamOggVorbis.load_from_buffer(buffer) if audio_path.ends_with(".ogg") else AudioStreamWAV.new()
				# For WAV, you normally load it properly, but Godot 4 requires custom parsing for raw WAV files at runtime. 
				# If using OGG, load_from_buffer works perfectly.
		voice_player.stream = stream


		# 4. Load Rhubarb Data
	var json_path = paths.get("rhubarb", "")
	if FileAccess.file_exists(json_path):
		var json_file = FileAccess.open(json_path, FileAccess.READ)
		var parsed = JSON.parse_string(json_file.get_as_text())
		if parsed and parsed.has("mouthCues"):
			rhubarb_cues = parsed["mouthCues"]


func play() -> void:
	voice_player.play()
	is_playing = true


func _process(delta: float) -> void:
	if not is_playing or rhubarb_cues.is_empty(): return
		
	if not voice_player.playing:
		mouth_sprite.texture = mouth_textures.get("X") # X is usually idle/closed mouth
		is_playing = false
		return
				
		# Synchronize mouth shape with audio playback position
	var current_time = voice_player.get_playback_position()
		
	for cue in rhubarb_cues:
		if current_time >= cue["start"] and current_time <= cue["end"]:
			var shape = cue["value"]
			mouth_sprite.texture = mouth_textures.get(shape)
			break

func set_stage_position(pos_name: String, viewport_size: Vector2) -> void:
		# Centers the pivot, then moves the character to Left, Center, or Right
	var y_pos = viewport_size.y - size.y # Anchor to bottom
		
	if pos_name == "Left":
		position = Vector2(viewport_size.x * 0.15, y_pos)
	elif pos_name == "Right":
		position = Vector2(viewport_size.x * 0.85 - size.x, y_pos)
	else: # Center
		position = Vector2((viewport_size.x - size.x) / 2.0, y_pos)
