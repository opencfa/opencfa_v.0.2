 ########################################################################## 
 #  SimulationEditor.gd                                                               # 
 ########################################################################## 
 #                         This file is part of:                          # 
 #                             Opencfa                                    # 
 #                        https://github.com/opencfa/opencfa              # 
 ########################################################################## 
 # Copyright (c) 2020-present OpenCFA contributors (see AUTHORS.md). # 
 # Copyright (c) 2020-2026 A.S.Sajith.                  # 
 # See license.md for details
  ########################################################################## 

####################################################################
#### Authoring Mini-Scenes for This Widget
#Any standard Godot 2D (Node2D or Control) or 3D (Node3D with its own Camera3D) scene can be dropped directly into this widget. To make a mini-scene configurable and gradable by the eLearning framework, add this optional interface to its root script:
#```gdscript
#extends Node2D
#
#signal simulation_completed(score: float)
#
#func setup_simulation(params: Dictionary) -> void:
	## Read author-supplied JSON parameters from SimulationEditor
	#var gravity: float = params.get("gravity", 9.8)
	## Apply to simulation...
#
#func _on_learner_solved_lab() -> void:
	#simulation_completed.emit(100.0)
####################################################################
extends BaseEditorWidget

var path_label: Label
var entry_scene_input: LineEdit
var height_spin: SpinBox
var title_input: LineEdit
var params_input: TextEdit
var preview_viewport: SubViewport
var preview_container: SubViewportContainer
var file_dialog: FileDialog

var _sim_file_path: String = ""

func _setup_widget() -> void:
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 8)
	add_child(vbox)

	vbox.add_child(_build_standard_header("2D Interactive Simulation / Mini-Scene (.tscn / .pck)"))

	# File picker & preview toolbar
	var toolbar := HBoxContainer.new()
	var btn_browse := Button.new()
	btn_browse.text = "Browse .tscn / .pck..."
	btn_browse.pressed.connect(func(): file_dialog.popup_centered(Vector2i(680, 440)))
	toolbar.add_child(btn_browse)

	var btn_test := Button.new()
	btn_test.text = "▶ Run Preview"
	btn_test.pressed.connect(_run_preview)
	toolbar.add_child(btn_test)

	path_label = Label.new()
	path_label.text = "No simulation scene or .pck selected"
	path_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	toolbar.add_child(path_label)
	vbox.add_child(toolbar)

	# Title & Viewport Height settings
	var meta_row := HBoxContainer.new()
	meta_row.add_theme_constant_override("separation", 10)

	title_input = LineEdit.new()
	title_input.placeholder_text = "Simulation title / instructions..."
	title_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	meta_row.add_child(title_input)

	height_spin = SpinBox.new()
	height_spin.prefix = "Height:"
	height_spin.suffix = "px"
	height_spin.min_value = 200
	height_spin.max_value = 1080
	height_spin.step = 20
	height_spin.value = 420
	meta_row.add_child(height_spin)
	vbox.add_child(meta_row)

	# Entry scene path (used when loading an external .pck/.zip resource pack)
	entry_scene_input = LineEdit.new()
	entry_scene_input.placeholder_text = "Entry scene inside .pck (e.g. res://sim_main.tscn) — leave blank if selecting a .tscn directly"
	vbox.add_child(entry_scene_input)

	# Optional JSON parameters passed to simulation's setup_simulation(params) method
	params_input = TextEdit.new()
	params_input.placeholder_text = 'Optional JSON parameters passed to simulation (e.g. {"gravity": 9.8, "mode": "sandbox"})'
	params_input.custom_minimum_size = Vector2(0, 65)
	params_input.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	vbox.add_child(params_input)

	# Embedded SubViewport Preview
	preview_container = SubViewportContainer.new()
	preview_container.stretch = true
	preview_container.custom_minimum_size = Vector2(0, 260)
	preview_container.visible = false
	vbox.add_child(preview_container)

	preview_viewport = SubViewport.new()
	preview_viewport.handle_input_locally = true
	preview_viewport.gui_disable_input = false
	preview_container.add_child(preview_viewport)

	file_dialog = FileDialog.new()
	file_dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	file_dialog.access = FileDialog.ACCESS_FILESYSTEM
	file_dialog.filters = PackedStringArray([
		"*.tscn, *.scn, *.pck, *.zip ; Godot Scene or Resource Pack"
	])
	file_dialog.file_selected.connect(_on_file_selected)
	add_child(file_dialog)

func _on_file_selected(path: String) -> void:
	_sim_file_path = path
	path_label.text = path.get_file()
	if path.get_extension().to_lower() in ["tscn", "scn"]:
		entry_scene_input.text = ""

func _run_preview() -> void:
	for child in preview_viewport.get_children():
		child.queue_free()

	var scene_to_load := _resolve_packed_scene(_sim_file_path, entry_scene_input.text.strip_edges())
	if not scene_to_load:
		path_label.text = "Could not load simulation scene."
		return

	preview_container.visible = true
	var instance := scene_to_load.instantiate()
	preview_viewport.add_child(instance)
	_apply_params_if_supported(instance, params_input.text)

func get_widget_data() -> Dictionary:
	return {
		"type": widget_type,
		"path": _sim_file_path,
		"entry_scene": entry_scene_input.text.strip_edges(),
		"title": title_input.text.strip_edges(),
		"height": int(height_spin.value),
		"params_json": params_input.text.strip_edges()
	}

func set_widget_data(data: Dictionary) -> void:
	_sim_file_path = data.get("path", "")
	path_label.text = _sim_file_path.get_file() if _sim_file_path != "" else "No simulation scene or .pck selected"
	entry_scene_input.text = data.get("entry_scene", "")
	title_input.text = data.get("title", "")
	height_spin.value = data.get("height", 420)
	params_input.text = data.get("params_json", "")

func package_assets(data: Dictionary, asset_map: Dictionary) -> void:
	var source_path: String = data.get("path", "")
	if source_path == "":
		return
	# External .pck / .zip bundles are copied directly into the archive's assets/ folder
	if FileAccess.file_exists(source_path) and not source_path.begins_with("res://"):
		if not asset_map.has(source_path):
			var ext := source_path.get_extension()
			asset_map[source_path] = "assets/media_%d.%s" % [asset_map.size(), ext]
		data["path"] = asset_map[source_path]

static func _resolve_packed_scene(file_path: String, entry_scene: String) -> PackedScene:
	if file_path == "":
		return null
	var ext := file_path.get_extension().to_lower()
	if ext in ["pck", "zip"]:
		if not ProjectSettings.load_resource_pack(file_path, false):
			push_error("Failed to mount resource pack: " + file_path)
			return null
		if entry_scene != "" and ResourceLoader.exists(entry_scene):
			return load(entry_scene) as PackedScene
		return null
	elif ResourceLoader.exists(file_path):
		return load(file_path) as PackedScene
	return null

static func _apply_params_if_supported(instance: Node, params_json: String) -> void:
	if params_json == "" or not instance.has_method("setup_simulation"):
		return
	var parsed = JSON.parse_string(params_json)
	if typeof(parsed) == TYPE_DICTIONARY:
		instance.call("setup_simulation", parsed)
