 #  shader_node.gd                                                               # 
 ########################################################################## 
 #                         This file is part of:                          # 
 #                             Opencfa                                    # 
 #                        https://github.com/opencfa/opencfa              # 
 ########################################################################## 
 # Copyright (c) 2020-present OpenCFA contributors (see AUTHORS.md). # 
 # Copyright (c) 2020-2026 A.S.Sajith.                  # 
 # See license.md for details
  ########################################################################## 



extends GraphNode


@onready var effect_dropdown: OptionButton = $MainVBox/EffectDropdown
@onready var parameters_container: VBoxContainer = $MainVBox/ParametersContainer


# Define the available shaders and their default parameters
const SHADER_PROFILES = {
	"None": {},
	"Infinite Scroll": {
		"speed_x": 0.5,
		"speed_y": 0.0
	},
	"Advection": {
		"distortion_strength": 0.1,
		"noise_scale": 5.0
	},
	"CRT Filter": {
		"aberration": 0.02,
		"scanline_count": 150.0
	}
}


# Stores the active references to the UI SpinBoxes
var current_parameter_inputs: Dictionary = {}


func _ready() -> void:
		# Input port (left), Output port (right). Color-coded purple for effects.
	set_slot(0, true, 0, Color.PURPLE, true, 0, Color.PURPLE)
		
	effect_dropdown.item_selected.connect(_on_effect_selected)
	_populate_dropdown()
	_build_parameter_ui("None")
		# 1. Create a custom Close Button
	var close_btn = Button.new()
	close_btn.text = "×" # Multiplication sign makes a nice looking X
	close_btn.flat = true # Removes the background box so it looks like an icon
	close_btn.focus_mode = Control.FOCUS_NONE # Prevents the spacebar from triggering it
		
		# 2. Add it to the GraphNode's built-in Title Bar container
	get_titlebar_hbox().add_child(close_btn)
	################################################################	
		# 3. Connect it directly to the GraphEdit's mass-delete system
	close_btn.pressed.connect(func():
		var graph_edit = get_parent() as GraphEdit
		if graph_edit:
			var nodes_to_delete: Array[StringName] = [StringName(self.name)]
				# This perfectly emulates the user pressing the "Delete" key on this node,
				# triggering the wire-cleanup function we already wrote in editor_main.gd!
			graph_edit.delete_nodes_request.emit(nodes_to_delete)
	)
##############################################################################

func _populate_dropdown() -> void:
	effect_dropdown.clear()
	for effect_name in SHADER_PROFILES.keys():
		effect_dropdown.add_item(effect_name)


func _on_effect_selected(index: int) -> void:
	var selected_effect = effect_dropdown.get_item_text(index)
	_build_parameter_ui(selected_effect)


func _build_parameter_ui(effect_name: String) -> void:
		# Clear existing parameter UI
	for child in parameters_container.get_children():
		child.queue_free()
	current_parameter_inputs.clear()
		
	var params = SHADER_PROFILES[effect_name]
		
		# Generate new UI elements for each parameter
	for param_name in params.keys():
		var hbox = HBoxContainer.new()
				
		var label = Label.new()
		label.text = param_name.capitalize()
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				
		var spinbox = SpinBox.new()
		spinbox.min_value = -100.0
		spinbox.max_value = 100.0
		spinbox.step = 0.01
		spinbox.value = params[param_name]
				
		hbox.add_child(label)
		hbox.add_child(spinbox)
		parameters_container.add_child(hbox)
				
				# Store reference to extract the value later
		current_parameter_inputs[param_name] = spinbox


# Called by EditorMain during JSON serialization
func get_node_data() -> Dictionary:
	var selected_effect = effect_dropdown.get_item_text(effect_dropdown.selected)
	var exported_params = {}
		
		# Extract current values from the SpinBoxes
	for param_name in current_parameter_inputs.keys():
		exported_params[param_name] = current_parameter_inputs[param_name].value
				
	return {
		"type": "ShaderNode",
		"position": {"x": position_offset.x, "y": position_offset.y},
		"shader_type": selected_effect,
		"parameters": exported_params
	}

func set_node_data(data: Dictionary) -> void:
	var saved_effect = data.get("shader_type", "None")
		
		# 1. Find the correct dropdown index for the saved effect
	for i in range(effect_dropdown.item_count):
		if effect_dropdown.get_item_text(i) == saved_effect:
			effect_dropdown.select(i)
			break
						
		# 2. Force the UI to generate the sliders for this effect
	_build_parameter_ui(saved_effect)
		
		# 3. Restore the exact numerical values to the SpinBoxes
	var saved_params = data.get("parameters", {})
	for param_name in saved_params.keys():
		if current_parameter_inputs.has(param_name):
			current_parameter_inputs[param_name].value = saved_params[param_name]
