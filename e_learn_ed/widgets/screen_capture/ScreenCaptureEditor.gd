 ########################################################################## 
 #  ScreenCaptureEditor.gd                                                               # 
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

enum CaptureSource { FULL_SCREEN = 0, STUDIO_WINDOW = 1, CUSTOM_AREA = 2 }
enum PlaybackMode { INTERACTIVE_STEPS = 0, VIDEO_DEMO = 1 }

# UI Controls
var source_select: OptionButton
var screen_select: OptionButton
var playback_mode_select: OptionButton
var fps_spin: SpinBox
var capture_on_input_check: CheckBox
var hide_editor_check: CheckBox

var btn_snap_now: Button
var btn_record_toggle: Button
var btn_select_area: Button
var btn_save_png: Button
var btn_export_video: Button
var status_lbl: Label

# Step Preview & Bubble Annotation Stage
var preview_frame: PanelContainer
var preview_tex: TextureRect
var overlay_layer: Control
var click_ring: Panel
var bubble_panel: PanelContainer
var bubble_label: Label
var bubble_text_edit: LineEdit
var bubble_style_select: OptionButton
var step_counter_lbl: Label

var _steps: Array[Dictionary] = [] # [{ "path": String, "click_x": float, "click_y": float, "has_click": bool, "bubble_text": String, "bubble_x": float, "bubble_y": float, "bubble_style": int }]
var _active_step_idx: int = -1
var _custom_area := Rect2i(100, 100, 1024, 640)

# Recording State
var _is_recording: bool = false
var _record_timer: Timer
var _video_frames_dir: String = ""
var _video_frame_count: int = 0
var _exported_video_path: String = ""

# Bubble Dragging State
var _dragging_bubble: bool = false
var _bubble_drag_offset: Vector2 = Vector2.ZERO
var _placing_click_target: bool = false

var _save_file_dialog: FileDialog
var _saving_video_mode: bool = false

