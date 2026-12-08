 #  time_line_clip.gd                                                               # 
 ########################################################################## 
 #                         This file is part of:                          # 
 #                             Opencfa                                    # 
 #                        https://github.com/opencfa/opencfa              # 
 ########################################################################## 
 # Copyright (c) 2020-present OpenCFA contributors (see AUTHORS.md). # 
 # Copyright (c) 2020-2026 A.S.Sajith.                  # 
 # See license.md for details
  ########################################################################## 


extends PanelContainer


@onready var thumbnail_rect = $VBox/Thumbnail
@onready var filename_label = $VBox/TopRow/FileName
@onready var duration_box = $VBox/DurationBox
@onready var overlay_input = $VBox/OverlayInput
@onready var btn_delete = $VBox/TopRow/BtnDelete
@onready var effect_dropdown = $VBox/EffectDropdown

var file_path: String = ""

func _ready():
	btn_delete.pressed.connect(func(): queue_free())
	# Populate the text effects dropdown
	effect_dropdown.add_item("None")        # Index 0
	effect_dropdown.add_item("Fade In/Out") # Index 1
	effect_dropdown.add_item("Typewriter")  # Index 2
	effect_dropdown.add_item("Scroll")      # Index 3
pass

#func setup(path: String, tex: Texture2D, default_duration: float = 5.0) -> void:
	#file_path = path
	#filename_label.text = path.get_file()
	#duration_box.value = default_duration
	#
	#if tex:
		#thumbnail_rect.texture = tex
	#else:
		## Fallback for formats without visual previews (.pck, .tscn)
		#thumbnail_rect.texture = PlaceholderTexture2D.new()
func setup(path: String, tex: Texture2D, default_duration: float = 5.0, text_effect: int = 0) -> void:
	file_path = path
	filename_label.text = path.get_file()
	duration_box.value = default_duration
	effect_dropdown.selected = text_effect # Apply saved effect
	
	if tex:
		thumbnail_rect.texture = tex
	else:
		thumbnail_rect.texture = PlaceholderTexture2D.new()
		
		

#func get_clip_data() -> Dictionary:
	#return {
		#"file": file_path,
		#"duration": duration_box.value,
		#"text": overlay_input.text
	#}
func get_clip_data() -> Dictionary:
	return {
		"file": file_path,
		"duration": duration_box.value,
		"text": overlay_input.text,
		"text_effect": effect_dropdown.selected
	}
# 1. Initiates the drag and creates a ghost preview of the thumbnail
func _get_drag_data(at_position: Vector2) -> Variant:
	var preview = TextureRect.new()
	preview.texture = thumbnail_rect.texture
	preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	preview.custom_minimum_size = Vector2(128, 72)
	preview.modulate.a = 0.6 # Make it slightly transparent
	
	var control = Control.new()
	control.add_child(preview)
	# Center the preview on the mouse
	preview.position = -preview.custom_minimum_size / 2.0
	
	set_drag_preview(control)
	return self # Pass this specific clip node as the data

#*Note: To allow dropping a bin file directly between existing clips, update the _can_drop_data inside timeline_clip.gd to also return true if typeof(data) == TYPE_DICTIONARY and data.get("type") == "bin_file", and handle the instancing in its _drop_data.*
# 2. Validates if the item hovering over this clip is another timeline clip
func _can_drop_data(_at_position: Vector2, data: Variant) -> bool:
	var is_valid = typeof(data) == TYPE_OBJECT and data.has_method("get_clip_data") and data != self
	
	return is_valid


# 3. Executes the reordering when the mouse is released
func _drop_data(at_position: Vector2, data: Variant) -> void:
	var parent = get_parent()
	var target_index = get_index()
	
	# If dragged to the right half of this clip, place it after. Otherwise, place before.
	if at_position.x > size.x / 2.0:
		target_index += 1
		
	# move_child automatically shifts the other nodes in the HBoxContainer
	parent.move_child(data, target_index)
