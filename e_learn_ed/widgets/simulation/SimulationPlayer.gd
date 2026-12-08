 ########################################################################## 
 #  SimulationPlayer.gd                                                               # 
 ########################################################################## 
 #                         This file is part of:                          # 
 #                             Opencfa                                    # 
 #                        https://github.com/opencfa/opencfa              # 
 ########################################################################## 
 # Copyright (c) 2020-present OpenCFA contributors (see AUTHORS.md). # 
 # Copyright (c) 2020-2026 A.S.Sajith.                  # 
 # See license.md for details
  ########################################################################## 


extends BasePlayerBlock

var _viewport: SubViewport
var _viewport_container: SubViewportContainer
var _status_label: Label
var _sim_data: Dictionary = {}

func setup(data: Dictionary) -> void:
	_sim_data = data
	add_theme_constant_override("separation", 8)

	var frame := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("#0f172a")
	sb.border_color = Color("#cbd5e1")
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(8)
	sb.content_margin_left = 4
	sb.content_margin_right = 4
	sb.content_margin_top = 4
	sb.content_margin_bottom = 4
	frame.add_theme_stylebox_override("panel", sb)
	add_child(frame)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 0)
	frame.add_child(vbox)

	# Top Control Bar (Title + Reset Button)
	var top_bar := HBoxContainer.new()
	top_bar.add_theme_constant_override("separation", 10)
	vbox.add_child(top_bar)

	var title_lbl := Label.new()
	title_lbl.text = "  " + data.get("title", "Interactive Simulation")
	title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_lbl.add_theme_color_override("font_color", Color.WHITE)
	top_bar.add_child(title_lbl)

	_status_label = Label.new()
	_status_label.add_theme_color_override("font_color", Color("#4ade80"))
	top_bar.add_child(_status_label)

	var btn_reset := Button.new()
	btn_reset.text = "↻ Reset Simulation"
	btn_reset.pressed.connect(_reload_simulation)
	top_bar.add_child(btn_reset)

	# Interactive SubViewport Container
	_viewport_container = SubViewportContainer.new()
	_viewport_container.stretch = true
	_viewport_container.focus_mode = Control.FOCUS_CLICK
	_viewport_container.mouse_filter = Control.MOUSE_FILTER_STOP
	_viewport_container.custom_minimum_size = Vector2(0, data.get("height", 420))
	vbox.add_child(_viewport_container)

	_viewport = SubViewport.new()
	_viewport.handle_input_locally = true
	_viewport.gui_disable_input = false
	_viewport.physics_object_picking = true
	_viewport_container.add_child(_viewport)

	var sim_path: String = data.get("path", "")
	if sim_path != "":
		if OS.has_feature("web") and not sim_path.is_absolute_path() and not sim_path.begins_with("res://"):
			_fetch_web_pack(sim_path)
		else:
			_reload_simulation()

func _reload_simulation() -> void:
	for child in _viewport.get_children():
		child.queue_free()

	var packed := _load_scene_from_data(_sim_data)
	if not packed:
		_status_label.text = "Simulation unavailable"
		_status_label.add_theme_color_override("font_color", Color("#f87171"))
		return

	_status_label.text = ""
	var sim_node := packed.instantiate()
	_viewport.add_child(sim_node)

	# Pass author-configured JSON parameters if the simulation implements setup_simulation(dict)
	var params_str: String = _sim_data.get("params_json", "")
	if params_str != "" and sim_node.has_method("setup_simulation"):
		var parsed = JSON.parse_string(params_str)
		if typeof(parsed) == TYPE_DICTIONARY:
			sim_node.call("setup_simulation", parsed)

	# Hook optional completion signal so mini-scenes can report SCORM scores
	if sim_node.has_signal("simulation_completed"):
		sim_node.connect("simulation_completed", func(score: float = 100.0):
			_status_label.text = "✓ Completed (Score: %d%%)" % int(score)
			ScormBridge.report_score(score, 100.0, score >= 50.0)
			_notify_completed(score)
		)

func _load_scene_from_data(data: Dictionary) -> PackedScene:
	var file_path: String = data.get("path", "")
	var entry_scene: String = data.get("entry_scene", "")
	if file_path == "":
		return null

	var ext := file_path.get_extension().to_lower()
	if ext in ["pck", "zip"]:
		if not ProjectSettings.load_resource_pack(file_path, false):
			push_error("Failed to mount simulation pack: " + file_path)
			return null
		if entry_scene != "" and ResourceLoader.exists(entry_scene):
			return load(entry_scene) as PackedScene
		return null
	elif ResourceLoader.exists(file_path):
		return load(file_path) as PackedScene
	return null

func _fetch_web_pack(rel_url: String) -> void:
	var http := HTTPRequest.new()
	add_child(http)
	http.request_completed.connect(func(_res: int, code: int, _hdrs: PackedStringArray, body: PackedByteArray):
		if code == 200:
			var local_cache := "user://sim_cache_" + rel_url.get_file()
			var f := FileAccess.open(local_cache, FileAccess.WRITE)
			if f:
				f.store_buffer(body)
				f.close()
				_sim_data["path"] = local_cache
				_reload_simulation()
		http.queue_free()
	)
	http.request("./" + rel_url)
