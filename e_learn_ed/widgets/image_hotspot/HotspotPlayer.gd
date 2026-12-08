 ########################################################################## 
 #  HotspotPlayer.gd                                                               # 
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

var _tex_rect: TextureRect
var _pin_layer: Control
var _progress_label: Label

# Floating Detail Popup & Magnified Loupe Controls
var _popup_backdrop: ColorRect
var _popup_card: PanelContainer
var _popup_title: Label
var _popup_loupe_frame: PanelContainer
var _popup_loupe_rect: TextureRect
var _popup_body: RichTextLabel
var _btn_prev_pin: Button
var _btn_next_pin: Button

var _pins: Array = []
var _pin_buttons: Array[Button] = []
var _inspected: Dictionary = {}
var _selected_idx: int = -1

func setup(data: Dictionary) -> void:
	_pins = data.get("pins", [])
	var viewer_height: int = int(data.get("height", 440))

	var panel := PanelContainer.new()
	add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	panel.add_child(vbox)

	# Top Instruction & Exploration Progress Bar
	var top_bar := HBoxContainer.new()
	vbox.add_child(top_bar)

	var hint_lbl := Label.new()
	hint_lbl.text = "Click any numbered pin on the artwork to inspect a magnified detail view."
	hint_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hint_lbl.add_theme_font_size_override("font_size", 14)
	top_bar.add_child(hint_lbl)

	_progress_label = Label.new()
	_progress_label.text = "Explored 0 of %d" % _pins.size()
	_progress_label.add_theme_font_size_override("font_size", 14)
	top_bar.add_child(_progress_label)

	# Artwork Stage + Pin Overlay + Popup Layer
	_tex_rect = TextureRect.new()
	_tex_rect.custom_minimum_size = Vector2(0, viewer_height)
	_tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_tex_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_tex_rect.clip_contents = true
	_tex_rect.resized.connect(_reposition_pins)
	vbox.add_child(_tex_rect)

	_pin_layer = Control.new()
	_pin_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_pin_layer.mouse_filter = Control.MOUSE_FILTER_PASS
	_tex_rect.add_child(_pin_layer)

	# Create Numbered Pin Buttons
	_pin_buttons.clear()
	for i in range(_pins.size()):
		var btn := Button.new()
		btn.text = str(i + 1)
		btn.custom_minimum_size = Vector2(30, 30)
		btn.size = Vector2(30, 30)
		btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		btn.tooltip_text = _pins[i].get("title", "Pin %d" % (i + 1))
		var idx := i
		btn.pressed.connect(func(): _select_pin(idx))
		_pin_layer.add_child(btn)
		_pin_buttons.append(btn)

	_style_pin_buttons()
	_build_detail_popup()

	# Load Artwork (Disk or Web/SCORM HTTP)
	var img_path: String = data.get("path", "")
	if img_path != "":
		if OS.has_feature("web") and not img_path.is_absolute_path():
			_fetch_web_image(img_path)
		elif FileAccess.file_exists(img_path):
			var img := Image.load_from_file(img_path)
			if img:
				_tex_rect.texture = ImageTexture.create_from_image(img)
				call_deferred("_reposition_pins")

	if _pins.is_empty():
		_notify_completed(100.0)

func _build_detail_popup() -> void:
	# Semi-transparent backdrop over the artwork; clicking outside closes the popup
	_popup_backdrop = ColorRect.new()
	_popup_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_popup_backdrop.color = Color(0.05, 0.08, 0.14, 0.55)
	_popup_backdrop.visible = false
	_popup_backdrop.gui_input.connect(func(event: InputEvent):
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			_close_popup()
	)
	_tex_rect.add_child(_popup_backdrop)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_PASS
	_popup_backdrop.add_child(center)

	_popup_card = PanelContainer.new()
	_popup_card.custom_minimum_size = Vector2(540, 0)
	_popup_card.mouse_filter = Control.MOUSE_FILTER_STOP
	var card_sb := StyleBoxFlat.new()
	card_sb.bg_color = Color("#ffffff")
	card_sb.border_color = Color("#0284c7")
	card_sb.set_border_width_all(2)
	card_sb.set_corner_radius_all(10)
	card_sb.shadow_color = Color(0, 0, 0, 0.35)
	card_sb.shadow_size = 12
	card_sb.content_margin_left = 18
	card_sb.content_margin_right = 18
	card_sb.content_margin_top = 14
	card_sb.content_margin_bottom = 14
	_popup_card.add_theme_stylebox_override("panel", card_sb)
	center.add_child(_popup_card)

	var card_vbox := VBoxContainer.new()
	card_vbox.add_theme_constant_override("separation", 10)
	_popup_card.add_child(card_vbox)

	# Popup Header: Pin Title + Close Button
	var header := HBoxContainer.new()
	card_vbox.add_child(header)

	_popup_title = Label.new()
	_popup_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_popup_title.add_theme_font_size_override("font_size", 18)
	_popup_title.add_theme_color_override("font_color", Color("#0f172a"))
	header.add_child(_popup_title)

	var btn_close := Button.new()
	btn_close.text = "✕"
	btn_close.tooltip_text = "Close Detail View"
	btn_close.pressed.connect(_close_popup)
	header.add_child(btn_close)

	# Popup Body: Left Magnified Crop Loupe + Right Commentary Text
	var body_hbox := HBoxContainer.new()
	body_hbox.add_theme_constant_override("separation", 14)
	card_vbox.add_child(body_hbox)

	_popup_loupe_frame = PanelContainer.new()
	_popup_loupe_frame.custom_minimum_size = Vector2(240, 240)
	var loupe_sb := StyleBoxFlat.new()
	loupe_sb.bg_color = Color("#0f172a")
	loupe_sb.border_color = Color("#cbd5e1")
	loupe_sb.set_border_width_all(1)
	loupe_sb.set_corner_radius_all(6)
	_popup_loupe_frame.add_theme_stylebox_override("panel", loupe_sb)
	body_hbox.add_child(_popup_loupe_frame)

	_popup_loupe_rect = TextureRect.new()
	_popup_loupe_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_popup_loupe_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_popup_loupe_frame.add_child(_popup_loupe_rect)

	var text_scroll := ScrollContainer.new()
	text_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text_scroll.custom_minimum_size = Vector2(280, 180)
	body_hbox.add_child(text_scroll)

	_popup_body = RichTextLabel.new()
	_popup_body.bbcode_enabled = true
	_popup_body.fit_content = true
	_popup_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_popup_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_popup_body.add_theme_color_override("default_color", Color("#1e293b"))
	_popup_body.add_theme_font_size_override("normal_font_size", 15)
	text_scroll.add_child(_popup_body)

	# Popup Footer: Previous / Next Hotspot Stepping
	var footer := HBoxContainer.new()
	footer.add_theme_constant_override("separation", 10)
	card_vbox.add_child(footer)

	_btn_prev_pin = Button.new()
	_btn_prev_pin.text = "← Previous Detail"
	_btn_prev_pin.pressed.connect(func(): _select_pin(_selected_idx - 1))
	footer.add_child(_btn_prev_pin)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	footer.add_child(spacer)

	_btn_next_pin = Button.new()
	_btn_next_pin.text = "Next Detail →"
	_btn_next_pin.pressed.connect(func(): _select_pin(_selected_idx + 1))
	footer.add_child(_btn_next_pin)

