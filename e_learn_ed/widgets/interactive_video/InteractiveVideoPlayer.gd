 ########################################################################## 
 #  InteractiveVideoPlayer.gd                                                               # 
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

var video_player: VideoStreamPlayer
var overlay_layer: CenterContainer
var overlay_title: Label
var overlay_body: RichTextLabel
var options_box: VBoxContainer
var feedback_label: Label
var btn_continue: Button

var btn_play_pause: Button
var btn_restart: Button
var status_label: Label

var _cues: Array = []
var _triggered_indices: Dictionary = {}
var _active_cue_blocking: bool = false

func _ready() -> void:
	var frame := PanelContainer.new()
	frame.custom_minimum_size = Vector2(0, 420)
	add_child(frame)

	video_player = VideoStreamPlayer.new()
	video_player.expand = true
	frame.add_child(video_player)
	video_player.finished.connect(func():_notify_completed(100.0))
	overlay_layer = CenterContainer.new()
	overlay_layer.visible = false
	frame.add_child(overlay_layer)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(460, 0)
	var card_sb := StyleBoxFlat.new()
	card_sb.bg_color = Color("#ffffff")
	card_sb.border_color = Color("#3b82f6")
	card_sb.set_border_width_all(2)
	card_sb.set_corner_radius_all(8)
	card_sb.content_margin_left = 20
	card_sb.content_margin_right = 20
	card_sb.content_margin_top = 18
	card_sb.content_margin_bottom = 18
	card.add_theme_stylebox_override("panel", card_sb)
	overlay_layer.add_child(card)

	var card_vbox := VBoxContainer.new()
	card_vbox.add_theme_constant_override("separation", 10)
	card.add_child(card_vbox)

	overlay_title = Label.new()
	overlay_title.add_theme_font_size_override("font_size", 18)
	overlay_title.add_theme_color_override("font_color", Color("#0f172a"))
	card_vbox.add_child(overlay_title)

	overlay_body = RichTextLabel.new()
	overlay_body.fit_content = true
	overlay_body.add_theme_color_override("default_color", Color("#1e293b"))
	card_vbox.add_child(overlay_body)

	options_box = VBoxContainer.new()
	card_vbox.add_child(options_box)

	feedback_label = Label.new()
	card_vbox.add_child(feedback_label)

	btn_continue = Button.new()
	btn_continue.text = "Continue Video"
	btn_continue.pressed.connect(_on_continue_pressed)
	card_vbox.add_child(btn_continue)

	var controls := HBoxContainer.new()
	add_child(controls)

	btn_play_pause = Button.new()
	btn_play_pause.text = "Play"
	btn_play_pause.pressed.connect(_on_play_pause_pressed)
	controls.add_child(btn_play_pause)

	btn_restart = Button.new()
	btn_restart.text = "Restart"
	btn_restart.pressed.connect(_on_restart_pressed)
	controls.add_child(btn_restart)

	status_label = Label.new()
	status_label.text = "0.0s"
	status_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	status_label.add_theme_color_override("font_color", Color("#334155"))
	controls.add_child(status_label)

func setup(data: Dictionary) -> void:
	_cues = data.get("cues", [])
	_triggered_indices.clear()

	var video_path: String = data.get("path", "")
	if video_path != "" and FileAccess.file_exists(video_path):
		var stream := VideoStreamTheora.new()
		stream.file = video_path
		video_player.stream = stream

func _process(_delta: float) -> void:
	if not video_player or not video_player.stream or _active_cue_blocking:
		return

	var pos := video_player.stream_position
	status_label.text = "%.1fs" % pos

	if video_player.is_playing() and not video_player.paused:
		for i in range(_cues.size()):
			if _triggered_indices.has(i):
				continue
			
			var cue_time: float = _cues[i].get("time", 0.0)
			if pos >= cue_time:
				_triggered_indices[i] = true
				_trigger_cue_overlay(_cues[i])
				break

func _trigger_cue_overlay(cue: Dictionary) -> void:
	_active_cue_blocking = true
	video_player.paused = true
	btn_play_pause.disabled = true

	overlay_title.text = cue.get("title", "Checkpoint")
	overlay_body.text = cue.get("body", "")
	feedback_label.text = ""

	for child in options_box.get_children():
		child.queue_free()

	if cue.get("cue_type") == "quiz":
		btn_continue.disabled = true
		var btn_group := ButtonGroup.new()
		var options: Array = cue.get("options", [])
		var correct_idx: int = cue.get("correct_idx", 0)

		for idx in range(options.size()):
			var radio := CheckBox.new()
			radio.text = str(options[idx])
			radio.button_group = btn_group
			radio.add_theme_color_override("font_color", Color("#0f172a"))
			radio.add_theme_color_override("font_hover_color", Color("#0f172a"))
			radio.add_theme_color_override("font_pressed_color", Color("#0f172a"))
			radio.pressed.connect(func():
				if idx == correct_idx:
					feedback_label.text = "Correct! You may continue."
					feedback_label.add_theme_color_override("font_color", Color("#15803d"))
					btn_continue.disabled = false
				else:
					feedback_label.text = "Not quite — try another option."
					feedback_label.add_theme_color_override("font_color", Color("#b91c1c"))
					btn_continue.disabled = true
			)
			options_box.add_child(radio)
	else:
		btn_continue.disabled = false

	overlay_layer.visible = true

func _on_continue_pressed() -> void:
	overlay_layer.visible = false
	_active_cue_blocking = false
	btn_play_pause.disabled = false
	video_player.paused = false
	

func _on_play_pause_pressed() -> void:
	if not video_player.stream:
		return
	if not video_player.is_playing():
		video_player.play()
		btn_play_pause.text = "Pause"
	else:
		video_player.paused = not video_player.paused
		btn_play_pause.text = "Play" if video_player.paused else "Pause"

func _on_restart_pressed() -> void:
	_triggered_indices.clear()
	overlay_layer.visible = false
	_active_cue_blocking = false
	btn_play_pause.disabled = false
	video_player.stop()
	video_player.play()
	btn_play_pause.text = "Pause"
