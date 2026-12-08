 #  audio_track.gd                                                               # 
 ########################################################################## 
 #                         This file is part of:                          # 
 #                             Opencfa                                    # 
 #                        https://github.com/opencfa/opencfa              # 
 ########################################################################## 
 # Copyright (c) 2020-present OpenCFA contributors (see AUTHORS.md). # 
 # Copyright (c) 2020-2026 A.S.Sajith.                  # 
 # See license.md for details
  ########################################################################## 



extends HBoxContainer


func _can_drop_data(at_position: Vector2, data: Variant) -> bool:
	if typeof(data) == TYPE_DICTIONARY and data.get("type") == "bin_file":
		var ext = data["path"].get_extension().to_lower()
		return ext in ["ogg", "mp3"]
	return false


func _drop_data(at_position: Vector2, data: Variant) -> void:
	var editor = owner
	editor._create_audio_clip_ui(data["path"])