func _select_pin(idx: int) -> void:
	if idx < 0 or idx >= _pins.size():
		return
	_selected_idx = idx
	_inspected[idx] = true

	var pin: Dictionary = _pins[idx]
	_popup_title.text = "#%d — %s" % [idx + 1, pin.get("title", "Detail")]
	_popup_body.text = pin.get("note", "No description provided.")
	_progress_label.text = "Explored %d of %d" % [_inspected.size(), _pins.size()]

	_btn_prev_pin.disabled = (idx == 0)
	_btn_next_pin.disabled = (idx >= _pins.size() - 1)

	_update_loupe_crop(float(pin.get("x", 0.5)), float(pin.get("y", 0.5)))
	_style_pin_buttons()
	_popup_backdrop.visible = true

	if _inspected.size() >= _pins.size():
		_notify_completed(100.0)

func _close_popup() -> void:
	_popup_backdrop.visible = false
	_selected_idx = -1
	_style_pin_buttons()

func _update_loupe_crop(norm_x: float, norm_y: float) -> void:
	if not _tex_rect.texture:
		_popup_loupe_frame.visible = false
		return

	_popup_loupe_frame.visible = true
	var tex_size := _tex_rect.texture.get_size()
	# Crop a 24% square window centered on the pin's normalized coordinates (~4x magnification)
	var crop_side := minf(tex_size.x, tex_size.y) * 0.24
	var half := crop_side * 0.5
	var cx := clampf(norm_x * tex_size.x, half, maxf(half, tex_size.x - half))
	var cy := clampf(norm_y * tex_size.y, half, maxf(half, tex_size.y - half))

	var atlas := AtlasTexture.new()
	atlas.atlas = _tex_rect.texture
	atlas.region = Rect2(cx - half, cy - half, crop_side, crop_side)
	_popup_loupe_rect.texture = atlas

func _style_pin_buttons() -> void:
	for i in range(_pin_buttons.size()):
		var btn := _pin_buttons[i]
		var sb := StyleBoxFlat.new()
		sb.border_color = Color.WHITE
		sb.set_border_width_all(2)
		sb.set_corner_radius_all(15)

		if i == _selected_idx:
			sb.bg_color = Color("#f59e0b") # Active amber highlight
		elif _inspected.has(i):
			sb.bg_color = Color("#16a34a") # Visited green
		else:
			sb.bg_color = Color("#e11d48") # Unvisited crimson

		btn.add_theme_stylebox_override("normal", sb)
		btn.add_theme_stylebox_override("hover", sb)
		btn.add_theme_stylebox_override("pressed", sb)
		btn.add_theme_color_override("font_color", Color.WHITE)

func _reposition_pins() -> void:
	if not _tex_rect or not _tex_rect.texture:
		return
	var rect := _get_displayed_image_rect(_tex_rect)
	for i in range(mini(_pins.size(), _pin_buttons.size())):
		var pin: Dictionary = _pins[i]
		var px := rect.position.x + (float(pin.get("x", 0.5)) * rect.size.x) - 15.0
		var py := rect.position.y + (float(pin.get("y", 0.5)) * rect.size.y) - 15.0
		_pin_buttons[i].position = Vector2(px, py)

static func _get_displayed_image_rect(tex_rect: TextureRect) -> Rect2:
	if not tex_rect.texture:
		return Rect2(Vector2.ZERO, tex_rect.size)
	var tex_size := tex_rect.texture.get_size()
	var box_size := tex_rect.size
	if tex_size.x <= 0.0 or tex_size.y <= 0.0 or box_size.x <= 0.0 or box_size.y <= 0.0:
		return Rect2(Vector2.ZERO, box_size)
	var scale := minf(box_size.x / tex_size.x, box_size.y / tex_size.y)
	var drawn_size := tex_size * scale
	var offset := (box_size - drawn_size) * 0.5
	return Rect2(offset, drawn_size)

func _fetch_web_image(rel_url: String) -> void:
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
			if err == OK:
				_tex_rect.texture = ImageTexture.create_from_image(img)
				call_deferred("_reposition_pins")
		http.queue_free()
	)
	http.request("./" + rel_url)