func _setup_widget() -> void:
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 8)
	add_child(vbox)

	vbox.add_child(_build_standard_header("Screen Capture & Interactive Tutorial Demo"))

	# --- Row 1: Capture Target (Screen / Window / Area) + Playback Output ---
	var row1 := HBoxContainer.new()
	row1.add_theme_constant_override("separation", 8)
	vbox.add_child(row1)

	source_select = OptionButton.new()
	source_select.add_item("Source: Full Screen", CaptureSource.FULL_SCREEN)
	source_select.add_item("Source: Studio Window", CaptureSource.STUDIO_WINDOW)
	source_select.add_item("Source: Custom Area", CaptureSource.CUSTOM_AREA)
	source_select.item_selected.connect(_on_source_changed)
	row1.add_child(source_select)

	screen_select = OptionButton.new()
	for s in range(DisplayServer.get_screen_count()):
		var sz := DisplayServer.screen_get_size(s)
		screen_select.add_item("Display %d (%dx%d)" % [s + 1, sz.x, sz.y], s)
	row1.add_child(screen_select)

	btn_select_area = Button.new()
	btn_select_area.text = "⬚ Set Area..."
	btn_select_area.visible = false
	btn_select_area.pressed.connect(_open_area_selector_popup)
	row1.add_child(btn_select_area)

	playback_mode_select = OptionButton.new()
	playback_mode_select.add_item("Output: Interactive Step Walkthrough", PlaybackMode.INTERACTIVE_STEPS)
	playback_mode_select.add_item("Output: Video Recording (.ogv)", PlaybackMode.VIDEO_DEMO)
	row1.add_child(playback_mode_select)

	fps_spin = SpinBox.new()
	fps_spin.prefix = "FPS:"
	fps_spin.min_value = 2
	fps_spin.max_value = 30
	fps_spin.value = 10
	fps_spin.tooltip_text = "Video recording frame rate"
	row1.add_child(fps_spin)

	# --- Row 2: Capture Triggers (Snap, Capture-on-Input, Record Video) ---
	var row2 := HBoxContainer.new()
	row2.add_theme_constant_override("separation", 8)
	vbox.add_child(row2)

	btn_snap_now = Button.new()
	btn_snap_now.text = "📸 Snap Frame (F8)"
	btn_snap_now.tooltip_text = "Capture a single screenshot step now"
	btn_snap_now.pressed.connect(func(): _capture_single_step(false, Vector2(0.5, 0.5)))
	row2.add_child(btn_snap_now)

	capture_on_input_check = CheckBox.new()
	capture_on_input_check.text = "🖱 Capture on Input (Click / Key)"
	capture_on_input_check.tooltip_text = "Automatically snaps a step with a click callout whenever you click or press a key"
	row2.add_child(capture_on_input_check)

	hide_editor_check = CheckBox.new()
	hide_editor_check.text = "Minimize window on snap"
	hide_editor_check.tooltip_text = "Temporarily minimizes the editor so you can capture external apps cleanly"
	row2.add_child(hide_editor_check)

	btn_record_toggle = Button.new()
	btn_record_toggle.text = "⏺ Record Video"
	btn_record_toggle.pressed.connect(_toggle_video_recording)
	row2.add_child(btn_record_toggle)

	# --- Row 3: Step Navigation & File Export (Save Image / Save Video) ---
	var row3 := HBoxContainer.new()
	row3.add_theme_constant_override("separation", 8)
	vbox.add_child(row3)

	var btn_prev := Button.new()
	btn_prev.text = "← Prev Step"
	btn_prev.pressed.connect(func(): _select_step(_active_step_idx - 1))
	row3.add_child(btn_prev)

	step_counter_lbl = Label.new()
	step_counter_lbl.text = "No frames captured yet"
	row3.add_child(step_counter_lbl)

	var btn_next := Button.new()
	btn_next.text = "Next Step →"
	btn_next.pressed.connect(func(): _select_step(_active_step_idx + 1))
	row3.add_child(btn_next)

	var btn_del_step := Button.new()
	btn_del_step.text = "Delete Step"
	btn_del_step.pressed.connect(_delete_active_step)
	row3.add_child(btn_del_step)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row3.add_child(spacer)

	btn_save_png = Button.new()
	btn_save_png.text = "💾 Save Frame (.png)"
	btn_save_png.pressed.connect(func():
		_saving_video_mode = false
		_save_file_dialog.filters = PackedStringArray(["*.png ; PNG Image"])
		_save_file_dialog.current_file = "capture_step_%d.png" % (_active_step_idx + 1)
		_save_file_dialog.popup_centered(Vector2i(650, 420))
	)
	row3.add_child(btn_save_png)

	btn_export_video = Button.new()
	btn_export_video.text = "🎞 Save Video (.ogv)"
	btn_export_video.pressed.connect(func():
		_saving_video_mode = true
		_save_file_dialog.filters = PackedStringArray(["*.ogv ; Ogg Theora Video", "*.mp4 ; MP4 Video"])
		_save_file_dialog.current_file = "screen_tutorial.ogv"
		_save_file_dialog.popup_centered(Vector2i(650, 420))
	)
	row3.add_child(btn_export_video)

	# --- Row 4: Overlay Text Bubble Editor ---
	var bubble_bar := HBoxContainer.new()
	bubble_bar.add_theme_constant_override("separation", 8)
	vbox.add_child(bubble_bar)

	bubble_text_edit = LineEdit.new()
	bubble_text_edit.placeholder_text = "Overlay text bubble instruction (drag the bubble on the preview below to position it)..."
	bubble_text_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bubble_text_edit.text_changed.connect(_on_bubble_text_changed)
	bubble_bar.add_child(bubble_text_edit)

	bubble_style_select = OptionButton.new()
	bubble_style_select.add_item("Bubble: Dark Callout", 0)
	bubble_style_select.add_item("Bubble: Accent Blue", 1)
	bubble_style_select.add_item("Bubble: Warning Amber", 2)
	bubble_style_select.item_selected.connect(func(_i: int): _sync_bubble_from_ui())
	bubble_bar.add_child(bubble_style_select)

	var btn_set_click := Button.new()
	btn_set_click.text = "🎯 Place Click Ring"
	btn_set_click.tooltip_text = "Click on the captured frame below to set the hotspot target ring"
	btn_set_click.pressed.connect(func():
		_placing_click_target = true
		status_lbl.text = "Click anywhere on the captured image below to place the target ring."
	)
	bubble_bar.add_child(btn_set_click)

	# --- Interactive Preview Canvas with Draggable Text Bubble & Click Ring ---
	preview_frame = PanelContainer.new()
	vbox.add_child(preview_frame)

	preview_tex = TextureRect.new()
	preview_tex.custom_minimum_size = Vector2(0, 300)
	preview_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	preview_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	preview_tex.gui_input.connect(_on_preview_gui_input)
	preview_tex.resized.connect(_reposition_overlay_elements)
	preview_frame.add_child(preview_tex)

	overlay_layer = Control.new()
	overlay_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay_layer.mouse_filter = Control.MOUSE_FILTER_PASS
	preview_tex.add_child(overlay_layer)

	# Click Target Ring
	click_ring = Panel.new()
	click_ring.size = Vector2(34, 34)
	click_ring.visible = false
	click_ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ring_sb := StyleBoxFlat.new()
	ring_sb.bg_color = Color(0.94, 0.27, 0.27, 0.22)
	ring_sb.border_color = Color("#ef4444")
	ring_sb.set_border_width_all(3)
	ring_sb.set_corner_radius_all(17)
	click_ring.add_theme_stylebox_override("panel", ring_sb)
	overlay_layer.add_child(click_ring)

	# Draggable Text Bubble
	bubble_panel = PanelContainer.new()
	bubble_panel.visible = false
	bubble_panel.mouse_default_cursor_shape = Control.CURSOR_MOVE
	bubble_panel.gui_input.connect(_on_bubble_gui_input)
	overlay_layer.add_child(bubble_panel)

	bubble_label = Label.new()
	bubble_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	bubble_label.custom_minimum_size = Vector2(180, 0)
	bubble_label.add_theme_font_size_override("font_size", 14)
	bubble_panel.add_child(bubble_label)

	status_lbl = Label.new()
	status_lbl.text = "Ready. Press 'Snap Frame (F8)' or enable 'Capture on Input' to record steps."
	status_lbl.add_theme_font_size_override("font_size", 12)
	vbox.add_child(status_lbl)

	# Recording Timer
	_record_timer = Timer.new()
	_record_timer.timeout.connect(_on_record_timer_tick)
	add_child(_record_timer)

	# Export FileDialog
	_save_file_dialog = FileDialog.new()
	_save_file_dialog.file_mode = FileDialog.FILE_MODE_SAVE_FILE
	_save_file_dialog.access = FileDialog.ACCESS_FILESYSTEM
	_save_file_dialog.file_selected.connect(_on_export_file_selected)
	add_child(_save_file_dialog)

