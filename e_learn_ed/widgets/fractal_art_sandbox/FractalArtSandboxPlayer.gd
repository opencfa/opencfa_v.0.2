
 ########################################################################## 
 #  FractalArtSandboxPlayer.gd                                                               # 
 ########################################################################## 
 #                         This file is part of:                          # 
 #                             Opencfa                                    # 
 #                        https://github.com/opencfa/opencfa              # 
 ########################################################################## 
 # Copyright (c) 2020-present OpenCFA contributors (see AUTHORS.md). # 
 # Copyright (c) 2020-2026 A.S.Sajith.                  # 
 # See license.md for details
  ########################################################################## 


class_name FractalArtSandboxPlayer
extends BasePlayerBlock

const CANVAS_SIZE := 560
const POINTS_PER_FRAME := 3200

const ALGORITHMS := [
	"De Jong Strange Attractor (Kinetic Light)",
	"Clifford Attractor (Silk & Smoke Caustics)",
	"Stochastic IFS Botanicals (Algorithmic Sumi Ink)",
	"Gumowski-Mira Orbit (Organic Cell Division)",
	"Svensson Attractor (Interference Moiré)",
	"Bedhead Attractor (Woven Textile Filaments)",
	"Hopalong Fractal (Crystalline Constellation)",
	"Sierpinski Chaos Game (Brutalist Polytope)",
	"Julia Set Dust (Complex Plane Filigree)",
	"Tinkerbell Map (Calligraphic Ribbon Loops)"
]

# Curated artistic presets matched to each fractal system so switching systems
# immediately yields a striking gallery composition.
const ALGO_PRESETS := [
	{"a": -2.01, "b": -2.53, "c": 1.61, "d": -0.33}, # 0: De Jong
	{"a": -1.70, "b": 1.80, "c": -0.90, "d": -0.40}, # 1: Clifford
	{"a": 1.00, "b": 1.00, "c": 0.85, "d": 0.20},   # 2: IFS Botanical
	{"a": -0.88, "b": 0.50, "c": 0.008, "d": 0.05},  # 3: Gumowski-Mira
	{"a": 1.40, "b": 1.56, "c": 1.40, "d": -6.56},   # 4: Svensson
	{"a": -0.65, "b": 0.83, "c": 0.35, "d": -0.25},  # 5: Bedhead
	{"a": -1.40, "b": 0.65, "c": 0.40, "d": 0.00},   # 6: Hopalong
	{"a": 0.50, "b": 0.00, "c": 1.50, "d": 0.00},    # 7: Sierpinski Chaos Game
	{"a": -0.745, "b": 0.186, "c": 0.00, "d": 0.00}, # 8: Inverse Julia Set
	{"a": 0.90, "b": -0.6013, "c": 2.00, "d": 0.50}  # 9: Tinkerbell Map
]

const PALETTE_DEFS := [
	{
		"name": "Archival Sumi Ink",
		"bg": Color(0.95, 0.93, 0.89),
		"ink_a": Color(0.08, 0.08, 0.09, 0.14),
		"ink_b": Color(0.35, 0.12, 0.10, 0.10),
		"additive": false
	},
	{
		"name": "Gallery CRT Phosphor",
		"bg": Color(0.03, 0.04, 0.05),
		"ink_a": Color(0.18, 0.98, 0.55, 0.12),
		"ink_b": Color(0.10, 0.65, 0.95, 0.10),
		"additive": true
	},
	{
		"name": "Riso Print Duo",
		"bg": Color(0.97, 0.96, 0.92),
		"ink_a": Color(0.92, 0.22, 0.18, 0.15),
		"ink_b": Color(0.12, 0.24, 0.68, 0.13),
		"additive": false
	},
	{
		"name": "Cyanotype Blueprint",
		"bg": Color(0.06, 0.16, 0.34),
		"ink_a": Color(0.78, 0.90, 0.98, 0.13),
		"ink_b": Color(0.96, 0.99, 1.00, 0.11),
		"additive": true
	},
	{
		"name": "Brutalist Monochrome",
		"bg": Color(0.14, 0.14, 0.15),
		"ink_a": Color(0.94, 0.94, 0.94, 0.13),
		"ink_b": Color(0.62, 0.62, 0.64, 0.10),
		"additive": true
	}
]

