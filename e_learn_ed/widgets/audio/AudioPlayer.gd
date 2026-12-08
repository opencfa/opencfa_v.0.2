########################################################################## 
 #  AudioPlayer.gd                                                              # 
 ########################################################################## 
 #                         This file is part of:                          # 
 #                             Opencfa                                    # 
 #                        https://github.com/opencfa/opencfa               # 
 ########################################################################## 
 # Copyright (c) 2020-present OpenCFA contributors (see AUTHORS.md). # 
 # Copyright (c) 2020-2026 A.S.Sajith.                  # 
 # See license.md for details
  ########################################################################## 


extends BasePlayerBlock

var audio_player: AudioStreamPlayer
var btn_play: Button
var scrub_slider: HSlider
var time_label: Label
var _is_scrubbing: bool = false
var _paused_pos: float = 0.0

func setup(data: Dictionary) -> void:
	var panel := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("#ffffff")
	sb.border_color = Color("#cbd5e1")
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(8)
	sb.content_margin_left = 16
	sb.content_margin_right = 16
	sb.content_margin_top = 14
	sb.content_margin_bottom = 14
	panel.add_theme_stylebox_override("panel", sb)
	add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	panel.add_child(vbox)

	var title_text: String = data.get("title", "")
	if title_text != "":
		var title_lbl := Label.new()
		title_lbl.text = title_text
		title_lbl.add_theme_font_size_override("font_size", 16)
		title_lbl.add_theme_color_override("font_color", Color("#0f172a"))
		vbox.add_child(title_lbl)

	# Transport Bar: Play/Pause + Scrub Slider + Elapsed/Total Time
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 12)
	vbox.add_child(bar)

	btn_play = Button.new()
	btn_play.text = "▶ Play"
	btn_play.custom_minimum_size = Vector2(90, 0)
	btn_play.pressed.connect(_on_play_pause_pressed)
	bar.add_child(btn_play)

	scrub_slider = HSlider.new()
	scrub_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scrub_slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	scrub_slider.step = 0.05
	scrub_slider.drag_started.connect(func(): _is_scrubbing = true)
	scrub_slider.drag_ended.connect(_on_scrub_released)
	bar.add_child(scrub_slider)

	time_label = Label.new()
	time_label.text = "00:00 / 00:00"
	time_label.add_theme_color_override("font_color", Color("#334155"))
	bar.add_child(time_label)

	# Collapsible Transcript Drawer
	var transcript: String = data.get("transcript", "").strip_edges()
	if transcript != "":
		var toggle_btn := Button.new()
		toggle_btn.text = "▶ Show Transcript"
		toggle_btn.flat = true
		toggle_btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		toggle_btn.add_theme_color_override("font_color", Color("#2563eb"))
		vbox.add_child(toggle_btn)

		var transcript_rtl := RichTextLabel.new()
		transcript_rtl.bbcode_enabled = true
		transcript_rtl.fit_content = true
		transcript_rtl.visible = false
		transcript_rtl.text = transcript
		transcript_rtl.add_theme_color_override("default_color", Color("#334155"))
		vbox.add_child(transcript_rtl)

		toggle_btn.pressed.connect(func():
			transcript_rtl.visible = not transcript_rtl.visible
			toggle_btn.text = "▼ Hide Transcript" if transcript_rtl.visible else "▶ Show Transcript"
		)

	audio_player = AudioStreamPlayer.new()
	audio_player.finished.connect(func():
		_paused_pos = 0.0
		scrub_slider.value = 0.0
		btn_play.text = "▶ Play"
	)
	add_child(audio_player)

	# Load audio stream (local disk or Web/SCORM HTTP fetch)
	var audio_path: String = data.get("path", "")
	if audio_path != "":
		if OS.has_feature("web") and not audio_path.is_absolute_path():
			_fetch_web_audio(audio_path)
		elif FileAccess.file_exists(audio_path):
			var bytes := FileAccess.get_file_as_bytes(audio_path)
			_apply_audio_bytes(bytes, audio_path.get_extension())

func _process(_delta: float) -> void:
	if not audio_player or not audio_player.stream:
		return
	var total := audio_player.stream.get_length()
	var current := audio_player.get_playback_position() if audio_player.playing else _paused_pos
	if not _is_scrubbing:
		scrub_slider.value = current
	time_label.text = "%s / %s" % [_format_time(current), _format_time(total)]

func _on_play_pause_pressed() -> void:
	if not audio_player.stream:
		return
	if audio_player.playing:
		_paused_pos = audio_player.get_playback_position()
		audio_player.stop()
		btn_play.text = "▶ Play"
	else:
		audio_player.play(_paused_pos)
		btn_play.text = "❚❚ Pause"

func _on_scrub_released(_value_changed: bool) -> void:
	_is_scrubbing = false
	_paused_pos = scrub_slider.value
	if audio_player.playing:
		audio_player.play(_paused_pos)

func _apply_audio_bytes(bytes: PackedByteArray, ext: String) -> void:
	var stream: AudioStream = null
	match ext.to_lower():
		"ogg":
			stream = AudioStreamOggVorbis.load_from_buffer(bytes)
		"mp3":
			var mp3 := AudioStreamMP3.new()
			mp3.data = bytes
			stream = mp3
		"wav":
			stream = AudioStreamWAV.load_from_buffer(bytes)
	if stream:
		audio_player.stream = stream
		scrub_slider.max_value = stream.get_length()
		time_label.text = "00:00 / %s" % _format_time(stream.get_length())

func _fetch_web_audio(rel_url: String) -> void:
	var http := HTTPRequest.new()
	add_child(http)
	http.request_completed.connect(func(_res: int, code: int, _hdrs: PackedStringArray, body: PackedByteArray):
		if code == 200:
			_apply_audio_bytes(body, rel_url.get_extension())
		http.queue_free()
	)
	http.request("./" + rel_url)

func _format_time(seconds: float) -> String:
	var s := int(maxf(seconds, 0.0))
	return "%02d:%02d" % [s / 60, s % 60]