# ==============================================================================
# CAPTURE ENGINE (SCREEN / WINDOW / AREA + CAPTURE-ON-INPUT + VIDEO)
# ==============================================================================

func _input(event: InputEvent) -> void:
	# Hotkey F8 to snap a frame anytime
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F8:
		_capture_single_step(false, Vector2(0.5, 0.5))
		get_viewport().set_input_as_handled()
		return

	# Capture-on-Input Mode: snap whenever user clicks outside this widget or presses Enter/Space
	if capture_on_input_check and capture_on_input_check.button_pressed and not _is_recording:
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			# Ignore clicks on this widget's own controls so authoring buttons don't spam captures
			if not get_global_rect().has_point(event.global_position):
				var vp_size := get_viewport().get_visible_rect().size
				var norm := Vector2(
					clampf(event.global_position.x / maxf(vp_size.x, 1.0), 0.0, 1.0),
					clampf(event.global_position.y / maxf(vp_size.y, 1.0), 0.0, 1.0)
				)
				call_deferred("_capture_single_step", true, norm)
		elif event is InputEventKey and event.pressed and not event.echo:
			var focus := get_viewport().gui_get_focus_owner()
			if not (focus is LineEdit or focus is TextEdit):
				if event.keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_TAB, KEY_SPACE]:
					call_deferred("_capture_single_step", false, Vector2(0.5, 0.5))

