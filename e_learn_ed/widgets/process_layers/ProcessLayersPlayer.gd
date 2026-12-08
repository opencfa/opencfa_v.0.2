 ########################################################################## 
 #  ProcessLayersPlayer.gd                                                               # 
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

var _items: Array = []
var _layer_rects: Array[TextureRect] = []
var _layer_eye_checks: Array[CheckBox] = []
var _layer_op_sliders: Array[HSlider] = []
var _layer_cards: Array[PanelContainer] = []

var _stage_slider: HSlider
var _stage_title_lbl: Label
var _stage_note_rtl: RichTextLabel
var _btn_prev_stage: Button
var _btn_next_stage: Button

var _is_composite_mode: bool = false
var _visited_stages: Dictionary = {}
var _solo_idx: int = -1

func setup(data: Dictionary) -> void:
	_items = data.get("items", [])
	_is_composite_mode = (data.get("mode", "progressive") == "composite")
	var viewer_height: int = int(data.get("height", 420))
	var canvas_bg := Color(data.get("bg_color", "#f8fafc"))

	if _items.is_empty():
		return

	var panel := PanelContainer.new()
	add_child(panel)

	var main_vbox := VBoxContainer.new()
	main_vbox.add_theme_constant_override("separation", 12)
	panel.add_child(main_vbox)

	# Split Stage: Left Canvas Stack + Right Studio Layer Palette
	var split := HBoxContainer.new()
	split.add_theme_constant_override("separation", 14)
	main_vbox.add_child(split)

	# --- Left: Layered Artwork Stage ---
	var stage_frame := PanelContainer.new()
	stage_frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stage_frame.size_flags_stretch_ratio = 1.65
	var stage_sb := StyleBoxFlat.new()
	stage_sb.bg_color = canvas_bg
	stage_sb.border_color = Color("#cbd5e1")
	stage_sb.set_border_width_all(1)
	stage_sb.set_corner_radius_all(6)
	stage_frame.add_theme_stylebox_override("panel", stage_sb)
	split.add_child(stage_frame)

	var stack_root := Control.new()
	stack_root.custom_minimum_size = Vector2(0, viewer_height)
	stack_root.clip_contents = true
	stage_frame.add_child(stack_root)

	_layer_rects.clear()
	for i in range(_items.size()):
		var tex_rect := TextureRect.new()
		tex_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tex_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		stack_root.add_child(tex_rect)
		_layer_rects.append(tex_rect)

	# --- Right: Studio Layer Palette ---
	var right_col := VBoxContainer.new()
	right_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_col.size_flags_stretch_ratio = 1.0
	right_col.add_theme_constant_override("separation", 6)
	split.add_child(right_col)

	var pal_header := HBoxContainer.new()
	right_col.add_child(pal_header)

	var pal_title := Label.new()
	pal_title.text = "Layers (Top → Base)"
	pal_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pal_title.add_theme_font_size_override("font_size", 14)
	pal_header.add_child(pal_title)

	var btn_reset := Button.new()
	btn_reset.text = "↺ Show All"
	btn_reset.tooltip_text = "Restore all layers to default visibility and opacity"
	btn_reset.pressed.connect(_reset_all_layers)
	pal_header.add_child(btn_reset)

	var layers_scroll := ScrollContainer.new()
	layers_scroll.custom_minimum_size = Vector2(230, viewer_height - 36)
	layers_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_col.add_child(layers_scroll)

	var layers_vbox := VBoxContainer.new()
	layers_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	layers_vbox.add_theme_constant_override("separation", 6)
	layers_scroll.add_child(layers_vbox)

	_layer_eye_checks.resize(_items.size())
	_layer_op_sliders.resize(_items.size())
	_layer_cards.resize(_items.size())

	# Build layer cards in reverse order (Top layer at top of palette, Base layer at bottom)
	for rev_i in range(_items.size() - 1, -1, -1):
		var item: Dictionary = _items[rev_i]
		var idx := rev_i

		var card := PanelContainer.new()
		var card_sb := StyleBoxFlat.new()
		card_sb.bg_color = Color(0.5, 0.5, 0.5, 0.08)
		card_sb.border_color = Color("#cbd5e1")
		card_sb.set_border_width_all(1)
		card_sb.set_corner_radius_all(5)
		card_sb.content_margin_left = 8
		card_sb.content_margin_right = 8
		card_sb.content_margin_top = 6
		card_sb.content_margin_bottom = 6
		card.add_theme_stylebox_override("panel", card_sb)
		layers_vbox.add_child(card)
		_layer_cards[idx] = card

		var c_vbox := VBoxContainer.new()
		c_vbox.add_theme_constant_override("separation", 4)
		card.add_child(c_vbox)

		var top_row := HBoxContainer.new()
		top_row.add_theme_constant_override("separation", 6)
		c_vbox.add_child(top_row)

		var eye := CheckBox.new()
		eye.button_pressed = item.get("default_visible", true)
		eye.tooltip_text = "Toggle layer visibility"
		eye.toggled.connect(func(on: bool):
			_solo_idx = -1
			_layer_rects[idx].visible = on
			_select_stage_note(idx)
		)
		top_row.add_child(eye)
		_layer_eye_checks[idx] = eye

		var name_btn := Button.new()
		name_btn.text = item.get("title", "Layer %d" % (idx + 1))
		name_btn.flat = true
		name_btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		name_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_btn.clip_text = true
		name_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		name_btn.pressed.connect(func():
			if not _is_composite_mode and _stage_slider:
				_stage_slider.value = float(idx)
			_select_stage_note(idx)
		)
		top_row.add_child(name_btn)

		var solo_btn := Button.new()
		solo_btn.text = "Solo"
		solo_btn.tooltip_text = "Isolate this layer alone"
		solo_btn.pressed.connect(func(): _toggle_solo_layer(idx))
		top_row.add_child(solo_btn)

		# Opacity Slider
		var op_row := HBoxContainer.new()
		op_row.add_theme_constant_override("separation", 6)
		c_vbox.add_child(op_row)

		var op_lbl := Label.new()
		op_lbl.text = "Opacity"
		op_lbl.add_theme_font_size_override("font_size", 11)
		op_row.add_child(op_lbl)

		var op_slider := HSlider.new()
		op_slider.min_value = 0.0
		op_slider.max_value = 1.0
		op_slider.step = 0.02
		op_slider.value = float(item.get("default_opacity", 1.0))
		op_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		op_slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		op_slider.value_changed.connect(func(val: float):
			_layer_rects[idx].modulate.a = val
			_select_stage_note(idx)
		)
		op_row.add_child(op_slider)
		_layer_op_sliders[idx] = op_slider

	# --- Bottom Transport Bar: Step-by-Step Progression Scrubber ---
	var nav_bar := HBoxContainer.new()
	nav_bar.add_theme_constant_override("separation", 10)
	main_vbox.add_child(nav_bar)

	_btn_prev_stage = Button.new()
	_btn_prev_stage.text = "← Prev Stage"
	_btn_prev_stage.pressed.connect(func():
		var target := maxi(int(floor(_stage_slider.value - 0.01)), 0)
		_stage_slider.value = float(target)
	)
	nav_bar.add_child(_btn_prev_stage)

	_stage_slider = HSlider.new()
	_stage_slider.min_value = 0.0
	_stage_slider.max_value = float(maxi(_items.size() - 1, 1))
	_stage_slider.step = 0.02
	_stage_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_stage_slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_stage_slider.value_changed.connect(_on_stage_scrubbed)
	nav_bar.add_child(_stage_slider)

	_btn_next_stage = Button.new()
	_btn_next_stage.text = "Next Stage →"
	_btn_next_stage.pressed.connect(func():
		var target := mini(int(ceil(_stage_slider.value + 0.01)), _items.size() - 1)
		_stage_slider.value = float(target)
	)
	nav_bar.add_child(_btn_next_stage)

	# --- Studio Process Note Box ---
	var note_panel := PanelContainer.new()
	var n_sb := StyleBoxFlat.new()
	n_sb.bg_color = Color(0.02, 0.52, 0.78, 0.08)
	n_sb.border_color = Color("#0284c7")
	n_sb.border_width_left = 4
	n_sb.set_corner_radius_all(6)
	n_sb.content_margin_left = 14
	n_sb.content_margin_right = 14
	n_sb.content_margin_top = 10
	n_sb.content_margin_bottom = 10
	note_panel.add_theme_stylebox_override("panel", n_sb)
	main_vbox.add_child(note_panel)

	var note_vbox := VBoxContainer.new()
	note_vbox.add_theme_constant_override("separation", 4)
	note_panel.add_child(note_vbox)

	_stage_title_lbl = Label.new()
	_stage_title_lbl.add_theme_font_size_override("font_size", 16)
	note_vbox.add_child(_stage_title_lbl)

	_stage_note_rtl = RichTextLabel.new()
	_stage_note_rtl.bbcode_enabled = true
	_stage_note_rtl.fit_content = true
	_stage_note_rtl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note_vbox.add_child(_stage_note_rtl)

	# Load all layer images (Local disk or Web/SCORM HTTP)
	for i in range(_items.size()):
		var img_path: String = _items[i].get("path", "")
		if img_path != "":
			if OS.has_feature("web") and not img_path.is_absolute_path():
				_fetch_web_image(i, img_path)
			elif FileAccess.file_exists(img_path):
				var img := Image.load_from_file(img_path)
				if img:
					_layer_rects[i].texture = ImageTexture.create_from_image(img)

	# Initialize starting state
	if _is_composite_mode:
		_reset_all_layers()
		_stage_slider.set_value_no_signal(float(_items.size() - 1))
		_select_stage_note(_items.size() - 1)
	else:
		_stage_slider.value = 0.0
		_on_stage_scrubbed(0.0)

