extends BasePlayerBlock

var _author_image: Image
var _open_dialog: FileDialog
var _btn_reset_ref: Button
var _web_file_callback: JavaScriptObject

class ColorWheelControl extends Control:
	signal hue_sat_changed(hue: float, sat: float)

	var hue: float = 0.55
	var sat: float = 0.85
	var val: float = 0.90
	var offsets: Array[float] = [0.0, 0.5]
	var _wheel_tex: ImageTexture
	var _dragging: bool = false

	func _ready() -> void:
		custom_minimum_size = Vector2(220, 220)
		mouse_default_cursor_shape = Control.CURSOR_CROSS
		_generate_wheel_texture()

	func _generate_wheel_texture() -> void:
		var sz := 220
		var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
		var center := Vector2(sz * 0.5, sz * 0.5)
		var radius := sz * 0.48
		for y in range(sz):
			for x in range(sz):
				var delta := Vector2(x, y) - center
				var dist := delta.length()
				if dist <= radius:
					var h := fposmod(atan2(delta.y, delta.x) / TAU, 1.0)
					var s := clampf(dist / radius, 0.0, 1.0)
					var alpha := clampf((radius - dist) * 1.5, 0.0, 1.0)
					img.set_pixel(x, y, Color.from_hsv(h, s, 1.0, alpha))
		_wheel_tex = ImageTexture.create_from_image(img)

	func _gui_input(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
			_dragging = event.pressed
			if _dragging:
				_pick_at(event.position)
		elif event is InputEventMouseMotion and _dragging:
			_pick_at(event.position)

	func _pick_at(pos: Vector2) -> void:
		var center := size * 0.5
		var radius := minf(size.x, size.y) * 0.46
		if radius <= 1.0:
			return
		var delta := pos - center
		hue = fposmod(atan2(delta.y, delta.x) / TAU, 1.0)
		sat = clampf(delta.length() / radius, 0.0, 1.0)
		queue_redraw()
		hue_sat_changed.emit(hue, sat)

	func _draw() -> void:
		var center := size * 0.5
		var radius := minf(size.x, size.y) * 0.46
		if _wheel_tex:
			var draw_rect := Rect2(center - Vector2(radius, radius), Vector2(radius * 2.0, radius * 2.0))
			draw_texture_rect(_wheel_tex, draw_rect, false, Color(val, val, val, 1.0))

		var pts: Array[Vector2] = []
		for off in offsets:
			var h := fposmod(hue + off, 1.0)
			var angle := h * TAU
			var pt := center + Vector2(cos(angle), sin(angle)) * (sat * radius)
			pts.append(pt)
			draw_line(center, pt, Color(1, 1, 1, 0.75), 2.0, true)

		if pts.size() >= 3:
			for i in range(pts.size()):
				draw_line(pts[i], pts[(i + 1) % pts.size()], Color(1, 1, 1, 0.55), 1.5, true)

		for i in range(pts.size()):
			var node_col := Color.from_hsv(fposmod(hue + offsets[i], 1.0), sat, val)
			var ring_r := 10.0 if i == 0 else 8.0
			draw_circle(pts[i], ring_r + 2.0, Color.WHITE)
			draw_circle(pts[i], ring_r, node_col)

# GPU Shader supporting Grayscale, Notan, Posterized Value Planes, and Harmony Color Mapping
const VALUE_SHADER_CODE := """
shader_type canvas_item;
uniform int mode = 3; // 0=Color, 1=Grayscale, 2=Notan, 3..7=Posterize steps
uniform float notan_threshold = 0.5;
uniform bool use_harmony_palette = false;
uniform vec4 palette_colors[4];
uniform int palette_count = 2;

vec3 sample_harmony_ramp(float t) {
	t = clamp(t, 0.0, 1.0);
	if (palette_count <= 1) {
		return palette_colors[0].rgb;
	}
	float scaled = t * float(palette_count - 1);
	int idx0 = int(floor(scaled));
	int idx1 = min(idx0 + 1, palette_count - 1);
	float frac = fract(scaled);
	return mix(palette_colors[idx0].rgb, palette_colors[idx1].rgb, frac);
}

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	float luma = dot(tex.rgb, vec3(0.299, 0.587, 0.114));
	float mapped_val = luma;

	if (mode == 0 && !use_harmony_palette) {
		COLOR = tex;
	} else {
		if (mode == 2) {
			mapped_val = step(notan_threshold, luma);
		} else if (mode >= 3) {
			float steps = float(max(mode - 1, 1));
			mapped_val = clamp(floor(luma * float(mode)) / steps, 0.0, 1.0);
		}

		if (use_harmony_palette) {
			COLOR = vec4(sample_harmony_ramp(mapped_val), tex.a);
		} else {
			COLOR = vec4(vec3(mapped_val), tex.a);
		}
	}
}
"""

var _wheel: ColorWheelControl
var _rule_select: OptionButton
var _val_slider: HSlider
var _swatches_box: HBoxContainer
var _copy_feedback: Label
var _interacted: bool = false

# Value Study & Color Mapping Refs
var _art_tex_rect: TextureRect
var _source_image: Image
var _shader_mat: ShaderMaterial
var _notan_row: HBoxContainer
var _apply_harmony_check: CheckBox
var _invert_ramp_check: CheckBox
var _save_dialog: FileDialog
var _status_label: Label

#func setup(data: Dictionary) -> void:
	#var panel := PanelContainer.new()
	#add_child(panel)
#
	#var vbox := VBoxContainer.new()
	#vbox.add_theme_constant_override("separation", 12)
	#panel.add_child(vbox)
#
	#var prompt_txt: String = data.get("prompt", "")
	#if prompt_txt != "":
		#var prompt_lbl := Label.new()
		#prompt_lbl.text = prompt_txt
		#prompt_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		#prompt_lbl.add_theme_font_size_override("font_size", 16)
		#vbox.add_child(prompt_lbl)
#
	#var mode_str: String = data.get("mode", "harmony_value")
	#var has_artwork: bool = (data.get("path", "") != "")
#
	## Show Color Wheel in "palette" or combined "harmony_value" mode
	#if mode_str != "value_study":
		#_build_palette_ui(vbox, data)
#
	## Show Artwork Value & Color-Mapping Study if mode includes artwork
	#if mode_str != "palette" and has_artwork:
		#if mode_str == "harmony_value":
			#var sep := HSeparator.new()
			#vbox.add_child(sep)
		#_build_value_study_ui(vbox, data, mode_str == "harmony_value")
func setup(data: Dictionary) -> void:
	var panel := PanelContainer.new()
	add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	panel.add_child(vbox)

	var prompt_txt: String = data.get("prompt", "")
	if prompt_txt != "":
		var prompt_lbl := Label.new()
		prompt_lbl.text = prompt_txt
		prompt_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		prompt_lbl.add_theme_font_size_override("font_size", 16)
		vbox.add_child(prompt_lbl)

	var mode_str: String = data.get("mode", "harmony_value")
	var has_artwork: bool = (data.get("path", "") != "")
	var allow_upload: bool = data.get("allow_student_upload", true)

	# Show Color Wheel in "palette" or combined "harmony_value" mode
	if mode_str != "value_study":
		_build_palette_ui(vbox, data)

	# Show Artwork Value & Color-Mapping Study if an image exists OR student upload is enabled
	if mode_str != "palette" and (has_artwork or allow_upload):
		if mode_str == "harmony_value":
			var sep := HSeparator.new()
			vbox.add_child(sep)
		_build_value_study_ui(vbox, data, mode_str == "harmony_value")
# ==============================================================================
# COLOR HARMONY WHEEL & PALETTE BUILDER
# ==============================================================================

#func _build_palette_ui(vbox: VBoxContainer, data: Dictionary) -> void:
	#var hbox := HBoxContainer.new()
	#hbox.add_theme_constant_override("separation", 20)
	#vbox.add_child(hbox)
#
	#_wheel = ColorWheelControl.new()
	#var start_col := Color(data.get("base_color", "#0284c7"))
	#_wheel.hue = start_col.h
	#_wheel.sat = start_col.s
	#_wheel.val = maxf(start_col.v, 0.2)
	#_wheel.hue_sat_changed.connect(func(_h: float, _s: float):
		#_refresh_swatches()
		#_mark_done()
	#)
	#hbox.add_child(_wheel)
#
	#var right_col := VBoxContainer.new()
	#right_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	#right_col.add_theme_constant_override("separation", 10)
	#hbox.add_child(right_col)
#
	#var rule_row := HBoxContainer.new()
	#var rule_lbl := Label.new()
	#rule_lbl.text = "Harmony Rule:  "
	#rule_row.add_child(rule_lbl)
#
	#_rule_select = OptionButton.new()
	#var rules := [
		#["complementary", "Complementary"],
		#["split_complementary", "Split-Complementary"],
		#["triadic", "Triadic"],
		#["analogous", "Analogous"],
		#["tetradic", "Tetradic (Square)"]
	#]
	#var target_rule: String = data.get("harmony_rule", "complementary")
	#for i in range(rules.size()):
		#_rule_select.add_item(rules[i][1], i)
		#_rule_select.set_item_metadata(i, rules[i][0])
		#if rules[i][0] == target_rule:
			#_rule_select.select(i)
#
	#_rule_select.disabled = data.get("lock_rule", false)
	#_rule_select.item_selected.connect(func(_idx: int):
		#_apply_selected_rule()
		#_mark_done()
	#)
	#rule_row.add_child(_rule_select)
	#right_col.add_child(rule_row)
#
	#var val_row := HBoxContainer.new()
	#var val_lbl := Label.new()
	#val_lbl.text = "Value (Brightness):  "
	#val_row.add_child(val_lbl)
#
	#_val_slider = HSlider.new()
	#_val_slider.min_value = 0.15
	#_val_slider.max_value = 1.0
	#_val_slider.step = 0.01
	#_val_slider.value = _wheel.val
	#_val_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	#_val_slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	#_val_slider.value_changed.connect(func(v: float):
		#_wheel.val = v
		#_wheel.queue_redraw()
		#_refresh_swatches()
		#_mark_done()
	#)
	#val_row.add_child(_val_slider)
	#right_col.add_child(val_row)
#
	#_swatches_box = HBoxContainer.new()
	#_swatches_box.add_theme_constant_override("separation", 8)
	#_swatches_box.custom_minimum_size = Vector2(0, 90)
	#right_col.add_child(_swatches_box)
#
	#_copy_feedback = Label.new()
	#_copy_feedback.text = "Click any swatch to copy its HEX code."
	#_copy_feedback.add_theme_font_size_override("font_size", 13)
	#right_col.add_child(_copy_feedback)
#
	#_apply_selected_rule()
###############################################################

func _build_value_study_ui(vbox: VBoxContainer, data: Dictionary, auto_enable_harmony: bool) -> void:
	var shader := Shader.new()
	shader.code = VALUE_SHADER_CODE
	_shader_mat = ShaderMaterial.new()
	_shader_mat.shader = shader

	var initial_mode := int(data.get("initial_steps", 3))
	_shader_mat.set_shader_parameter("mode", initial_mode)
	_shader_mat.set_shader_parameter("notan_threshold", 0.5)

	# Row 1: Value Quantization Buttons + Student Artwork Loader
	var filter_bar := HBoxContainer.new()
	filter_bar.add_theme_constant_override("separation", 6)
	vbox.add_child(filter_bar)

	var modes := [
		["Original", 0],
		["Grayscale", 1],
		["2-Value Notan", 2],
		["3-Value Massing", 3],
		["5-Value Study", 5],
		["7-Value Study", 7]
	]
	for m in modes:
		var btn := Button.new()
		btn.text = m[0]
		var m_val: int = m[1]
		btn.pressed.connect(func():
			_shader_mat.set_shader_parameter("mode", m_val)
			_notan_row.visible = (m_val == 2)
			_mark_done()
		)
		filter_bar.add_child(btn)

	var top_spacer := Control.new()
	top_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	filter_bar.add_child(top_spacer)

	if data.get("allow_student_upload", true):
		var btn_load_own := Button.new()
		btn_load_own.text = "📂 Load My Artwork..."
		btn_load_own.pressed.connect(_on_load_student_artwork_pressed)
		filter_bar.add_child(btn_load_own)

		_btn_reset_ref = Button.new()
		_btn_reset_ref.text = "↺ Reset"
		_btn_reset_ref.tooltip_text = "Restore the instructor's original reference image"
		_btn_reset_ref.visible = false
		_btn_reset_ref.pressed.connect(func():
			if _author_image:
				_apply_loaded_image(_author_image, false)
				_btn_reset_ref.visible = false
				_status_label.text = "Restored instructor reference image."
		)
		filter_bar.add_child(_btn_reset_ref)

	# Row 2: Harmony Color Replacement Controls + Export PNG Button
	var action_bar := HBoxContainer.new()
	action_bar.add_theme_constant_override("separation", 14)
	vbox.add_child(action_bar)

	if _wheel != null:
		_apply_harmony_check = CheckBox.new()
		_apply_harmony_check.text = "🎨 Map Harmony Colors to Values"
		_apply_harmony_check.button_pressed = auto_enable_harmony
		_apply_harmony_check.toggled.connect(func(_on: bool):
			_sync_palette_to_shader()
			_mark_done()
		)
		action_bar.add_child(_apply_harmony_check)

		_invert_ramp_check = CheckBox.new()
		_invert_ramp_check.text = "Reverse Light/Shadow Colors"
		_invert_ramp_check.toggled.connect(func(_on: bool):
			_sync_palette_to_shader()
			_mark_done()
		)
		action_bar.add_child(_invert_ramp_check)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	action_bar.add_child(spacer)

	var btn_save := Button.new()
	btn_save.text = "💾 Save Resulting Image (.png)"
	btn_save.pressed.connect(_on_save_image_pressed)
	action_bar.add_child(btn_save)

	# Notan Threshold Slider (visible when 2-Value Notan is active)
	_notan_row = HBoxContainer.new()
	_notan_row.visible = (initial_mode == 2)
	vbox.add_child(_notan_row)

	var notan_lbl := Label.new()
	notan_lbl.text = "Notan Light/Shadow Cutoff:  "
	_notan_row.add_child(notan_lbl)

	var notan_slider := HSlider.new()
	notan_slider.min_value = 0.05
	notan_slider.max_value = 0.95
	notan_slider.step = 0.01
	notan_slider.value = 0.5
	notan_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	notan_slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	notan_slider.value_changed.connect(func(v: float):
		_shader_mat.set_shader_parameter("notan_threshold", v)
		_mark_done()
	)
	_notan_row.add_child(notan_slider)

	# Artwork Display with Value & Harmony Shader
	_art_tex_rect = TextureRect.new()
	_art_tex_rect.custom_minimum_size = Vector2(0, 380)
	_art_tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_art_tex_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_art_tex_rect.material = _shader_mat
	vbox.add_child(_art_tex_rect)

	_status_label = Label.new()
	_status_label.text = "Click 'Load My Artwork...' to import a PNG, JPG, or WebP study." if data.get("path", "") == "" else ""
	_status_label.add_theme_font_size_override("font_size", 13)
	vbox.add_child(_status_label)

	# Native Desktop Open & Save Dialogs
	_open_dialog = FileDialog.new()
	_open_dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	_open_dialog.access = FileDialog.ACCESS_FILESYSTEM
	_open_dialog.filters = PackedStringArray(["*.png, *.jpg, *.jpeg, *.webp ; Image Files"])
	_open_dialog.file_selected.connect(_on_student_file_selected_desktop)
	add_child(_open_dialog)

	_save_dialog = FileDialog.new()
	_save_dialog.file_mode = FileDialog.FILE_MODE_SAVE_FILE
	_save_dialog.access = FileDialog.ACCESS_FILESYSTEM
	_save_dialog.filters = PackedStringArray(["*.png ; PNG Image"])
	_save_dialog.current_file = "harmony_value_study.png"
	_save_dialog.file_selected.connect(_write_png_to_disk)
	add_child(_save_dialog)

	_sync_palette_to_shader()

	var img_path: String = data.get("path", "")
	if img_path != "":
		if OS.has_feature("web") and not img_path.is_absolute_path():
			_fetch_web_image(img_path)
		elif FileAccess.file_exists(img_path):
			var img := Image.load_from_file(img_path)
			if img:
				_apply_loaded_image(img, true)

func _apply_loaded_image(img: Image, is_author_reference: bool) -> void:
	_source_image = img
	if is_author_reference:
		_author_image = img
	_art_tex_rect.texture = ImageTexture.create_from_image(img)

func _on_load_student_artwork_pressed() -> void:
	if OS.has_feature("web"):
		_trigger_web_image_upload()
	else:
		_open_dialog.popup_centered(Vector2i(650, 420))

func _on_student_file_selected_desktop(path: String) -> void:
	var img := Image.load_from_file(path)
	if img:
		_apply_loaded_image(img, false)
		if _btn_reset_ref and _author_image != null:
			_btn_reset_ref.visible = true
		_status_label.text = "Loaded custom artwork: %s (%dx%d)" % [path.get_file(), img.get_width(), img.get_height()]
		_mark_done()
	else:
		_status_label.text = "Could not decode image: " + path.get_file()

func _trigger_web_image_upload() -> void:
	# Create a persistent GDScript callback for browser FileReader -> Base64 -> Image
	_web_file_callback = JavaScriptBridge.create_callback(func(args: Array):
		if args.size() < 2:
			return
		var filename := str(args[0])
		var b64 := str(args[1])
		var raw_bytes := Marshalls.base64_to_raw(b64)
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
			_apply_loaded_image(img, false)
			if _btn_reset_ref and _author_image != null:
				_btn_reset_ref.visible = true
			_status_label.text = "Loaded custom artwork: %s (%dx%d)" % [filename, img.get_width(), img.get_height()]
			_mark_done()
	)
	var win := JavaScriptBridge.get_interface("window")
	win.godotReceiveStudentArtwork = _web_file_callback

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
				const dataUrl = ev.target.result;
				const base64 = dataUrl.split(',')[1];
				if (window.godotReceiveStudentArtwork) {
					window.godotReceiveStudentArtwork(file.name, base64);
				}
			};
			reader.readAsDataURL(file);
		};
		input.click();
	})();
	"""
	JavaScriptBridge.eval(js, true)

################################################################


func _apply_selected_rule() -> void:
	var rule_id := str(_rule_select.get_selected_metadata())
	match rule_id:
		"complementary":
			_wheel.offsets = [0.0, 0.5]
		"split_complementary":
			_wheel.offsets = [0.0, 0.4167, 0.5833]
		"triadic":
			_wheel.offsets = [0.0, 0.3333, 0.6667]
		"analogous":
			_wheel.offsets = [0.0, -0.0833, 0.0833]
		"tetradic":
			_wheel.offsets = [0.0, 0.25, 0.5, 0.75]
	_wheel.queue_redraw()
	_refresh_swatches()

func _get_active_harmony_colors() -> Array[Color]:
	var cols: Array[Color] = []
	if not _wheel:
		return cols
	for off in _wheel.offsets:
		var h := fposmod(_wheel.hue + off, 1.0)
		cols.append(Color.from_hsv(h, _wheel.sat, _wheel.val))
	return cols

func _refresh_swatches() -> void:
	for child in _swatches_box.get_children():
		child.queue_free()

	var cols := _get_active_harmony_colors()
	for i in range(cols.size()):
		var col := cols[i]
		var hex := "#" + col.to_html(false).to_upper()
		var txt_col := Color.BLACK if col.get_luminance() > 0.52 else Color.WHITE

		var btn := Button.new()
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.text = "%s\n%s" % ["Key" if i == 0 else "Harmony %d" % i, hex]
		btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

		var sb := StyleBoxFlat.new()
		sb.bg_color = col
		sb.border_color = Color(0, 0, 0, 0.25)
		sb.set_border_width_all(1)
		sb.set_corner_radius_all(6)
		btn.add_theme_stylebox_override("normal", sb)
		btn.add_theme_stylebox_override("hover", sb)
		btn.add_theme_stylebox_override("pressed", sb)
		btn.add_theme_color_override("font_color", txt_col)
		btn.add_theme_color_override("font_hover_color", txt_col)
		btn.add_theme_color_override("font_pressed_color", txt_col)

		btn.pressed.connect(func():
			DisplayServer.clipboard_set(hex)
			_copy_feedback.text = "Copied %s to clipboard!" % hex
		)
		_swatches_box.add_child(btn)

	_sync_palette_to_shader()

# ==============================================================================
# TONAL VALUE & HARMONY COLOR-MAPPING STUDY
# ==============================================================================
#
#func _build_value_study_ui(vbox: VBoxContainer, data: Dictionary, auto_enable_harmony: bool) -> void:
	#var shader := Shader.new()
	#shader.code = VALUE_SHADER_CODE
	#_shader_mat = ShaderMaterial.new()
	#_shader_mat.shader = shader
#
	#var initial_mode := int(data.get("initial_steps", 3))
	#_shader_mat.set_shader_parameter("mode", initial_mode)
	#_shader_mat.set_shader_parameter("notan_threshold", 0.5)
#
	## Row 1: Value Quantization Buttons
	#var filter_bar := HBoxContainer.new()
	#filter_bar.add_theme_constant_override("separation", 6)
	#vbox.add_child(filter_bar)
#
	#var modes := [
		#["Original", 0],
		#["Grayscale", 1],
		#["2-Value Notan", 2],
		#["3-Value Massing", 3],
		#["5-Value Study", 5],
		#["7-Value Study", 7]
	#]
	#for m in modes:
		#var btn := Button.new()
		#btn.text = m[0]
		#var m_val: int = m[1]
		#btn.pressed.connect(func():
			#_shader_mat.set_shader_parameter("mode", m_val)
			#_notan_row.visible = (m_val == 2)
			#_mark_done()
		#)
		#filter_bar.add_child(btn)
#
	## Row 2: Harmony Color Replacement Controls + Export PNG Button
	#var action_bar := HBoxContainer.new()
	#action_bar.add_theme_constant_override("separation", 14)
	#vbox.add_child(action_bar)
#
	#if _wheel != null:
		#_apply_harmony_check = CheckBox.new()
		#_apply_harmony_check.text = "🎨 Map Harmony Colors to Values"
		#_apply_harmony_check.button_pressed = auto_enable_harmony
		#_apply_harmony_check.toggled.connect(func(_on: bool):
			#_sync_palette_to_shader()
			#_mark_done()
		#)
		#action_bar.add_child(_apply_harmony_check)
#
		#_invert_ramp_check = CheckBox.new()
		#_invert_ramp_check.text = "Reverse Light/Shadow Colors"
		#_invert_ramp_check.toggled.connect(func(_on: bool):
			#_sync_palette_to_shader()
			#_mark_done()
		#)
		#action_bar.add_child(_invert_ramp_check)
#
	#var spacer := Control.new()
	#spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	#action_bar.add_child(spacer)
#
	#var btn_save := Button.new()
	#btn_save.text = "💾 Save Resulting Image (.png)"
	#btn_save.pressed.connect(_on_save_image_pressed)
	#action_bar.add_child(btn_save)
#
	## Notan Threshold Slider (visible when 2-Value Notan is active)
	#_notan_row = HBoxContainer.new()
	#_notan_row.visible = (initial_mode == 2)
	#vbox.add_child(_notan_row)
#
	#var notan_lbl := Label.new()
	#notan_lbl.text = "Notan Light/Shadow Cutoff:  "
	#_notan_row.add_child(notan_lbl)
#
	#var notan_slider := HSlider.new()
	#notan_slider.min_value = 0.05
	#notan_slider.max_value = 0.95
	#notan_slider.step = 0.01
	#notan_slider.value = 0.5
	#notan_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	#notan_slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	#notan_slider.value_changed.connect(func(v: float):
		#_shader_mat.set_shader_parameter("notan_threshold", v)
		#_mark_done()
	#)
	#_notan_row.add_child(notan_slider)
#
	## Artwork Display with Value & Harmony Shader
	#_art_tex_rect = TextureRect.new()
	#_art_tex_rect.custom_minimum_size = Vector2(0, 380)
	#_art_tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	#_art_tex_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	#_art_tex_rect.material = _shader_mat
	#vbox.add_child(_art_tex_rect)
#
	#_status_label = Label.new()
	#_status_label.add_theme_font_size_override("font_size", 13)
	#vbox.add_child(_status_label)
#
	## Native Desktop Save Dialog
	#_save_dialog = FileDialog.new()
	#_save_dialog.file_mode = FileDialog.FILE_MODE_SAVE_FILE
	#_save_dialog.access = FileDialog.ACCESS_FILESYSTEM
	#_save_dialog.filters = PackedStringArray(["*.png ; PNG Image"])
	#_save_dialog.current_file = "harmony_value_study.png"
	#_save_dialog.file_selected.connect(_write_png_to_disk)
	#add_child(_save_dialog)
#
	#_sync_palette_to_shader()
#
	#var img_path: String = data.get("path", "")
	#if img_path != "":
		#if OS.has_feature("web") and not img_path.is_absolute_path():
			#_fetch_web_image(img_path)
		#elif FileAccess.file_exists(img_path):
			#var img := Image.load_from_file(img_path)
			#if img:
				#_source_image = img
				#_art_tex_rect.texture = ImageTexture.create_from_image(img)

func _sync_palette_to_shader() -> void:
	if not _shader_mat:
		return
	var enabled := (_apply_harmony_check != null and _apply_harmony_check.button_pressed)
	_shader_mat.set_shader_parameter("use_harmony_palette", enabled)
	if not enabled:
		return

	var cols := _get_active_harmony_colors()
	if cols.is_empty():
		return

	# Sort colors from darkest (shadow) to brightest (highlight) by perceptual luminance
	cols.sort_custom(func(a: Color, b: Color) -> bool:
		var la := 0.299 * a.r + 0.587 * a.g + 0.114 * a.b
		var lb := 0.299 * b.r + 0.587 * b.g + 0.114 * b.b
		return la < lb
	)
	if _invert_ramp_check and _invert_ramp_check.button_pressed:
		cols.reverse()

	var uniform_arr: Array[Color] = [Color.BLACK, Color.BLACK, Color.BLACK, Color.BLACK]
	var count := mini(cols.size(), 4)
	for i in range(count):
		uniform_arr[i] = cols[i]

	_shader_mat.set_shader_parameter("palette_colors", uniform_arr)
	_shader_mat.set_shader_parameter("palette_count", count)

# ==============================================================================
# EXPORT RESULTING IMAGE AT FULL SOURCE RESOLUTION
# ==============================================================================

func _render_processed_image() -> Image:
	if not _source_image:
		return null

	var w := _source_image.get_width()
	var h := _source_image.get_height()
	var out := Image.create(w, h, false, Image.FORMAT_RGBA8)

	var mode_val: int = int(_shader_mat.get_shader_parameter("mode"))
	var threshold: float = float(_shader_mat.get_shader_parameter("notan_threshold"))
	var use_harmony: bool = bool(_shader_mat.get_shader_parameter("use_harmony_palette"))
	var pal_count: int = int(_shader_mat.get_shader_parameter("palette_count"))
	var pal_cols: Array = _shader_mat.get_shader_parameter("palette_colors")

	for y in range(h):
		for x in range(w):
			var px := _source_image.get_pixel(x, y)
			if mode_val == 0 and not use_harmony:
				out.set_pixel(x, y, px)
				continue

			var luma := 0.299 * px.r + 0.587 * px.g + 0.114 * px.b
			var mapped := luma
			if mode_val == 2:
				mapped = 1.0 if luma >= threshold else 0.0
			elif mode_val >= 3:
				var steps := float(maxi(mode_val - 1, 1))
				mapped = clampf(floor(luma * float(mode_val)) / steps, 0.0, 1.0)

			if use_harmony and pal_count > 0:
				var final_col: Color = pal_cols[0]
				if pal_count > 1:
					var scaled := clampf(mapped, 0.0, 1.0) * float(pal_count - 1)
					var idx0 := int(floor(scaled))
					var idx1 := mini(idx0 + 1, pal_count - 1)
					var frac = scaled - floor(scaled)
					final_col = (pal_cols[idx0] as Color).lerp(pal_cols[idx1] as Color, frac)
				out.set_pixel(x, y, Color(final_col.r, final_col.g, final_col.b, px.a))
			else:
				out.set_pixel(x, y, Color(mapped, mapped, mapped, px.a))

	return out

func _on_save_image_pressed() -> void:
	if not _source_image:
		_status_label.text = "No image loaded to save."
		return

	if OS.has_feature("web"):
		var rendered := _render_processed_image()
		if rendered:
			var png_bytes := rendered.save_png_to_buffer()
			JavaScriptBridge.download_buffer(png_bytes, "harmony_value_study.png", "image/png")
			_status_label.text = "Downloaded harmony_value_study.png"
	else:
		_save_dialog.popup_centered(Vector2i(650, 420))

func _write_png_to_disk(save_path: String) -> void:
	var rendered := _render_processed_image()
	if not rendered:
		return
	var err := rendered.save_png(save_path)
	if err == OK:
		_status_label.text = "Saved image to: " + save_path.get_file()
	else:
		_status_label.text = "Failed to save image (Error %d)" % err

func _mark_done() -> void:
	if not _interacted:
		_interacted = true
		_notify_completed(100.0)

func _fetch_web_image(rel_url: String) -> void:
	
	var http := HTTPRequest.new()
	add_child(http)
	http.request_completed.connect(func(_res: int, code: int, _hdrs: PackedStringArray, body: PackedByteArray):
		if code == 200:
			var img := Image.new()
			_apply_loaded_image(img, true)
			var ext := rel_url.get_extension().to_lower()
			var err := OK
			if ext == "png":
				err = img.load_png_from_buffer(body)
			elif ext == "jpg" or ext == "jpeg":
				err = img.load_jpg_from_buffer(body)
			elif ext == "webp":
				err = img.load_webp_from_buffer(body)
			if err == OK:
				_source_image = img
				_art_tex_rect.texture = ImageTexture.create_from_image(img)
				
		http.queue_free()
	)
	
	http.request("./" + rel_url)


#extends BasePlayerBlock
#
## Procedural Color Wheel Inner Control
#class ColorWheelControl extends Control:
	#signal hue_sat_changed(hue: float, sat: float)
#
	#var hue: float = 0.55
	#var sat: float = 0.85
	#var val: float = 0.90
	#var offsets: Array[float] = [0.0, 0.5]
	#var _wheel_tex: ImageTexture
	#var _dragging: bool = false
#
	#func _ready() -> void:
		#custom_minimum_size = Vector2(230, 230)
		#mouse_default_cursor_shape = Control.CURSOR_CROSS
		#_generate_wheel_texture()
#
	#func _generate_wheel_texture() -> void:
		#var sz := 220
		#var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
		#var center := Vector2(sz * 0.5, sz * 0.5)
		#var radius := sz * 0.48
		#for y in range(sz):
			#for x in range(sz):
				#var delta := Vector2(x, y) - center
				#var dist := delta.length()
				#if dist <= radius:
					#var h := fposmod(atan2(delta.y, delta.x) / TAU, 1.0)
					#var s := clampf(dist / radius, 0.0, 1.0)
					#var alpha := clampf((radius - dist) * 1.5, 0.0, 1.0)
					#var c := Color.from_hsv(h, s, 1.0, alpha)
					#img.set_pixel(x, y, c)
		#_wheel_tex = ImageTexture.create_from_image(img)
#
	#func _gui_input(event: InputEvent) -> void:
		#if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
			#_dragging = event.pressed
			#if _dragging:
				#_pick_at(event.position)
		#elif event is InputEventMouseMotion and _dragging:
			#_pick_at(event.position)
#
	#func _pick_at(pos: Vector2) -> void:
		#var center := size * 0.5
		#var radius := minf(size.x, size.y) * 0.46
		#if radius <= 1.0:
			#return
		#var delta := pos - center
		#hue = fposmod(atan2(delta.y, delta.x) / TAU, 1.0)
		#sat = clampf(delta.length() / radius, 0.0, 1.0)
		#queue_redraw()
		#hue_sat_changed.emit(hue, sat)
#
	#func _draw() -> void:
		#var center := size * 0.5
		#var radius := minf(size.x, size.y) * 0.46
		#if _wheel_tex:
			#var draw_rect := Rect2(center - Vector2(radius, radius), Vector2(radius * 2.0, radius * 2.0))
			#draw_texture_rect(_wheel_tex, draw_rect, false, Color(val, val, val, 1.0))
#
		## Draw geometry lines & nodes for all harmony offsets
		#var pts: Array[Vector2] = []
		#for off in offsets:
			#var h := fposmod(hue + off, 1.0)
			#var angle := h * TAU
			#var pt := center + Vector2(cos(angle), sin(angle)) * (sat * radius)
			#pts.append(pt)
			#draw_line(center, pt, Color(1, 1, 1, 0.75), 2.0, true)
#
		#if pts.size() >= 3:
			#for i in range(pts.size()):
				#draw_line(pts[i], pts[(i + 1) % pts.size()], Color(1, 1, 1, 0.55), 1.5, true)
#
		#for i in range(pts.size()):
			#var node_col := Color.from_hsv(fposmod(hue + offsets[i], 1.0), sat, val)
			#var ring_r := 10.0 if i == 0 else 8.0
			#draw_circle(pts[i], ring_r + 2.0, Color.WHITE)
			#draw_circle(pts[i], ring_r, node_col)
#
## GPU Shader for Luminance Grayscale, 2-Value Notan, and Posterized Value Planes
#const VALUE_SHADER_CODE := """
#shader_type canvas_item;
#uniform int mode = 3; // 0=Color, 1=Grayscale, 2=Notan, 3..7=Posterize steps
#uniform float notan_threshold = 0.5;
#
#void fragment() {
	#vec4 tex = texture(TEXTURE, UV);
	#float luma = dot(tex.rgb, vec3(0.299, 0.587, 0.114));
	#if (mode == 0) {
		#COLOR = tex;
	#} else if (mode == 1) {
		#COLOR = vec4(vec3(luma), tex.a);
	#} else if (mode == 2) {
		#float v = step(notan_threshold, luma);
		#COLOR = vec4(vec3(v), tex.a);
	#} else {
		#float steps = float(max(mode - 1, 1));
		#float posterized = floor(luma * float(mode)) / steps;
		#COLOR = vec4(vec3(clamp(posterized, 0.0, 1.0)), tex.a);
	#}