var _data: Dictionary = {}
var _canvas_img: Image
var _canvas_tex: ImageTexture
var _canvas_rect: TextureRect
var _ref_tex_rect: TextureRect
var _http_request: HTTPRequest

# Simulation state
var _algo_idx: int = 0
var _palette_idx: int = 0
var _a: float = -2.01
var _b: float = -2.53
var _c: float = 1.61
var _d: float = -0.33
var _folds: int = 1
var _exposure_gain: float = 1.0
var _is_exposing: bool = true
var _orb_x: float = 0.1
var _orb_y: float = 0.1
var _total_points_drawn: int = 0

# Interaction & Completion tracking
var _interaction_count: int = 0
var _min_interactions: int = 3
var _completed_notified: bool = false

# UI Controls
var _algo_option: OptionButton
var _palette_option: OptionButton
var _slider_a: HSlider
var _slider_b: HSlider
var _slider_c: HSlider
var _slider_d: HSlider
var _folds_spin: SpinBox
var _exposure_slider: HSlider
var _pause_btn: Button
var _status_lbl: Label
var _submit_btn: Button
var _artist_note_edit: LineEdit
var _save_dialog: FileDialog

func _ready() -> void:
	set_process(true)

func setup(data: Dictionary) -> void:
	_data = data
	for child in get_children():
		child.queue_free()

	add_theme_constant_override("separation", 12)

	_algo_idx = clampi(int(data.get("algorithm_idx", 0)), 0, ALGORITHMS.size() - 1)
	_palette_idx = clampi(int(data.get("palette_idx", 0)), 0, PALETTE_DEFS.size() - 1)
	_a = float(data.get("param_a", -2.01))
	_b = float(data.get("param_b", -2.53))
	_c = float(data.get("param_c", 1.61))
	_d = float(data.get("param_d", -0.33))
	_folds = clampi(int(data.get("symmetry_folds", 1)), 1, 12)
	_min_interactions = maxi(1, int(data.get("min_interactions", 3)))

	# --- Header & Curatorial Brief ---
	var header_panel := PanelContainer.new()
	add_child(header_panel)

	var header_vbox := VBoxContainer.new()
	header_vbox.add_theme_constant_override("separation", 6)
	header_panel.add_child(header_vbox)

	var title_lbl := Label.new()
	title_lbl.text = str(data.get("title", "Generative Study: Non-Linear Light & Ink"))
	title_lbl.add_theme_font_size_override("font_size", 20)
	header_vbox.add_child(title_lbl)

	var brief_text := str(data.get("brief", "")).strip_edges()
	if not brief_text.is_empty():
		var brief_lbl := Label.new()
		brief_lbl.text = brief_text
		brief_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		brief_lbl.add_theme_color_override("font_color", Color(0.82, 0.85, 0.88))
		header_vbox.add_child(brief_lbl)

	# --- Main Studio Workspace ---
	var studio_hbox := HBoxContainer.new()
	studio_hbox.add_theme_constant_override("separation", 16)
	add_child(studio_hbox)

	# Left: Archival Canvas Frame
	var frame_panel := PanelContainer.new()
	studio_hbox.add_child(frame_panel)

	var canvas_vbox := VBoxContainer.new()
	canvas_vbox.add_theme_constant_override("separation", 6)
	frame_panel.add_child(canvas_vbox)

	_canvas_img = Image.create(CANVAS_SIZE, CANVAS_SIZE, false, Image.FORMAT_RGBA8)
	_canvas_tex = ImageTexture.create_from_image(_canvas_img)

	_canvas_rect = TextureRect.new()
	_canvas_rect.texture = _canvas_tex
	_canvas_rect.custom_minimum_size = Vector2(CANVAS_SIZE, CANVAS_SIZE)
	_canvas_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_canvas_rect.mouse_filter = Control.MOUSE_FILTER_STOP
	_canvas_rect.gui_input.connect(_on_canvas_gui_input)
	canvas_vbox.add_child(_canvas_rect)

	var hint_lbl := Label.new()
	hint_lbl.text = "Tip: Click or drag directly on the canvas to inject kinetic orbit perturbations."
	hint_lbl.add_theme_font_size_override("font_size", 12)
	hint_lbl.add_theme_color_override("font_color", Color(0.68, 0.72, 0.76))
	canvas_vbox.add_child(hint_lbl)

	# Right: Atelier Parameter Rack
	var rack_vbox := VBoxContainer.new()
	rack_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rack_vbox.add_theme_constant_override("separation", 10)
	studio_hbox.add_child(rack_vbox)

	# Optional Curatorial Reference Image
	var ref_path := str(data.get("path", "")).strip_edges()
	if not ref_path.is_empty():
		var ref_lbl := Label.new()
		ref_lbl.text = "Curatorial Reference Plate:"
		rack_vbox.add_child(ref_lbl)

		_ref_tex_rect = TextureRect.new()
		_ref_tex_rect.custom_minimum_size = Vector2(0, 120)
		_ref_tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_ref_tex_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		rack_vbox.add_child(_ref_tex_rect)
		_load_external_image(ref_path)

	# Fractal System Selector
	var algo_lbl := Label.new()
	algo_lbl.text = "Generative Fractal System"
	rack_vbox.add_child(algo_lbl)

	_algo_option = OptionButton.new()
	for a in ALGORITHMS:
		_algo_option.add_item(a)
	_algo_option.selected = _algo_idx
	_algo_option.disabled = not bool(data.get("allow_algo_switch", true))
	_algo_option.item_selected.connect(func(idx: int) -> void:
		_algo_idx = idx
		_apply_algo_preset(idx)
		_record_interaction()
		_clear_and_reseed(true)
	)
	rack_vbox.add_child(_algo_option)

	# Palette Selector
	var pal_lbl := Label.new()
	pal_lbl.text = "Archival Medium & Paper"
	rack_vbox.add_child(pal_lbl)

	_palette_option = OptionButton.new()
	for p in PALETTE_DEFS:
		_palette_option.add_item(p["name"])
	_palette_option.selected = _palette_idx
	_palette_option.disabled = not bool(data.get("allow_palette_switch", true))
	_palette_option.item_selected.connect(func(idx: int) -> void:
		_palette_idx = idx
		_record_interaction()
		_clear_and_reseed(false)
	)
	rack_vbox.add_child(_palette_option)

	# Coefficient Sliders
	var allow_sculpt := bool(data.get("allow_param_sculpt", true))
	_slider_a = _add_coeff_slider(rack_vbox, "Alpha (a)", _a, allow_sculpt, func(v: float) -> void:
		_a = v
		_record_interaction()
	)
	_slider_b = _add_coeff_slider(rack_vbox, "Beta (b)", _b, allow_sculpt, func(v: float) -> void:
		_b = v
		_record_interaction()
	)
	_slider_c = _add_coeff_slider(rack_vbox, "Gamma (c)", _c, allow_sculpt, func(v: float) -> void:
		_c = v
		_record_interaction()
	)
	_slider_d = _add_coeff_slider(rack_vbox, "Delta (d)", _d, allow_sculpt, func(v: float) -> void:
		_d = v
		_record_interaction()
	)

	# Symmetry & Ink Density Row
	var sym_hbox := HBoxContainer.new()
	sym_hbox.add_theme_constant_override("separation", 10)
	rack_vbox.add_child(sym_hbox)

	var fold_lbl := Label.new()
	fold_lbl.text = "Kaleidoscope Folds:"
	sym_hbox.add_child(fold_lbl)

	_folds_spin = SpinBox.new()
	_folds_spin.min_value = 1
	_folds_spin.max_value = 12
	_folds_spin.value = _folds
	_folds_spin.editable = bool(data.get("allow_symmetry_fold", true))
	_folds_spin.value_changed.connect(func(v: float) -> void:
		_folds = int(v)
		_record_interaction()
		_clear_and_reseed(false)
	)
	sym_hbox.add_child(_folds_spin)

	var exp_lbl := Label.new()
	exp_lbl.text = "Ink Density:"
	sym_hbox.add_child(exp_lbl)

	_exposure_slider = HSlider.new()
	_exposure_slider.min_value = 0.25
	_exposure_slider.max_value = 2.5
	_exposure_slider.step = 0.05
	_exposure_slider.value = 1.0
	_exposure_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_exposure_slider.value_changed.connect(func(v: float) -> void:
		_exposure_gain = v
		_record_interaction()
	)
	sym_hbox.add_child(_exposure_slider)

	# Studio Action Buttons
	var btn_grid := GridContainer.new()
	btn_grid.columns = 2
	btn_grid.add_theme_constant_override("h_separation", 8)
	btn_grid.add_theme_constant_override("v_separation", 8)
	rack_vbox.add_child(btn_grid)

	_pause_btn = Button.new()
	_pause_btn.text = "Pause Exposure"
	_pause_btn.pressed.connect(func() -> void:
		_is_exposing = not _is_exposing
		_pause_btn.text = "Pause Exposure" if _is_exposing else "Resume Exposure"
	)
	btn_grid.add_child(_pause_btn)

	var clear_btn := Button.new()
	clear_btn.text = "Fresh Sheet (Clear)"
	clear_btn.pressed.connect(func() -> void:
		_record_interaction()
		_clear_and_reseed(false)
	)
	btn_grid.add_child(clear_btn)

	var mutate_btn := Button.new()
	mutate_btn.text = "Mutate Chaos Seed"
	mutate_btn.disabled = not allow_sculpt
	mutate_btn.pressed.connect(_on_mutate_seed)
	btn_grid.add_child(mutate_btn)

	var export_btn := Button.new()
	export_btn.text = "Export Archival PNG"
	export_btn.pressed.connect(_on_export_png)
	btn_grid.add_child(export_btn)

	# --- Exhibition Submission Bar ---
	var sub_panel := PanelContainer.new()
	add_child(sub_panel)

	var sub_hbox := HBoxContainer.new()
	sub_hbox.add_theme_constant_override("separation", 10)
	sub_panel.add_child(sub_hbox)

	_artist_note_edit = LineEdit.new()
	_artist_note_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_artist_note_edit.placeholder_text = "Optional artist title or reflection on your generative composition..."
	sub_hbox.add_child(_artist_note_edit)

	_status_lbl = Label.new()
	sub_hbox.add_child(_status_lbl)

	_submit_btn = Button.new()
	_submit_btn.text = "Submit to Exhibition"
	_submit_btn.pressed.connect(_on_submit_exhibition)
	sub_hbox.add_child(_submit_btn)

	# Desktop FileDialog for PNG export
	_save_dialog = FileDialog.new()
	_save_dialog.file_mode = FileDialog.FILE_MODE_SAVE_FILE
	_save_dialog.access = FileDialog.ACCESS_FILESYSTEM
	_save_dialog.filters = PackedStringArray(["*.png ; PNG Image"])
	_save_dialog.current_file = "fractal_artwork.png"
	_save_dialog.file_selected.connect(func(path: String) -> void:
		_canvas_img.save_png(path)
	)
	add_child(_save_dialog)

	_clear_and_reseed(true)
	_update_gate_ui()

