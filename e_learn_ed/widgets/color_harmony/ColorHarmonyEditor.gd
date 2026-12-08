extends BaseEditorWidget

var allow_student_upload_check: CheckBox
var mode_select: OptionButton
var prompt_input: LineEdit

# Palette Controls
var palette_box: VBoxContainer
var harmony_select: OptionButton
var base_color_picker: ColorPickerButton
var lock_rule_check: CheckBox

# Value & Artwork Controls
var value_box: VBoxContainer
var default_steps_select: OptionButton
var image_path_label: Label
var preview_tex: TextureRect
var file_dialog: FileDialog
var _image_path: String = ""

const HARMONY_RULES := [
	["complementary", "Complementary (2 Colors)"],
	["split_complementary", "Split-Complementary (3 Colors)"],
	["triadic", "Triadic (3 Colors)"],
	["analogous", "Analogous (3 Colors)"],
	["tetradic", "Tetradic / Square (4 Colors)"]
]

func _setup_widget() -> void:
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 8)
	add_child(vbox)

	vbox.add_child(_build_standard_header("Color Harmony & Value Study Sandbox"))

	# Mode Switcher + Prompt
	var top_row := HBoxContainer.new()
	top_row.add_theme_constant_override("separation", 10)

	mode_select = OptionButton.new()
	mode_select.add_item("Mode: Color Harmony Wheel Only", 0)
	mode_select.add_item("Mode: Artwork Tonal Value Study", 1)
	mode_select.add_item("Mode: Harmony Color-to-Value Mapping", 2)
	mode_select.selected = 2
	mode_select.item_selected.connect(_on_mode_changed)
	top_row.add_child(mode_select)

	prompt_input = LineEdit.new()
	prompt_input.placeholder_text = "Studio prompt (e.g. Map a split-complementary palette onto the painting's tonal values)..."
	prompt_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_row.add_child(prompt_input)
	vbox.add_child(top_row)

	# --- Sub-panel A: Color Harmony Wheel Settings ---
	palette_box = VBoxContainer.new()
	palette_box.add_theme_constant_override("separation", 8)
	vbox.add_child(palette_box)

	var pal_row := HBoxContainer.new()
	pal_row.add_theme_constant_override("separation", 12)
	palette_box.add_child(pal_row)

	var rule_lbl := Label.new()
	rule_lbl.text = "Initial Harmony Rule:"
	pal_row.add_child(rule_lbl)

	harmony_select = OptionButton.new()
	for i in range(HARMONY_RULES.size()):
		harmony_select.add_item(HARMONY_RULES[i][1], i)
		harmony_select.set_item_metadata(i, HARMONY_RULES[i][0])
	pal_row.add_child(harmony_select)

	var col_lbl := Label.new()
	col_lbl.text = "Starting Key Color:"
	pal_row.add_child(col_lbl)

	base_color_picker = ColorPickerButton.new()
	base_color_picker.custom_minimum_size = Vector2(70, 28)
	base_color_picker.edit_alpha = false
	base_color_picker.color = Color("#0284c7")
	pal_row.add_child(base_color_picker)

	lock_rule_check = CheckBox.new()
	lock_rule_check.text = "Lock harmony rule"
	pal_row.add_child(lock_rule_check)

	# --- Sub-panel B: Artwork Tonal Value Study Settings ---
	value_box = VBoxContainer.new()
	value_box.add_theme_constant_override("separation", 8)
	vbox.add_child(value_box)

	var val_toolbar := HBoxContainer.new()
	val_toolbar.add_theme_constant_override("separation", 10)
	value_box.add_child(val_toolbar)

	var btn_browse := Button.new()
	btn_browse.text = "Browse Reference Artwork..."
	btn_browse.pressed.connect(func(): file_dialog.popup_centered(Vector2i(650, 420)))
	val_toolbar.add_child(btn_browse)

	default_steps_select = OptionButton.new()
	default_steps_select.add_item("Initial Filter: Full Color", 0)
	default_steps_select.add_item("Initial Filter: Full Grayscale", 1)
	default_steps_select.add_item("Initial Filter: 2-Value Notan", 2)
	default_steps_select.add_item("Initial Filter: 3-Value Massing", 3)
	default_steps_select.add_item("Initial Filter: 5-Value Study", 5)
	default_steps_select.selected = 3
	val_toolbar.add_child(default_steps_select)

	image_path_label = Label.new()
	image_path_label.text = "No reference image selected"
	image_path_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	val_toolbar.add_child(image_path_label)

	preview_tex = TextureRect.new()
	preview_tex.custom_minimum_size = Vector2(0, 170)
	preview_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	preview_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	value_box.add_child(preview_tex)
	
	##############################################
	allow_student_upload_check = CheckBox.new()
	allow_student_upload_check.text = "Allow learner to load their own artwork at runtime"
	allow_student_upload_check.button_pressed = true
	value_box.add_child(allow_student_upload_check)
	##############################################
	
	file_dialog = FileDialog.new()
	file_dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	file_dialog.access = FileDialog.ACCESS_FILESYSTEM
	file_dialog.filters = PackedStringArray(["*.png, *.jpg, *.jpeg, *.webp ; Image Files"])
	file_dialog.file_selected.connect(_load_image)
	add_child(file_dialog)