#}
#"""
#
#var _wheel: ColorWheelControl
#var _rule_select: OptionButton
#var _val_slider: HSlider
#var _swatches_box: HBoxContainer
#var _copy_feedback: Label
#var _interacted: bool = false
#
## Value Study Runtime Refs
#var _art_tex_rect: TextureRect
#var _shader_mat: ShaderMaterial
#var _notan_row: HBoxContainer
#
#func setup(data: Dictionary) -> void:
	#var panel := PanelContainer.new()
	#add_child(panel)
#
	#var vbox := VBoxContainer.new()
	#vbox.add_theme_constant_override("separation", 12)
	#panel.add_child(vbox)
#
	#var prompt_txt: String = data.get("prompt", "")
	#if prompt_txt != "":
		#var prompt_lbl := Label.new()
		#prompt_lbl.text = prompt_txt
		#prompt_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		#prompt_lbl.add_theme_font_size_override("font_size", 16)
		#vbox.add_child(prompt_lbl)
#
	#if data.get("mode", "palette") == "value_study":
		#_build_value_study_ui(vbox, data)
	#else:
		#_build_palette_ui(vbox, data)
#
## ==============================================================================
## MODE A: COLOR HARMONY WHEEL & PALETTE BUILDER
## ==============================================================================
#
func _build_palette_ui(vbox: VBoxContainer, data: Dictionary) -> void:
	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 20)
	vbox.add_child(hbox)

	_wheel = ColorWheelControl.new()
	var start_col := Color(data.get("base_color", "#0284c7"))
	_wheel.hue = start_col.h
	_wheel.sat = start_col.s
	_wheel.val = maxf(start_col.v, 0.2)
	_wheel.hue_sat_changed.connect(func(_h: float, _s: float):
		_refresh_swatches()
		_mark_done()
	)
	hbox.add_child(_wheel)

	var right_col := VBoxContainer.new()
	right_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_col.add_theme_constant_override("separation", 10)
	hbox.add_child(right_col)

	# Rule Selector
	var rule_row := HBoxContainer.new()
	var rule_lbl := Label.new()
	rule_lbl.text = "Harmony Rule:  "
	rule_row.add_child(rule_lbl)

	_rule_select = OptionButton.new()
	var rules := [
		["complementary", "Complementary"],
		["split_complementary", "Split-Complementary"],
		["triadic", "Triadic"],
		["analogous", "Analogous"],
		["tetradic", "Tetradic (Square)"]
	]
	var target_rule: String = data.get("harmony_rule", "complementary")
	for i in range(rules.size()):
		_rule_select.add_item(rules[i][1], i)
		_rule_select.set_item_metadata(i, rules[i][0])
		if rules[i][0] == target_rule:
			_rule_select.select(i)

	_rule_select.disabled = data.get("lock_rule", false)
	_rule_select.item_selected.connect(func(_idx: int):
		_apply_selected_rule()
		_mark_done()
	)
	rule_row.add_child(_rule_select)
	right_col.add_child(rule_row)

	# Brightness / Value Slider
	var val_row := HBoxContainer.new()
	var val_lbl := Label.new()
	val_lbl.text = "Value (Brightness):  "
	val_row.add_child(val_lbl)

	_val_slider = HSlider.new()
	_val_slider.min_value = 0.15
	_val_slider.max_value = 1.0
	_val_slider.step = 0.01
	_val_slider.value = _wheel.val
	_val_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_val_slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_val_slider.value_changed.connect(func(v: float):
		_wheel.val = v
		_wheel.queue_redraw()
		_refresh_swatches()
		_mark_done()
	)
	val_row.add_child(_val_slider)
	right_col.add_child(val_row)

	# Generated Swatch Cards
	_swatches_box = HBoxContainer.new()
	_swatches_box.add_theme_constant_override("separation", 8)
	_swatches_box.custom_minimum_size = Vector2(0, 95)
	right_col.add_child(_swatches_box)

	_copy_feedback = Label.new()
	_copy_feedback.text = "Click any swatch to copy its HEX code."
	_copy_feedback.add_theme_font_size_override("font_size", 13)
	right_col.add_child(_copy_feedback)

	_apply_selected_rule()

