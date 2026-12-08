########################################################################## 
 #  FractalArtSandboxEditor.gd                                                               # 
 ########################################################################## 
 #                         This file is part of:                          # 
 #                             Opencfa                                    # 
 #                        https://github.com/opencfa/opencfa              # 
 ########################################################################## 
 # Copyright (c) 2020-present OpenCFA contributors (see AUTHORS.md). # 
 # Copyright (c) 2020-2026 A.S.Sajith.                  # 
 # See license.md for details
  ########################################################################## 


class_name  FractalArtSandboxEditor
extends BaseEditorWidget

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

const PALETTES := [
	"Archival Sumi Ink (Warm Paper / Carbon Black)",
	"Gallery CRT Phosphor (Obsidian / Acid Lime)",
	"Riso Print Duo (Off-White / Vermilion & Indigo)",
	"Cyanotype Blueprint (Prussian Blue / Silver)",
	"Brutalist Monochrome (Raw Concrete / Pure White)"
]

var _ui_built: bool = false
var _pending_data: Dictionary = {}

var _title_edit: LineEdit
var _brief_edit: TextEdit
var _algo_option: OptionButton
var _palette_option: OptionButton
var _param_a_spin: SpinBox
var _param_b_spin: SpinBox
var _param_c_spin: SpinBox
var _param_d_spin: SpinBox
var _symmetry_spin: SpinBox
var _allow_algo_switch: CheckBox
var _allow_palette_switch: CheckBox
var _allow_param_sculpt: CheckBox
var _allow_symmetry_fold: CheckBox
var _min_strokes_spin: SpinBox
var _ref_image_path_edit: LineEdit
var _ref_browse_btn: Button
var _file_dialog: FileDialog

func _init() -> void:
	widget_type = "fractal_art_sandbox"

