########################################################################## 
 #  WidgetRegistry.gd                                                              # 
 ########################################################################## 
 #                         This file is part of:                          # 
 #                             Opencfa                                    # 
 #                       https://github.com/opencfa/opencfa               # 
 ########################################################################## 
 # Copyright (c) 2020-present OpenCFA contributors (see AUTHORS.md). # 
 # Copyright (c) 2020-2026 A.S.Sajith.                  # 
 # See license.md for details
  ########################################################################## 


extends Node

var _definitions: Dictionary = {} # type_id -> WidgetDefinition

func _ready() -> void:
	_scan_widgets("res://e_learn_ed/widgets/")


func _scan_widgets(path: String) -> void:
	var dir := DirAccess.open(path)
	if not dir:
		return

	dir.list_dir_begin()
	var file_name := dir.get_next()

	while file_name != "":
		if dir.current_is_dir() and not file_name.begins_with("."):
			_scan_widgets(path.path_join(file_name))
		else:
			var clean_name := file_name.trim_suffix(".remap")
			if clean_name.ends_with(".tres"):
				var res := load(path.path_join(clean_name))
				if res is WidgetDefinition and res.type_id != "":
					_definitions[res.type_id] = res
		file_name = dir.get_next()

func get_definition(type_id: String) -> WidgetDefinition:
	return _definitions.get(type_id, null)

func get_all_definitions() -> Array[WidgetDefinition]:
	var list: Array[WidgetDefinition] = []
	var keys := _definitions.keys()
	keys.sort()
	for k in keys:
		list.append(_definitions[k])
	return list