#func _apply_selected_rule() -> void:
	#var rule_id := str(_rule_select.get_selected_metadata())
	#match rule_id:
		#"complementary":
			#_wheel.offsets = [0.0, 0.5]
		#"split_complementary":
			#_wheel.offsets = [0.0, 0.4167, 0.5833]
		#"triadic":
			#_wheel.offsets = [0.0, 0.3333, 0.6667]
		#"analogous":
			#_wheel.offsets = [0.0, -0.0833, 0.0833]
		#"tetradic":
			#_wheel.offsets = [0.0, 0.25, 0.5, 0.75]
	#_wheel.queue_redraw()
	#_refresh_swatches()
#
#func _refresh_swatches() -> void:
	#for child in _swatches_box.get_children():
		#child.queue_free()
#
	#for i in range(_wheel.offsets.size()):
		#var h := fposmod(_wheel.hue + _wheel.offsets[i], 1.0)
		#var col := Color.from_hsv(h, _wheel.sat, _wheel.val)
		#var hex := "#" + col.to_html(false).to_upper()
		#var txt_col := Color.BLACK if col.get_luminance() > 0.52 else Color.WHITE
#
		#var btn := Button.new()
		#btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		#btn.text = "%s\n%s" % ["Key" if i == 0 else "Harmony %d" % i, hex]
		#btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