func _on_mode_changed(idx: int) -> void:
	palette_box.visible = (idx == 0 or idx == 2)
	value_box.visible = (idx == 1 or idx == 2)

func _load_image(path: String) -> void:
	_image_path = path
	image_path_label.text = path.get_file()
	if path != "" and FileAccess.file_exists(path):
		var img := Image.load_from_file(path)
		if img:
			preview_tex.texture = ImageTexture.create_from_image(img)

func get_widget_data() -> Dictionary:
	var mode_id := "harmony_value"
	if mode_select.selected == 0:
		mode_id = "palette"
	elif mode_select.selected == 1:
		mode_id = "value_study"

	var rule_id := str(harmony_select.get_selected_metadata())
	return {
		"type": widget_type,
		"mode": mode_id,
		"prompt": prompt_input.text.strip_edges(),
		"harmony_rule": rule_id,
		"base_color": "#" + base_color_picker.color.to_html(false),
		"lock_rule": lock_rule_check.button_pressed,
		"path": _image_path if mode_select.selected != 0 else "",
		"allow_student_upload": allow_student_upload_check.button_pressed,
		"initial_steps": default_steps_select.get_selected_id()
	}

func set_widget_data(data: Dictionary) -> void:
	allow_student_upload_check.button_pressed = data.get("allow_student_upload", true)
	prompt_input.text = data.get("prompt", "")
	var m: String = data.get("mode", "harmony_value")
	if m == "palette":
		mode_select.selected = 0
	elif m == "value_study":
		mode_select.selected = 1
	else:
		mode_select.selected = 2
	_on_mode_changed(mode_select.selected)

	var target_rule: String = data.get("harmony_rule", "complementary")
	for i in range(harmony_select.item_count):
		if str(harmony_select.get_item_metadata(i)) == target_rule:
			harmony_select.select(i)
			break

	base_color_picker.color = Color(data.get("base_color", "#0284c7"))
	lock_rule_check.button_pressed = data.get("lock_rule", false)

	var steps_id := int(data.get("initial_steps", 3))
	for i in range(default_steps_select.item_count):
		if default_steps_select.get_item_id(i) == steps_id:
			default_steps_select.select(i)
			break

	var path: String = data.get("path", "")
	if path != "":
		_load_image(path)

func package_assets(data: Dictionary, asset_map: Dictionary) -> void:
	var source_path: String = data.get("path", "")
	if source_path == "" or not FileAccess.file_exists(source_path):
		return
	if not asset_map.has(source_path):
		var ext := source_path.get_extension()
		asset_map[source_path] = "assets/media_%d.%s" % [asset_map.size(), ext]
	data["path"] = asset_map[source_path]


