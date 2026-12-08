########################################################################## 
 #  PlayerMain.gd                                                              # 
 ########################################################################## 
 #                         This file is part of:                          # 
 #                             Opencfa                                    # 
 #                        https://github.com/opencfa/opencfa              # 
 ########################################################################## 
 # Copyright (c) 2020-present OpenCFA contributors (see AUTHORS.md). # 
 # Copyright (c) 2020-2026 A.S.Sajith.                  # 
 # See license.md for details
  ########################################################################## 


extends Control
var _full_screen: bool
var theme_dialog: Window
var active_page: Dictionary = {}

var course_title_label: Label
var nav_tree: Tree
var content_container: VBoxContainer
var btn_prev: Button
var btn_next: Button
var page_counter_label: Label
var open_zip_btn: Button
var reset_progress_btn: Button
var open_zip_dialog: FileDialog

var _course_data: Dictionary = {}
var _flat_pages: Array[Dictionary] = []
var _page_to_tree_item: Dictionary = {}
var _current_page_idx: int = 0

var _page_id_to_index: Dictionary = {}
var _pending_required_blocks: Dictionary = {} # block_key -> true
var _gate_status_label: Label # Add this Label to PlayerMain's footer_hbox next to btn_next

var _bg_rect: ColorRect
var _header_panel: PanelContainer
var _header_sb: StyleBoxFlat
var _active_theme_data: Dictionary = {}

var course_data: Dictionary = {
	"title": "Untitled Course",
	"theme": CourseThemeManager.get_default_theme_data(),
	"pages": [
		{
			"page_id": "page_intro",
			"title": "1. Introduction",
			"blocks": [],
			"children": []
		}
	]
}
func _ready() -> void:
	_build_player_ui()

	# If running standalone on Web (e.g., inside an LMS SCORM iframe), auto-fetch ./course.json
	if OS.has_feature("web"):
		open_zip_btn.visible = false
		var http := HTTPRequest.new()
		add_child(http)
		http.request_completed.connect(_on_web_manifest_loaded)
		http.request("./course.json")

func _build_player_ui() -> void:
	var bg := ColorRect.new()
	bg.color = Color("#f4f5f7")
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var root_vbox := VBoxContainer.new()
	root_vbox.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(root_vbox)

	# Header Bar
	var header_panel := PanelContainer.new()
	var header_sb := StyleBoxFlat.new()
	header_sb.bg_color = Color("#1e293b")
	header_sb.content_margin_left = 16
	header_sb.content_margin_right = 16
	header_sb.content_margin_top = 10
	header_sb.content_margin_bottom = 10
	header_panel.add_theme_stylebox_override("panel", header_sb)
	root_vbox.add_child(header_panel)

	var header_hbox := HBoxContainer.new()
	header_panel.add_child(header_hbox)

	course_title_label = Label.new()
	course_title_label.text = "openCFA eLearning Player"
	course_title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	course_title_label.add_theme_font_size_override("font_size", 18)
	course_title_label.add_theme_color_override("font_color", Color.WHITE)
	header_hbox.add_child(course_title_label)

	var btn_fullscreen := CheckButton.new()
	btn_fullscreen.text = "fullscreen"
	btn_fullscreen.pressed.connect(func():
		if _full_screen == false:
			
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
			_full_screen = true
		else:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_MAXIMIZED)
			_full_screen = false
		)
	header_hbox.add_child(btn_fullscreen)
	

	open_zip_btn = Button.new()
	open_zip_btn.text = "Open Course (.zip)"
	open_zip_btn.pressed.connect(func(): open_zip_dialog.popup_centered(Vector2i(700, 450)))
	header_hbox.add_child(open_zip_btn)

############################################################
	reset_progress_btn = Button.new()
	reset_progress_btn.text =  "Reset progress"
	reset_progress_btn.pressed.connect(func():ScormBridge.reset_progress();_show_page_by_index(0))
	header_hbox.add_child(reset_progress_btn)
	
	var btn_theme := Button.new()
	btn_theme.text = "🎨 Theme"
	btn_theme.pressed.connect(_open_theme_settings_dialog)
	header_hbox.add_child(btn_theme)
	