#
		#var sb := StyleBoxFlat.new()
		#sb.bg_color = col
		#sb.border_color = Color(0, 0, 0, 0.25)
		#sb.set_border_width_all(1)
		#sb.set_corner_radius_all(6)
		#btn.add_theme_stylebox_override("normal", sb)
		#btn.add_theme_stylebox_override("hover", sb)
		#btn.add_theme_stylebox_override("pressed", sb)
		#btn.add_theme_color_override("font_color", txt_col)
		#btn.add_theme_color_override("font_hover_color", txt_col)
		#btn.add_theme_color_override("font_pressed_color", txt_col)
#
		#btn.pressed.connect(func():
			#DisplayServer.clipboard_set(hex)
			#_copy_feedback.text = "Copied %s to clipboard!" % hex
		#)
		#_swatches_box.add_child(btn)
#
## ==============================================================================
## MODE B: TONAL VALUE & NOTAN STUDY
## ==============================================================================
#
#func _build_value_study_ui(vbox: VBoxContainer, data: Dictionary) -> void:
	#var shader := Shader.new()
	#shader.code = VALUE_SHADER_CODE
	#_shader_mat = ShaderMaterial.new()
	#_shader_mat.shader = shader
#
	#var initial_mode := int(data.get("initial_steps", 3))
	#_shader_mat.set_shader_parameter("mode", initial_mode)
	#_shader_mat.set_shader_parameter("notan_threshold", 0.5)