func _on_stage_scrubbed(val: float) -> void:
	_solo_idx = -1
	for i in range(_items.size()):
		var alpha := clampf(val - float(i) + 1.0, 0.0, 1.0)
		var is_vis := alpha > 0.001
		_layer_rects[i].visible = is_vis
		_layer_rects[i].modulate.a = alpha
		_layer_eye_checks[i].set_block_signals(true)
		_layer_eye_checks[i].button_pressed = is_vis
		_layer_eye_checks[i].set_block_signals(false)
		_layer_op_sliders[i].set_block_signals(true)
		_layer_op_sliders[i].value = alpha
		_layer_op_sliders[i].set_block_signals(false)

	var active_idx := clampi(roundi(val), 0, _items.size() - 1)
	_btn_prev_stage.disabled = (val <= 0.01)
	_btn_next_stage.disabled = (val >= float(_items.size() - 1) - 0.01)
	_select_stage_note(active_idx)

func _toggle_solo_layer(idx: int) -> void:
	if _solo_idx == idx:
		_solo_idx = -1
		_reset_all_layers()
		return

	_solo_idx = idx
	for i in range(_items.size()):
		var is_target := (i == idx)
		_layer_rects[i].visible = is_target
		_layer_rects[i].modulate.a = 1.0 if is_target else 0.0
		_layer_eye_checks[i].set_block_signals(true)
		_layer_eye_checks[i].button_pressed = is_target
		_layer_eye_checks[i].set_block_signals(false)
	_select_stage_note(idx)

