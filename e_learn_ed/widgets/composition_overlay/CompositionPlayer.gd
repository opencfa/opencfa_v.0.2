 ########################################################################## 
 #  CompositionPlayer.gd                                                               # 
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

# Custom Vector Geometry Canvas drawn strictly over the image's displayed Rect2
class GeometryOverlayCanvas extends Control:
	signal vanishing_point_moved(vp: Vector2)

	var target_tex_rect: TextureRect
	var line_color: Color = Color("#facc15")
	var line_opacity: float = 0.85

	var show_thirds: bool = true
	var show_phi: bool = false
	var show_spiral: bool = false
	var spiral_flip_h: bool = false
	var spiral_flip_v: bool = false
	var show_diagonals: bool = false
	var show_perspective: bool = false
	var vanishing_point: Vector2 = Vector2(0.5, 0.5)

	var _dragging_vp: bool = false

	func _gui_input(event: InputEvent) -> void:
		if not show_perspective:
			return
		var rect := _get_image_rect()
		if rect.size.x <= 0.0 or rect.size.y <= 0.0:
			return

		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed and rect.has_point(event.position):
				_dragging_vp = true
				_update_vp_from_mouse(event.position, rect)
			else:
				_dragging_vp = false
		elif event is InputEventMouseMotion and _dragging_vp:
			_update_vp_from_mouse(event.position, rect)

	func _update_vp_from_mouse(pos: Vector2, rect: Rect2) -> void:
		vanishing_point = Vector2(
			clampf((pos.x - rect.position.x) / rect.size.x, 0.0, 1.0),
			clampf((pos.y - rect.position.y) / rect.size.y, 0.0, 1.0)
		)
		queue_redraw()
		vanishing_point_moved.emit(vanishing_point)

	func _get_image_rect() -> Rect2:
		if not target_tex_rect or not target_tex_rect.texture:
			return Rect2(Vector2.ZERO, size)
		var tex_size := target_tex_rect.texture.get_size()
		var box_size := size
		if tex_size.x <= 0.0 or tex_size.y <= 0.0 or box_size.x <= 0.0 or box_size.y <= 0.0:
			return Rect2(Vector2.ZERO, box_size)
		var sc := minf(box_size.x / tex_size.x, box_size.y / tex_size.y)
		var drawn := tex_size * sc
		return Rect2((box_size - drawn) * 0.5, drawn)

	func _draw() -> void:
		var r := _get_image_rect()
		if r.size.x <= 4.0 or r.size.y <= 4.0:
			return

		var col := Color(line_color.r, line_color.g, line_color.b, line_opacity)
		var sub_col := Color(line_color.r, line_color.g, line_color.b, line_opacity * 0.55)

		# Subtle frame border
		draw_rect(r, sub_col, false, 1.5)

		# 1. Rule of Thirds
		if show_thirds:
			for f in [1.0 / 3.0, 2.0 / 3.0]:
				var x : float= r.position.x + r.size.x * f
				var y : float = r.position.y + r.size.y * f
				draw_line(Vector2(x, r.position.y), Vector2(x, r.end.y), col, 1.8, true)
				draw_line(Vector2(r.position.x, y), Vector2(r.end.x, y), col, 1.8, true)
			# Power point circles
			for fx in [1.0 / 3.0, 2.0 / 3.0]:
				for fy in [1.0 / 3.0, 2.0 / 3.0]:
					var pt := r.position + Vector2(r.size.x * fx, r.size.y * fy)
					draw_arc(pt, 7.0, 0.0, TAU, 24, col, 1.8, true)

		# 2. Golden Ratio / Phi Grid (0.382 / 0.618)
		if show_phi:
			var phi_col := Color(0.22, 0.85, 0.95, line_opacity)
			for f in [0.381966, 0.618034]:
				var x : float= r.position.x + r.size.x * f
				var y : float = r.position.y + r.size.y * f
				draw_line(Vector2(x, r.position.y), Vector2(x, r.end.y), phi_col, 1.8, true)
				draw_line(Vector2(r.position.x, y), Vector2(r.end.x, y), phi_col, 1.8, true)

		# 3. Dynamic Symmetry & Baroque Diagonals
		if show_diagonals:
			var diag_col := Color(0.96, 0.45, 0.71, line_opacity)
			# Main Baroque & Sinister diagonals
			draw_line(r.position, r.end, diag_col, 1.6, true)
			draw_line(Vector2(r.end.x, r.position.y), Vector2(r.position.x, r.end.y), diag_col, 1.6, true)
			# Reciprocal diagonals from corners perpendicular to main diagonal
			var aspect_sq := (r.size.y * r.size.y) / maxf(r.size.x, 1.0)
			var rx := minf(aspect_sq, r.size.x)
			draw_line(Vector2(r.position.x, r.end.y), Vector2(r.position.x + rx, r.position.y), sub_col, 1.2, true)
			draw_line(Vector2(r.end.x, r.position.y), Vector2(r.end.x - rx, r.end.y), sub_col, 1.2, true)

		# 4. Fibonacci Golden Spiral
		if show_spiral:
			_draw_golden_spiral(r, Color(1.0, 0.75, 0.15, line_opacity))

		# 5. 1-Point Perspective Horizon & Converging Rays
		if show_perspective:
			var p_col := Color(0.3, 0.95, 0.55, line_opacity)
			var vp_px := r.position + Vector2(vanishing_point.x * r.size.x, vanishing_point.y * r.size.y)
			# Horizon line
			draw_line(Vector2(r.position.x, vp_px.y), Vector2(r.end.x, vp_px.y), p_col, 2.0, true)
			# Converging rays around perimeter
			var perimeter_pts: Array[Vector2] = [
				r.position,
				Vector2(r.position.x + r.size.x * 0.5, r.position.y),
				Vector2(r.end.x, r.position.y),
				Vector2(r.end.x, r.position.y + r.size.y * 0.5),
				r.end,
				Vector2(r.position.x + r.size.x * 0.5, r.end.y),
				Vector2(r.position.x, r.end.y),
				Vector2(r.position.x, r.position.y + r.size.y * 0.5)
			]
			for edge_pt in perimeter_pts:
				draw_line(vp_px, edge_pt, Color(p_col.r, p_col.g, p_col.b, line_opacity * 0.65), 1.3, true)
			# Interactive Vanishing Point Handle
			draw_circle(vp_px, 8.0, Color(0.08, 0.1, 0.15, 0.85))
			draw_arc(vp_px, 8.0, 0.0, TAU, 24, p_col, 2.2, true)
			draw_circle(vp_px, 3.0, p_col)

	func _draw_golden_spiral(r: Rect2, sp_col: Color) -> void:
		# Subdivide rectangle iteratively by 1/phi (0.618034) and draw quarter-circle arcs
		var inv_phi := 0.61803398875
		var box := Rect2(Vector2.ZERO, r.size)
		var dir := 0 # 0=Left square, 1=Top square, 2=Right square, 3=Bottom square

		for _step in range(8):
			var sq_rect: Rect2
			var arc_center: Vector2
			var start_ang: float
			var radius: float

			match dir:
				0: # Cut square from left
					radius = box.size.x * (1.0 - inv_phi)
					sq_rect = Rect2(box.position, Vector2(radius, box.size.y))
					box = Rect2(box.position + Vector2(radius, 0), Vector2(box.size.x - radius, box.size.y))
					arc_center = Vector2(sq_rect.end.x, sq_rect.end.y)
					start_ang = PI
				1: # Cut square from top
					radius = box.size.y * (1.0 - inv_phi)
					sq_rect = Rect2(box.position, Vector2(box.size.x, radius))
					box = Rect2(box.position + Vector2(0, radius), Vector2(box.size.x, box.size.y - radius))
					arc_center = Vector2(sq_rect.position.x, sq_rect.end.y)
					start_ang = -PI * 0.5
				2: # Cut square from right
					radius = box.size.x * (1.0 - inv_phi)
					sq_rect = Rect2(Vector2(box.end.x - radius, box.position.y), Vector2(radius, box.size.y))
					box = Rect2(box.position, Vector2(box.size.x - radius, box.size.y))
					arc_center = Vector2(sq_rect.position.x, sq_rect.position.y)
					start_ang = 0.0
				3: # Cut square from bottom
					radius = box.size.y * (1.0 - inv_phi)
					sq_rect = Rect2(Vector2(box.position.x, box.end.y - radius), Vector2(box.size.x, radius))
					box = Rect2(box.position, Vector2(box.size.x, box.size.y - radius))
					arc_center = Vector2(sq_rect.end.x, sq_rect.position.y)
					start_ang = PI * 0.5

			# Sample smooth polyline along quarter-ellipse so non-square aspect ratios fit cleanly
			var pts := PackedVector2Array()
			var rx := sq_rect.size.x
			var ry := sq_rect.size.y
			for s in range(17):
				var t := float(s) / 16.0
				var ang := start_ang + t * (PI * 0.5)
				var local_pt := arc_center + Vector2(cos(ang) * rx, sin(ang) * ry)
				if spiral_flip_h:
					local_pt.x = r.size.x - local_pt.x
				if spiral_flip_v:
					local_pt.y = r.size.y - local_pt.y
				pts.append(r.position + local_pt)

			if pts.size() >= 2:
				draw_polyline(pts, sp_col, 2.2, true)
			dir = (dir + 1) % 4

