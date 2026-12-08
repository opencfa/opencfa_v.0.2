 ########################################################################## 
 #  ScreenCapturePlayer.gd                                                               # 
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

var _steps: Array = []
var _textures: Array[Texture2D] = []
var _current_idx: int = 0
var _visited: Dictionary = {}

var _stage_tex: TextureRect
var _overlay: Control
var _target_btn: Button
var _bubble_panel: PanelContainer
var _bubble_label: Label
var _step_label: Label
var _btn_prev: Button
var _btn_next: Button

func setup(data: Dictionary) -> void:
	var panel := PanelContainer.new()
	add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	panel.add_child(vbox)

	if data.get("playback_mode", "steps") == "video" and data.get("video_path", "") != "":
		_build_video_player(vbox, data.get("video_path", ""))
		return

	_steps = data.get("items", [])
	_textures.resize(_steps.size())
	if _steps.is_empty():
		return

	# Interactive Walkthrough Stage
	_stage_tex = TextureRect.new()
	_stage_tex.custom_minimum_size = Vector2(0, 440)
	_stage_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_stage_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_stage_tex.resized.connect(_reposition_callouts)
	vbox.add_child(_stage_tex)

	_overlay = Control.new()
	_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_overlay.mouse_filter = Control.MOUSE_FILTER_PASS
	_stage_tex.add_child(_overlay)

	# Interactive Click-Target Hotspot Button
	_target_btn = Button.new()
	_target_btn.custom_minimum_size = Vector2(38, 38)
	_target_btn.size = Vector2(38, 38)
	_target_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_target_btn.tooltip_text = "Click here to perform step"
	var ring_sb := StyleBoxFlat.new()
	ring_sb.bg_color = Color(0.94, 0.27, 0.27, 0.28)
	ring_sb.border_color = Color("#ef4444")
	ring_sb.set_border_width_all(3)
	ring_sb.set_corner_radius_all(19)
	_target_btn.add_theme_stylebox_override("normal", ring_sb)
	_target_btn.add_theme_stylebox_override("hover", ring_sb)
	_target_btn.pressed.connect(func():
		if _current_idx < _steps.size() - 1:
			_show_step(_current_idx + 1)
	)
	_overlay.add_child(_target_btn)

	# Positioned Text Bubble Callout
	_bubble_panel = PanelContainer.new()
	_bubble_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.add_child(_bubble_panel)

	_bubble_label = Label.new()
	_bubble_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_bubble_label.custom_minimum_size = Vector2(210, 0)
	_bubble_label.add_theme_font_size_override("font_size", 14)
	_bubble_label.add_theme_color_override("font_color", Color.WHITE)
	_bubble_panel.add_child(_bubble_label)

	# Bottom Transport Bar
	var nav := HBoxContainer.new()
	nav.add_theme_constant_override("separation", 12)
	vbox.add_child(nav)

	_btn_prev = Button.new()
	_btn_prev.text = "← Previous"
	_btn_prev.pressed.connect(func(): _show_step(_current_idx - 1))
	nav.add_child(_btn_prev)

	_step_label = Label.new()
	_step_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_step_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nav.add_child(_step_label)

	_btn_next = Button.new()
	_btn_next.text = "Next →"
	_btn_next.pressed.connect(func(): _show_step(_current_idx + 1))
	nav.add_child(_btn_next)

	# Load Step Screenshots (Desktop or Web/SCORM)
	for i in range(_steps.size()):
		var p: String = _steps[i].get("path", "")
		if p != "":
			if OS.has_feature("web") and not p.is_absolute_path():
				_fetch_web_image(i, p)
			elif FileAccess.file_exists(p):
				var img := Image.load_from_file(p)
				if img:
					_textures[i] = ImageTexture.create_from_image(img)

	_show_step(0)