func _setup_widget() -> void:
	if _ui_built:
		return
	_ui_built = true

	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	mouse_filter = Control.MOUSE_FILTER_PASS
	var vbox = $VBox
	if is_instance_valid(vbox):
		vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		vbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
		vbox.mouse_filter = Control.MOUSE_FILTER_PASS
		vbox.add_theme_constant_override("separation", 10)

	vbox.add_child(_build_standard_header("Fractal Art Sandbox"))

	var desc := Label.new()
	desc.text = "Configure a generative attractor, IFS & complex-plane studio for contemporary new-media art practice."
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.add_theme_color_override("font_color", Color(0.75, 0.78, 0.82))
	vbox.add_child(desc)

	# --- Section 1: Curatorial Brief ---
	var brief_box := VBoxContainer.new()
	brief_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	brief_box.add_theme_constant_override("separation", 6)
	vbox.add_child(brief_box)

	var title_lbl := Label.new()
	title_lbl.text = "Exhibition / Studio Prompt Title"
	brief_box.add_child(title_lbl)

	_title_edit = LineEdit.new()
	_title_edit.custom_minimum_size = Vector2(0, 34)
	_title_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title_edit.editable = true
	_title_edit.focus_mode = Control.FOCUS_ALL
	_title_edit.mouse_filter = Control.MOUSE_FILTER_STOP
	_title_edit.placeholder_text = "e.g., Study IV: Emergent Turbulence in Strange Attractors"
	_title_edit.text = "Generative Study: Non-Linear Light & Ink"
	brief_box.add_child(_title_edit)

	var brief_lbl := Label.new()
	brief_lbl.text = "Curatorial Brief & Artistic Constraints"
	brief_box.add_child(brief_lbl)

	_brief_edit = TextEdit.new()
	_brief_edit.custom_minimum_size = Vector2(0, 90)
	_brief_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_brief_edit.editable = true
	_brief_edit.focus_mode = Control.FOCUS_ALL
	_brief_edit.mouse_filter = Control.MOUSE_FILTER_STOP
	_brief_edit.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	_brief_edit.text = "Explore how deterministic chaos produces organic, painterly textures. Compare strange attractors, iterated function systems, and inverse Julia filigree to compose an archival study suitable for gallery projection."
	brief_box.add_child(_brief_edit)

	# --- Optional Curatorial Reference Image ---
	var ref_hbox := HBoxContainer.new()
	ref_hbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ref_hbox.add_theme_constant_override("separation", 8)
	vbox.add_child(ref_hbox)

	var ref_lbl := Label.new()
	ref_lbl.text = "Reference Artwork (Optional):"
	ref_hbox.add_child(ref_lbl)

	_ref_image_path_edit = LineEdit.new()
	_ref_image_path_edit.custom_minimum_size = Vector2(0, 34)
	_ref_image_path_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_ref_image_path_edit.editable = true
	_ref_image_path_edit.focus_mode = Control.FOCUS_ALL
	_ref_image_path_edit.mouse_filter = Control.MOUSE_FILTER_STOP
	_ref_image_path_edit.placeholder_text = "Optional reference image path (bundled automatically)"
	ref_hbox.add_child(_ref_image_path_edit)

	_ref_browse_btn = Button.new()
	_ref_browse_btn.custom_minimum_size = Vector2(96, 34)
	_ref_browse_btn.text = "Browse..."
	_ref_browse_btn.pressed.connect(_on_browse_pressed)
	ref_hbox.add_child(_ref_browse_btn)

	# --- Section 2: Initial Generative Seed & Medium ---
	var medium_grid := GridContainer.new()
	medium_grid.columns = 2
	medium_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	medium_grid.add_theme_constant_override("h_separation", 12)
	medium_grid.add_theme_constant_override("v_separation", 8)
	vbox.add_child(medium_grid)

	var algo_lbl := Label.new()
	algo_lbl.text = "Base Fractal System:"
	medium_grid.add_child(algo_lbl)

	_algo_option = OptionButton.new()
	_algo_option.custom_minimum_size = Vector2(0, 34)
	_algo_option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for a in ALGORITHMS:
		_algo_option.add_item(a)
	medium_grid.add_child(_algo_option)

	var pal_lbl := Label.new()
	pal_lbl.text = "Gallery Material Palette:"
	medium_grid.add_child(pal_lbl)

	_palette_option = OptionButton.new()
	_palette_option.custom_minimum_size = Vector2(0, 34)
	_palette_option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for p in PALETTES:
		_palette_option.add_item(p)
	medium_grid.add_child(_palette_option)

	# --- Section 3: Seed Coefficients (a, b, c, d, Symmetry) ---
	var seed_lbl := Label.new()
	seed_lbl.text = "Initial Fractal Coefficients & Kaleidoscopic Symmetry"
	vbox.add_child(seed_lbl)

	var params_hbox := HBoxContainer.new()
	params_hbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	params_hbox.add_theme_constant_override("separation", 10)
	vbox.add_child(params_hbox)

	_param_a_spin = _create_param_spin(params_hbox, "a:", -3.0, 3.0, 0.01, -2.01)
	_param_b_spin = _create_param_spin(params_hbox, "b:", -3.0, 3.0, 0.01, -2.53)
	_param_c_spin = _create_param_spin(params_hbox, "c:", -3.0, 3.0, 0.01, 1.61)
	_param_d_spin = _create_param_spin(params_hbox, "d:", -3.0, 3.0, 0.01, -0.33)
	_symmetry_spin = _create_param_spin(params_hbox, "Folds:", 1.0, 12.0, 1.0, 1.0)

	# --- Section 4: Studio Permissions & Completion Gate ---
	var perms_lbl := Label.new()
	perms_lbl.text = "Learner Studio Tools & Completion Gate"
	vbox.add_child(perms_lbl)

	var perms_grid := GridContainer.new()
	perms_grid.columns = 2
	perms_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	perms_grid.add_theme_constant_override("h_separation", 16)
	perms_grid.add_theme_constant_override("v_separation", 6)
	vbox.add_child(perms_grid)

	_allow_algo_switch = CheckBox.new()
	_allow_algo_switch.text = "Allow switching fractal system"
	_allow_algo_switch.button_pressed = true
	perms_grid.add_child(_allow_algo_switch)

	_allow_palette_switch = CheckBox.new()
	_allow_palette_switch.text = "Allow changing gallery palette"
	_allow_palette_switch.button_pressed = true
	perms_grid.add_child(_allow_palette_switch)

	_allow_param_sculpt = CheckBox.new()
	_allow_param_sculpt.text = "Allow live coefficient sculpting (a/b/c/d)"
	_allow_param_sculpt.button_pressed = true
	perms_grid.add_child(_allow_param_sculpt)

	_allow_symmetry_fold = CheckBox.new()
	_allow_symmetry_fold.text = "Allow kaleidoscopic symmetry folds"
	_allow_symmetry_fold.button_pressed = true
	perms_grid.add_child(_allow_symmetry_fold)

	var gate_hbox := HBoxContainer.new()
	gate_hbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gate_hbox.add_theme_constant_override("separation", 8)
	vbox.add_child(gate_hbox)

	var gate_lbl := Label.new()
	gate_lbl.text = "Required experimentation actions before 'Submit to Exhibition' unlocks:"
	gate_hbox.add_child(gate_lbl)

	_min_strokes_spin = SpinBox.new()
	_min_strokes_spin.custom_minimum_size = Vector2(80, 32)
	_min_strokes_spin.min_value = 1
	_min_strokes_spin.max_value = 25
	_min_strokes_spin.step = 1
	_min_strokes_spin.value = 3
	_min_strokes_spin.editable = true
	gate_hbox.add_child(_min_strokes_spin)

	_file_dialog = FileDialog.new()
	_file_dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	_file_dialog.access = FileDialog.ACCESS_FILESYSTEM
	_file_dialog.filters = PackedStringArray(["*.png, *.jpg, *.jpeg, *.webp ; Image Files"])
	_file_dialog.file_selected.connect(func(p: String) -> void: _ref_image_path_edit.text = p)
	add_child(_file_dialog)

	if not _pending_data.is_empty():
		_apply_widget_data(_pending_data)
		_pending_data.clear()