func _add_coeff_slider(parent: Control, title: String, init_val: float, enabled: bool, on_change: Callable) -> HSlider:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	parent.add_child(row)

	var lbl := Label.new()
	lbl.text = "%s: %.2f" % [title, init_val]
	lbl.custom_minimum_size = Vector2(96, 0)
	row.add_child(lbl)

	var slider := HSlider.new()
	slider.min_value = -3.0
	slider.max_value = 3.0
	slider.step = 0.01
	slider.value = init_val
	slider.editable = enabled
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.value_changed.connect(func(v: float) -> void:
		lbl.text = "%s: %.2f" % [title, v]
		on_change.call(v)
	)
	row.add_child(slider)
	return slider

func _apply_algo_preset(idx: int) -> void:
	if idx < 0 or idx >= ALGO_PRESETS.size():
		return
	var p: Dictionary = ALGO_PRESETS[idx]
	_a = p["a"]
	_b = p["b"]
	_c = p["c"]
	_d = p["d"]
	if is_instance_valid(_slider_a):
		_slider_a.set_value_no_signal(_a)
		_slider_a.value_changed.emit(_a)
	if is_instance_valid(_slider_b):
		_slider_b.set_value_no_signal(_b)
		_slider_b.value_changed.emit(_b)
	if is_instance_valid(_slider_c):
		_slider_c.set_value_no_signal(_c)
		_slider_c.value_changed.emit(_c)
	if is_instance_valid(_slider_d):
		_slider_d.set_value_no_signal(_d)
		_slider_d.value_changed.emit(_d)

