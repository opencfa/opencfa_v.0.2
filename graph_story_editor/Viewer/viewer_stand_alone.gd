 #  viewer_stand_alone.gd                                                               # 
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


func _ready() -> void:
		# Ensure background doesn't block mouse clicks
	bg_texture.mouse_filter = Control.MOUSE_FILTER_IGNORE
		
	next_btn.pressed.connect(_advance_story)
	_load_and_play("user://story.json")


func _load_and_play(path: String) -> void:
	var file = FileAccess.open(path, FileAccess.READ)
	if not file:
		dialog_text.text = "Error: Could not find story.json"
		return
				
	story_data = JSON.parse_string(file.get_as_text())
	if story_data == null or not story_data.has("nodes"):
		dialog_text.text = "Error: Invalid JSON format"
		return
				
		# Find Start Node (A node that is never a "to_node" in the connections array)
	var all_nodes = story_data["nodes"].keys()
	var destination_nodes = []
	for conn in story_data["connections"]:
		destination_nodes.append(String(conn["to_node"]))
				
	for node in all_nodes:
		if not String(node) in destination_nodes:
			current_node_id = String(node)
			break
						
	if current_node_id != "":
		play_node(current_node_id)
	else:
		dialog_text.text = "[No Start Node Found]"


func play_node(node_id: String) -> void:
	if not story_data["nodes"].has(node_id): return
	var node_info = story_data["nodes"][node_id]
		
	match String(node_info["type"]):
		"DialogNode":
			character_label.text = node_info.get("character", "")
			dialog_text.text = node_info.get("text", "")
			next_btn.disabled = false
			next_btn.grab_focus() # Automatically focus button so Spacebar works
						
		"MediaNode":
			var img_path = node_info.get("file_path", "")
			if FileAccess.file_exists(img_path):
				var img = Image.load_from_file(img_path)
				if img:
					bg_texture.texture = ImageTexture.create_from_image(img)
						# Media nodes don't pause the story, jump instantly to the next node
			_advance_story()
						
						
		"ShaderNode":
			if node_info.has("shader_type") and node_info["shader_type"] != "None":
								# Apply your ShaderMaterial logic here
				bg_texture.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
			else:
				bg_texture.material = null
				bg_texture.texture_repeat = CanvasItem.TEXTURE_REPEAT_DISABLED
						# Shaders also don't pause the story
			_advance_story()
		"FlowmapNode":
						# 1. Load Base Image
					var base_img_path = node_info.get("base_path", "")
					if FileAccess.file_exists(base_img_path):
						var img = Image.load_from_file(base_img_path)
						if img: bg_texture.texture = ImageTexture.create_from_image(img)
						
						# 2. Setup the Shader
					var mat = ShaderMaterial.new()
					mat.shader = preload("res://Viewer/viewer_shaders/advection.gdshader") # Path to your shader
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
				


func _advance_story() -> void:
		# Find next node based on wires
	for conn in story_data["connections"]:
		if String(conn["from_node"]) == current_node_id:
			current_node_id = String(conn["to_node"])
			play_node(current_node_id)
			return
		
		# If no further connections exist:
	dialog_text.text = "[End of Story]"
	character_label.text = ""
	next_btn.disabled = true


# Allow Spacebar / Enter to advance text
func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_accept") or event.is_action_pressed("ui_right"):
		if not next_btn.disabled:
			get_viewport().set_input_as_handled()
			_advance_story()