func _create_param_spin(parent: Control, label_text: String, min_v: float, max_v: float, step_v: float, default_v: float) -> SpinBox:
	var box := HBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(box)

	var lbl := Label.new()
	lbl.text = label_text
	box.add_child(lbl)

	var spin := SpinBox.new()
	spin.custom_minimum_size = Vector2(72, 32)
	spin.min_value = min_v
	spin.max_value = max_v
	spin.step = step_v
	spin.value = default_v
	spin.editable = true
	spin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_child(spin)
	return spin
 
func _on_browse_pressed() -> void:
	_file_dialog.popup_centered_ratio(0.65)

func get_widget_data() -> Dictionary:
	if not _ui_built:
		return _pending_data.duplicate(true)
	return {
		"type": widget_type,
		"title": _title_edit.text.strip_edges(),
		"brief": _brief_edit.text.strip_edges(),
		"path": _ref_image_path_edit.text.strip_edges(),
		"algorithm_idx": _algo_option.selected,
		"palette_idx": _palette_option.selected,
		"param_a": _param_a_spin.value,
		"param_b": _param_b_spin.value,
		"param_c": _param_c_spin.value,
		"param_d": _param_d_spin.value,
		"symmetry_folds": int(_symmetry_spin.value),
		"allow_algo_switch": _allow_algo_switch.button_pressed,
		"allow_palette_switch": _allow_palette_switch.button_pressed,
		"allow_param_sculpt": _allow_param_sculpt.button_pressed,
		"allow_symmetry_fold": _allow_symmetry_fold.button_pressed,
		"min_interactions": int(_min_strokes_spin.value)
	}

func set_widget_data(data: Dictionary) -> void:
	if not _ui_built:
		_pending_data = data.duplicate(true)
		return
	_apply_widget_data(data)

func _apply_widget_data(data: Dictionary) -> void:
	_title_edit.text = str(data.get("title", "Generative Study: Non-Linear Light & Ink"))
	_brief_edit.text = str(data.get("brief", ""))
	_ref_image_path_edit.text = str(data.get("path", ""))
	_algo_option.selected = clampi(int(data.get("algorithm_idx", 0)), 0, ALGORITHMS.size() - 1)
	_palette_option.selected = clampi(int(data.get("palette_idx", 0)), 0, PALETTES.size() - 1)
	_param_a_spin.value = float(data.get("param_a", -2.01))
	_param_b_spin.value = float(data.get("param_b", -2.53))
	_param_c_spin.value = float(data.get("param_c", 1.61))
	_param_d_spin.value = float(data.get("param_d", -0.33))
	_symmetry_spin.value = float(data.get("symmetry_folds", 1))
	_allow_algo_switch.button_pressed = bool(data.get("allow_algo_switch", true))
	_allow_palette_switch.button_pressed = bool(data.get("allow_palette_switch", true))
	_allow_param_sculpt.button_pressed = bool(data.get("allow_param_sculpt", true))
	_allow_symmetry_fold.button_pressed = bool(data.get("allow_symmetry_fold", true))
	_min_strokes_spin.value = int(data.get("min_interactions", 3))

func package_assets(data: Dictionary, asset_map: Dictionary) -> void:
	var local_path := str(data.get("path", "")).strip_edges()
	if local_path.is_empty():
		return
	if asset_map.has(local_path):
		data["path"] = asset_map[local_path]
	elif FileAccess.file_exists(local_path):
		var ext := local_path.get_extension().to_lower()
		if ext.is_empty():
			ext = "png"
		var bundled := "assets/media_%d.%s" % [asset_map.size(), ext]
		asset_map[local_path] = bundled
		data["path"] = bundled