#
	## Filter Mode Buttons
	#var filter_bar := HBoxContainer.new()
	#filter_bar.add_theme_constant_override("separation", 6)
	#vbox.add_child(filter_bar)
#
	#var modes := [
		#["Original Color", 0],
		#["Full Grayscale", 1],
		#["2-Value Notan", 2],
		#["3-Value Massing", 3],
		#["5-Value Study", 5],
		#["7-Value Study", 7]
	#]
	#for m in modes:
		#var btn := Button.new()
		#btn.text = m[0]
		#var m_val: int = m[1]
		#btn.pressed.connect(func():
			#_shader_mat.set_shader_parameter("mode", m_val)
			#_notan_row.visible = (m_val == 2)
			#_mark_done()
		#)
		#filter_bar.add_child(btn)
#
	## Notan Threshold Slider (visible when 2-Value Notan is active)
	#_notan_row = HBoxContainer.new()
	#_notan_row.visible = (initial_mode == 2)
	#vbox.add_child(_notan_row)
#
	#var notan_lbl := Label.new()
	#notan_lbl.text = "Notan Light/Shadow Cutoff:  "
	#_notan_row.add_child(notan_lbl)
#
	#var notan_slider := HSlider.new()
	#notan_slider.min_value = 0.05
	#notan_slider.max_value = 0.95
	#notan_slider.step = 0.01
	#notan_slider.value = 0.5
	#notan_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	#notan_slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	#notan_slider.value_changed.connect(func(v: float):
		#_shader_mat.set_shader_parameter("notan_threshold", v)
		#_mark_done()
	#)
	#_notan_row.add_child(notan_slider)