var _tex_rect: TextureRect
var _overlay: GeometryOverlayCanvas
var _spiral_controls: HBoxContainer
var _vp_hint_label: Label
var _open_dialog: FileDialog
var _web_file_callback: JavaScriptObject
var _interacted: bool = false

func setup(data: Dictionary) -> void:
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

	# Row 1: Overlay Toggle Switches
	var toggles_bar := HBoxContainer.new()
	toggles_bar.add_theme_constant_override("separation", 12)
	vbox.add_child(toggles_bar)

	var c_thirds := CheckBox.new()
	c_thirds.text = "Rule of Thirds"
	c_thirds.button_pressed = data.get("show_thirds", true)
	toggles_bar.add_child(c_thirds)

	var c_phi := CheckBox.new()
	c_phi.text = "Phi Grid (1:1.618)"
	c_phi.button_pressed = data.get("show_phi", false)
	toggles_bar.add_child(c_phi)

	var c_spiral := CheckBox.new()
	c_spiral.text = "Golden Spiral"
	c_spiral.button_pressed = data.get("show_spiral", false)
	toggles_bar.add_child(c_spiral)

	var c_diag := CheckBox.new()
	c_diag.text = "Dynamic Diagonals"
	c_diag.button_pressed = data.get("show_diagonals", false)
	toggles_bar.add_child(c_diag)

	var c_persp := CheckBox.new()
	c_persp.text = "Perspective Rays"
	c_persp.button_pressed = data.get("show_perspective", false)
	toggles_bar.add_child(c_persp)

	# Row 2: Opacity Slider, Spiral Flip Buttons, and Student Artwork Upload
	var tools_bar := HBoxContainer.new()
	tools_bar.add_theme_constant_override("separation", 10)
	vbox.add_child(tools_bar)

	var op_lbl := Label.new()
	op_lbl.text = "Overlay Opacity:"
	tools_bar.add_child(op_lbl)

	var op_slider := HSlider.new()
	op_slider.min_value = 0.15
	op_slider.max_value = 1.0
	op_slider.step = 0.05
	op_slider.value = 0.85
	op_slider.custom_minimum_size = Vector2(120, 0)
	op_slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	tools_bar.add_child(op_slider)

	_spiral_controls = HBoxContainer.new()
	_spiral_controls.visible = c_spiral.button_pressed
	_spiral_controls.add_theme_constant_override("separation", 6)
	tools_bar.add_child(_spiral_controls)

	var btn_flip_h := Button.new()
	btn_flip_h.text = "⇄ Flip Spiral H"
	btn_flip_h.pressed.connect(func():
		_overlay.spiral_flip_h = not _overlay.spiral_flip_h
		_overlay.queue_redraw()
		_mark_done()
	)
	_spiral_controls.add_child(btn_flip_h)

	var btn_flip_v := Button.new()
	btn_flip_v.text = "⇅ Flip Spiral V"
	btn_flip_v.pressed.connect(func():
		_overlay.spiral_flip_v = not _overlay.spiral_flip_v
		_overlay.queue_redraw()
		_mark_done()
	)
	_spiral_controls.add_child(btn_flip_v)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tools_bar.add_child(spacer)

	if data.get("allow_student_upload", true):
		var btn_load := Button.new()
		btn_load.text = "📂 Load My Artwork..."
		btn_load.pressed.connect(_on_load_student_artwork_pressed)
		tools_bar.add_child(btn_load)

	# Artwork Stage + Vector Geometry Canvas
	var viewer_height: int = int(data.get("height", 420))
	_tex_rect = TextureRect.new()
	_tex_rect.custom_minimum_size = Vector2(0, viewer_height)
	_tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_tex_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	vbox.add_child(_tex_rect)

	_overlay = GeometryOverlayCanvas.new()
	_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_overlay.target_tex_rect = _tex_rect
	_overlay.line_color = Color(data.get("line_color", "#facc15"))
	_overlay.show_thirds = c_thirds.button_pressed
	_overlay.show_phi = c_phi.button_pressed
	_overlay.show_spiral = c_spiral.button_pressed
	_overlay.show_diagonals = c_diag.button_pressed
	_overlay.show_perspective = c_persp.button_pressed
	_overlay.vanishing_point = Vector2(float(data.get("vp_x", 0.5)), float(data.get("vp_y", 0.5)))
	_tex_rect.add_child(_overlay)

	_tex_rect.resized.connect(func(): _overlay.queue_redraw())

	_vp_hint_label = Label.new()
	_vp_hint_label.text = "Drag the green vanishing point circle on the image to align perspective rays."
	_vp_hint_label.visible = c_persp.button_pressed
	_vp_hint_label.add_theme_font_size_override("font_size", 13)
	vbox.add_child(_vp_hint_label)

	# Wire UI Signals
	c_thirds.toggled.connect(func(on: bool):
		_overlay.show_thirds = on
		_overlay.queue_redraw()
		_mark_done()
	)
	c_phi.toggled.connect(func(on: bool):
		_overlay.show_phi = on
		_overlay.queue_redraw()
		_mark_done()
	)
	c_spiral.toggled.connect(func(on: bool):
		_overlay.show_spiral = on
		_spiral_controls.visible = on
		_overlay.queue_redraw()
		_mark_done()
	)
	c_diag.toggled.connect(func(on: bool):
		_overlay.show_diagonals = on
		_overlay.queue_redraw()
		_mark_done()
	)
	c_persp.toggled.connect(func(on: bool):
		_overlay.show_perspective = on
		_vp_hint_label.visible = on
		_overlay.queue_redraw()
		_mark_done()
	)
	op_slider.value_changed.connect(func(val: float):
		_overlay.line_opacity = val
		_overlay.queue_redraw()
	)
	_overlay.vanishing_point_moved.connect(func(_vp: Vector2): _mark_done())

	# Desktop FileDialog for student uploads
	_open_dialog = FileDialog.new()
	_open_dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	_open_dialog.access = FileDialog.ACCESS_FILESYSTEM
	_open_dialog.filters = PackedStringArray(["*.png, *.jpg, *.jpeg, *.webp ; Image Files"])
	_open_dialog.file_selected.connect(func(path: String):
		var img := Image.load_from_file(path)
		if img:
			_tex_rect.texture = ImageTexture.create_from_image(img)
			_overlay.queue_redraw()
			_mark_done()
	)
	add_child(_open_dialog)

	# Load Author Reference Image
	var img_path: String = data.get("path", "")
	if img_path != "":
		if OS.has_feature("web") and not img_path.is_absolute_path():
			_fetch_web_image(img_path)
		elif FileAccess.file_exists(img_path):
			var img := Image.load_from_file(img_path)
			if img:
				_tex_rect.texture = ImageTexture.create_from_image(img)
				call_deferred("_redraw_overlay")

