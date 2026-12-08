 #  viewer_main.gd                                                               # 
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


@onready var bg_texture: TextureRect = $BackgroundLayer/BackgroundTexture
@onready var character_label: Label = $UILayer/DialogPanel/VBoxContainer/CharacterLabel
@onready var dialog_text: RichTextLabel = $UILayer/DialogPanel/VBoxContainer/DialogText
@onready var next_btn: Button = $UILayer/NextButton


var story_data: Dictionary = {}
var current_node_id: String = ""

const LIP_SYNC_SCENE = preload("res://graph_story_editor/Editor/nodes/lip_sync_player.tscn")
var current_character: Control = null
var active_characters: Array[Control] = []

func _ready() -> void:
	next_btn.pressed.connect(_advance_story)
		# If running as standalone app, uncomment the next line:
		# load_story("user://story.json")


# Used by the Standalone Viewer app
func load_story(path: String) -> void:
	reset_viewer() # <--- Clears the slate before playing
	var file = FileAccess.open(path, FileAccess.READ)
	if not file: return
	load_from_data(JSON.parse_string(file.get_as_text()))


# Used by the Editor Preview
func load_from_data(data: Dictionary) -> void:
	reset_viewer() # <--- Clears the slate before playing
	story_data = data
	_start_playback()

func play_node(node_id: String) -> void:
	if not story_data["nodes"].has(node_id): return
	var node_info = story_data["nodes"][node_id]
		
	match node_info["type"]:
		"DialogNode":
			character_label.text = node_info.get("character", "")
			dialog_text.text = node_info.get("text", "")
						
		"MediaNode":
						# Load external file directly from the filesystem
			var img = Image.load_from_file(node_info.get("file_path", ""))
			if img:
				bg_texture.texture = ImageTexture.create_from_image(img)
						# Fast-forward to the next node immediately after setting background
			_advance_story()
		"ShaderNode":
			if node_info["shader_type"] == "None":
				bg_texture.material = null
			else:
				_apply_shader(node_info["shader_type"], node_info["parameters"])
			_advance_story() # Immediately move to the next node (dialog/media)
			
		"FlowmapNode":
						# 1. Load Base Image
			var base_img_path = node_info.get("base_path", "")
			if FileAccess.file_exists(base_img_path):
				var img = Image.load_from_file(base_img_path)
				if img: bg_texture.texture = ImageTexture.create_from_image(img)
						
						# 2. Setup the Shader
			var mat = ShaderMaterial.new()
			mat.shader = preload("res://graph_story_editor/Viewer/viewer_shaders/advection.gdshader") # Path to your shader
			mat.set_shader_parameter("strength", node_info.get("strength", 0.1))
			mat.set_shader_parameter("speed", node_info.get("speed", 1.0))
						
						# 3. Load and assign Flowmap Image to the Shader
			var flow_img_path = node_info.get("flowmap_path", "")
			if FileAccess.file_exists(flow_img_path):
				var flow_img = Image.load_from_file(flow_img_path)
				if flow_img:
					var flow_tex = ImageTexture.create_from_image(flow_img)
					mat.set_shader_parameter("flowmap", flow_tex)
										
						# 4. Apply Material
			bg_texture.material = mat
			bg_texture.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
						
						# 5. HALT EXECUTION (Wait for user)
			dialog_text.text = "[Cinematic View - Press Next or Space to Continue]"
			character_label.text = ""
			next_btn.disabled = false
			next_btn.grab_focus()
		"CharacterNode":
						# 1. Wipe previous background and characters
					bg_texture.texture = null
					bg_texture.material = null
					for c in active_characters:
						if is_instance_valid(c): c.queue_free()
					active_characters.clear()
						
						# 2. Spawn the single character
					var path_dict = node_info.get("paths", {})
					var char_inst = LIP_SYNC_SCENE.instantiate()
					$CharacterLayer.add_child(char_inst)
					active_characters.append(char_inst)
						
					char_inst.load_character_data(path_dict)
					if path_dict.get("audio", "") != "":
						char_inst.play()
								
					dialog_text.text = "[Speaking]"
					next_btn.disabled = false
					next_btn.grab_focus()


		"StageNode":
						# 1. Wipe previous characters and effects
					for c in active_characters:
						if is_instance_valid(c): c.queue_free()
					active_characters.clear()
					bg_texture.material = null
						
						# 2. Load Stage Background
					var bg_path = node_info.get("bg_path", "")
					if FileAccess.file_exists(bg_path):
						var img = Image.load_from_file(bg_path)
						if img: bg_texture.texture = ImageTexture.create_from_image(img)
					else:
						bg_texture.texture = null
								
						# 3. Spawn multiple characters
					for char_data in node_info.get("characters", []):
						var char_inst = LIP_SYNC_SCENE.instantiate()
						$CharacterLayer.add_child(char_inst)
						active_characters.append(char_inst)
								
						char_inst.load_character_data(char_data)
						char_inst.set_stage_position(char_data.get("position", "Center"), get_viewport_rect().size)
								
						if char_data.get("audio", "") != "":
							char_inst.play()
						
					dialog_text.text = "[Scene Playing]"
					next_btn.disabled = false
					next_btn.grab_focus()
		#"CharacterNode":
						   ## Clear previous character if exists
			#if is_instance_valid(current_character):
				#current_character.queue_free()
			#
						   ## Spawn new character and add it to the CharacterLayer (Layer 1)
			#current_character = LIP_SYNC_SCENE.instantiate()
			#$CharacterLayer.add_child(current_character) # Make sure you have a CanvasLayer named CharacterLayer!
   #
			#current_character.load_character_data(node_info.get("paths", {}))
			#current_character.play()
   #
						   ## Characters halt execution so the user can watch the animation
			#dialog_text.text = "[Speaking]"
			#next_btn.disabled = false
			#next_btn.grab_focus()
		