func _grab_capture_image() -> Image:
	var src_mode := source_select.selected
	var screen_idx := screen_select.selected

	if src_mode == CaptureSource.STUDIO_WINDOW:
		return get_viewport().get_texture().get_image()

	# Full Screen or Custom Area
	var full_img := DisplayServer.screen_get_image(screen_idx)

	# Fallback for Linux Wayland / compositors where DisplayServer.screen_get_image() returns null/black
	if full_img == null or full_img.is_empty():
		full_img = _fallback_os_screenshot()

	if full_img == null or full_img.is_empty():
		return null

	if src_mode == CaptureSource.CUSTOM_AREA:
		var img_rect := Rect2i(0, 0, full_img.get_width(), full_img.get_height())
		var clipped := _custom_area.intersection(img_rect)
		if clipped.size.x > 16 and clipped.size.y > 16:
			return full_img.get_region(clipped)

	return full_img

func _fallback_os_screenshot() -> Image:
	var tmp := ProjectSettings.globalize_path("user://tmp_os_cap.png")
	if FileAccess.file_exists(tmp):
		DirAccess.remove_absolute(tmp)
	var os_name := OS.get_name()
	if os_name == "Linux":
		for tool_cmd in [
			["grim", [tmp]],
			["scrot", [tmp]],
			["gnome-screenshot", ["-f", tmp]],
			["import", ["-window", "root", tmp]]
		]:
			if OS.execute(tool_cmd[0], tool_cmd[1]) == 0 and FileAccess.file_exists(tmp):
				return Image.load_from_file(tmp)
	elif os_name == "macOS":
		if OS.execute("screencapture", ["-x", tmp]) == 0 and FileAccess.file_exists(tmp):
			return Image.load_from_file(tmp)
	return null

func _capture_single_step(with_click: bool, norm_click: Vector2) -> void:
	if hide_editor_check.button_pressed and source_select.selected != CaptureSource.STUDIO_WINDOW:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_MINIMIZED)
		await get_tree().create_timer(0.35).timeout

	var img := _grab_capture_image()

	if hide_editor_check.button_pressed and source_select.selected != CaptureSource.STUDIO_WINDOW:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)

	if img == null or img.is_empty():
		status_lbl.text = "Capture failed — check screen permissions or try 'Source: Studio Window'."
		return

	DirAccess.make_dir_recursive_absolute("user://captures")
	var file_path := "user://captures/step_%d_%d.png" % [Time.get_unix_time_from_system(), _steps.size()]
	img.save_png(file_path)

	var step_num := _steps.size() + 1
	_steps.append({
		"path": file_path,
		"has_click": with_click,
		"click_x": snappedf(norm_click.x, 0.001),
		"click_y": snappedf(norm_click.y, 0.001),
		"bubble_text": "Step %d: Click here to continue." % step_num if with_click else "Step %d: Observe this view." % step_num,
		"bubble_x": clampf(norm_click.x + 0.05, 0.05, 0.65),
		"bubble_y": clampf(norm_click.y + 0.05, 0.05, 0.75),
		"bubble_style": 0
	})
	_select_step(_steps.size() - 1)
	status_lbl.text = "Captured Step %d (%dx%d)." % [step_num, img.get_width(), img.get_height()]

# ==============================================================================
# CONTINUOUS VIDEO RECORDING -> .OGV / .MP4 VIA FFMPEG
# ==============================================================================

