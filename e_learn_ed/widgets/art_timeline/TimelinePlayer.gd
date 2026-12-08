########################################################################## 
 #  TimelinePlayer.gd                                                              # 
 ########################################################################## 
 #                         This file is part of:                          # 
 #                             Opencfa                                    # 
 #                        https://github.com/opencfa/opencfa             # 
 ########################################################################## 
 # Copyright (c) 2020-present OpenCFA contributors (see AUTHORS.md). # 
 # Copyright (c) 2020-2026 A.S.Sajith.                  # 
 # See license.md for details
  ########################################################################## 


extends BasePlayerBlock

var _items: Array = []
var _textures: Array[Texture2D] = []
var _node_cards: Array[PanelContainer] = []
var _node_thumbs: Array[TextureRect] = []
var _visited: Dictionary = {}
var _current_idx: int = 0
var _artwork_height: int = 300

# Single-View Detail Controls
var _single_view_box: HBoxContainer
var _main_tex: TextureRect
var _date_badge: Label
var _school_badge: Label
var _medium_badge: Label
var _detail_title: Label
var _detail_body: RichTextLabel

# Side-by-Side Comparison Controls
var _compare_toggle: CheckButton
var _compare_view_box: HBoxContainer
var _left_select: OptionButton
var _right_select: OptionButton
var _left_tex: TextureRect
var _right_tex: TextureRect
var _left_meta_lbl: Label
var _right_meta_lbl: Label
var _left_note_rtl: RichTextLabel
var _right_note_rtl: RichTextLabel

var _btn_prev: Button
var _btn_next: Button
var _progress_lbl: Label