#func _advance_story() -> void:
		## Find the next connected node
	#for conn in story_data["connections"]:
		#if conn["from_node"] == current_node_id:
			#current_node_id = conn["to_node"]
			#play_node(current_node_id)
			#return
		#
	#dialog_text.text = "[End of Story]"
		##next_btn.disabled = true
#func _start_playback() -> void:
	#var all_nodes = story_data["nodes"].keys()
	#var destination_nodes = []
		#
		## Force all 'to_node' references into standard Strings
	#for conn in story_data["connections"]:
		#destination_nodes.append(String(conn["to_node"]))
				#
		## Find the first node that is NOT someone else's destination
	#for node in all_nodes:
		#if not String(node) in destination_nodes:
			#current_node_id = String(node)
			#break
						#
	#if current_node_id != "":
		#play_node(current_node_id)
	#else:
		#dialog_text.text = "Error: No starting node found."
func _start_playback() -> void:
	var all_nodes = story_data["nodes"].keys()
	var destination_nodes = []
		
		# Force all 'to_node' references into standard Strings
	for conn in story_data["connections"]:
		destination_nodes.append(String(conn["to_node"]))
				
		# Find the first node that is NOT someone else's destination
	for node in all_nodes:
		if not String(node) in destination_nodes:
			current_node_id = String(node)
			break
						
	if current_node_id != "":
		play_node(current_node_id)
	else:
		dialog_text.text = "Error: No starting node found."

func _advance_story() -> void:
	print("Next button clicked! Current node was: ", current_node_id)
		
		# Find the next connected node
	for conn in story_data["connections"]:
				# Force both sides of the comparison to be standard Strings
		if String(conn["from_node"]) == current_node_id:
			current_node_id = String(conn["to_node"])
			print("Moving to next node: ", current_node_id)
			play_node(current_node_id)
			return
		
		# If the loop finishes and returns nothing, we are at the end of the graph
	print("No further connections found. End of story.")
	dialog_text.text = "[End of Story]"
	next_btn.disabled = true

#func _start_playback() -> void:
		## Find the starting node (a node with no incoming connections)
	#var all_nodes = story_data["nodes"].keys()
	#var destination_nodes = []
	#for conn in story_data["connections"]:
		#destination_nodes.append(conn["to_node"])
				#
	#for node in all_nodes:
		#if not node in destination_nodes:
			#current_node_id = node
			#break
						#
	#if current_node_id != "":
		#play_node(current_node_id)
	#else:
		#dialog_text.text = "No start node found."

#func _apply_shader(shader_name: String, params: Dictionary) -> void:
	#var mat = ShaderMaterial.new()
		#
	#match shader_name:
		#"Infinite Scroll":
			#mat.shader = preload("res://Viewer/viewer_shaders/scroll.gdshader")
			#mat.set_shader_parameter("speed", Vector2(params.get("speed_x", 0), params.get("speed_y", 0)))
			##bg_texture.texture.set_flags(Texture2D.FLAG_REPEAT) # Ensure texture repeats
			#bg_texture.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED # GODOT 4 STYLE
		#"Advection":
			#mat.shader = preload("res://Viewer/viewer_shaders/advection.gdshader")
			#mat.set_shader_parameter("strength", params.get("distortion_strength", 0.1))
						## Optionally load and assign a noise texture to the material here
						#
	#bg_texture.material = mat


func _apply_shader(shader_name: String, params: Dictionary) -> void:
	var mat = ShaderMaterial.new()
		
	match shader_name:
		"Infinite Scroll":
			mat.shader = preload("res://graph_story_editor/Viewer/viewer_shaders/scroll.gdshader")
			mat.set_shader_parameter("speed", Vector2(params.get("speed_x", 0), params.get("speed_y", 0)))
						
						# GODOT 4 FIX: Tell the TextureRect node to allow repeating UVs
			bg_texture.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
						
		"Advection":
			mat.shader = preload("res://graph_story_editor/Viewer/viewer_shaders/advection.gdshader")
			mat.set_shader_parameter("strength", params.get("distortion_strength", 0.1))
						
						# Reset repeat if another shader doesn't need it
			bg_texture.texture_repeat = CanvasItem.TEXTURE_REPEAT_DISABLED
						
	bg_texture.material = mat
########################################################################
# Not used for now.
func reset_viewer() -> void:
		# 1. Reset UI
	character_label.text = ""
	dialog_text.text = ""
	next_btn.disabled = false
		
	# 2. Reset Background & Shaders
	bg_texture.texture = null
	bg_texture.material = null
	bg_texture.texture_repeat = CanvasItem.TEXTURE_REPEAT_DISABLED
		
		# 3. Reset internal state
	current_node_id = ""
	
	#for c in active_characters:
		#if is_instance_valid(c): c.queue_free()
	active_characters.clear()