func _toggle_video_recording() -> void:
	if not _is_recording:
		_video_frames_dir = "user://captures/vid_%d" % Time.get_unix_time_from_system()
		DirAccess.make_dir_recursive_absolute(_video_frames_dir)
		_video_frame_count = 0
		_is_recording = true
		btn_record_toggle.text = "⏹ Stop Recording"
		_record_timer.wait_time = 1.0 / maxf(fps_spin.value, 1.0)
		_record_timer.start()
		status_lbl.text = "Recording video frames at %d FPS..." % int(fps_spin.value)
	else:
		_is_recording = false
		_record_timer.stop()
		btn_record_toggle.text = "⏺ Record Video"
		_encode_recorded_frames()

func _on_record_timer_tick() -> void:
	var img := _grab_capture_image()
	if img == null or img.is_empty():
		return
	var frame_path := "%s/frame_%05d.png" % [_video_frames_dir, _video_frame_count]
	img.save_png(frame_path)
	if _video_frame_count == 0:
		preview_tex.texture = ImageTexture.create_from_image(img)
	_video_frame_count += 1
	status_lbl.text = "Recording... %d frames captured" % _video_frame_count

func _encode_recorded_frames() -> void:
	if _video_frame_count == 0:
		status_lbl.text = "No frames were recorded."
		return

	var abs_dir := ProjectSettings.globalize_path(_video_frames_dir)
	var out_ogv := abs_dir.path_join("demo_recording.ogv")
	var input_pattern := abs_dir.path_join("frame_%05d.png")
	var fps_str := str(int(fps_spin.value))

	# Encode to Ogg Theora (.ogv) so Godot's VideoStreamPlayer plays it natively in Desktop & Web/SCORM
	var args := PackedStringArray([
		"-y", "-framerate", fps_str, "-i", input_pattern,
		"-c:v", "libtheora", "-q:v", "7", "-pix_fmt", "yuv420p", out_ogv
	])
	var exit_code := OS.execute("ffmpeg", args)
	if exit_code == 0 and FileAccess.file_exists(out_ogv):
		_exported_video_path = out_ogv
		playback_mode_select.selected = PlaybackMode.VIDEO_DEMO
		status_lbl.text = "Encoded %d frames to Ogg Theora video (%s)." % [_video_frame_count, out_ogv.get_file()]
	else:
		status_lbl.text = "FFmpeg not found on PATH — saved %d PNG frames in %s." % [_video_frame_count, abs_dir]

# ==============================================================================
# OVERLAY TEXT BUBBLE & CLICK TARGET EDITING
# ==============================================================================

func _select_step(idx: int) -> void:
	if _steps.is_empty():
		_active_step_idx = -1
		step_counter_lbl.text = "No frames captured yet"
		preview_tex.texture = null
		bubble_panel.visible = false
		click_ring.visible = false
		return

	_active_step_idx = clampi(idx, 0, _steps.size() - 1)
	step_counter_lbl.text = "Step %d of %d" % [_active_step_idx + 1, _steps.size()]

	var step := _steps[_active_step_idx]
	var p: String = step.get("path", "")
	if p != "" and FileAccess.file_exists(p):
		var img := Image.load_from_file(p)
		if img:
			preview_tex.texture = ImageTexture.create_from_image(img)

	bubble_text_edit.set_block_signals(true)
	bubble_text_edit.text = step.get("bubble_text", "")
	bubble_text_edit.set_block_signals(false)

	bubble_style_select.selected = clampi(int(step.get("bubble_style", 0)), 0, 2)
	_sync_bubble_from_ui()
	call_deferred("_reposition_overlay_elements")

func _delete_active_step() -> void:
	if _active_step_idx < 0 or _active_step_idx >= _steps.size():
		return
	_steps.remove_at(_active_step_idx)
	_select_step(mini(_active_step_idx, _steps.size() - 1))

func _on_bubble_text_changed(new_txt: String) -> void:
	if _active_step_idx < 0 or _active_step_idx >= _steps.size():
		return
	_steps[_active_step_idx]["bubble_text"] = new_txt
	_sync_bubble_from_ui()