func _reset_all_layers() -> void:
	_solo_idx = -1
	for i in range(_items.size()):
		var item: Dictionary = _items[i]
		var vis: bool = item.get("default_visible", true)
		var op: float = float(item.get("default_opacity", 1.0))
		_layer_rects[i].visible = vis
		_layer_rects[i].modulate.a = op
		_layer_eye_checks[i].set_block_signals(true)
		_layer_eye_checks[i].button_pressed = vis
		_layer_eye_checks[i].set_block_signals(false)
		_layer_op_sliders[i].set_block_signals(true)
		_layer_op_sliders[i].value = op
		_layer_op_sliders[i].set_block_signals(false)

func _select_stage_note(idx: int) -> void:
	if idx < 0 or idx >= _items.size():
		return
	_visited_stages[idx] = true

	var item: Dictionary = _items[idx]
	_stage_title_lbl.text = item.get("title", "Stage %d" % (idx + 1))
	var note_txt: String = item.get("note", "")
	_stage_note_rtl.text = note_txt if note_txt != "" else "Toggle visibility or drag the stage slider to inspect this layer."

	# Highlight active card in the layer palette
	for i in range(_layer_cards.size()):
		var sb := _layer_cards[i].get_theme_stylebox("panel") as StyleBoxFlat
		if sb:
			sb.border_color = Color("#0284c7") if i == idx else Color("#cbd5e1")
			sb.set_border_width_all(2 if i == idx else 1)

	if _visited_stages.size() >= _items.size():
		_notify_completed(100.0)

func _fetch_web_image(idx: int, rel_url: String) -> void:
	var http := HTTPRequest.new()
	add_child(http)
	http.request_completed.connect(func(_res: int, code: int, _hdrs: PackedStringArray, body: PackedByteArray):
		if code == 200:
			var img := Image.new()
			var ext := rel_url.get_extension().to_lower()
			var err := OK
			if ext == "png":
				err = img.load_png_from_buffer(body)
			elif ext == "jpg" or ext == "jpeg":
				err = img.load_jpg_from_buffer(body)
			elif ext == "webp":
				err = img.load_webp_from_buffer(body)
			if err == OK and idx < _layer_rects.size():
				_layer_rects[idx].texture = ImageTexture.create_from_image(img)
		http.queue_free()
	)
	http.request("./" + rel_url)