#extends BaseEditorWidget
#
#var mode_select: OptionButton
#var prompt_input: LineEdit
#
## Palette Mode Controls
#var palette_box: VBoxContainer
#var harmony_select: OptionButton
#var base_color_picker: ColorPickerButton
#var lock_rule_check: CheckBox
#
## Value Study Mode Controls
#var value_box: VBoxContainer
#var default_steps_select: OptionButton
#var image_path_label: Label
#var preview_tex: TextureRect
#var file_dialog: FileDialog
#var _image_path: String = ""
#
#const HARMONY_RULES := [
	#["complementary", "Complementary (2 Colors)"],
	#["split_complementary", "Split-Complementary (3 Colors)"],
	#["triadic", "Triadic (3 Colors)"],
	#["analogous", "Analogous (3 Colors)"],
	#["tetradic", "Tetradic / Square (4 Colors)"]
#]
#
#func _setup_widget() -> void:
	#var vbox := VBoxContainer.new()
	#vbox.add_theme_constant_override("separation", 8)
	#add_child(vbox)
#
	#vbox.add_child(_build_standard_header("Color Harmony & Value Study Sandbox"))
#
	## Mode Switcher + Prompt
	#var top_row := HBoxContainer.new()
	#top_row.add_theme_constant_override("separation", 10)
#
	#mode_select = OptionButton.new()
	#mode_select.add_item("Mode: Color Harmony Wheel", 0)
	#mode_select.add_item("Mode: Artwork Tonal Value Study", 1)
	#mode_select.item_selected.connect(_on_mode_changed)
	#top_row.add_child(mode_select)
#
	#prompt_input = LineEdit.new()
	#prompt_input.placeholder_text = "Studio instruction / prompt (e.g. Explore triadic color balance or inspect 3-value massing)..."
	#prompt_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	#top_row.add_child(prompt_input)
	#vbox.add_child(top_row)
#
	## --- Sub-panel A: Color Harmony Wheel Settings ---
	#palette_box = VBoxContainer.new()
	#palette_box.add_theme_constant_override("separation", 8)
	#vbox.add_child(palette_box)
#
	#var pal_row := HBoxContainer.new()
	#pal_row.add_theme_constant_override("separation", 12)
	#palette_box.add_child(pal_row)
#
	#var rule_lbl := Label.new()
	#rule_lbl.text = "Initial Harmony Rule:"
	#pal_row.add_child(rule_lbl)
#
	#harmony_select = OptionButton.new()
	#for i in range(HARMONY_RULES.size()):
		#harmony_select.add_item(HARMONY_RULES[i][1], i)
		#harmony_select.set_item_metadata(i, HARMONY_RULES[i][0])
	#pal_row.add_child(harmony_select)
#
	#var col_lbl := Label.new()
	#col_lbl.text = "Starting Key Color:"
	#pal_row.add_child(col_lbl)
#
	#base_color_picker = ColorPickerButton.new()
	#base_color_picker.custom_minimum_size = Vector2(70, 28)
	#base_color_picker.edit_alpha = false
	#base_color_picker.color = Color("#0284c7")
	#pal_row.add_child(base_color_picker)
#
	#lock_rule_check = CheckBox.new()
	#lock_rule_check.text = "Lock harmony rule (focused exercise)"
	#pal_row.add_child(lock_rule_check)
#
	## --- Sub-panel B: Artwork Tonal Value Study Settings ---
	#value_box = VBoxContainer.new()
	#value_box.add_theme_constant_override("separation", 8)
	#value_box.visible = false
	#vbox.add_child(value_box)
#
	#var val_toolbar := HBoxContainer.new()
	#val_toolbar.add_theme_constant_override("separation", 10)
	#value_box.add_child(val_toolbar)
