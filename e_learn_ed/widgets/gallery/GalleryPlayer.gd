 ########################################################################## 
 #  GalleryPlayer.gd                                                               # 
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
var _textures: Array[Texture2D] = []
var _visited_slides: Dictionary = {}
var _current_idx: int = 0
var _viewer_height: int = 360

var _main_image: TextureRect
var _caption_label: Label
var _counter_label: Label
var _btn_prev: Button
var _btn_next: Button
var _thumb_buttons: Array[Button] = []

func setup(data: Dictionary) -> void:
	_items = data.get("items", [])
	_viewer_height = int(data.get("height", 360))
	_textures.resize(_items.size())

	if _items.is_empty():
		return

	var mode: String = data.get("mode", "carousel")
	if mode == "grid":
		_build_grid_view()
	else:
		_build_carousel_view()

	# Load all textures (local disk or Web/SCORM HTTP fetch)
	for i in range(_items.size()):
		var img_path: String = _items[i].get("path", "")
		if img_path != "":
			if OS.has_feature("web") and not img_path.is_absolute_path():
				_fetch_web_image(i, img_path)
			elif FileAccess.file_exists(img_path):
				var img := Image.load_from_file(img_path)
				if img:
					_on_texture_ready(i, ImageTexture.create_from_image(img))

func _build_carousel_view() -> void:
	var panel := PanelContainer.new()
	add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	panel.add_child(vbox)

	# Main stage
	_main_image = TextureRect.new()
	_main_image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_main_image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_main_image.custom_minimum_size = Vector2(0, _viewer_height)
	vbox.add_child(_main_image)

	# Caption
	_caption_label = Label.new()
	_caption_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_caption_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vbox.add_child(_caption_label)

	# Navigation bar
	var nav_bar := HBoxContainer.new()
	nav_bar.alignment = BoxContainer.ALIGNMENT_CENTER
	nav_bar.add_theme_constant_override("separation", 16)
	vbox.add_child(nav_bar)

	_btn_prev = Button.new()
	_btn_prev.text = "← Previous"
	_btn_prev.pressed.connect(func(): _select_slide(_current_idx - 1))
	nav_bar.add_child(_btn_prev)

	_counter_label = Label.new()
	nav_bar.add_child(_counter_label)

	_btn_next = Button.new()
	_btn_next.text = "Next →"
	_btn_next.pressed.connect(func(): _select_slide(_current_idx + 1))
	nav_bar.add_child(_btn_next)

	# Thumbnail strip
	var strip_scroll := ScrollContainer.new()
	strip_scroll.custom_minimum_size = Vector2(0, 64)
	strip_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vbox.add_child(strip_scroll)

	var strip_hbox := HBoxContainer.new()
	strip_hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	strip_hbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	strip_hbox.add_theme_constant_override("separation", 6)
	strip_scroll.add_child(strip_hbox)

	_thumb_buttons.clear()
	for i in range(_items.size()):
		var t_btn := Button.new()
		t_btn.custom_minimum_size = Vector2(72, 52)
		t_btn.expand_icon = true
		t_btn.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		t_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		t_btn.pressed.connect(func(): _select_slide(i))
		strip_hbox.add_child(t_btn)
		_thumb_buttons.append(t_btn)

	_select_slide(0)

func _build_grid_view() -> void:
	var panel := PanelContainer.new()
	add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	panel.add_child(vbox)

	# Expanded Lightbox Area (hidden until a thumbnail is clicked)
	var lightbox_box := VBoxContainer.new()
	lightbox_box.visible = false
	lightbox_box.add_theme_constant_override("separation", 6)
	vbox.add_child(lightbox_box)

	_main_image = TextureRect.new()
	_main_image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_main_image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_main_image.custom_minimum_size = Vector2(0, _viewer_height)
	lightbox_box.add_child(_main_image)

	_caption_label = Label.new()
	_caption_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_caption_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lightbox_box.add_child(_caption_label)

	var btn_close := Button.new()
	btn_close.text = "✕ Close Enlarged View"
	btn_close.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	btn_close.pressed.connect(func(): lightbox_box.visible = false)
	lightbox_box.add_child(btn_close)

	# 3-Column Thumbnail Grid
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	vbox.add_child(grid)

	_thumb_buttons.clear()
	for i in range(_items.size()):
		var t_btn := Button.new()
		t_btn.custom_minimum_size = Vector2(0, 140)
		t_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		t_btn.expand_icon = true
		t_btn.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		t_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		t_btn.tooltip_text = _items[i].get("caption", "Click to enlarge")
		t_btn.pressed.connect(func():
			lightbox_box.visible = true
			_select_slide(i)
		)
		grid.add_child(t_btn)
		_thumb_buttons.append(t_btn)

func _select_slide(idx: int) -> void:
	if _items.is_empty():
		return
	_current_idx = clampi(idx, 0, _items.size() - 1)
	_visited_slides[_current_idx] = true

	if _main_image:
		_main_image.texture = _textures[_current_idx]
	if _caption_label:
		var cap: String = _items[_current_idx].get("caption", "")
		_caption_label.text = cap
		_caption_label.visible = (cap != "")
	if _counter_label:
		_counter_label.text = "Slide %d of %d" % [_current_idx + 1, _items.size()]
	if _btn_prev:
		_btn_prev.disabled = (_current_idx == 0)
	if _btn_next:
		_btn_next.disabled = (_current_idx == _items.size() - 1)

	# Mark block completed once the learner has inspected all slides in the gallery
	if _visited_slides.size() >= _items.size():
		_notify_completed(100.0)

func _on_texture_ready(idx: int, tex: Texture2D) -> void:
	_textures[idx] = tex
	if idx < _thumb_buttons.size() and _thumb_buttons[idx]:
		_thumb_buttons[idx].icon = tex
	if idx == _current_idx and _main_image:
		_main_image.texture = tex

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
			if err == OK:
				_on_texture_ready(idx, ImageTexture.create_from_image(img))
		http.queue_free()
	)
	http.request("./" + rel_url)