func setup(data: Dictionary) -> void:
	_items = data.get("items", [])
	_artwork_height = int(data.get("height", 300))
	_textures.resize(_items.size())

	if _items.is_empty():
		return

	var panel := PanelContainer.new()
	add_child(panel)

	var main_vbox := VBoxContainer.new()
	main_vbox.add_theme_constant_override("separation", 14)
	panel.add_child(main_vbox)

	# --- Header Bar: Timeline Title + Compare Toggle + Progress ---
	var header_bar := HBoxContainer.new()
	header_bar.add_theme_constant_override("separation", 12)
	main_vbox.add_child(header_bar)

	var title_txt: String = data.get("title", "Historical Timeline & Stylistic Evolution")
	var title_lbl := Label.new()
	title_lbl.text = title_txt if title_txt != "" else "Historical Timeline & Stylistic Evolution"
	title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_lbl.add_theme_font_size_override("font_size", 18)
	header_bar.add_child(title_lbl)

	if data.get("allow_compare", true) and _items.size() >= 2:
		_compare_toggle = CheckButton.new()
		_compare_toggle.text = "⇄ Compare Two Eras"
		_compare_toggle.toggled.connect(_on_compare_toggled)
		header_bar.add_child(_compare_toggle)

	_progress_lbl = Label.new()
	_progress_lbl.add_theme_font_size_override("font_size", 13)
	header_bar.add_child(_progress_lbl)

	# --- Horizontal Chronological Strip ---
	var strip_scroll := ScrollContainer.new()
	strip_scroll.custom_minimum_size = Vector2(0, 128)
	strip_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	main_vbox.add_child(strip_scroll)

	var strip_hbox := HBoxContainer.new()
	strip_hbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	strip_hbox.add_theme_constant_override("separation", 0)
	strip_scroll.add_child(strip_hbox)

	_node_cards.clear()
	_node_thumbs.clear()

	for i in range(_items.size()):
		var item: Dictionary = _items[i]
		var idx := i

		var card := PanelContainer.new()
		card.custom_minimum_size = Vector2(155, 114)
		card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		var card_sb := StyleBoxFlat.new()
		card_sb.bg_color = Color(0.5, 0.5, 0.5, 0.06)
		card_sb.border_color = Color("#cbd5e1")
		card_sb.set_border_width_all(1)
		card_sb.set_corner_radius_all(8)
		card_sb.content_margin_left = 8
		card_sb.content_margin_right = 8
		card_sb.content_margin_top = 6
		card_sb.content_margin_bottom = 6
		card.add_theme_stylebox_override("panel", card_sb)
		card.gui_input.connect(func(ev: InputEvent):
			if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
				_select_milestone(idx)
		)
		strip_hbox.add_child(card)
		_node_cards.append(card)

		var c_vbox := VBoxContainer.new()
		c_vbox.add_theme_constant_override("separation", 4)
		c_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(c_vbox)

		var date_lbl := Label.new()
		date_lbl.text = item.get("date", "Era %d" % (i + 1))
		date_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		date_lbl.clip_text = true
		date_lbl.add_theme_font_size_override("font_size", 11)
		date_lbl.add_theme_color_override("font_color", Color("#0284c7"))
		c_vbox.add_child(date_lbl)

		var thumb := TextureRect.new()
		thumb.custom_minimum_size = Vector2(0, 56)
		thumb.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		thumb.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		thumb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		c_vbox.add_child(thumb)
		_node_thumbs.append(thumb)

		var name_lbl := Label.new()
		name_lbl.text = item.get("title", "Milestone %d" % (i + 1))
		name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name_lbl.clip_text = true
		name_lbl.add_theme_font_size_override("font_size", 12)
		c_vbox.add_child(name_lbl)

		# Chronological connector arrow between cards
		if i < _items.size() - 1:
			var arrow := Label.new()
			arrow.text = " ➔ "
			arrow.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			arrow.add_theme_font_size_override("font_size", 16)
			strip_hbox.add_child(arrow)

	# --- Single-Era Detail View ---
	_build_single_view(main_vbox)

	# --- Side-by-Side Comparison View (Hidden until toggled) ---
	if _items.size() >= 2:
		_build_compare_view(main_vbox)

	# --- Bottom Chronological Stepping Bar ---
	var nav_bar := HBoxContainer.new()
	nav_bar.add_theme_constant_override("separation", 12)
	main_vbox.add_child(nav_bar)

	_btn_prev = Button.new()
	_btn_prev.text = "← Earlier Period"
	_btn_prev.pressed.connect(func(): _select_milestone(_current_idx - 1))
	nav_bar.add_child(_btn_prev)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nav_bar.add_child(spacer)

	_btn_next = Button.new()
	_btn_next.text = "Later Period →"
	_btn_next.pressed.connect(func(): _select_milestone(_current_idx + 1))
	nav_bar.add_child(_btn_next)

	# Load All Artwork Images (Local disk or Web/SCORM HTTP)
	for i in range(_items.size()):
		var img_path: String = _items[i].get("path", "")
		if img_path != "":
			if OS.has_feature("web") and not img_path.is_absolute_path():
				_fetch_web_image(i, img_path)
			elif FileAccess.file_exists(img_path):
				var img := Image.load_from_file(img_path)
				if img:
					_on_texture_ready(i, ImageTexture.create_from_image(img))

	_select_milestone(0)