func _sync_bubble_from_ui() -> void:
	if _active_step_idx < 0 or _active_step_idx >= _steps.size():
		bubble_panel.visible = false
		return
	var step := _steps[_active_step_idx]
	step["bubble_style"] = bubble_style_select.selected
	var txt: String = step.get("bubble_text", "")
	bubble_label.text = txt
	bubble_panel.visible = (txt.strip_edges() != "")

	var sb := StyleBoxFlat.new()
	sb.set_corner_radius_all(8)
	sb.set_border_width_all(2)
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	match bubble_style_select.selected:
		1:
			sb.bg_color = Color("#0284c7")
			sb.border_color = Color.WHITE
		2:
			sb.bg_color = Color("#d97706")
			sb.border_color = Color.WHITE
		_:
			sb.bg_color = Color(0.06, 0.09, 0.16, 0.90)
			sb.border_color = Color("#38bdf8")
	bubble_panel.add_theme_stylebox_override("panel", sb)
	bubble_label.add_theme_color_override("font_color", Color.WHITE)

func _on_bubble_gui_input(event: InputEvent) -> void:
	if _active_step_idx < 0 or _active_step_idx >= _steps.size():
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_dragging_bubble = event.pressed
		_bubble_drag_offset = event.position
	elif event is InputEventMouseMotion and _dragging_bubble:
		var rect := _get_displayed_image_rect(preview_tex)
		if rect.size.x <= 1.0 or rect.size.y <= 1.0:
			return
		var new_pos = bubble_panel.position + (event.position - _bubble_drag_offset)
		bubble_panel.position = new_pos
		_steps[_active_step_idx]["bubble_x"] = clampf((new_pos.x - rect.position.x) / rect.size.x, 0.0, 0.9)
		_steps[_active_step_idx]["bubble_y"] = clampf((new_pos.y - rect.position.y) / rect.size.y, 0.0, 0.9)

func _on_preview_gui_input(event: InputEvent) -> void:
	if _placing_click_target and event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_placing_click_target = false
		if _active_step_idx < 0 or _active_step_idx >= _steps.size():
			return
		var rect := _get_displayed_image_rect(preview_tex)
		if rect.has_point(event.position):
			_steps[_active_step_idx]["has_click"] = true
			_steps[_active_step_idx]["click_x"] = snappedf((event.position.x - rect.position.x) / rect.size.x, 0.001)
			_steps[_active_step_idx]["click_y"] = snappedf((event.position.y - rect.position.y) / rect.size.y, 0.001)
			_reposition_overlay_elements()
			status_lbl.text = "Updated click hotspot target."

func _reposition_overlay_elements() -> void:
	if _active_step_idx < 0 or _active_step_idx >= _steps.size() or not preview_tex.texture:
		return
	var rect := _get_displayed_image_rect(preview_tex)
	var step := _steps[_active_step_idx]

	click_ring.visible = step.get("has_click", false)
	if click_ring.visible:
		var cx := rect.position.x + float(step.get("click_x", 0.5)) * rect.size.x - 17.0
		var cy := rect.position.y + float(step.get("click_y", 0.5)) * rect.size.y - 17.0
		click_ring.position = Vector2(cx, cy)

	if bubble_panel.visible:
		var bx := rect.position.x + float(step.get("bubble_x", 0.1)) * rect.size.x
		var by := rect.position.y + float(step.get("bubble_y", 0.1)) * rect.size.y
		bubble_panel.position = Vector2(bx, by)

# ==============================================================================
# CUSTOM AREA PICKER & DIRECT IMAGE / VIDEO EXPORT
# ==============================================================================

func _on_source_changed(idx: int) -> void:
	screen_select.visible = (idx == CaptureSource.FULL_SCREEN)
	btn_select_area.visible = (idx == CaptureSource.CUSTOM_AREA)