############################################################
	# Body Split: Navigation Tree + Readable Content Column
	var split := HSplitContainer.new()
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_vbox.add_child(split)

	var nav_panel := PanelContainer.new()
	nav_panel.custom_minimum_size = Vector2(240, 0)
	split.add_child(nav_panel)

	nav_tree = Tree.new()
	nav_tree.hide_root = true
	nav_tree.select_mode = Tree.SELECT_SINGLE
	nav_tree.item_selected.connect(_on_nav_tree_selected)
	nav_panel.add_child(nav_tree)

	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	split.add_child(scroll)

	var center := CenterContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.add_child(center)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 32)
	margin.add_theme_constant_override("margin_right", 32)
	margin.add_theme_constant_override("margin_top", 28)
	margin.add_theme_constant_override("margin_bottom", 28)
	center.add_child(margin)

	content_container = VBoxContainer.new()
	content_container.custom_minimum_size = Vector2(760, 0)
	#content_container.custom_minimum_size =DisplayServer.get_display_safe_area().size
	content_container.add_theme_constant_override("separation", 24)
	margin.add_child(content_container)

	# Footer Navigation Bar
	var footer_panel := PanelContainer.new()
	root_vbox.add_child(footer_panel)

	var footer_hbox := HBoxContainer.new()
	footer_hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	footer_hbox.add_theme_constant_override("separation", 20)
	footer_panel.add_child(footer_hbox)

	btn_prev = Button.new()
	btn_prev.text = "← Previous"
	btn_prev.pressed.connect(func(): _show_page_by_index(_current_page_idx - 1))
	footer_hbox.add_child(btn_prev)

	page_counter_label = Label.new()
	page_counter_label.text = "Page 0 of 0"
	footer_hbox.add_child(page_counter_label)

	btn_next = Button.new()
	btn_next.text = "Next →"
	btn_next.pressed.connect(func(): _show_page_by_index(_current_page_idx + 1))
	footer_hbox.add_child(btn_next)

	open_zip_dialog = FileDialog.new()
	open_zip_dialog.set_use_native_dialog(true)
	open_zip_dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	open_zip_dialog.access = FileDialog.ACCESS_FILESYSTEM
	open_zip_dialog.filters = PackedStringArray(["*.zip ; Course Bundle Archive"])
	open_zip_dialog.file_selected.connect(load_course_bundle)
	
	
	#_bg_rect = bg
	_header_panel = header_panel
	_header_sb = header_sb
	add_child(open_zip_dialog)