func _show_step(idx: int) -> void:
	if _steps.is_empty():
		return
	_current_idx = clampi(idx, 0, _steps.size() - 1)
	_visited[_current_idx] = true

	var step: Dictionary = _steps[_current_idx]
	_stage_tex.texture = _textures[_current_idx]

	var txt: String = step.get("bubble_text", "")
	_bubble_label.text = txt
	_bubble_panel.visible = (txt.strip_edges() != "")

	var sb := StyleBoxFlat.new()
	sb.set_corner_radius_all(8)
	sb.set_border_width_all(2)
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	match int(step.get("bubble_style", 0)):
		1:
			sb.bg_color = Color("#0284c7")
			sb.border_color = Color.WHITE
		2:
			sb.bg_color = Color("#d97706")
			sb.border_color = Color.WHITE
		_:
			sb.bg_color = Color(0.06, 0.09, 0.16, 0.92)
			sb.border_color = Color("#38bdf8")
	_bubble_panel.add_theme_stylebox_override("panel", sb)

	_step_label.text = "Step %d of %d" % [_current_idx + 1, _steps.size()]
	_btn_prev.disabled = (_current_idx == 0)
	_btn_next.disabled = (_current_idx >= _steps.size() - 1)

	call_deferred("_reposition_callouts")

	if _visited.size() >= _steps.size():
		_notify_completed(100.0)

func _reposition_callouts() -> void:
	if _current_idx < 0 or _current_idx >= _steps.size() or not _stage_tex or not _stage_tex.texture:
		return
	var tex_size := _stage_tex.texture.get_size()
	var box_size := _stage_tex.size
	if tex_size.x <= 0.0 or tex_size.y <= 0.0 or box_size.x <= 0.0 or box_size.y <= 0.0:
		return
	var sc := minf(box_size.x / tex_size.x, box_size.y / tex_size.y)
	var drawn := tex_size * sc
	var rect := Rect2((box_size - drawn) * 0.5, drawn)

	var step: Dictionary = _steps[_current_idx]
	_target_btn.visible = step.get("has_click", false)
	if _target_btn.visible:
		_target_btn.position = rect.position + Vector2(float(step.get("click_x", 0.5)) * rect.size.x - 19.0, float(step.get("click_y", 0.5)) * rect.size.y - 19.0)

	if _bubble_panel.visible:
		_bubble_panel.position = rect.position + Vector2(float(step.get("bubble_x", 0.1)) * rect.size.x, float(step.get("bubble_y", 0.1)) * rect.size.y)

func _build_video_player(vbox: VBoxContainer, vid_path: String) -> void:
	var vp := VideoStreamPlayer.new()
	vp.custom_minimum_size = Vector2(0, 420)
	vp.expand = true
	var stream := VideoStreamTheora.new()
	stream.file = vid_path
	vp.stream = stream
	vp.finished.connect(func(): _notify_completed(100.0))
	vbox.add_child(vp)

	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 10)
	vbox.add_child(bar)

	var btn_play := Button.new()
	btn_play.text = "▶ Play / Pause"
	btn_play.pressed.connect(func():
		if not vp.is_playing():
			vp.play()
		else:
			vp.paused = not vp.paused
	)
	bar.add_child(btn_play)

	var btn_replay := Button.new()
	btn_replay.text = "↺ Replay"
	btn_replay.pressed.connect(func():
		vp.stop()
		vp.play()
	)
	bar.add_child(btn_replay)

func _fetch_web_image(idx: int, rel_url: String) -> void:
	var http := HTTPRequest.new()
	add_child(http)
	http.request_completed.connect(func(_res: int, code: int, _hdrs: PackedStringArray, body: PackedByteArray):
		if code == 200:
			var img := Image.new()
			if img.load_png_from_buffer(body) == OK:
				_textures[idx] = ImageTexture.create_from_image(img)
				if idx == _current_idx:
					_show_step(idx)
		http.queue_free()
	)
	http.request("./" + rel_url)