#
	## Artwork Display with Value Shader
	#_art_tex_rect = TextureRect.new()
	#_art_tex_rect.custom_minimum_size = Vector2(0, 380)
	#_art_tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	#_art_tex_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	#_art_tex_rect.material = _shader_mat
	#vbox.add_child(_art_tex_rect)
#
	#var img_path: String = data.get("path", "")
	#if img_path != "":
		#if OS.has_feature("web") and not img_path.is_absolute_path():
			#_fetch_web_image(img_path)
		#elif FileAccess.file_exists(img_path):
			#var img := Image.load_from_file(img_path)
			#if img:
				#_art_tex_rect.texture = ImageTexture.create_from_image(img)
#
#func _mark_done() -> void:
	#if not _interacted:
		#_interacted = true
		#_notify_completed(100.0)
#
#func _fetch_web_image(rel_url: String) -> void:
	#var http := HTTPRequest.new()
	#add_child(http)
	#http.request_completed.connect(func(_res: int, code: int, _hdrs: PackedStringArray, body: PackedByteArray):
		#if code == 200:
			#var img := Image.new()
			#var ext := rel_url.get_extension().to_lower()
			#var err := OK
			#if ext == "png":
				#err = img.load_png_from_buffer(body)
			#elif ext == "jpg" or ext == "jpeg":
				#err = img.load_jpg_from_buffer(body)
			#elif ext == "webp":
				#err = img.load_webp_from_buffer(body)
			#if err == OK:
				#_art_tex_rect.texture = ImageTexture.create_from_image(img)
		#http.queue_free()
	#)
	#http.request("./" + rel_url)
