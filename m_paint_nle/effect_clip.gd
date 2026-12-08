 # effect_clip.gd                                                               # 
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


@onready var filename_label = $VBox/TopRow/FileName
@onready var btn_delete = $VBox/TopRow/BtnDelete
@onready var duration_box = $VBox/DurationBox
@onready var effect_dropdown = $VBox/EffectDropdown # <-- Replaced LineEdit with OptionButton


func _ready() -> void:
	btn_delete.pressed.connect(func(): queue_free())
	
	# Populate your Effects Library
	effect_dropdown.add_item("None")
	effect_dropdown.add_item("Grayscale")
	effect_dropdown.add_item("VHS Glitch")
	effect_dropdown.add_item("Chromatic Aberration")
	effect_dropdown.add_item("Vignette")


func setup(duration: float = 5.0, effect_idx: int = 0) -> void:
	filename_label.text = "FX Clip"
	duration_box.value = duration
	effect_dropdown.selected = effect_idx
	TextureRect.EXPAND_IGNORE_SIZE
	custom_maximum_size.x = 128

func get_clip_data() -> Dictionary:
	return {
		"duration": duration_box.value,
		"effect_idx": effect_dropdown.selected
	}