func _build_single_view(parent_vbox: VBoxContainer) -> void:
	_single_view_box = HBoxContainer.new()
	_single_view_box.add_theme_constant_override("separation", 18)
	parent_vbox.add_child(_single_view_box)

	# Left: Framed Artwork
	var art_frame := PanelContainer.new()
	art_frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	art_frame.size_flags_stretch_ratio = 1.1
	var art_sb := StyleBoxFlat.new()
	art_sb.bg_color = Color("#0f172a")
	art_sb.set_corner_radius_all(6)
	art_sb.content_margin_left = 6
	art_sb.content_margin_right = 6
	art_sb.content_margin_top = 6
	art_sb.content_margin_bottom = 6
	art_frame.add_theme_stylebox_override("panel", art_sb)
	_single_view_box.add_child(art_frame)

	_main_tex = TextureRect.new()
	_main_tex.custom_minimum_size = Vector2(0, _artwork_height)
	_main_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_main_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	art_frame.add_child(_main_tex)

	# Right: Era Badges & Stylistic Analysis
	var info_vbox := VBoxContainer.new()
	info_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info_vbox.size_flags_stretch_ratio = 1.2
	info_vbox.add_theme_constant_override("separation", 8)
	_single_view_box.add_child(info_vbox)

	var badges_row := HBoxContainer.new()
	badges_row.add_theme_constant_override("separation", 8)
	info_vbox.add_child(badges_row)

	_date_badge = _make_tag_label(Color("#0284c7"))
	_school_badge = _make_tag_label(Color("#7c3aed"))
	_medium_badge = _make_tag_label(Color("#0f766e"))
	badges_row.add_child(_date_badge)
	badges_row.add_child(_school_badge)
	badges_row.add_child(_medium_badge)

	_detail_title = Label.new()
	_detail_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail_title.add_theme_font_size_override("font_size", 20)
	info_vbox.add_child(_detail_title)

	_detail_body = RichTextLabel.new()
	_detail_body.bbcode_enabled = true
	_detail_body.fit_content = true
	_detail_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail_body.add_theme_font_size_override("normal_font_size", 15)
	info_vbox.add_child(_detail_body)

func _build_compare_view(parent_vbox: VBoxContainer) -> void:
	_compare_view_box = HBoxContainer.new()
	_compare_view_box.visible = false
	_compare_view_box.add_theme_constant_override("separation", 14)
	parent_vbox.add_child(_compare_view_box)

	# Left Comparison Slot
	var left_col := VBoxContainer.new()
	left_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_col.add_theme_constant_override("separation", 6)
	_compare_view_box.add_child(left_col)

	_left_select = OptionButton.new()
	left_col.add_child(_left_select)

	_left_tex = TextureRect.new()
	_left_tex.custom_minimum_size = Vector2(0, _artwork_height - 40)
	_left_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_left_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	left_col.add_child(_left_tex)

	_left_meta_lbl = Label.new()
	_left_meta_lbl.add_theme_font_size_override("font_size", 13)
	left_col.add_child(_left_meta_lbl)

	_left_note_rtl = RichTextLabel.new()
	_left_note_rtl.bbcode_enabled = true
	_left_note_rtl.fit_content = true
	_left_note_rtl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	left_col.add_child(_left_note_rtl)

	var vsep := VSeparator.new()
	_compare_view_box.add_child(vsep)

	# Right Comparison Slot
	var right_col := VBoxContainer.new()
	right_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_col.add_theme_constant_override("separation", 6)
	_compare_view_box.add_child(right_col)

	_right_select = OptionButton.new()
	right_col.add_child(_right_select)

	_right_tex = TextureRect.new()
	_right_tex.custom_minimum_size = Vector2(0, _artwork_height - 40)
	_right_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_right_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	right_col.add_child(_right_tex)

	_right_meta_lbl = Label.new()
	_right_meta_lbl.add_theme_font_size_override("font_size", 13)
	right_col.add_child(_right_meta_lbl)

	_right_note_rtl = RichTextLabel.new()
	_right_note_rtl.bbcode_enabled = true
	_right_note_rtl.fit_content = true
	_right_note_rtl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	right_col.add_child(_right_note_rtl)

	for i in range(_items.size()):
		var label := "%s — %s" % [_items[i].get("date", "Era %d" % (i + 1)), _items[i].get("title", "")]
		_left_select.add_item(label, i)
		_right_select.add_item(label, i)

	_left_select.select(0)
	_right_select.select(mini(1, _items.size() - 1))
	_left_select.item_selected.connect(func(_i: int): _refresh_compare_slots())
	_right_select.item_selected.connect(func(_i: int): _refresh_compare_slots())

