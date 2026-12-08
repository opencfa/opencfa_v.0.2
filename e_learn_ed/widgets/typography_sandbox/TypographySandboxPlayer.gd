 ########################################################################## 
 #  TypographySandboxPlayer.gd                                                               # 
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
class_name TypographySandboxPlayer

# Interactive Typography & Kerning Stage
# Supports clicking between any two glyphs to select a kerning pair,
# dragging horizontally to kern directly on canvas, or using Left/Right arrow keys.
class InteractiveKerningCanvas extends Control:
	signal pair_selected(pair_key: String, left_char: String, right_char: String, current_kern: float)
	signal pair_kern_changed(pair_key: String, new_kern: float)

	var specimen_text: String = "WAVE"
	var font: Font
	var font_size: int = 56
	var tracking: float = 0.0
	var leading: float = 10.0
	var show_guides: bool = true
	var use_font_auto_kern: bool = false

	# Learner's kerning offsets: key "flat_idx:L-R" -> float (px)
	var user_kerning: Dictionary = {}
	var selected_pair_key: String = ""

	# Hitboxes for clicking between glyph pairs: Array of { "key": String, "rect": Rect2, "left": String, "right": String }
	var _gap_hitboxes: Array[Dictionary] = []
	var _is_dragging: bool = false
	var _drag_start_x: float = 0.0
	var _drag_start_kern: float = 0.0

	func _init() -> void:
		custom_minimum_size = Vector2(0, 230)
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		focus_mode = Control.FOCUS_ALL
		clip_contents = true
		mouse_default_cursor_shape = Control.CURSOR_IBEAM

	func select_first_available_pair() -> void:
		var flat_text := specimen_text.replace("\n", " ")
		for i in range(flat_text.length() - 1):
			if flat_text[i] != " " and flat_text[i + 1] != " ":
				selected_pair_key = "%d:%s-%s" % [i, flat_text[i], flat_text[i + 1]]
				pair_selected.emit(selected_pair_key, flat_text[i], flat_text[i + 1], float(user_kerning.get(selected_pair_key, 0.0)))
				queue_redraw()
				return

	func set_selected_pair_kern(val: float) -> void:
		if selected_pair_key == "":
			return
		user_kerning[selected_pair_key] = clampf(val, -40.0, 40.0)
		pair_kern_changed.emit(selected_pair_key, user_kerning[selected_pair_key])
		queue_redraw()

	func _gui_input(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				grab_focus()
				# Check if user clicked on a gap hotspot
				for hb in _gap_hitboxes:
					if (hb["rect"] as Rect2).has_point(event.position):
						selected_pair_key = hb["key"]
						_is_dragging = true
						_drag_start_x = event.position.x
						_drag_start_kern = float(user_kerning.get(selected_pair_key, 0.0))
						pair_selected.emit(selected_pair_key, hb["left"], hb["right"], _drag_start_kern)
						queue_redraw()
						accept_event()
						return
			else:
				_is_dragging = false

		elif event is InputEventMouseMotion and _is_dragging and selected_pair_key != "":
			var delta = (event.position.x - _drag_start_x) * 0.5
			var snapped := snappedf(_drag_start_kern + delta, 0.5)
			set_selected_pair_kern(snapped)
			accept_event()

		elif event is InputEventKey and event.pressed and selected_pair_key != "":
			var step := 2.0 if event.shift_pressed else 0.5
			if event.keycode == KEY_LEFT:
				set_selected_pair_kern(float(user_kerning.get(selected_pair_key, 0.0)) - step)
				accept_event()
			elif event.keycode == KEY_RIGHT:
				set_selected_pair_kern(float(user_kerning.get(selected_pair_key, 0.0)) + step)
				accept_event()

	func _draw() -> void:
		_gap_hitboxes.clear()

		# Stage background
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.08, 0.09, 0.12), true)
		var border_col := Color(0.38, 0.62, 0.98) if has_focus() else Color(0.24, 0.28, 0.36)
		draw_rect(Rect2(Vector2.ZERO, size), border_col, false, 1.5)

		if font == null:
			return

		var lines := specimen_text.split("\n")
		var ascent := font.get_ascent(font_size)
		var descent := font.get_descent(font_size)
		var line_height := ascent + descent + leading
		var total_height := lines.size() * line_height - leading
		var start_y := maxf(38.0 + ascent, (size.y - total_height) * 0.5 + ascent)

		var cap_height := ascent * 0.72
		var x_height := ascent * 0.52

		var flat_offset := 0
		for line_idx in range(lines.size()):
			var line_str := lines[line_idx]
			var baseline_y := start_y + line_idx * line_height

			# 1. Measure line width including tracking + pair kerning
			var line_width := 0.0
			for i in range(line_str.length()):
				var ch := line_str[i]
				line_width += font.get_string_size(ch, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
				if i < line_str.length() - 1:
					var next_ch := line_str[i + 1]
					var pair_key := "%d:%s-%s" % [flat_offset + i, ch, next_ch]
					var kern_offset := _get_effective_pair_kern(pair_key, ch, next_ch)
					line_width += tracking + kern_offset

			var cursor_x := (size.x - line_width) * 0.5

			# 2. Draw Typographic Anatomy Lines
			if show_guides:
				var alpha := 0.75 if line_idx == 0 else 0.25
				var g_left := 16.0
				var g_right := size.x - 16.0
				_draw_guide_line(g_left, g_right, baseline_y - ascent, Color(0.25, 0.75, 0.95, alpha), "Ascender" if line_idx == 0 else "")
				_draw_guide_line(g_left, g_right, baseline_y - cap_height, Color(0.75, 0.45, 0.95, alpha), "Cap-Height" if line_idx == 0 else "")
				_draw_guide_line(g_left, g_right, baseline_y - x_height, Color(0.25, 0.88, 0.55, alpha), "X-Height" if line_idx == 0 else "")
				_draw_guide_line(g_left, g_right, baseline_y, Color(0.96, 0.36, 0.36, alpha + 0.15), "Baseline" if line_idx == 0 else "")
				_draw_guide_line(g_left, g_right, baseline_y + descent, Color(0.95, 0.68, 0.25, alpha), "Descender" if line_idx == 0 else "")

			# 3. Draw Glyphs & Interactive Kerning Gap Handles
			for i in range(line_str.length()):
				var ch := line_str[i]
				var char_w := font.get_string_size(ch, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
				var glyph_rect := Rect2(cursor_x, baseline_y - ascent, char_w, ascent + descent)

				# Check if this character belongs to the currently selected pair
				var is_left_of_selected := false
				var is_right_of_selected := false
				if i < line_str.length() - 1:
					var k_right := "%d:%s-%s" % [flat_offset + i, ch, line_str[i + 1]]
					if k_right == selected_pair_key:
						is_left_of_selected = true
				if i > 0:
					var k_left := "%d:%s-%s" % [flat_offset + i - 1, line_str[i - 1], ch]
					if k_left == selected_pair_key:
						is_right_of_selected = true

				if is_left_of_selected or is_right_of_selected:
					draw_rect(glyph_rect, Color(0.25, 0.65, 1.0, 0.12), true)
					draw_rect(glyph_rect, Color(0.35, 0.78, 1.0, 0.65), false, 1.2)
				elif show_guides and ch != " ":
					draw_rect(glyph_rect, Color(0.45, 0.65, 0.95, 0.15), false, 1.0)

				draw_string(font, Vector2(cursor_x, baseline_y), ch, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color(0.96, 0.97, 0.99))

				# Register clickable kerning gap hotspot between char i and char i+1
				if i < line_str.length() - 1:
					var next_ch := line_str[i + 1]
					var pair_key := "%d:%s-%s" % [flat_offset + i, ch, next_ch]
					var kern_offset := _get_effective_pair_kern(pair_key, ch, next_ch)
					var gap_center_x := cursor_x + char_w + (tracking + kern_offset) * 0.5

					if ch != " " and next_ch != " ":
						var hit_rect := Rect2(gap_center_x - 14.0, baseline_y - ascent - 8.0, 28.0, ascent + descent + 16.0)
						_gap_hitboxes.append({
							"key": pair_key,
							"rect": hit_rect,
							"left": ch,
							"right": next_ch
						})

						var is_sel := (pair_key == selected_pair_key)
						var handle_col := Color(1.0, 0.78, 0.22, 0.95) if is_sel else Color(0.5, 0.6, 0.75, 0.35)
						var line_top := baseline_y - ascent - 4.0
						var line_bot := baseline_y + descent + 4.0
						draw_line(Vector2(gap_center_x, line_top), Vector2(gap_center_x, line_bot), handle_col, 2.0 if is_sel else 1.0)

						if is_sel:
							# Draw top & bottom diamond/triangle markers + current offset pill
							draw_circle(Vector2(gap_center_x, line_top), 3.5, handle_col)
							draw_circle(Vector2(gap_center_x, line_bot), 3.5, handle_col)
							var badge_txt := "%+.1f" % kern_offset
							draw_string(font, Vector2(gap_center_x - 14.0, line_top - 6.0), badge_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, handle_col)

					cursor_x += char_w + tracking + kern_offset

			flat_offset += line_str.length() + 1

	#func _get_effective_pair_kern(pair_key: String, left_ch: String, right_ch: String) -> float:
		#if use_font_auto_kern and font != null:
			#return font.get_kerning(left_ch.unicode_at(0), right_ch.unicode_at(0), font_size).x
		#return float(user_kerning.get(pair_key, 0.0))
	func _get_effective_pair_kern(pair_key: String, left_ch: String, right_ch: String) -> float:
		if use_font_auto_kern and font != null:
			var pair_w := font.get_string_size(left_ch + right_ch, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
			var left_w := font.get_string_size(left_ch, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
			var right_w := font.get_string_size(right_ch, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
			return pair_w - (left_w + right_w)
		return float(user_kerning.get(pair_key, 0.0))
		
	func _draw_guide_line(x1: float, x2: float, y: float, col: Color, label_txt: String) -> void:
		draw_line(Vector2(x1, y), Vector2(x2, y), col, 1.0)
		if label_txt != "" and font != null:
			draw_string(font, Vector2(x1 + 4.0, y - 3.0), label_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, col)


var _data: Dictionary = {}
var _stage: InteractiveKerningCanvas
var _ref_texture_rect: TextureRect

# Active Pair Kerning Bar
var _selected_pair_label: Label
var _pair_kern_slider: HSlider
var _pair_kern_val_lbl: Label
var _auto_kern_check: CheckButton

# Global Sliders
var _size_slider: HSlider
var _tracking_slider: HSlider
var _leading_slider: HSlider
var _size_val_lbl: Label
var _tracking_val_lbl: Label
var _leading_val_lbl: Label

var _guides_toggle: CheckButton
var _feedback_panel: PanelContainer
var _feedback_label: Label
var _is_completed: bool = false
var _attempts: int = 0


func setup(data: Dictionary) -> void:
	_data = data
	add_theme_constant_override("separation", 12)

	# --- Prompt ---
	var prompt_lbl := Label.new()
	prompt_lbl.text = str(data.get("prompt", "Click between letters to select a kerning pair, then drag or use Left/Right arrows."))
	prompt_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	prompt_lbl.add_theme_font_size_override("font_size", 16)
	add_child(prompt_lbl)

	# --- Optional Reference Image ---
	var img_path := str(data.get("path", ""))
	if img_path != "":
		var ref_box := VBoxContainer.new()
		add_child(ref_box)
		var ref_cap := Label.new()
		ref_cap.text = "Reference Target:"
		ref_cap.add_theme_font_size_override("font_size", 12)
		ref_box.add_child(ref_cap)

		_ref_texture_rect = TextureRect.new()
		_ref_texture_rect.custom_minimum_size = Vector2(0, 110)
		_ref_texture_rect.expand_mode = TextureRect.EXPAND_FIT_WIDTH_PROPORTIONAL
		_ref_texture_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ref_box.add_child(_ref_texture_rect)
		_load_external_image(img_path)

	# --- Interactive Kerning Stage ---
	_stage = InteractiveKerningCanvas.new()
	_stage.specimen_text = str(data.get("specimen_text", "WAVE"))
	_stage.font = _build_fallback_font(int(data.get("font_style", 0)))
	_stage.font_size = int(data.get("start_size", 56))
	_stage.tracking = float(data.get("start_tracking", 0.0))
	_stage.leading = float(data.get("start_leading", 10.0))
	_stage.show_guides = bool(data.get("show_guides", true))
	_stage.pair_selected.connect(_on_stage_pair_selected)
	_stage.pair_kern_changed.connect(_on_stage_pair_kern_changed)
	add_child(_stage)

	# Load custom font if provided (Desktop or Web/SCORM)
	var custom_font_path := str(data.get("font_path", ""))
	if custom_font_path != "":
		_load_external_font(custom_font_path)

	# --- Active Kerning Pair Inspector Bar ---
	var kern_bar := PanelContainer.new()
	var kb_style := StyleBoxFlat.new()
	kb_style.bg_color = Color(0.13, 0.16, 0.22)
	kb_style.set_border_width_all(1)
	kb_style.border_color = Color(0.28, 0.36, 0.52)
	kb_style.set_corner_radius_all(6)
	kb_style.set_content_margin_all(10)
	kern_bar.add_theme_stylebox_override("panel", kb_style)
	add_child(kern_bar)

	var kern_hbox := HBoxContainer.new()
	kern_hbox.add_theme_constant_override("separation", 12)
	kern_bar.add_child(kern_hbox)

	_selected_pair_label = Label.new()
	_selected_pair_label.text = "Selected Pair: None"
	_selected_pair_label.custom_minimum_size = Vector2(155, 0)
	_selected_pair_label.add_theme_color_override("font_color", Color(1.0, 0.82, 0.35))
	kern_hbox.add_child(_selected_pair_label)

	_pair_kern_slider = HSlider.new()
	_pair_kern_slider.min_value = -30.0
	_pair_kern_slider.max_value = 30.0
	_pair_kern_slider.step = 0.5
	_pair_kern_slider.value = 0.0
	_pair_kern_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_pair_kern_slider.value_changed.connect(func(v: float):
		_stage.set_selected_pair_kern(v)
	)
	kern_hbox.add_child(_pair_kern_slider)

	_pair_kern_val_lbl = Label.new()
	_pair_kern_val_lbl.text = "0.0 px"
	_pair_kern_val_lbl.custom_minimum_size = Vector2(64, 0)
	kern_hbox.add_child(_pair_kern_val_lbl)

	_auto_kern_check = CheckButton.new()
	_auto_kern_check.text = "Compare Font Metric Kern"
	_auto_kern_check.toggled.connect(func(pressed: bool):
		_stage.use_font_auto_kern = pressed
		_pair_kern_slider.editable = not pressed
		_stage.queue_redraw()
	)
	kern_hbox.add_child(_auto_kern_check)

	# --- Stage View Options ---
	var toolbar := HBoxContainer.new()
	toolbar.add_theme_constant_override("separation", 12)
	add_child(toolbar)

	_guides_toggle = CheckButton.new()
	_guides_toggle.text = "Show Anatomy & Glyph Boxes"
	_guides_toggle.button_pressed = _stage.show_guides
	_guides_toggle.toggled.connect(func(pressed: bool):
		_stage.show_guides = pressed
		_stage.queue_redraw()
	)
	toolbar.add_child(_guides_toggle)

	var hint_lbl := Label.new()
	hint_lbl.text = "Tip: Click any vertical marker between letters, drag horizontally, or press ← / → keys"
	hint_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hint_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hint_lbl.add_theme_font_size_override("font_size", 12)
	hint_lbl.add_theme_color_override("font_color", Color(0.65, 0.72, 0.85))
	toolbar.add_child(hint_lbl)

	# --- Global Typography Sliders ---
	var controls_grid := GridContainer.new()
	controls_grid.columns = 3
	controls_grid.add_theme_constant_override("h_separation", 12)
	controls_grid.add_theme_constant_override("v_separation", 8)
	add_child(controls_grid)

	_size_val_lbl = Label.new()
	_size_val_lbl.custom_minimum_size = Vector2(68, 0)
	_size_slider = _create_slider_row(controls_grid, "Font Size:", 18.0, 120.0, 1.0, float(data.get("start_size", 56.0)), _size_val_lbl, func(val: float):
		_stage.font_size = int(val)
		_size_val_lbl.text = "%d px" % int(val)
		_stage.queue_redraw()
	)

	_tracking_val_lbl = Label.new()
	_tracking_val_lbl.custom_minimum_size = Vector2(68, 0)
	_tracking_slider = _create_slider_row(controls_grid, "Tracking:", -15.0, 40.0, 0.5, float(data.get("start_tracking", 0.0)), _tracking_val_lbl, func(val: float):
		_stage.tracking = val
		_tracking_val_lbl.text = "%.1f px" % val
		_stage.queue_redraw()
	)

	_leading_val_lbl = Label.new()
	_leading_val_lbl.custom_minimum_size = Vector2(68, 0)
	_leading_slider = _create_slider_row(controls_grid, "Leading:", -10.0, 60.0, 1.0, float(data.get("start_leading", 10.0)), _leading_val_lbl, func(val: float):
		_stage.leading = val
		_leading_val_lbl.text = "%d px" % int(val)
		_stage.queue_redraw()
	)

	# --- Action Buttons ---
	var btn_row := HBoxContainer.new()
	btn_row.add_theme_constant_override("separation", 10)
	add_child(btn_row)

	var check_btn := Button.new()
	check_btn.text = "Check Kerning & Typography"
	check_btn.custom_minimum_size = Vector2(210, 38)
	check_btn.pressed.connect(_on_check_pressed)
	btn_row.add_child(check_btn)

	var reset_btn := Button.new()
	reset_btn.text = "Reset All"
	reset_btn.custom_minimum_size = Vector2(100, 38)
	reset_btn.pressed.connect(_on_reset_pressed)
	btn_row.add_child(reset_btn)

	# --- Feedback Panel ---
	_feedback_panel = PanelContainer.new()
	_feedback_panel.visible = false
	var fb_style := StyleBoxFlat.new()
	fb_style.bg_color = Color(0.15, 0.18, 0.24)
	fb_style.set_corner_radius_all(6)
	fb_style.set_content_margin_all(12)
	_feedback_panel.add_theme_stylebox_override("panel", fb_style)
	add_child(_feedback_panel)

	_feedback_label = Label.new()
	_feedback_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_feedback_panel.add_child(_feedback_label)

	_stage.select_first_available_pair()


func _on_stage_pair_selected(_pair_key: String, left_char: String, right_char: String, current_kern: float) -> void:
	_selected_pair_label.text = "Selected Pair: [ %s ↔ %s ]" % [left_char, right_char]
	_pair_kern_slider.set_value_no_signal(current_kern)
	_pair_kern_val_lbl.text = "%+.1f px" % current_kern


func _on_stage_pair_kern_changed(_pair_key: String, new_kern: float) -> void:
	_pair_kern_slider.set_value_no_signal(new_kern)
	_pair_kern_val_lbl.text = "%+.1f px" % new_kern


func _create_slider_row(grid: GridContainer, title: String, min_v: float, max_v: float, step_v: float, init_v: float, val_lbl: Label, on_change: Callable) -> HSlider:
	var lbl := Label.new()
	lbl.text = title
	grid.add_child(lbl)

	var slider := HSlider.new()
	slider.min_value = min_v
	slider.max_value = max_v
	slider.step = step_v
	slider.value = init_v
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.value_changed.connect(on_change)
	grid.add_child(slider)

	grid.add_child(val_lbl)
	on_change.call(init_v)
	return slider


func _build_fallback_font(style_idx: int) -> Font:
	var sys_font := SystemFont.new()
	match style_idx:
		0:
			sys_font.font_names = PackedStringArray(["Helvetica Neue", "Arial", "DejaVu Sans", "Sans-Serif"])
		1:
			sys_font.font_names = PackedStringArray(["Georgia", "Times New Roman", "DejaVu Serif", "Serif"])
		2:
			sys_font.font_names = PackedStringArray(["JetBrains Mono", "Consolas", "DejaVu Sans Mono", "Monospace"])
	return sys_font


func _on_reset_pressed() -> void:
	_auto_kern_check.button_pressed = false
	_stage.user_kerning.clear()
	_size_slider.value = float(_data.get("start_size", 56.0))
	_tracking_slider.value = float(_data.get("start_tracking", 0.0))
	_leading_slider.value = float(_data.get("start_leading", 10.0))
	_stage.select_first_available_pair()
	_feedback_panel.visible = false
	_stage.queue_redraw()


func _on_check_pressed() -> void:
	if _auto_kern_check.button_pressed:
		_auto_kern_check.button_pressed = false

	_attempts += 1
	var tol := float(_data.get("tolerance", 2.0))
	var hints: Array[String] = []
	var error_samples: Array[float] = []

	# 1. Evaluate global size, tracking, leading
	var diff_size := _size_slider.value - float(_data.get("target_size", 56.0))
	var diff_track := _tracking_slider.value - float(_data.get("target_tracking", 0.0))
	var diff_lead := _leading_slider.value - float(_data.get("target_leading", 10.0))

	if absf(diff_size) > tol:
		hints.append("Font size is too %s." % ("large" if diff_size > 0 else "small"))
	if absf(diff_track) > tol:
		hints.append("Overall tracking is too %s." % ("wide" if diff_track > 0 else "tight"))
	if absf(diff_lead) > tol:
		hints.append("Line leading is too %s." % ("loose" if diff_lead > 0 else "tight"))

	error_samples.append(maxf(0.0, absf(diff_size) - tol) / 20.0)
	error_samples.append(maxf(0.0, absf(diff_track) - tol) / 12.0)
	error_samples.append(maxf(0.0, absf(diff_lead) - tol) / 15.0)

	# 2. Evaluate each target kerning pair
	var target_pairs: Dictionary = _data.get("target_kerning_pairs", {})
	for pair_key in target_pairs.keys():
		var target_val := float(target_pairs[pair_key])
		var learner_val := float(_stage.user_kerning.get(pair_key, 0.0))
		var diff_k := learner_val - target_val
		error_samples.append(maxf(0.0, absf(diff_k) - tol) / 12.0)

		if absf(diff_k) > tol:
			# Extract readable pair name from "0:W-A" -> "W ↔ A"
			var parts := str(pair_key).split(":")
			var pair_label := parts[1].replace("-", " ↔ ") if parts.size() > 1 else str(pair_key)
			hints.append("Pair [%s] is too %s (currently %+.1f px)." % [
				pair_label,
				"loose — tighten the gap" if diff_k > 0 else "tight — glyphs are colliding",
				learner_val
			])

	var total_err := 0.0
	for e in error_samples:
		total_err += e
	var avg_err := clampf(total_err / maxf(1.0, float(error_samples.size())), 0.0, 1.0)
	var score := roundf((1.0 - avg_err) * 100.0)

	_feedback_panel.visible = true
	var style := _feedback_panel.get_theme_stylebox("panel") as StyleBoxFlat

	if hints.is_empty():
		style.bg_color = Color(0.12, 0.28, 0.19)
		_feedback_label.text = "✓ %s (Score: 100%%)" % str(_data.get("feedback", "Balanced optical kerning!"))
		if not _is_completed:
			_is_completed = true
			_notify_completed(100.0)
	else:
		style.bg_color = Color(0.28, 0.16, 0.16)
		_feedback_label.text = "Keep refining (Accuracy: %d%%):\n• %s" % [int(score), "\n• ".join(hints)]
		if _attempts >= 3 and not _is_completed:
			_is_completed = true
			_notify_completed(score)


# --- Cross-Platform (Desktop + SCORM 1.2 Web) Font Loader ---
func _load_external_font(path: String) -> void:
	if FileAccess.file_exists(path):
		var ff := FontFile.new()
		if ff.load_dynamic_font(path) == OK:
			_stage.font = ff
			_stage.queue_redraw()
			return

	if OS.has_feature("web") and not path.is_absolute_path():
		var http := HTTPRequest.new()
		add_child(http)
		http.request_completed.connect(func(_result: int, response_code: int, _headers: PackedStringArray, body: PackedByteArray):
			if response_code == 200 and body.size() > 0:
				var ff := FontFile.new()
				ff.data = body
				_stage.font = ff
				_stage.queue_redraw()
			http.queue_free()
		)
		http.request("./" + path)


# --- Cross-Platform (Desktop + SCORM 1.2 Web) Image Loader ---
func _load_external_image(path: String) -> void:
	if FileAccess.file_exists(path):
		var img := Image.load_from_file(path)
		if img != null and not img.is_empty():
			_ref_texture_rect.texture = ImageTexture.create_from_image(img)
			return

	if OS.has_feature("web") and not path.is_absolute_path():
		var http := HTTPRequest.new()
		add_child(http)
		http.request_completed.connect(func(_result: int, response_code: int, _headers: PackedStringArray, body: PackedByteArray):
			if response_code == 200 and body.size() > 0:
				var img := Image.new()
				var err := img.load_png_from_buffer(body)
				if err != OK:
					err = img.load_jpg_from_buffer(body)
				if err != OK:
					err = img.load_webp_from_buffer(body)
				if err == OK:
					_ref_texture_rect.texture = ImageTexture.create_from_image(img)
			http.queue_free()
		)
		http.request("./" + path)