func _open_area_selector_popup() -> void:
	var dlg := ConfirmationDialog.new()
	dlg.title = "Set Capture Region (Pixels)"
	var grid := GridContainer.new()
	grid.columns = 2
	dlg.add_child(grid)

	var spins: Array[SpinBox] = []
	var labels := ["Left (X):", "Top (Y):", "Width:", "Height:"]
	var vals := [_custom_area.position.x, _custom_area.position.y, _custom_area.size.x, _custom_area.size.y]
	for i in range(4):
		var lbl := Label.new()
		lbl.text = labels[i]
		grid.add_child(lbl)
		var sp := SpinBox.new()
		sp.min_value = 0 if i < 2 else 64
		sp.max_value = 7680
		sp.value = vals[i]
		grid.add_child(sp)
		spins.append(sp)

	dlg.confirmed.connect(func():
		_custom_area = Rect2i(int(spins[0].value), int(spins[1].value), int(spins[2].value), int(spins[3].value))
		status_lbl.text = "Capture region set to %s" % str(_custom_area)
		dlg.queue_free()
	)
	add_child(dlg)
	dlg.popup_centered(Vector2i(320, 200))

func _on_export_file_selected(dest_path: String) -> void:
	if _saving_video_mode:
		if _exported_video_path != "" and FileAccess.file_exists(_exported_video_path):
			DirAccess.copy_absolute(_exported_video_path, dest_path)
			status_lbl.text = "Saved video to: " + dest_path.get_file()
		else:
			status_lbl.text = "Record a video first before exporting."
	else:
		if _active_step_idx >= 0 and _active_step_idx < _steps.size():
			var src: String = _steps[_active_step_idx].get("path", "")
			if src != "" and FileAccess.file_exists(src):
				DirAccess.copy_absolute(src, dest_path)
				status_lbl.text = "Saved frame image to: " + dest_path.get_file()

static func _get_displayed_image_rect(tex_rect: TextureRect) -> Rect2:
	if not tex_rect.texture:
		return Rect2(Vector2.ZERO, tex_rect.size)
	var tex_size := tex_rect.texture.get_size()
	var box_size := tex_rect.size
	if tex_size.x <= 0.0 or tex_size.y <= 0.0 or box_size.x <= 0.0 or box_size.y <= 0.0:
		return Rect2(Vector2.ZERO, box_size)
	var sc := minf(box_size.x / tex_size.x, box_size.y / tex_size.y)
	var drawn := tex_size * sc
	return Rect2((box_size - drawn) * 0.5, drawn)

# ==============================================================================
# SERIALIZATION & COURSEPACKAGER ASSET BUNDLING
# ==============================================================================

func get_widget_data() -> Dictionary:
	return {
		"type": widget_type,
		"playback_mode": "video" if playback_mode_select.selected == PlaybackMode.VIDEO_DEMO else "steps",
		"video_path": _exported_video_path,
		"items": _steps.duplicate(true)
	}

func set_widget_data(data: Dictionary) -> void:
	playback_mode_select.selected = PlaybackMode.VIDEO_DEMO if data.get("playback_mode", "steps") == "video" else PlaybackMode.INTERACTIVE_STEPS
	_exported_video_path = data.get("video_path", "")
	_steps.clear()
	for s in data.get("items", []):
		_steps.append(s.duplicate(true))
	_select_step(0 if not _steps.is_empty() else -1)

func package_assets(data: Dictionary, asset_map: Dictionary) -> void:
	for item: Dictionary in data.get("items", []):
		var src: String = item.get("path", "")
		if src != "" and FileAccess.file_exists(src):
			if not asset_map.has(src):
				asset_map[src] = "assets/media_%d.%s" % [asset_map.size(), src.get_extension()]
			item["path"] = asset_map[src]

	var vid_src: String = data.get("video_path", "")
	if vid_src != "" and FileAccess.file_exists(vid_src):
		if not asset_map.has(vid_src):
			asset_map[vid_src] = "assets/media_%d.%s" % [asset_map.size(), vid_src.get_extension()]
		data["video_path"] = asset_map[vid_src]
