 ########################################################################## 
 #  SketchPadPlayer.gd                                                               # 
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

enum BrushPreset { PENCIL = 0, CHARCOAL = 1, INK = 2, MARKER = 3, ERASER = 4 }

# Interactive Drawing Canvas Control backed by a CPU Image + ImageTexture buffer
class DrawingSurface extends Control:
	signal stroke_finished

	var canvas_size := Vector2i(720, 440)
	var brush_preset: int = BrushPreset.PENCIL
	var brush_color: Color = Color("#1e293b")
	var brush_radius: float = 2.5

	var image: Image
	var texture: ImageTexture
	var _undo_stack: Array[PackedByteArray] = []
	var _is_drawing: bool = false
	var _last_img_pos: Vector2 = Vector2.ZERO
	var _has_last_pos: bool = false

	const MAX_UNDO := 20

	func init_buffer(w: int, h: int) -> void:
		canvas_size = Vector2i(maxi(w, 64), maxi(h, 64))
		image = Image.create(canvas_size.x, canvas_size.y, false, Image.FORMAT_RGBA8)
		image.fill(Color(0, 0, 0, 0))
		texture = ImageTexture.create_from_image(image)
		_undo_stack.clear()
		queue_redraw()

	func clear_canvas() -> void:
		if not image:
			return
		_push_undo()
		image.fill(Color(0, 0, 0, 0))
		texture.update(image)
		queue_redraw()

	func undo() -> bool:
		if _undo_stack.is_empty() or not image:
			return false
		var prev_bytes: PackedByteArray = _undo_stack.pop_back()
		image.set_data(canvas_size.x, canvas_size.y, false, Image.FORMAT_RGBA8, prev_bytes)
		texture.update(image)
		queue_redraw()
		return true

	func _push_undo() -> void:
		if not image:
			return
		if _undo_stack.size() >= MAX_UNDO:
			_undo_stack.pop_front()
		_undo_stack.append(image.get_data())

	func _get_fit_rect() -> Rect2:
		if size.x <= 0.0 or size.y <= 0.0:
			return Rect2(Vector2.ZERO, Vector2(canvas_size))
		var sc := minf(size.x / float(canvas_size.x), size.y / float(canvas_size.y))
		var drawn := Vector2(canvas_size) * sc
		return Rect2((size - drawn) * 0.5, drawn)

	func _screen_to_image(screen_pos: Vector2) -> Vector2:
		var r := _get_fit_rect()
		if r.size.x <= 0.0 or r.size.y <= 0.0:
			return Vector2.ZERO
		var nx := (screen_pos.x - r.position.x) / r.size.x
		var ny := (screen_pos.y - r.position.y) / r.size.y
		return Vector2(nx * float(canvas_size.x), ny * float(canvas_size.y))

	func _gui_input(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				var r := _get_fit_rect()
				if r.has_point(event.position):
					_push_undo()
					_is_drawing = true
					_last_img_pos = _screen_to_image(event.position)
					_has_last_pos = true
					_dab_at(_last_img_pos, 1.0)
					texture.update(image)
					queue_redraw()
			elif _is_drawing:
				_is_drawing = false
				_has_last_pos = false
				stroke_finished.emit()
		elif event is InputEventMouseMotion and _is_drawing:
			var curr := _screen_to_image(event.position)
			var pressure :float= event.pressure if event.pressure > 0.01 else 1.0
			if _has_last_pos:
				_stroke_segment(_last_img_pos, curr, pressure)
			else:
				_dab_at(curr, pressure)
			_last_img_pos = curr
			_has_last_pos = true
			texture.update(image)
			queue_redraw()

	func _stroke_segment(p0: Vector2, p1: Vector2, pressure: float) -> void:
		var dist := p0.distance_to(p1)
		var eff_r := maxf(brush_radius * lerpf(0.45, 1.15, clampf(pressure, 0.0, 1.0)), 0.75)
		var step_px := maxf(eff_r * 0.32, 0.75)
		var steps := maxi(int(ceil(dist / step_px)), 1)
		for i in range(1, steps + 1):
			var t := float(i) / float(steps)
			_dab_at(p0.lerp(p1, t), pressure)

	func _dab_at(center: Vector2, pressure: float) -> void:
		var eff_r := maxf(brush_radius * lerpf(0.45, 1.15, clampf(pressure, 0.0, 1.0)), 0.75)
		var reach := int(ceil(eff_r + 1.5))
		var min_x := maxi(int(floor(center.x)) - reach, 0)
		var max_x := mini(int(ceil(center.x)) + reach, canvas_size.x - 1)
		var min_y := maxi(int(floor(center.y)) - reach, 0)
		var max_y := mini(int(ceil(center.y)) + reach, canvas_size.y - 1)

		var base_alpha := 0.85
		var softness := 0.35
		match brush_preset:
			BrushPreset.PENCIL:
				base_alpha = 0.78 * lerpf(0.5, 1.0, pressure)
				softness = 0.35
			BrushPreset.CHARCOAL:
				base_alpha = 0.28 * lerpf(0.4, 1.0, pressure)
				softness = 0.85
			BrushPreset.INK:
				base_alpha = 0.98
				softness = 0.12
			BrushPreset.MARKER:
				base_alpha = 0.14
				softness = 0.20
			BrushPreset.ERASER:
				base_alpha = 1.0
				softness = 0.30

		for y in range(min_y, max_y + 1):
			for x in range(min_x, max_x + 1):
				var d := Vector2(float(x) + 0.5, float(y) + 0.5).distance_to(center)
				if d > eff_r + 1.0:
					continue
				var edge_t := clampf((eff_r + 0.5 - d) / maxf(eff_r * softness, 0.6), 0.0, 1.0)
				if brush_preset == BrushPreset.CHARCOAL:
					# Subtle organic grain falloff for charcoal shading
					var grain := 0.65 + 0.35 * sin(float(x * 19 + y * 37))
					edge_t *= grain

				var dab_a := base_alpha * edge_t
				if dab_a <= 0.002:
					continue

				var dst := image.get_pixel(x, y)
				if brush_preset == BrushPreset.ERASER:
					var new_a := maxf(dst.a * (1.0 - dab_a), 0.0)
					image.set_pixel(x, y, Color(dst.r, dst.g, dst.b, new_a))
				else:
					# Standard Porter-Duff Source-Over alpha compositing
					var out_a := dab_a + dst.a * (1.0 - dab_a)
					if out_a > 0.0001:
						var out_rgb := (brush_color * dab_a + dst * dst.a * (1.0 - dab_a)) / out_a
						image.set_pixel(x, y, Color(out_rgb.r, out_rgb.g, out_rgb.b, out_a))

	func _draw() -> void:
		if texture:
			draw_texture_rect(texture, _get_fit_rect(), false)

var _paper_rect: ColorRect
var _underlay_rect: TextureRect
var _underlay_image: Image
var _surface: DrawingSurface
var _size_slider: HSlider
var _size_label: Label
var _color_picker: ColorPickerButton
var _include_bg_check: CheckBox
var _save_dialog: FileDialog
var _status_label: Label
var _brush_buttons: Array[Button] = []
var _interacted: bool = false

func setup(data: Dictionary) -> void:
	var canvas_w := int(data.get("width", 720))
	var canvas_h := int(data.get("height", 440))
	var paper_col := Color(data.get("paper_color", "#fbf9f5"))
	var default_brush := clampi(int(data.get("default_brush", 0)), 0, 3)

	var panel := PanelContainer.new()
	add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	panel.add_child(vbox)

	var prompt_txt: String = data.get("prompt", "")
	if prompt_txt != "":
		var prompt_lbl := Label.new()
		prompt_lbl.text = prompt_txt
		prompt_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		prompt_lbl.add_theme_font_size_override("font_size", 16)
		vbox.add_child(prompt_lbl)

	# --- Row 1: Studio Brushes + Undo / Clear ---
	var tool_bar := HBoxContainer.new()
	tool_bar.add_theme_constant_override("separation", 6)
	vbox.add_child(tool_bar)

	var tools := [
		["✎ Pencil", BrushPreset.PENCIL, 2.2],
		["▒ Charcoal", BrushPreset.CHARCOAL, 9.0],
		["✒ Ink", BrushPreset.INK, 2.0],
		["▮ Marker", BrushPreset.MARKER, 12.0],
		["⌫ Eraser", BrushPreset.ERASER, 10.0]
	]
	_brush_buttons.clear()
	for t in tools:
		var btn := Button.new()
		btn.text = t[0]
		btn.toggle_mode = true
		var preset_id: int = t[1]
		var rec_size: float = t[2]
		btn.pressed.connect(func(): _select_brush(preset_id, rec_size))
		tool_bar.add_child(btn)
		_brush_buttons.append(btn)

	var spacer1 := Control.new()
	spacer1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tool_bar.add_child(spacer1)

	var btn_undo := Button.new()
	btn_undo.text = "↩ Undo"
	btn_undo.tooltip_text = "Undo last stroke (Ctrl+Z)"
	btn_undo.pressed.connect(func(): _surface.undo())
	tool_bar.add_child(btn_undo)

	var btn_clear := Button.new()
	btn_clear.text = "🗑 Clear"
	btn_clear.pressed.connect(func(): _surface.clear_canvas())
	tool_bar.add_child(btn_clear)

	# --- Row 2: Value / Pigment Swatches + Color Picker + Brush Size ---
	var swatch_bar := HBoxContainer.new()
	swatch_bar.add_theme_constant_override("separation", 6)
	vbox.add_child(swatch_bar)

	var quick_colors := [
		["#1e293b", "Charcoal Black"],
		["#475569", "Dark Shadow"],
		["#94a3b8", "Midtone Gray"],
		["#cbd5e1", "Light Value"],
		["#9a3412", "Sanguine Red Chalk"],
		["#1d4ed8", "Prussian Blue"],
		["#ffffff", "Chalk Highlight"]
	]
	for qc in quick_colors:
		var sw := Button.new()
		sw.custom_minimum_size = Vector2(26, 26)
		sw.tooltip_text = qc[1]
		var col := Color(qc[0])
		var sb := StyleBoxFlat.new()
		sb.bg_color = col
		sb.border_color = Color("#64748b")
		sb.set_border_width_all(1)
		sb.set_corner_radius_all(4)
		sw.add_theme_stylebox_override("normal", sb)
		sw.add_theme_stylebox_override("hover", sb)
		sw.add_theme_stylebox_override("pressed", sb)
		sw.pressed.connect(func():
			_color_picker.color = col
			_surface.brush_color = col
			if _surface.brush_preset == BrushPreset.ERASER:
				_select_brush(BrushPreset.PENCIL, 2.2)
		)
		swatch_bar.add_child(sw)

	_color_picker = ColorPickerButton.new()
	_color_picker.custom_minimum_size = Vector2(44, 26)
	_color_picker.edit_alpha = false
	_color_picker.color = Color("#1e293b")
	_color_picker.tooltip_text = "Custom Color"
	_color_picker.color_changed.connect(func(c: Color):
		_surface.brush_color = c
		if _surface.brush_preset == BrushPreset.ERASER:
			_select_brush(BrushPreset.PENCIL, 2.2)
	)
	swatch_bar.add_child(_color_picker)

	_size_label = Label.new()
	_size_label.text = "  Size: 2.5px"
	swatch_bar.add_child(_size_label)

	_size_slider = HSlider.new()
	_size_slider.min_value = 1.0
	_size_slider.max_value = 28.0
	_size_slider.step = 0.5
	_size_slider.value = 2.5
	_size_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_size_slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_size_slider.value_changed.connect(func(v: float):
		_surface.brush_radius = v
		_size_label.text = "  Size: %.1fpx" % v
	)
	swatch_bar.add_child(_size_slider)

	# --- Row 3: Tracing Underlay Opacity (if underlay image exists) ---
	var underlay_path: String = data.get("path", "")
	var underlay_row := HBoxContainer.new()
	underlay_row.visible = (underlay_path != "")
	underlay_row.add_theme_constant_override("separation", 10)
	vbox.add_child(underlay_row)

	var u_lbl := Label.new()
	u_lbl.text = "Tracing Underlay Opacity:"
	underlay_row.add_child(u_lbl)

	var u_slider := HSlider.new()
	u_slider.min_value = 0.0
	u_slider.max_value = 1.0
	u_slider.step = 0.05
	u_slider.value = float(data.get("underlay_opacity", 0.25))
	u_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	u_slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	u_slider.value_changed.connect(func(v: float):
		if _underlay_rect:
			_underlay_rect.modulate.a = v
	)
	underlay_row.add_child(u_slider)

	# --- Drawing Stage (Paper -> Optional Underlay -> Transparent Ink Layer) ---
	var stage_frame := PanelContainer.new()
	var frame_sb := StyleBoxFlat.new()
	frame_sb.bg_color = Color("#e2e8f0")
	frame_sb.border_color = Color("#94a3b8")
	frame_sb.set_border_width_all(2)
	frame_sb.set_corner_radius_all(6)
	stage_frame.add_theme_stylebox_override("panel", frame_sb)
	vbox.add_child(stage_frame)

	var aspect_box := AspectRatioContainer.new()
	aspect_box.ratio = float(canvas_w) / float(maxi(canvas_h, 1))
	aspect_box.custom_minimum_size = Vector2(0, mini(canvas_h, 480))
	stage_frame.add_child(aspect_box)

	_paper_rect = ColorRect.new()
	_paper_rect.color = paper_col
	aspect_box.add_child(_paper_rect)

	_underlay_rect = TextureRect.new()
	_underlay_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_underlay_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_underlay_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_underlay_rect.modulate.a = float(data.get("underlay_opacity", 0.25))
	_underlay_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_paper_rect.add_child(_underlay_rect)

	_surface = DrawingSurface.new()
	_surface.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_surface.mouse_default_cursor_shape = Control.CURSOR_CROSS
	_surface.init_buffer(canvas_w, canvas_h)
	_surface.stroke_finished.connect(func():
		if not _interacted:
			_interacted = true
			_notify_completed(100.0)
	)
	_paper_rect.add_child(_surface)

	# --- Footer: Save Sketch PNG ---
	var footer := HBoxContainer.new()
	footer.add_theme_constant_override("separation", 12)
	vbox.add_child(footer)

	_include_bg_check = CheckBox.new()
	_include_bg_check.text = "Include paper background when saving"
	_include_bg_check.button_pressed = true
	footer.add_child(_include_bg_check)

	_status_label = Label.new()
	_status_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_status_label.add_theme_font_size_override("font_size", 13)
	footer.add_child(_status_label)

	var btn_save := Button.new()
	btn_save.text = "💾 Save Sketch (.png)"
	btn_save.pressed.connect(_on_save_sketch_pressed)
	footer.add_child(btn_save)

	# Desktop Save FileDialog
	_save_dialog = FileDialog.new()
	_save_dialog.file_mode = FileDialog.FILE_MODE_SAVE_FILE
	_save_dialog.access = FileDialog.ACCESS_FILESYSTEM
	_save_dialog.filters = PackedStringArray(["*.png ; PNG Image"])
	_save_dialog.current_file = "thumbnail_sketch.png"
	_save_dialog.file_selected.connect(_write_sketch_png)
	add_child(_save_dialog)

	# Apply initial brush preset
	var default_sizes := [2.2, 9.0, 2.0, 12.0]
	_select_brush(default_brush, default_sizes[default_brush])

	# Load Optional Tracing Underlay
	if underlay_path != "":
		if OS.has_feature("web") and not underlay_path.is_absolute_path():
			_fetch_web_underlay(underlay_path)
		elif FileAccess.file_exists(underlay_path):
			var img := Image.load_from_file(underlay_path)
			if img:
				_underlay_image = img
				_underlay_rect.texture = ImageTexture.create_from_image(img)

func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_Z and (event.ctrl_pressed or event.meta_pressed):
			if _surface and _surface.undo():
				get_viewport().set_input_as_handled()

func _select_brush(preset_id: int, recommended_radius: float) -> void:
	_surface.brush_preset = preset_id
	_size_slider.value = recommended_radius
	for i in range(_brush_buttons.size()):
		_brush_buttons[i].set_pressed_no_signal(i == preset_id)

func _compose_export_image() -> Image:
	if not _surface or not _surface.image:
		return null
	if not _include_bg_check.button_pressed:
		return _surface.image.duplicate()

	var w := _surface.canvas_size.x
	var h := _surface.canvas_size.y
	var out := Image.create(w, h, false, Image.FORMAT_RGBA8)
	out.fill(_paper_rect.color)
	out.blend_rect(_surface.image, Rect2i(0, 0, w, h), Vector2i.ZERO)
	return out

func _on_save_sketch_pressed() -> void:
	if OS.has_feature("web"):
		var composed := _compose_export_image()
		if composed:
			JavaScriptBridge.download_buffer(composed.save_png_to_buffer(), "thumbnail_sketch.png", "image/png")
			_status_label.text = "Downloaded thumbnail_sketch.png"
	else:
		_save_dialog.popup_centered(Vector2i(650, 420))

func _write_sketch_png(save_path: String) -> void:
	var composed := _compose_export_image()
	if not composed:
		return
	var err := composed.save_png(save_path)
	if err == OK:
		_status_label.text = "Saved sketch to: " + save_path.get_file()
	else:
		_status_label.text = "Save failed (Error %d)" % err

func _fetch_web_underlay(rel_url: String) -> void:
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
				_underlay_image = img
				_underlay_rect.texture = ImageTexture.create_from_image(img)
		http.queue_free()
	)
	http.request("./" + rel_url)
