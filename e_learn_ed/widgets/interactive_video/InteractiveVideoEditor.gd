 ########################################################################## 
 #  InteractiveVideoEditor.gd                                                               # 
 ########################################################################## 
 #                         This file is part of:                          # 
 #                             Opencfa                                    # 
 #                        https://github.com/opencfa/opencfa              # 
 ########################################################################## 
 # Copyright (c) 2020-present OpenCFA contributors (see AUTHORS.md). # 
 # Copyright (c) 2020-2026 A.S.Sajith.                  # 
 # See license.md for details
  ########################################################################## 


extends BaseEditorWidget

var path_label: Label
var video_preview: VideoStreamPlayer
var time_label: Label
var cues_list: VBoxContainer
var file_dialog: FileDialog
var _video_path: String = ""

func _setup_widget() -> void:
	var vbox := VBoxContainer.new()
	add_child(vbox)

	vbox.add_child(_build_standard_header("Interactive Video (Ogg Theora .ogv)"))

	var toolbar := HBoxContainer.new()
	var btn_load := Button.new()
	btn_load.text = "Browse .ogv Video..."
	btn_load.pressed.connect(func(): file_dialog.popup_centered(Vector2i(650, 420)))
	toolbar.add_child(btn_load)

	path_label = Label.new()
	path_label.text = "No video selected"
	path_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	toolbar.add_child(path_label)
	vbox.add_child(toolbar)

	var preview_box := HBoxContainer.new()
	preview_box.add_theme_constant_override("separation", 12)
	vbox.add_child(preview_box)

	video_preview = VideoStreamPlayer.new()
	video_preview.custom_minimum_size = Vector2(340, 190)
	video_preview.expand = true
	preview_box.add_child(video_preview)

	var scrub := VBoxContainer.new()
	scrub.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	preview_box.add_child(scrub)

	var btn_play_pause := Button.new()
	btn_play_pause.text = "Play / Pause Preview"
	btn_play_pause.pressed.connect(_toggle_preview_playback)
	scrub.add_child(btn_play_pause)

	time_label = Label.new()
	time_label.text = "Time: 0.0s"
	scrub.add_child(time_label)

	var btn_add_cue := Button.new()
	btn_add_cue.text = "+ Add Cue at Current Time"
	btn_add_cue.pressed.connect(_on_add_cue_at_current_time)
	scrub.add_child(btn_add_cue)

	cues_list = VBoxContainer.new()
	vbox.add_child(cues_list)

	file_dialog = FileDialog.new()
	file_dialog.set_use_native_dialog(true)
	file_dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	file_dialog.access = FileDialog.ACCESS_FILESYSTEM
	file_dialog.filters = PackedStringArray(["*.ogv ; Ogg Theora Video"])
	file_dialog.file_selected.connect(_load_video_file)
	add_child(file_dialog)

func _process(_delta: float) -> void:
	if video_preview and video_preview.stream:
		time_label.text = "Time: %.1fs" % video_preview.stream_position

func _load_video_file(path: String) -> void:
	_video_path = path
	path_label.text = path.get_file()
	var stream := VideoStreamTheora.new()
	stream.file = path
	video_preview.stream = stream
	video_preview.play()
	video_preview.paused = true

func _toggle_preview_playback() -> void:
	if not video_preview.stream:
		return
	if not video_preview.is_playing():
		video_preview.play()
	else:
		video_preview.paused = not video_preview.paused

func _on_add_cue_at_current_time() -> void:
	var t := snappedf(video_preview.stream_position, 0.1)
	_add_cue_row({
		"time": t,
		"cue_type": "note",
		"title": "Checkpoint",
		"body": "",
		"options": ["Option A", "Option B"],
		"correct_idx": 0
	})

func _add_cue_row(cue_data: Dictionary) -> void:
	var row := PanelContainer.new()
	var inner := VBoxContainer.new()
	row.add_child(inner)

	var top := HBoxContainer.new()
	var time_spin := SpinBox.new()
	time_spin.step = 0.1
	time_spin.max_value = 36000.0
	time_spin.suffix = "s"
	time_spin.value = cue_data.get("time", 0.0)

	var type_opt := OptionButton.new()
	type_opt.add_item("Info Note", 0)
	type_opt.add_item("Pop-up Quiz", 1)
	type_opt.selected = 1 if cue_data.get("cue_type") == "quiz" else 0

	var title_edit := LineEdit.new()
	title_edit.placeholder_text = "Overlay Title..."
	title_edit.text = cue_data.get("title", "")
	title_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	var del_btn := Button.new()
	del_btn.text = "✕"
	del_btn.pressed.connect(func(): row.queue_free())

	top.add_child(time_spin)
	top.add_child(type_opt)
	top.add_child(title_edit)
	top.add_child(del_btn)
	inner.add_child(top)

	var body_edit := LineEdit.new()
	body_edit.placeholder_text = "Note content or quiz question..."
	body_edit.text = cue_data.get("body", "")
	inner.add_child(body_edit)

	var quiz_box := HBoxContainer.new()
	var opts_edit := LineEdit.new()
	opts_edit.placeholder_text = "Comma-separated choices (e.g. Yes, No, Maybe)"
	opts_edit.text = ", ".join(cue_data.get("options", []))
	opts_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	var correct_spin := SpinBox.new()
	correct_spin.prefix = "Correct #:"
	correct_spin.min_value = 1
	correct_spin.max_value = 10
	correct_spin.value = int(cue_data.get("correct_idx", 0)) + 1

	quiz_box.add_child(opts_edit)
	quiz_box.add_child(correct_spin)
	quiz_box.visible = (type_opt.selected == 1)
	inner.add_child(quiz_box)

	type_opt.item_selected.connect(func(idx: int): quiz_box.visible = (idx == 1))

	row.set_meta("controls", {
		"time": time_spin,
		"type": type_opt,
		"title": title_edit,
		"body": body_edit,
		"options": opts_edit,
		"correct": correct_spin
	})
	cues_list.add_child(row)

func get_widget_data() -> Dictionary:
	var serialized_cues: Array[Dictionary] = []
	for row in cues_list.get_children():
		if row.is_queued_for_deletion():
			continue
		var c: Dictionary = row.get_meta("controls")
		var raw_opts: PackedStringArray = c["options"].text.split(",", false)
		var clean_opts: Array[String] = []
		for o in raw_opts:
			clean_opts.append(o.strip_edges())

		serialized_cues.append({
			"time": c["time"].value,
			"cue_type": "quiz" if c["type"].selected == 1 else "note",
			"title": c["title"].text,
			"body": c["body"].text,
			"options": clean_opts,
			"correct_idx": int(c["correct"].value) - 1
		})

	serialized_cues.sort_custom(func(a, b): return a["time"] < b["time"])
	return {
		"type": widget_type,
		"path": _video_path,
		"cues": serialized_cues
	}

func set_widget_data(data: Dictionary) -> void:
	for child in cues_list.get_children():
		child.queue_free()

	var path: String = data.get("path", "")
	if path != "" and FileAccess.file_exists(path):
		_load_video_file(path)

	for cue in data.get("cues", []):
		_add_cue_row(cue)

func package_assets(data: Dictionary, asset_map: Dictionary) -> void:
	var source_path: String = data.get("path", "")
	if source_path == "" or not FileAccess.file_exists(source_path):
		return
	if not asset_map.has(source_path):
		var ext := source_path.get_extension()
		asset_map[source_path] = "assets/media_%d.%s" % [asset_map.size(), ext]
	data["path"] = asset_map[source_path]