func _make_tag_label(bg_col: Color) -> Label:
	var lbl := Label.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg_col
	sb.set_corner_radius_all(4)
	sb.content_margin_left = 8
	sb.content_margin_right = 8
	sb.content_margin_top = 3
	sb.content_margin_bottom = 3
	lbl.add_theme_stylebox_override("normal", sb)
	lbl.add_theme_color_override("font_color", Color.WHITE)
	lbl.add_theme_font_size_override("font_size", 12)
	return lbl

func _select_milestone(idx: int) -> void:
	if _items.is_empty():
		return
	_current_idx = clampi(idx, 0, _items.size() - 1)
	_visited[_current_idx] = true

	var item: Dictionary = _items[_current_idx]
	_main_tex.texture = _textures[_current_idx]
	_detail_title.text = item.get("title", "Milestone %d" % (_current_idx + 1))
	_detail_body.text = item.get("note", "")

	var d_txt: String = item.get("date", "")
	_date_badge.text = d_txt
	_date_badge.visible = (d_txt != "")

	var s_txt: String = item.get("school", "")
	_school_badge.text = s_txt
	_school_badge.visible = (s_txt != "")

	var m_txt: String = item.get("medium", "")
	_medium_badge.text = m_txt
	_medium_badge.visible = (m_txt != "")

	_btn_prev.disabled = (_current_idx == 0)
	_btn_next.disabled = (_current_idx >= _items.size() - 1)
	_progress_lbl.text = "Explored %d of %d periods" % [_visited.size(), _items.size()]

	# Highlight selected era node in the horizontal strip
	for i in range(_node_cards.size()):
		var sb := _node_cards[i].get_theme_stylebox("panel") as StyleBoxFlat
		if sb:
			if i == _current_idx:
				sb.border_color = Color("#0284c7")
				sb.set_border_width_all(3)
				sb.bg_color = Color(0.01, 0.52, 0.78, 0.12)
			elif _visited.has(i):
				sb.border_color = Color("#16a34a")
				sb.set_border_width_all(1)
				sb.bg_color = Color(0.09, 0.64, 0.29, 0.06)
			else:
				sb.border_color = Color("#cbd5e1")
				sb.set_border_width_all(1)
				sb.bg_color = Color(0.5, 0.5, 0.5, 0.06)

	if _visited.size() >= _items.size():
		_notify_completed(100.0)

func _on_compare_toggled(comparing: bool) -> void:
	_single_view_box.visible = not comparing
	if _compare_view_box:
		_compare_view_box.visible = comparing
		if comparing:
			_refresh_compare_slots()

func _refresh_compare_slots() -> void:
	if not _compare_view_box:
		return
	var l_idx := _left_select.selected
	var r_idx := _right_select.selected
	_visited[l_idx] = true
	_visited[r_idx] = true
	_progress_lbl.text = "Explored %d of %d periods" % [_visited.size(), _items.size()]

	var l_item: Dictionary = _items[l_idx]
	_left_tex.texture = _textures[l_idx]
	_left_meta_lbl.text = "%s  |  %s" % [l_item.get("school", ""), l_item.get("medium", "")]
	_left_note_rtl.text = l_item.get("note", "")

	var r_item: Dictionary = _items[r_idx]
	_right_tex.texture = _textures[r_idx]
	_right_meta_lbl.text = "%s  |  %s" % [r_item.get("school", ""), r_item.get("medium", "")]
	_right_note_rtl.text = r_item.get("note", "")

	if _visited.size() >= _items.size():
		_notify_completed(100.0)

func _on_texture_ready(idx: int, tex: Texture2D) -> void:
	_textures[idx] = tex
	if idx < _node_thumbs.size() and _node_thumbs[idx]:
		_node_thumbs[idx].texture = tex
	if idx == _current_idx and _main_tex:
		_main_tex.texture = tex
	if _compare_view_box and _compare_view_box.visible:
		_refresh_compare_slots()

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