func _clear_and_reseed(reset_orbit: bool) -> void:
	var pal: Dictionary = PALETTE_DEFS[_palette_idx]
	_canvas_img.fill(pal["bg"])
	if reset_orbit:
		_orb_x = 0.1
		_orb_y = 0.1
	_total_points_drawn = 0
	_canvas_tex.update(_canvas_img)

func _on_mutate_seed() -> void:
	match _algo_idx:
		7: # Sierpinski Chaos Game: keep contraction ratio & polygon vertices in sculptural range
			_slider_a.value = snappedf(randf_range(0.35, 0.72), 0.01)
			_slider_b.value = snappedf(randf_range(-1.5, 1.5), 0.01)
			_slider_c.value = snappedf(randf_range(0.0, 3.0), 0.01)
			_slider_d.value = snappedf(randf_range(-0.6, 0.6), 0.01)
		8: # Julia Set Dust: keep complex constant c near the Mandelbrot cardioid/bulb boundary
			var angle := randf_range(0.0, TAU)
			var radius := randf_range(0.55, 0.85)
			_slider_a.value = snappedf(cos(angle) * radius - 0.15, 0.01)
			_slider_b.value = snappedf(sin(angle) * radius, 0.01)
			_slider_c.value = snappedf(randf_range(-0.3, 0.3), 0.01)
			_slider_d.value = snappedf(randf_range(-0.3, 0.3), 0.01)
		9: # Tinkerbell Map: bounded quadratic coefficients
			_slider_a.value = snappedf(randf_range(0.3, 0.95), 0.01)
			_slider_b.value = snappedf(randf_range(-0.75, -0.35), 0.01)
			_slider_c.value = snappedf(randf_range(1.5, 2.2), 0.01)
			_slider_d.value = snappedf(randf_range(0.35, 0.75), 0.01)
		_:
			_slider_a.value = snappedf(randf_range(-2.6, 2.6), 0.01)
			_slider_b.value = snappedf(randf_range(-2.6, 2.6), 0.01)
			_slider_c.value = snappedf(randf_range(-2.6, 2.6), 0.01)
			_slider_d.value = snappedf(randf_range(-2.6, 2.6), 0.01)
	_clear_and_reseed(true)

