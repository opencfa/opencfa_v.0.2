
 ########################################################################## 
 #  StandaloneStudioPlayer.gd                                                               # 
 ########################################################################## 
 #                         This file is part of:                          # 
 #                             Opencfa                                    # 
 #                        https://github.com/opencfa/opencfa              # 
 ########################################################################## 
 # Copyright (c) 2020-present OpenCFA contributors (see AUTHORS.md). # 
 # Copyright (c) 2020-2026 A.S.Sajith.                  # 
 # See license.md for details
  ########################################################################## 

class_name BaseEditorWidget
extends PanelContainer

signal request_delete(widget: BaseEditorWidget)
signal request_move(widget: BaseEditorWidget, direction: int)

@export var widget_type: String = ""
var _required_check: CheckBox

func _ready() -> void:
	_setup_widget()

func _setup_widget() -> void:
	pass

func _build_standard_header(title_text: String, allow_gating: bool = true) -> HBoxContainer:
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 6)

	var title_lbl := Label.new()
	title_lbl.text = title_text
	title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_lbl.add_theme_font_size_override("font_size", 14)
	header.add_child(title_lbl)

	if allow_gating:
		_required_check = CheckBox.new()
		_required_check.text = "Required to advance"
		_required_check.tooltip_text = "Lock the Next button until the learner completes this block"
		header.add_child(_required_check)

	var btn_up := Button.new()
	btn_up.text = "↑"
	btn_up.tooltip_text = "Move Up"
	btn_up.pressed.connect(func(): request_move.emit(self, -1))

	var btn_down := Button.new()
	btn_down.text = "↓"
	btn_down.tooltip_text = "Move Down"
	btn_down.pressed.connect(func(): request_move.emit(self, 1))

	var btn_del := Button.new()
	btn_del.text = "✕"
	btn_del.tooltip_text = "Delete Block"
	btn_del.add_theme_color_override("font_color", Color(0.9, 0.3, 0.3))
	btn_del.pressed.connect(func(): request_delete.emit(self))

	header.add_child(btn_up)
	header.add_child(btn_down)
	header.add_child(btn_del)
	return header

## Helper called by EditorMain when serializing any widget
func serialize_block() -> Dictionary:
	var data := get_widget_data()
	data["required"] = _required_check.button_pressed if _required_check else false
	return data

## Helper called by EditorMain when restoring any widget
func deserialize_block(data: Dictionary) -> void:
	if _required_check:
		_required_check.button_pressed = data.get("required", false)
	set_widget_data(data)

func get_widget_data() -> Dictionary:
	return {}

func set_widget_data(_data: Dictionary) -> void:
	pass

func package_assets(_data: Dictionary, _asset_map: Dictionary) -> void:
	pass
