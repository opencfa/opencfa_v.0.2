
 ########################################################################## 
 #  ImageComparePlayer.gd                                                               # 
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

var _stage: Control
var _before_tex_rect: TextureRect
var _after_clip: Control
var _after_tex_rect: TextureRect
var _divider: ColorRect
var _slider: HSlider

var _ratio: float = 0.5
var _is_vertical: bool = false
var _dragging: bool = false
var _interacted: bool = false

func setup(data: Dictionary) -> void:
	_is_vertical = data.get("vertical", false)
	var viewer_height: int = int(data.get("height", 380))

	var panel := PanelContainer.new()
	add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	panel.add_child(vbox)

	# Interactive Comparison Stage
	_stage = Control.new()
	_stage.custom_minimum_size = Vector2(0, viewer_height)
	_stage.clip_contents = true
	_stage.mouse_default_cursor_shape = Control.CURSOR_VSPLIT if _is_vertical else Control.CURSOR_HSPLIT
	_stage.gui_input.connect(_on_stage_gui_input)
	#_stage.resized.connect(_update_wipe_geometry)
	vbox.add_child(_stage)

	# Base Layer: After Image (Full Stage)
	_after_tex_rect = TextureRect.new()
	_after_tex_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_after_tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_after_tex_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_stage.add_child(_after_tex_rect)

	# Clipped Top Layer: Before Image
	_after_clip = Control.new()
	_after_clip.clip_contents = true
	_stage.add_child(_after_clip)

	_before_tex_rect = TextureRect.new()
	_before_tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_before_tex_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_after_clip.add_child(_before_tex_rect)

	# Crisp Wipe Divider Line
	_divider = ColorRect.new()
	_divider.color = Color(1, 1, 1, 0.92)
	_divider.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage.add_child(_divider)
	
	_stage.resized.connect(_update_wipe_geometry)
	
	# Corner Badges
	var before_txt: String = data.get("before_label", "Before")
	var after_txt: String = data.get("after_label", "After")
	if before_txt != "":
		_add_corner_badge(before_txt, true)
	if after_txt != "":
		_add_corner_badge(after_txt, false)

	# Accessible Scrub Slider
	var slider_row := HBoxContainer.new()
	slider_row.add_theme_constant_override("separation", 10)
	vbox.add_child(slider_row)

	var lbl_left := Label.new()
	lbl_left.text = before_txt if before_txt != "" else "Before"
	slider_row.add_child(lbl_left)

	_slider = HSlider.new()
	_slider.min_value = 0.0
	_slider.max_value = 1.0
	_slider.step = 0.005
	_slider.value = 0.5
	_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_slider.value_changed.connect(func(val: float):
		_ratio = val
		_update_wipe_geometry()
		_mark_interacted()
	)
	slider_row.add_child(_slider)

	var lbl_right := Label.new()
	lbl_right.text = after_txt if after_txt != "" else "After"
	slider_row.add_child(lbl_right)

	# Load Both Images (Disk or Web/SCORM HTTP)
	_load_texture(data.get("before_path", ""), _before_tex_rect)
	_load_texture(data.get("after_path", ""), _after_tex_rect)

	call_deferred("_update_wipe_geometry")

func _add_corner_badge(text: String, is_before: bool) -> void:
	var badge := PanelContainer.new()
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.06, 0.09, 0.16, 0.78)
	sb.set_corner_radius_all(4)
	sb.content_margin_left = 8
	sb.content_margin_right = 8
	sb.content_margin_top = 4
	sb.content_margin_bottom = 4
	badge.add_theme_stylebox_override("panel", sb)

	var lbl := Label.new()
	lbl.text = text
	lbl.add_theme_font_size_override("font_size", 12)
	lbl.add_theme_color_override("font_color", Color.WHITE)
	badge.add_child(lbl)
	_stage.add_child(badge)

	if is_before:
		badge.position = Vector2(12, 12)
	else:
		badge.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT if _is_vertical else Control.PRESET_TOP_RIGHT)
		badge.offset_left = -110
		badge.offset_right = -12
		badge.offset_top = -36 if _is_vertical else 12
		badge.offset_bottom = -12 if _is_vertical else 36

func _on_stage_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_dragging = event.pressed
		if _dragging:
			_set_ratio_from_pos(event.position)
	elif event is InputEventMouseMotion and _dragging:
		_set_ratio_from_pos(event.position)
	elif event is InputEventScreenDrag or event is InputEventScreenTouch:
		_set_ratio_from_pos(event.position)

func _set_ratio_from_pos(pos: Vector2) -> void:
	var sz := _stage.size
	if sz.x <= 0.0 or sz.y <= 0.0:
		return
	_ratio = clampf(pos.y / sz.y if _is_vertical else pos.x / sz.x, 0.0, 1.0)
	_slider.set_value_no_signal(_ratio)
	_update_wipe_geometry()
	_mark_interacted()

func _update_wipe_geometry() -> void:
	if not _stage:
		return
	var sz := _stage.size
	# Keep inner Before TextureRect matched to the full stage size so images stay pixel-aligned
	_before_tex_rect.position = Vector2.ZERO
	_before_tex_rect.size = sz
	_after_clip.position = Vector2.ZERO

	if _is_vertical:
		var split_y := sz.y * _ratio
		_after_clip.size = Vector2(sz.x, split_y)
		_divider.position = Vector2(0, split_y - 1.5)
		_divider.size = Vector2(sz.x, 3)
	else:
		var split_x := sz.x * _ratio
		_after_clip.size = Vector2(split_x, sz.y)
		_divider.position = Vector2(split_x - 1.5, 0)
		_divider.size = Vector2(3, sz.y)

func _mark_interacted() -> void:
	if not _interacted:
		_interacted = true
		_notify_completed(100.0)

func _load_texture(img_path: String, target: TextureRect) -> void:
	if img_path == "":
		return
	if OS.has_feature("web") and not img_path.is_absolute_path():
		var http := HTTPRequest.new()
		add_child(http)
		http.request_completed.connect(func(_res: int, code: int, _hdrs: PackedStringArray, body: PackedByteArray):
			if code == 200:
				var img := Image.new()
				var ext := img_path.get_extension().to_lower()
				var err := OK
				if ext == "png":
					err = img.load_png_from_buffer(body)
				elif ext == "jpg" or ext == "jpeg":
					err = img.load_jpg_from_buffer(body)
				elif ext == "webp":
					err = img.load_webp_from_buffer(body)
				if err == OK:
					target.texture = ImageTexture.create_from_image(img)
			http.queue_free()
		)
		http.request("./" + img_path)
	elif FileAccess.file_exists(img_path):
		var img := Image.load_from_file(img_path)
		if img:
			target.texture = ImageTexture.create_from_image(img)