func _redraw_overlay() -> void:
	if _overlay:
		_overlay.queue_redraw()

func _mark_done() -> void:
	if not _interacted:
		_interacted = true
		_notify_completed(100.0)

func _on_load_student_artwork_pressed() -> void:
	if OS.has_feature("web"):
		_trigger_web_image_upload()
	else:
		_open_dialog.popup_centered(Vector2i(650, 420))

func _trigger_web_image_upload() -> void:
	_web_file_callback = JavaScriptBridge.create_callback(func(args: Array):
		if args.size() < 2:
			return
		var filename := str(args[0])
		var raw_bytes := Marshalls.base64_to_raw(str(args[1]))
		var img := Image.new()
		var ext := filename.get_extension().to_lower()
		var err := OK
		if ext == "png":
			err = img.load_png_from_buffer(raw_bytes)
		elif ext == "jpg" or ext == "jpeg":
			err = img.load_jpg_from_buffer(raw_bytes)
		elif ext == "webp":
			err = img.load_webp_from_buffer(raw_bytes)
		if err == OK and not img.is_empty():
			_tex_rect.texture = ImageTexture.create_from_image(img)
			_overlay.queue_redraw()
			_mark_done()
	)
	var win := JavaScriptBridge.get_interface("window")
	win.godotReceiveCompositionArtwork = _web_file_callback

	var js := """
	(function() {
		const input = document.createElement('input');
		input.type = 'file';
		input.accept = 'image/png, image/jpeg, image/webp';
		input.onchange = function(e) {
			const file = e.target.files[0];
			if (!file) return;
			const reader = new FileReader();
			reader.onload = function(ev) {
				const base64 = ev.target.result.split(',')[1];
				if (window.godotReceiveCompositionArtwork) {
					window.godotReceiveCompositionArtwork(file.name, base64);
				}
			};
			reader.readAsDataURL(file);
		};
		input.click();
	})();
	"""
	JavaScriptBridge.eval(js, true)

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
				call_deferred("_redraw_overlay")
		http.queue_free()
	)
	http.request("./" + rel_url)
