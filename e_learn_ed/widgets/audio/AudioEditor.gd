########################################################################## 
 #  AudioEditor.gd                                                              # 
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
var title_input: LineEdit
var transcript_input: TextEdit
var preview_player: AudioStreamPlayer
var btn_preview: Button
var file_dialog: FileDialog
var _audio_path: String = ""

func _setup_widget() -> void:
	var vbox := VBoxContainer.new()
	add_child(vbox)

	vbox.add_child(_build_standard_header("Audio Narration (.ogg / .mp3 / .wav)"))

	var toolbar := HBoxContainer.new()
	var btn_load := Button.new()
	btn_load.text = "Browse Audio..."
	btn_load.pressed.connect(func(): file_dialog.popup_centered(Vector2i(650, 420)))
	toolbar.add_child(btn_load)

	btn_preview = Button.new()
	btn_preview.text = "▶ Test Audio"
	btn_preview.disabled = true
	btn_preview.pressed.connect(_toggle_preview)
	toolbar.add_child(btn_preview)

	path_label = Label.new()
	path_label.text = "No audio file selected"
	path_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	toolbar.add_child(path_label)
	vbox.add_child(toolbar)

	title_input = LineEdit.new()
	title_input.placeholder_text = "Narration title (optional)..."
	vbox.add_child(title_input)

	transcript_input = TextEdit.new()
	transcript_input.placeholder_text = "Optional accessible transcript (learners can toggle this at runtime)..."
	transcript_input.custom_minimum_size = Vector2(0, 85)
	transcript_input.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	vbox.add_child(transcript_input)

	preview_player = AudioStreamPlayer.new()
	preview_player.finished.connect(func(): btn_preview.text = "▶ Test Audio")
	add_child(preview_player)

	file_dialog = FileDialog.new()
	file_dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	file_dialog.access = FileDialog.ACCESS_FILESYSTEM
	file_dialog.filters = PackedStringArray(["*.ogg, *.mp3, *.wav ; Audio Files"])
	file_dialog.file_selected.connect(_load_audio_file)
	add_child(file_dialog)

func _load_audio_file(path: String) -> void:
	_audio_path = path
	path_label.text = path.get_file()
	preview_player.stop()
	btn_preview.text = "▶ Test Audio"

	var stream := _create_stream_from_file(path)
	if stream:
		preview_player.stream = stream
		btn_preview.disabled = false
	else:
		btn_preview.disabled = true
		path_label.text = "Unsupported or unreadable audio: " + path.get_file()

func _toggle_preview() -> void:
	if preview_player.playing:
		preview_player.stop()
		btn_preview.text = "▶ Test Audio"
	else:
		preview_player.play()
		btn_preview.text = "■ Stop"

func get_widget_data() -> Dictionary:
	return {
		"type": widget_type,
		"path": _audio_path,
		"title": title_input.text.strip_edges(),
		"transcript": transcript_input.text
	}

func set_widget_data(data: Dictionary) -> void:
	title_input.text = data.get("title", "")
	transcript_input.text = data.get("transcript", "")
	var path: String = data.get("path", "")
	if path != "" and FileAccess.file_exists(path):
		_load_audio_file(path)

func package_assets(data: Dictionary, asset_map: Dictionary) -> void:
	var source_path: String = data.get("path", "")
	if source_path == "" or not FileAccess.file_exists(source_path):
		return
	if not asset_map.has(source_path):
		var ext := source_path.get_extension()
		asset_map[source_path] = "assets/media_%d.%s" % [asset_map.size(), ext]
	data["path"] = asset_map[source_path]

static func _create_stream_from_file(path: String) -> AudioStream:
	var ext := path.get_extension().to_lower()
	var bytes := FileAccess.get_file_as_bytes(path)
	if bytes.is_empty():
		return null
	match ext:
		"ogg":
			return AudioStreamOggVorbis.load_from_buffer(bytes)
		"mp3":
			var mp3 := AudioStreamMP3.new()
			mp3.data = bytes
			return mp3
		"wav":
			return AudioStreamWAV.load_from_buffer(bytes)
	return null