func _on_canvas_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_inject_perturbation(event.position)
		_record_interaction()
	elif event is InputEventMouseMotion and (event.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0:
		_inject_perturbation(event.position)

func _inject_perturbation(local_pos: Vector2) -> void:
	var norm_x := ((local_pos.x / float(CANVAS_SIZE)) - 0.5) * 4.0
	var norm_y := ((local_pos.y / float(CANVAS_SIZE)) - 0.5) * 4.0
	_orb_x = clampf(norm_x, -3.0, 3.0)
	_orb_y = clampf(norm_y, -3.0, 3.0)

func _process(_delta: float) -> void:
	if not _is_exposing or _canvas_img == null:
		return

	var pal: Dictionary = PALETTE_DEFS[_palette_idx]
	var ink_a: Color = pal["ink_a"]
	var ink_b: Color = pal["ink_b"]
	var additive: bool = pal["additive"]
	var half := float(CANVAS_SIZE) * 0.5
	var base_scale := float(CANVAS_SIZE) * 0.21
	var angle_step := TAU / float(_folds)

	for i in range(POINTS_PER_FRAME):
		var nx := 0.0
		var ny := 0.0

		match _algo_idx:
			0: # De Jong Strange Attractor
				nx = sin(_a * _orb_y) - cos(_b * _orb_x)
				ny = sin(_c * _orb_x) - cos(_d * _orb_y)
			1: # Clifford Attractor
				nx = sin(_a * _orb_y) + _c * cos(_a * _orb_x)
				ny = sin(_b * _orb_x) + _d * cos(_b * _orb_y)
			2: # Stochastic IFS Botanical / Sumi Ink
				var r := randf()
				if r < 0.03:
					nx = 0.0
					ny = 0.16 * _orb_y
				elif r < 0.85:
					nx = 0.85 * _orb_x + (0.04 * _a) * _orb_y
					ny = (-0.04 * _b) * _orb_x + 0.85 * _orb_y + 1.4
				elif r < 0.92:
					nx = 0.20 * _orb_x - 0.26 * _orb_y
					ny = 0.23 * _orb_x + 0.22 * _orb_y + 1.4
				else:
					nx = -0.15 * _orb_x + 0.28 * _orb_y
					ny = 0.26 * _orb_x + 0.24 * _orb_y + 0.44
			3: # Gumowski-Mira Orbit
				var mu := clampf(_a * 0.35, -0.95, 0.95)
				var gx := mu * _orb_x + (2.0 * (1.0 - mu) * _orb_x * _orb_x) / (1.0 + _orb_x * _orb_x)
				nx = _orb_y + 0.008 * (1.0 - 0.05 * _orb_y * _orb_y) * _orb_y + gx
				var gnx := mu * nx + (2.0 * (1.0 - mu) * nx * nx) / (1.0 + nx * nx)
				ny = -_orb_x + gnx
			4: # Svensson Attractor (Interference Moiré)
				nx = _d * sin(_a * _orb_x) - sin(_b * _orb_y)
				ny = _c * cos(_a * _orb_x) + cos(_b * _orb_y)
			5: # Bedhead Attractor (Woven Textile Filaments)
				var safe_b := _b if absf(_b) > 0.05 else 0.05
				nx = sin(_orb_x * _orb_y / safe_b) * _orb_y + cos(_a * _orb_x - _orb_y)
				ny = _orb_x + sin(_orb_y) / safe_b
			6: # Hopalong Fractal (Crystalline Constellation)
				var sgn := -1.0 if _orb_x < 0.0 else 1.0
				nx = _orb_y - sgn * sqrt(absf(_b * _orb_x - _c))
				ny = _a - _orb_x
			7: # Sierpinski Chaos Game (Brutalist Polytope)
				var verts := clampi(3 + int(roundf(absf(_c))), 3, 7)
				var v_idx := randi() % verts
				var v_ang := (TAU * float(v_idx) / float(verts)) - PI * 0.5 + _b
				var vx := cos(v_ang) * 2.0
				var vy := sin(v_ang) * 2.0
				var ratio := clampf(absf(_a), 0.25, 0.85)
				# Optional swirl twist via _d
				var dx := vx - _orb_x
				var dy := vy - _orb_y
				var twist := _d * 0.25
				nx = _orb_x + ratio * (dx * cos(twist) - dy * sin(twist))
				ny = _orb_y + ratio * (dx * sin(twist) + dy * cos(twist))
			8: # Julia Set Dust (Inverse Iteration z <- +/- sqrt(z - c))
				var zx := _orb_x - _a
				var zy := _orb_y - _b
				var r_mag := sqrt(zx * zx + zy * zy)
				var theta_z := atan2(zy, zx) * 0.5
				if randf() < 0.5:
					theta_z += PI
				var root_r := sqrt(r_mag)
				nx = root_r * cos(theta_z) + _c * 0.05 * _orb_y
				ny = root_r * sin(theta_z) + _d * 0.05 * _orb_x
			9: # Tinkerbell Map (Calligraphic Ribbon Loops)
				nx = (_orb_x * _orb_x - _orb_y * _orb_y) + _a * _orb_x + _b * _orb_y
				ny = 2.0 * _orb_x * _orb_y + _c * _orb_x + _d * _orb_y

		# Guard against divergence
		if is_nan(nx) or is_inf(nx) or absf(nx) > 16.0 or absf(ny) > 16.0:
			nx = randf_range(-0.4, 0.4)
			ny = randf_range(-0.4, 0.4)

		_orb_x = nx
		_orb_y = ny

		# Map attractor coordinates into normalized canvas space
		var cx := _orb_x
		var cy := _orb_y
		var scale := base_scale

		match _algo_idx:
			2: # Botanical IFS vertical centering
				cy = _orb_y - 2.1
				scale = base_scale * 0.85
			3: # Gumowski-Mira wide orbit normalization
				cx *= 0.20
				cy *= 0.20
			4: # Svensson wide d-amplitude normalization
				scale = base_scale / maxf(1.0, absf(_d) * 0.42)
			6: # Hopalong wide coordinate spread
				cx *= 0.35
				cy *= 0.35
			8: # Julia Set unit-circle framing
				scale = base_scale * 1.35
			9: # Tinkerbell offset centering
				cx = _orb_x + 0.35
				cy = _orb_y + 0.25
				scale = base_scale * 1.45

		var vel := clampf(absf(nx - ny) * 0.35, 0.0, 1.0)
		var base_ink := ink_a.lerp(ink_b, vel)
		var alpha := clampf(base_ink.a * _exposure_gain, 0.02, 0.75)

		for f in range(_folds):
			var theta := angle_step * float(f)
			var rx := cx * cos(theta) - cy * sin(theta)
			var ry := cx * sin(theta) + cy * cos(theta)
			var px := int(half + rx * scale)
			var py := int(half + ry * scale)
			if px >= 0 and px < CANVAS_SIZE and py >= 0 and py < CANVAS_SIZE:
				var cur := _canvas_img.get_pixel(px, py)
				var out_col: Color
				if additive:
					out_col = Color(
						clampf(cur.r + base_ink.r * alpha, 0.0, 1.0),
						clampf(cur.g + base_ink.g * alpha, 0.0, 1.0),
						clampf(cur.b + base_ink.b * alpha, 0.0, 1.0),
						1.0
					)
				else:
					out_col = cur.lerp(Color(base_ink.r, base_ink.g, base_ink.b, 1.0), alpha)
				_canvas_img.set_pixel(px, py, out_col)

	_total_points_drawn += POINTS_PER_FRAME
	_canvas_tex.update(_canvas_img)

func _record_interaction() -> void:
	_interaction_count += 1
	_update_gate_ui()

func _update_gate_ui() -> void:
	if _completed_notified:
		_status_lbl.text = "Exhibited ✓"
		_status_lbl.add_theme_color_override("font_color", Color(0.45, 0.90, 0.55))
		_submit_btn.disabled = false
		_submit_btn.text = "Update Exhibition Work"
		return

	if _interaction_count >= _min_interactions:
		_status_lbl.text = "Studio exploration ready (%d/%d)" % [_interaction_count, _min_interactions]
		_status_lbl.add_theme_color_override("font_color", Color(0.45, 0.90, 0.55))
		_submit_btn.disabled = false
	else:
		_status_lbl.text = "Explore tools (%d/%d actions)" % [_interaction_count, _min_interactions]
		_status_lbl.add_theme_color_override("font_color", Color(0.85, 0.75, 0.45))
		_submit_btn.disabled = true

func _on_submit_exhibition() -> void:
	_completed_notified = true
	_update_gate_ui()
	_notify_completed(100.0)

func _on_export_png() -> void:
	if OS.has_feature("web"):
		var png_bytes := _canvas_img.save_png_to_buffer()
		var b64 := Marshalls.raw_to_base64(png_bytes)
		var js := """
		(function() {
			const link = document.createElement('a');
			link.href = 'data:image/png;base64,%s';
			link.download = 'fractal_art_study.png';
			document.body.appendChild(link);
			link.click();
			document.body.removeChild(link);
		})();
		""" % b64
		JavaScriptBridge.eval(js)
	else:
		_save_dialog.popup_centered_ratio(0.6)

# --- Web / SCORM & Desktop Reference Image Loader ---
func _load_external_image(path: String) -> void:
	if FileAccess.file_exists(path):
		var img := Image.load_from_file(path)
		if img != null and not img.is_empty():
			_ref_tex_rect.texture = ImageTexture.create_from_image(img)
			return

	if OS.has_feature("web") and not path.is_absolute_path():
		if _http_request == null:
			_http_request = HTTPRequest.new()
			add_child(_http_request)
			_http_request.request_completed.connect(_on_web_image_loaded)
		var url := path if path.begins_with("./") else "./" + path
		_http_request.request(url)

func _on_web_image_loaded(result: int, response_code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	if result != HTTPRequest.RESULT_SUCCESS or response_code != 200 or body.is_empty():
		return
	var img := Image.new()
	var err := img.load_png_from_buffer(body)
	if err != OK:
		err = img.load_jpg_from_buffer(body)
	if err != OK:
		err = img.load_webp_from_buffer(body)
	if err == OK and not img.is_empty() and is_instance_valid(_ref_tex_rect):
		_ref_tex_rect.texture = ImageTexture.create_from_image(img)