#
	#var btn_browse := Button.new()
	#btn_browse.text = "Browse Reference Artwork..."
	#btn_browse.pressed.connect(func(): file_dialog.popup_centered(Vector2i(650, 420)))
	#val_toolbar.add_child(btn_browse)
#
	#default_steps_select = OptionButton.new()
	#default_steps_select.add_item("Initial Filter: Full Color", 0)
	#default_steps_select.add_item("Initial Filter: Full Grayscale", 1)
	#default_steps_select.add_item("Initial Filter: 2-Value Notan", 2)
	#default_steps_select.add_item("Initial Filter: 3-Value Posterize", 3)
	#default_steps_select.add_item("Initial Filter: 5-Value Posterize", 5)
	#default_steps_select.selected = 3
	#val_toolbar.add_child(default_steps_select)
#
	#image_path_label = Label.new()
	#image_path_label.text = "No reference image selected"
	#image_path_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	#val_toolbar.add_child(image_path_label)
#
	#preview_tex = TextureRect.new()
	#preview_tex.custom_minimum_size = Vector2(0, 170)
	#preview_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	#preview_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	#value_box.add_child(preview_tex)
#
	#file_dialog = FileDialog.new()
	#file_dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	#file_dialog.access = FileDialog.ACCESS_FILESYSTEM
	#file_dialog.filters = PackedStringArray(["*.png, *.jpg, *.jpeg, *.webp ; Image Files"])
	#file_dialog.file_selected.connect(_load_image)
	#add_child(file_dialog)
#
#func _on_mode_changed(idx: int) -> void:
	#palette_box.visible = (idx == 0)
	#value_box.visible = (idx == 1)
#
#func _load_image(path: String) -> void:
	#_image_path = path
	#image_path_label.text = path.get_file()
	#if path != "" and FileAccess.file_exists(path):
		#var img := Image.load_from_file(path)
		#if img:
			#preview_tex.texture = ImageTexture.create_from_image(img)
#
#func get_widget_data() -> Dictionary:
	#var is_value_mode := (mode_select.selected == 1)
	#var rule_id := str(harmony_select.get_selected_metadata())
	#return {
		#"type": widget_type,
		#"mode": "value_study" if is_value_mode else "palette",
		#"prompt": prompt_input.text.strip_edges(),
		#"harmony_rule": rule_id,
		#"base_color": "#" + base_color_picker.color.to_html(false),
		#"lock_rule": lock_rule_check.button_pressed,
		#"path": _image_path if is_value_mode else "",
		#"initial_steps": default_steps_select.get_selected_id()
	#}
#
#func set_widget_data(data: Dictionary) -> void:
	#prompt_input.text = data.get("prompt", "")
	#var is_value = (data.get("mode", "palette") == "value_study")
	#mode_select.selected = 1 if is_value else 0
	#_on_mode_changed(mode_select.selected)
#
	#var target_rule: String = data.get("harmony_rule", "complementary")
	#for i in range(harmony_select.item_count):
		#if str(harmony_select.get_item_metadata(i)) == target_rule:
			#harmony_select.select(i)
			#break
#
	#base_color_picker.color = Color(data.get("base_color", "#0284c7"))
	#lock_rule_check.button_pressed = data.get("lock_rule", false)
#
	#var steps_id := int(data.get("initial_steps", 3))
	#for i in range(default_steps_select.item_count):
		#if default_steps_select.get_item_id(i) == steps_id:
			#default_steps_select.select(i)
			#break
#
	#var path: String = data.get("path", "")
	#if path != "":
		#_load_image(path)
#
#func package_assets(data: Dictionary, asset_map: Dictionary) -> void:
	#var source_path: String = data.get("path", "")
	#if source_path == "" or not FileAccess.file_exists(source_path):
		#return
	#if not asset_map.has(source_path):
		#var ext := source_path.get_extension()
		#asset_map[source_path] = "assets/media_%d.%s" % [asset_map.size(), ext]
	#data["path"] = asset_map[source_path]