func _on_web_manifest_loaded(_result: int, response_code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	if response_code == 200:
		var parsed = JSON.parse_string(body.get_string_from_utf8())
		if typeof(parsed) == TYPE_DICTIONARY:
			load_course_dictionary(parsed)
			
func apply_course_theme(theme_data: Dictionary) -> void:
	_active_theme_data = theme_data if not theme_data.is_empty() else CourseThemeManager.get_default_theme_data()

	# 1. Apply global Godot Theme to PlayerMain (propagates to all child widgets)
	self.theme = CourseThemeManager.build_godot_theme(_active_theme_data)

	# 2. Update Player Chrome (Background & Header Bar)
	if _bg_rect:
		_bg_rect.color = Color(_active_theme_data.get("bg_color", "#f4f5f7"))
	if _header_sb and _header_panel:
		_header_sb.bg_color = Color(_active_theme_data.get("header_color", "#1e293b"))
		_header_panel.add_theme_stylebox_override("panel", _header_sb)
	if course_title_label:
		course_title_label.add_theme_color_override(
			"font_color",
			Color(_active_theme_data.get("header_text_color", "#ffffff"))
		)
		
		
func load_course_bundle(zip_path: String) -> void:
	var loaded := CoursePackager.load_course_bundle(zip_path, "player_session")
	if loaded.is_empty():
		push_error("Could not open course bundle: " + zip_path)
		return
	load_course_dictionary(loaded["course_data"])

#func load_course_dictionary(data: Dictionary) -> void:
	#_course_data = data
	#course_title_label.text = _course_data.get("title", "Course")
	#_flat_pages.clear()
	#_page_to_tree_item.clear()
#
	#nav_tree.clear()
	#var root := nav_tree.create_item()
	#_build_nav_tree_recursive(root, _course_data.get("pages", []))
#
	#if not _flat_pages.is_empty():
		#_show_page_by_index(0)
#func load_course_dictionary(data: Dictionary) -> void:
	#_course_data = data
	#course_title_label.text = _course_data.get("title", "Course")
	#_flat_pages.clear()
	#_page_to_tree_item.clear()
#
	#nav_tree.clear()
	#var root := nav_tree.create_item()
	#_build_nav_tree_recursive(root, _course_data.get("pages", []))
#
	#if not _flat_pages.is_empty():
		#var resume_idx := clampi(ScormBridge.get_bookmarked_page(), 0, _flat_pages.size() - 1)
		#_show_page_by_index(resume_idx)
func load_course_dictionary(data: Dictionary) -> void:
	
	_course_data = data
	
	apply_course_theme(_course_data.get("theme", {}))
	
	course_title_label.text = _course_data.get("title", "Course")
	_flat_pages.clear()
	_page_to_tree_item.clear()
	_page_id_to_index.clear()

	nav_tree.clear()
	var root := nav_tree.create_item()
	_build_nav_tree_recursive(root, _course_data.get("pages", []))

	if not _flat_pages.is_empty():
		var resume_idx := clampi(ScormBridge.get_bookmarked_page(), 0, _flat_pages.size() - 1)
		_show_page_by_index(resume_idx)
		
#func _build_nav_tree_recursive(parent_item: TreeItem, pages: Array) -> void:
	#for page: Dictionary in pages:
		#var idx := _flat_pages.size()
		#_flat_pages.append(page)
#
		#var item := nav_tree.create_item(parent_item)
		#item.set_text(0, page.get("title", "Page %d" % (idx + 1)))
		#item.set_metadata(0, idx)
		#_page_to_tree_item[idx] = item
#
		#_build_nav_tree_recursive(item, page.get("children", []))
func _build_nav_tree_recursive(parent_item: TreeItem, pages: Array) -> void:
	for page: Dictionary in pages:
		var idx := _flat_pages.size()
		_flat_pages.append(page)
		var pid: String = page.get("page_id", "")
		if pid != "":
			_page_id_to_index[pid] = idx

		var item := nav_tree.create_item(parent_item)
		item.set_text(0, page.get("title", "Page %d" % (idx + 1)))
		item.set_metadata(0, idx)
		_page_to_tree_item[idx] = item

		_build_nav_tree_recursive(item, page.get("children", []))
		
func _on_nav_tree_selected() -> void:
	var selected := nav_tree.get_selected()
	if selected:
		var idx = selected.get_metadata(0)
		if typeof(idx) == TYPE_INT and idx != _current_page_idx:
			_show_page_by_index(idx)

#func _show_page_by_index(idx: int) -> void:
	#if idx < 0 or idx >= _flat_pages.size():
		#return
#
	#_current_page_idx = idx
	#if _page_to_tree_item.has(idx):
		#_page_to_tree_item[idx].select(0)
#
	#btn_prev.disabled = (idx == 0)
	#btn_next.disabled = (idx == _flat_pages.size() - 1)
	#page_counter_label.text = "Page %d of %d" % [idx + 1, _flat_pages.size()]
#
	## Report SCORM completion when learner reaches the final page
	#if idx == _flat_pages.size() - 1:
		#ScormBridge.mark_completed()
#
	#for child in content_container.get_children():
		#child.queue_free()
#
	#var page: Dictionary = _flat_pages[idx]
	#var page_heading := Label.new()
	#page_heading.text = page.get("title", "")
	#page_heading.add_theme_font_size_override("font_size", 24)
	#page_heading.add_theme_color_override("font_color", Color("#0f172a"))
	#content_container.add_child(page_heading)
#
	#for block_data: Dictionary in page.get("blocks", []):
		#_build_block(block_data)
#func _show_page_by_index(idx: int) -> void:
	#if idx < 0 or idx >= _flat_pages.size():
		#return
#
	#_current_page_idx = idx
	#ScormBridge.save_bookmark_and_state(idx)
#
	#if _page_to_tree_item.has(idx):
		#_page_to_tree_item[idx].select(0)
#
	#btn_prev.disabled = (idx == 0)
	#btn_next.disabled = (idx == _flat_pages.size() - 1)
	#page_counter_label.text = "Page %d of %d" % [idx + 1, _flat_pages.size()]
#
	#if idx == _flat_pages.size() - 1:
		#ScormBridge.mark_completed()
#
	#for child in content_container.get_children():
		#child.queue_free()
#
	#var page: Dictionary = _flat_pages[idx]
	#var page_heading := Label.new()
	#page_heading.text = page.get("title", "")
	#page_heading.add_theme_font_size_override("font_size", 24)
	#page_heading.add_theme_color_override("font_color", Color("#0f172a"))
	#content_container.add_child(page_heading)
#
	#var blocks: Array = page.get("blocks", [])
	#for block_idx in range(blocks.size()):
		#var block_data: Dictionary = blocks[block_idx].duplicate()
		#block_data["_block_key"] = "%d_%d" % [idx, block_idx]
		#_build_block(block_data)
func _show_page_by_index(idx: int) -> void:
	if idx < 0 or idx >= _flat_pages.size():
		return

	_current_page_idx = idx
	_pending_required_blocks.clear()
	ScormBridge.save_bookmark_and_state(idx)

	if _page_to_tree_item.has(idx):
		_page_to_tree_item[idx].select(0)

	btn_prev.disabled = (idx == 0)
	page_counter_label.text = "Page %d of %d" % [idx + 1, _flat_pages.size()]

	if idx == _flat_pages.size() - 1:
		ScormBridge.mark_completed()

	for child in content_container.get_children():
		child.queue_free()

	var page: Dictionary = _flat_pages[idx]
	var page_heading := Label.new()
	page_heading.text = page.get("title", "")
	page_heading.add_theme_font_size_override("font_size", 24)
	page_heading.add_theme_color_override("font_color", Color("#0f172a"))
	content_container.add_child(page_heading)

	var blocks: Array = page.get("blocks", [])
	for block_idx in range(blocks.size()):
		var b_key := "%d_%d" % [idx, block_idx]
		var block_data: Dictionary = blocks[block_idx].duplicate()
		block_data["_block_key"] = b_key

		# Register gating requirement if not already completed in SCORM suspend_data
		if block_data.get("required", false) and not ScormBridge.is_block_completed(b_key):
			_pending_required_blocks[b_key] = true
			
		_active_theme_data.get("heading_color", "#0f172a")
		var scale := float(_active_theme_data.get("font_scale", 1.0))
		page_heading.add_theme_font_size_override("font_size", int(round(24.0 * scale)))
		page_heading.add_theme_color_override("font_color", Color(_active_theme_data.get("heading_color", "#0f172a")))
		
		_build_block(block_data)

	_refresh_next_button_gating()

func _refresh_next_button_gating() -> void:
	var is_last_page := (_current_page_idx >= _flat_pages.size() - 1)
	var is_gated := not _pending_required_blocks.is_empty()

	btn_next.disabled = is_last_page or is_gated
	if _gate_status_label:
		if is_gated:
			_gate_status_label.text = "Complete %d required item(s) to continue" % _pending_required_blocks.size()
		else:
			_gate_status_label.text = ""
				
func show_page_by_id(target_page_id: String) -> void:
	if _page_id_to_index.has(target_page_id):
		_show_page_by_index(_page_id_to_index[target_page_id])
	else:
		push_warning("Branch target page_id not found: " + target_page_id)
		
func _build_block(data: Dictionary) -> void:
	var def := WidgetRegistry.get_definition(data.get("type", ""))
	if not def or not def.player_scene:
		return

	var block_node := def.player_scene.instantiate() as BasePlayerBlock
	block_node.block_key = data.get("_block_key", "")
	block_node.block_completed.connect(_on_block_completed)
	block_node.request_jump_to_page.connect(show_page_by_id)
	content_container.add_child(block_node)
	block_node.setup(data)
	
func _on_block_completed(completed_key: String) -> void:
	if _pending_required_blocks.has(completed_key):
		_pending_required_blocks.erase(completed_key)
		_refresh_next_button_gating()			


func _open_theme_settings_dialog() -> void:
	if theme_dialog and is_instance_valid(theme_dialog):
		theme_dialog.queue_free()

	if not course_data.has("theme"):
		course_data["theme"] = CourseThemeManager.get_default_theme_data()
	var theme_cfg: Dictionary = course_data["theme"]

	theme_dialog = Window.new()
	theme_dialog.title = "Course Theme & Styling"
	theme_dialog.size = Vector2i(440, 420)
	theme_dialog.close_requested.connect(func(): theme_dialog.queue_free())
	add_child(theme_dialog)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 18)
	margin.add_theme_constant_override("margin_right", 18)
	margin.add_theme_constant_override("margin_top", 16)
	margin.add_theme_constant_override("margin_bottom", 16)
	theme_dialog.add_child(margin)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	margin.add_child(vbox)

	# Preset Dropdown
	var preset_row := HBoxContainer.new()
	var preset_lbl := Label.new()
	preset_lbl.text = "Style Preset:"
	preset_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	preset_row.add_child(preset_lbl)

	var preset_opt := OptionButton.new()
	preset_opt.custom_minimum_size = Vector2(220, 0)
	var keys := CourseThemeManager.PRESETS.keys()
	var selected_idx := 0
	for i in range(keys.size()):
		var pid: String = keys[i]
		preset_opt.add_item(CourseThemeManager.PRESETS[pid]["name"], i)
		preset_opt.set_item_metadata(i, pid)
		if pid == theme_cfg.get("preset_id", "light_academic"):
			selected_idx = i
	preset_opt.select(selected_idx)
	preset_row.add_child(preset_opt)
	vbox.add_child(preset_row)

	# Color Pickers
	var color_fields := [
		["bg_color", "Page Background"],
		["surface_color", "Card / Panel Surface"],
		["header_color", "Top Header Bar"],
		["text_color", "Body Text"],
		["accent_color", "Accent & Buttons"]
	]
	var pickers: Dictionary = {}
	for field in color_fields:
		var key: String = field[0]
		var row := HBoxContainer.new()
		var lbl := Label.new()
		lbl.text = field[1]
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(lbl)

		var picker := ColorPickerButton.new()
		picker.custom_minimum_size = Vector2(90, 28)
		picker.edit_alpha = false
		picker.color = Color(theme_cfg.get(key, "#ffffff"))
		picker.color_changed.connect(func(c: Color):
			theme_cfg[key] = "#" + c.to_html(false)
			theme_cfg["preset_id"] = "custom"
			apply_editor_theme(course_data["theme"])
		)
		row.add_child(picker)
		vbox.add_child(row)
		pickers[key] = picker

	# Font Scale Slider
	var scale_row := HBoxContainer.new()
	var scale_lbl := Label.new()
	scale_lbl.text = "Font Scale (%.2fx):" % float(theme_cfg.get("font_scale", 1.0))
	scale_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scale_row.add_child(scale_lbl)

	var slider := HSlider.new()
	slider.min_value = 0.8
	slider.max_value = 1.5
	slider.step = 0.05
	slider.custom_minimum_size = Vector2(160, 0)
	slider.value = float(theme_cfg.get("font_scale", 1.0))
	slider.value_changed.connect(func(val: float):
		theme_cfg["font_scale"] = val
		scale_lbl.text = "Font Scale (%.2fx):" % val
		apply_editor_theme(course_data["theme"])
	)
	scale_row.add_child(slider)
	vbox.add_child(scale_row)

	# Apply Preset Selection to ColorPickers & Slider
	preset_opt.item_selected.connect(func(idx: int):
		var pid: String = preset_opt.get_item_metadata(idx)
		var preset: Dictionary = CourseThemeManager.PRESETS[pid].duplicate(true)
		preset["preset_id"] = pid
		course_data["theme"] = preset
		theme_cfg = preset
		for k in pickers.keys():
			pickers[k].color = Color(preset[k])
		slider.value = preset["font_scale"]
		apply_editor_theme(course_data["theme"])
	)

	var btn_done := Button.new()
	btn_done.text = "Done"
	btn_done.pressed.connect(func():
		#status_label.text = "Updated course theme."
		theme_dialog.queue_free()
	)
	vbox.add_child(btn_done)

	theme_dialog.popup_centered()
	
	
func apply_editor_theme(theme_data: Dictionary) -> void:
	var t_data := theme_data if not theme_data.is_empty() else CourseThemeManager.get_default_theme_data()

	# 1. Cascade the Godot Theme across EditorMain and all spawned widgets
	self.theme = CourseThemeManager.build_godot_theme(t_data)

	# 2. Style the main backdrop, top header bar, and central page canvas
	#if _editor_bg:
		#_editor_bg.color = Color(t_data.get("bg_color", "#f4f4f9")).darkened(0.04)
#
	#if _top_bar_sb and _top_bar_panel:
		#_top_bar_sb.bg_color = Color(t_data.get("header_color", "#1e293b"))
		#_top_bar_panel.add_theme_stylebox_override("panel", _top_bar_sb)
#
	#if _center_sb and _center_panel:
		#_center_sb.bg_color = Color(t_data.get("bg_color", "#f4f4f9"))
		#_center_sb.border_color = Color(t_data.get("border_color", "#d1d5db"))
		#_center_panel.add_theme_stylebox_override("panel", _center_sb)
