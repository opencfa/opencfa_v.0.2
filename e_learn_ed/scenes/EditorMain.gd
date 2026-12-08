 ########################################################################## 
 #  EditorMain.gd                                                               # 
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

var _editor_bg: ColorRect
var _top_bar_panel: PanelContainer
var _top_bar_sb: StyleBoxFlat
var _center_panel: PanelContainer
var _center_sb: StyleBoxFlat
var right_panel :ScrollContainer
var _full_screen : bool

#@onready var _elearn_toolwin = $WindowTest #tempwindow
@onready var ELearnWidgets = $LearnWidgets
@onready var Widgets = $LearnWidgets/Widgets
@onready var _elearn_toolwin_right_side = $"../Window2/Margin/Tabs"

const PLAYER_SCENE := preload("res://e_learn_ed/scenes/PlayerMain.tscn")

#var course_data: Dictionary = {
	#"title": "Untitled Course",
	#"pages": [
		#{
			#"title": "1. Introduction",
			#"blocks": [],
			#"children": []
		#}
	#]
#}
#var course_data: Dictionary = {
	#"title": "Untitled Course",
	#"pages": [
		#{
			#"page_id": "page_intro",
			#"title": "1. Introduction",
			#"blocks": [],
			#"children": []
		#}
	#]
#}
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

var theme_dialog: Window
var active_page: Dictionary = {}

var course_title_input: LineEdit
var outline_tree: Tree
var canvas_container: VBoxContainer
var toolbox_container: VBoxContainer
var status_label: Label

var save_zip_dialog: FileDialog
var open_zip_dialog: FileDialog
var export_scorm_dialog: FileDialog
var preview_window: Window

func _ready() -> void:
	_full_screen = false
	#_build_editor_ui()
	#_populate_toolbox()
	#rebuild_outline_tree()
	_build_editor_ui()
	_populate_toolbox()
	apply_editor_theme(course_data.get("theme", CourseThemeManager.get_default_theme_data()))
	rebuild_outline_tree()
	
# Helper to generate unique IDs for new pages
func _generate_page_id() -> String:
	return "page_%d_%d" % [int(Time.get_unix_time_from_system()), randi() % 10000]

func apply_editor_theme(theme_data: Dictionary) -> void:
	var t_data := theme_data if not theme_data.is_empty() else CourseThemeManager.get_default_theme_data()

	# 1. Cascade the Godot Theme across EditorMain and all spawned widgets
	self.theme = CourseThemeManager.build_godot_theme(t_data)

	# 2. Style the main backdrop, top header bar, and central page canvas
	if _editor_bg:
		_editor_bg.color = Color(t_data.get("bg_color", "#f4f4f9")).darkened(0.04)

	if _top_bar_sb and _top_bar_panel:
		_top_bar_sb.bg_color = Color(t_data.get("header_color", "#1e293b"))
		_top_bar_panel.add_theme_stylebox_override("panel", _top_bar_sb)

	if _center_sb and _center_panel:
		_center_sb.bg_color = Color(t_data.get("bg_color", "#f4f4f9"))
		_center_sb.border_color = Color(t_data.get("border_color", "#d1d5db"))
		_center_panel.add_theme_stylebox_override("panel", _center_sb)
func _build_editor_ui() -> void:
	# Behind root_vbox in _build_editor_ui():
	_editor_bg = ColorRect.new()
	_editor_bg.color = Color(0,0,0)
	_editor_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_editor_bg)

	# Style center_panel (so the page canvas uses bg_color while widget cards stand out in surface_color):
	_center_panel = PanelContainer.new()
	_center_sb = StyleBoxFlat.new()
	_center_sb.set_border_width_all(1)
	_center_sb.set_corner_radius_all(8)
	_center_panel.add_theme_stylebox_override("panel", _center_sb)
	var root_vbox := VBoxContainer.new()
	root_vbox.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(root_vbox)

	# --- Top Action Bar ---
	var top_bar_panel := PanelContainer.new()
	root_vbox.add_child(top_bar_panel)

	var top_bar := HBoxContainer.new()
	top_bar.add_theme_constant_override("separation", 8)
	top_bar_panel.add_child(top_bar)

	var lbl_course := Label.new()
	lbl_course.text = "Course Title:"
	top_bar.add_child(lbl_course)

	course_title_input = LineEdit.new()
	course_title_input.text = course_data["title"]
	#course_title_input.custom_minimum_size = Vector2(240, 0)
	course_title_input.text_changed.connect(func(new_text: String):
		course_data["title"] = new_text
		var root_item := outline_tree.get_root()
		if root_item:
			root_item.set_text(0, new_text)
	)
	top_bar.add_child(course_title_input)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_bar.add_child(spacer)
####################################################################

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
	top_bar.add_child(btn_fullscreen)

	var btn_theme := Button.new()
	btn_theme.text = "🎨 Theme"
	btn_theme.pressed.connect(_open_theme_settings_dialog)
	top_bar.add_child(btn_theme)
	
####################################################################
	var btn_open := Button.new()
	btn_open.text = "Open Bundle (.zip)"
	btn_open.pressed.connect(func(): open_zip_dialog.popup_centered(Vector2i(700, 450)))
	top_bar.add_child(btn_open)

	var btn_save := Button.new()
	btn_save.text = "Save Bundle (.zip)"
	btn_save.pressed.connect(func(): save_zip_dialog.popup_centered(Vector2i(700, 450)))
	top_bar.add_child(btn_save)

	var btn_scorm := Button.new()
	btn_scorm.text = "Export SCORM 1.2 (.zip)"
	btn_scorm.pressed.connect(func(): export_scorm_dialog.popup_centered(Vector2i(700, 450)))
	top_bar.add_child(btn_scorm)

	var btn_preview := Button.new()
	btn_preview.text = "▶ Preview Course"
	btn_preview.pressed.connect(_on_preview_pressed)
	top_bar.add_child(btn_preview)
	



	# --- Main 3-Pane Split Workspace ---
	var margin := MarginContainer.new()
	margin.size_flags_vertical = Control.SIZE_EXPAND_FILL
	margin.add_theme_constant_override("margin_left", 8)
	margin.add_theme_constant_override("margin_right", 8)
	margin.add_theme_constant_override("margin_top", 8)
	margin.add_theme_constant_override("margin_bottom", 8)
	root_vbox.add_child(margin)

	var outer_split := HSplitContainer.new()
	margin.add_child(outer_split)

	# Left Pane: Course Outline Tree
	var left_panel := PanelContainer.new()
	left_panel.custom_minimum_size = Vector2(250, 0)
	outer_split.add_child(left_panel)

	var left_vbox := VBoxContainer.new()
	left_panel.add_child(left_vbox)

	var outline_lbl := Label.new()
	outline_lbl.text = "Course Outline"
	outline_lbl.add_theme_font_size_override("font_size", 15)
	left_vbox.add_child(outline_lbl)

	var tree_btns := HBoxContainer.new()
	var btn_add_page := Button.new()
	btn_add_page.text = "+ Page"
	btn_add_page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_add_page.pressed.connect(_on_add_page_pressed.bind(false))

	var btn_add_sub := Button.new()
	btn_add_sub.text = "+ Subpage"
	btn_add_sub.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_add_sub.pressed.connect(_on_add_page_pressed.bind(true))
####################################################################
	var reorder_bar := HBoxContainer.new()
	reorder_bar.add_theme_constant_override("separation", 4)
	left_vbox.add_child(reorder_bar)

	var btn_page_up := Button.new()
	btn_page_up.text = "↑ Up"
	btn_page_up.tooltip_text = "Move selected page up within its current level"
	btn_page_up.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_page_up.pressed.connect(func(): _move_selected_page(-1))
	reorder_bar.add_child(btn_page_up)

	var btn_page_down := Button.new()
	btn_page_down.text = "↓ Down"
	btn_page_down.tooltip_text = "Move selected page down within its current level"
	btn_page_down.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_page_down.pressed.connect(func(): _move_selected_page(1))
	reorder_bar.add_child(btn_page_down)

	var btn_indent := Button.new()
	btn_indent.text = "→ Indent"
	btn_indent.tooltip_text = "Make selected page a subpage of the sibling above it"
	btn_indent.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_indent.pressed.connect(_indent_selected_page)
	reorder_bar.add_child(btn_indent)

	var btn_outdent := Button.new()
	btn_outdent.text = "← Outdent"
	btn_outdent.tooltip_text = "Promote selected subpage up one hierarchy level"
	btn_outdent.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_outdent.pressed.connect(_outdent_selected_page)
	reorder_bar.add_child(btn_outdent)

####################################################################
	var btn_del_page := Button.new()
	btn_del_page.text = "Delete"
	btn_del_page.pressed.connect(_on_delete_page_pressed)

	tree_btns.add_child(btn_add_page)
	tree_btns.add_child(btn_add_sub)
	tree_btns.add_child(btn_del_page)
	left_vbox.add_child(tree_btns)

	outline_tree = Tree.new()
	outline_tree.size_flags_vertical = Control.SIZE_EXPAND_FILL
	outline_tree.select_mode = Tree.SELECT_SINGLE
	outline_tree.item_selected.connect(_on_tree_item_selected)
	outline_tree.item_edited.connect(_on_tree_item_edited)
	left_vbox.add_child(outline_tree)
#############################################################
	outline_tree.drop_mode_flags = Tree.DROP_MODE_ON_ITEM | Tree.DROP_MODE_INBETWEEN
	outline_tree.set_drag_forwarding(_get_outline_drag_data,_can_drop_outline_data,_drop_outline_data
	)
###############################################################
	# Middle & Right Split
	var inner_split := HSplitContainer.new()
	inner_split.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	outer_split.add_child(inner_split)

	# Center Pane: Page Canvas
	var center_panel := PanelContainer.new()
	center_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center_panel.size_flags_stretch_ratio = 3.5
	inner_split.add_child(center_panel)

	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	center_panel.add_child(scroll)

	var canvas_margin := MarginContainer.new()
	canvas_margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	canvas_margin.add_theme_constant_override("margin_left", 16)
	canvas_margin.add_theme_constant_override("margin_right", 16)
	canvas_margin.add_theme_constant_override("margin_top", 16)
	canvas_margin.add_theme_constant_override("margin_bottom", 16)
	scroll.add_child(canvas_margin)

	canvas_container = VBoxContainer.new()
	canvas_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	canvas_container.add_theme_constant_override("separation", 14)
	canvas_margin.add_child(canvas_container)
######################################################################
	# Style top_bar_panel:
	_top_bar_panel = PanelContainer.new()
	_top_bar_sb = StyleBoxFlat.new()
	_top_bar_sb.content_margin_left = 14
	_top_bar_sb.content_margin_right = 14
	_top_bar_sb.content_margin_top = 8
	_top_bar_sb.content_margin_bottom = 8
	_top_bar_panel.add_theme_stylebox_override("panel", _top_bar_sb)
	canvas_container.add_child(_top_bar_panel)

##########################################################################
	# Right Pane: Modular Widget Toolbox
	right_panel = ScrollContainer.new()
	#var right_panel := PanelContainer.new()
	right_panel.custom_minimum_size = Vector2(210, 220)
	#inner_split.add_child(right_panel)
	
	#var scroll_container_right := ScrollContainer.new()
	#right_panel.add_child(scroll_container_right)
	#scroll_container_right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	#scroll_container_right.size_flags_vertical = Control.SIZE_EXPAND_FILL
	#
	var right_vbox := VBoxContainer.new()
	right_panel.add_child(right_vbox)

	var tools_lbl := Label.new()
	tools_lbl.text = "Widget Toolbox"
	tools_lbl.add_theme_font_size_override("font_size", 15)
	right_vbox.add_child(tools_lbl)

	toolbox_container = VBoxContainer.new()
	toolbox_container.add_theme_constant_override("separation", 6)
	right_vbox.add_child(toolbox_container)

	# Bottom Status Bar
	status_label = Label.new()
	status_label.text = "Ready."
	root_vbox.add_child(status_label)

	# File Dialogs
	save_zip_dialog = FileDialog.new()
	save_zip_dialog.set_use_native_dialog(true)
	save_zip_dialog.file_mode = FileDialog.FILE_MODE_SAVE_FILE
	save_zip_dialog.access = FileDialog.ACCESS_FILESYSTEM
	save_zip_dialog.filters = PackedStringArray(["*.zip ; Course Bundle Archive"])
	save_zip_dialog.file_selected.connect(_on_save_zip_confirmed)
	add_child(save_zip_dialog)

	open_zip_dialog = FileDialog.new()
	open_zip_dialog.set_use_native_dialog(true)
	open_zip_dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	open_zip_dialog.access = FileDialog.ACCESS_FILESYSTEM
	open_zip_dialog.filters = PackedStringArray(["*.zip ; Course Bundle Archive"])
	open_zip_dialog.file_selected.connect(_on_open_zip_confirmed)
	add_child(open_zip_dialog)

	export_scorm_dialog = FileDialog.new()
	export_scorm_dialog.file_mode = FileDialog.FILE_MODE_SAVE_FILE
	export_scorm_dialog.access = FileDialog.ACCESS_FILESYSTEM
	export_scorm_dialog.filters = PackedStringArray(["*.zip ; SCORM 1.2 LMS Package"])
	export_scorm_dialog.file_selected.connect(_on_export_scorm_confirmed)
	add_child(export_scorm_dialog)

# --- Dynamic Widget Toolbox ---
func _populate_toolbox() -> void:
	for child in toolbox_container.get_children():
		child.queue_free()

	for def: WidgetDefinition in WidgetRegistry.get_all_definitions():
		var btn := Button.new()
		btn.text = "+ " + def.display_name
		btn.icon = def.icon
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.pressed.connect(_spawn_editor_widget.bind(def, {}))
		
		#toolbox_container.add_child(btn)
		Widgets.add_child(btn)
#	ELearnWidgets.add_child(Widgets)
	ELearnWidgets.reparent(_elearn_toolwin_right_side)
	
	
	#$"../Window2/Margin/Tabs".add_child(_elearn_toolwin_vbox)

#func _spawn_editor_widget(def: WidgetDefinition, saved_data: Dictionary = {}) -> void:
	#if active_page.is_empty():
		#status_label.text = "Select a page in the Course Outline first."
		#return
#
	#var widget := def.editor_scene.instantiate() as BaseEditorWidget
	#widget.widget_type = def.type_id
	#canvas_container.add_child(widget)
#
	#widget.request_delete.connect(func(w: BaseEditorWidget):
		#w.queue_free()
	#)
	#widget.request_move.connect(_on_move_widget)
#
	#if not saved_data.is_empty():
		#widget.set_widget_data(saved_data)

func _spawn_editor_widget(def: WidgetDefinition, saved_data: Dictionary = {}) -> void:
	if active_page.is_empty():
		return
	var widget := def.editor_scene.instantiate() as BaseEditorWidget
	widget.widget_type = def.type_id
	canvas_container.add_child(widget)

	if widget.has_method("set_available_pages"):
		widget.call("set_available_pages", get_all_page_targets())

	widget.request_delete.connect(func(w: BaseEditorWidget): w.queue_free())
	widget.request_move.connect(_on_move_widget)

	if not saved_data.is_empty():
		widget.deserialize_block(saved_data)


func _on_move_widget(widget: BaseEditorWidget, direction: int) -> void:
	var new_idx := clampi(widget.get_index() + direction, 0, canvas_container.get_child_count() - 1)
	canvas_container.move_child(widget, new_idx)

# --- Course Outline Tree Management ---
func rebuild_outline_tree(page_to_select: Dictionary = {}) -> void:
	outline_tree.clear()
	var root := outline_tree.create_item()
	root.set_text(0, course_data.get("title", "Course"))

	var first_item: TreeItem = null
	var target_item: TreeItem = null

	for page: Dictionary in course_data.get("pages", []):
		var item := _add_tree_item_recursive(root, page, page_to_select)
		if first_item == null:
			first_item = item
		if page == page_to_select:
			target_item = item

	var to_select := target_item if target_item else first_item
	if to_select:
		to_select.select(0)
		_on_tree_item_selected()

func _add_tree_item_recursive(parent_item: TreeItem, page_dict: Dictionary, page_to_select: Dictionary) -> TreeItem:
	var item := outline_tree.create_item(parent_item)
	item.set_text(0, page_dict.get("title", "New Page"))
	item.set_editable(0, true)
	item.set_metadata(0, page_dict)

	for child_page: Dictionary in page_dict.get("children", []):
		var child_item := _add_tree_item_recursive(item, child_page, page_to_select)
		if child_page == page_to_select:
			child_item.select(0)

	return item

#func _save_current_canvas_to_active_page() -> void:
	#if active_page.is_empty():
		#return
	#var blocks: Array[Dictionary] = []
	#for child in canvas_container.get_children():
		#if child is BaseEditorWidget and not child.is_queued_for_deletion():
			#blocks.append(child.get_widget_data())
	#active_page["blocks"] = blocks
func _save_current_canvas_to_active_page() -> void:
	if active_page.is_empty():
		return
	var blocks: Array[Dictionary] = []
	for child in canvas_container.get_children():
		if child is BaseEditorWidget and not child.is_queued_for_deletion():
			blocks.append(child.serialize_block())
	active_page["blocks"] = blocks
	
func _on_tree_item_selected() -> void:
	var selected := outline_tree.get_selected()
	if not selected:
		return

	var page_data = selected.get_metadata(0)
	if typeof(page_data) != TYPE_DICTIONARY:
		return

	_save_current_canvas_to_active_page()
	active_page = page_data

	for child in canvas_container.get_children():
		child.queue_free()

	for block_data: Dictionary in active_page.get("blocks", []):
		var def := WidgetRegistry.get_definition(block_data.get("type", ""))
		if def:
			_spawn_editor_widget(def, block_data)

func _on_tree_item_edited() -> void:
	var edited := outline_tree.get_edited()
	if not edited:
		return
	var page_data = edited.get_metadata(0)
	if typeof(page_data) == TYPE_DICTIONARY:
		page_data["title"] = edited.get_text(0)

#func _on_add_page_pressed(as_subpage: bool) -> void:
	#_save_current_canvas_to_active_page()
	#var new_page := {
		#"title": "New Page",
		#"blocks": [],
		#"children": []
	#}
#
	#var selected := outline_tree.get_selected()
	#if as_subpage and selected and typeof(selected.get_metadata(0)) == TYPE_DICTIONARY:
		#var parent_dict: Dictionary = selected.get_metadata(0)
		#parent_dict["children"].append(new_page)
	#else:
		#course_data["pages"].append(new_page)
#
	#rebuild_outline_tree(new_page)
	
func _on_add_page_pressed(as_subpage: bool) -> void:
	_save_current_canvas_to_active_page()
	var new_page := {
		"page_id": _generate_page_id(),
		"title": "New Page",
		"blocks": [],
		"children": []
	}
	var selected := outline_tree.get_selected()
	if as_subpage and selected and typeof(selected.get_metadata(0)) == TYPE_DICTIONARY:
		selected.get_metadata(0)["children"].append(new_page)
	else:
		course_data["pages"].append(new_page)
	rebuild_outline_tree(new_page)
	
func _on_delete_page_pressed() -> void:
	var selected := outline_tree.get_selected()
	if not selected or typeof(selected.get_metadata(0)) != TYPE_DICTIONARY:
		return

	var target_dict: Dictionary = selected.get_metadata(0)
	_remove_page_recursive(course_data["pages"], target_dict)
	active_page = {}
	rebuild_outline_tree()

# Ensure legacy loaded courses also have page_ids
func _ensure_page_ids_recursive(pages: Array) -> void:
	for p: Dictionary in pages:
		if not p.has("page_id") or p["page_id"] == "":
			p["page_id"] = _generate_page_id()
		_ensure_page_ids_recursive(p.get("children", []))


func _collect_targets_recursive(pages: Array, prefix: String, out: Array[Dictionary]) -> void:
	for p: Dictionary in pages:
		var label  = prefix + p.get("title", "Untitled")
		out.append({ "id": p.get("page_id", ""), "title": label })
		_collect_targets_recursive(p.get("children", []), prefix + "  └ ", out)
		
# Returns flat array of { "id": String, "title": String } for branching dropdowns
func get_all_page_targets() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	_collect_targets_recursive(course_data.get("pages", []), "", result)
	return result



func _remove_page_recursive(page_list: Array, target: Dictionary) -> bool:
	var idx := page_list.find(target)
	if idx != -1:
		page_list.remove_at(idx)
		return true
	for page: Dictionary in page_list:
		if _remove_page_recursive(page.get("children", []), target):
			return true
	return false

# --- Bundle Save / Load / SCORM Export / Preview ---
func _on_save_zip_confirmed(save_path: String) -> void:
	_save_current_canvas_to_active_page()
	var err := CoursePackager.export_course_bundle(save_path, course_data)
	status_label.text = "Saved bundle: " + save_path if err == OK else "Error saving bundle."

func _on_open_zip_confirmed(zip_path: String) -> void:
	var loaded := CoursePackager.load_course_bundle(zip_path, "editor_workspace")
	if loaded.is_empty():
		status_label.text = "Failed to load course bundle."
		return

	course_data = loaded["course_data"]
	apply_editor_theme(course_data.get("theme", {}))
	course_title_input.text = course_data.get("title", "Untitled Course")
	active_page = {}
	rebuild_outline_tree()
	status_label.text = "Loaded bundle: " + zip_path

func _on_export_scorm_confirmed(save_path: String) -> void:
	_save_current_canvas_to_active_page()
	var err := CoursePackager.export_scorm_package(save_path, course_data)
	status_label.text = "Exported SCORM 1.2 package: " + save_path if err == OK else "SCORM export failed."

func _on_preview_pressed() -> void:
	_save_current_canvas_to_active_page()
	if preview_window and is_instance_valid(preview_window):
		preview_window.queue_free()

	preview_window = Window.new()
	preview_window.title = "Course Preview — " + course_data.get("title", "")
	preview_window.size = Vector2i(1110, 740)
	#right_panel.hide() 
	#preview_window.size = DisplayServer.screen_get_size()
	
	preview_window.close_requested.connect(func(): preview_window.queue_free())
	add_child(preview_window)

	var player := PLAYER_SCENE.instantiate()
	preview_window.add_child(player)
	player.load_course_dictionary(course_data.duplicate(true))
	preview_window.popup_centered()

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
	#preset_opt.custom_minimum_size = Vector2(220, 0)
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
	#slider.value = float(theme_cfg.get("font_scale", .0))
	theme_cfg["font_scale"] = 0.9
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
		status_label.text = "Updated course theme."
		theme_dialog.queue_free()
	)
	vbox.add_child(btn_done)

	theme_dialog.popup_centered()

#######################################
# ==============================================================================
# COURSE OUTLINE REARRANGEMENT (BUTTONS + DRAG & DROP)
# ==============================================================================

## Finds { "array": Array, "index": int, "parent_page": Dictionary or null } for target_page
func _find_page_location(target_page: Dictionary, current_array: Array, parent_page = null) -> Dictionary:
	for i in range(current_array.size()):
		var p: Dictionary = current_array[i]
		if p == target_page:
			return { "array": current_array, "index": i, "parent_page": parent_page }
		var found := _find_page_location(target_page, p.get("children", []), p)
		if not found.is_empty():
			return found
	return {}

## Returns true if candidate_descendant is target_page or nested inside target_page["children"]
func _is_same_or_descendant(target_page: Dictionary, candidate_descendant: Dictionary) -> bool:
	if target_page == candidate_descendant:
		return true
	for child: Dictionary in target_page.get("children", []):
		if _is_same_or_descendant(child, candidate_descendant):
			return true
	return false

func _move_selected_page(direction: int) -> void:
	var selected := outline_tree.get_selected()
	if not selected or typeof(selected.get_metadata(0)) != TYPE_DICTIONARY:
		return
	_save_current_canvas_to_active_page()

	var page_dict: Dictionary = selected.get_metadata(0)
	var loc := _find_page_location(page_dict, course_data.get("pages", []))
	if loc.is_empty():
		return

	var arr: Array = loc["array"]
	var idx: int = loc["index"]
	var new_idx := clampi(idx + direction, 0, arr.size() - 1)
	if new_idx == idx:
		return

	arr.remove_at(idx)
	arr.insert(new_idx, page_dict)
	_finish_outline_rearrange(page_dict)

func _indent_selected_page() -> void:
	var selected := outline_tree.get_selected()
	if not selected or typeof(selected.get_metadata(0)) != TYPE_DICTIONARY:
		return
	_save_current_canvas_to_active_page()

	var page_dict: Dictionary = selected.get_metadata(0)
	var loc := _find_page_location(page_dict, course_data.get("pages", []))
	if loc.is_empty() or loc["index"] == 0:
		return # Cannot indent the first item in a list (no sibling above it)

	var arr: Array = loc["array"]
	var idx: int = loc["index"]
	var new_parent: Dictionary = arr[idx - 1]
	if not new_parent.has("children"):
		new_parent["children"] = []

	arr.remove_at(idx)
	new_parent["children"].append(page_dict)
	_finish_outline_rearrange(page_dict)

func _outdent_selected_page() -> void:
	var selected := outline_tree.get_selected()
	if not selected or typeof(selected.get_metadata(0)) != TYPE_DICTIONARY:
		return
	_save_current_canvas_to_active_page()

	var page_dict: Dictionary = selected.get_metadata(0)
	var loc := _find_page_location(page_dict, course_data.get("pages", []))
	if loc.is_empty() or loc["parent_page"] == null:
		return # Already at top level

	var child_arr: Array = loc["array"]
	var parent_page: Dictionary = loc["parent_page"]
	var parent_loc := _find_page_location(parent_page, course_data.get("pages", []))
	if parent_loc.is_empty():
		return

	child_arr.remove_at(loc["index"])
	var grandparent_arr: Array = parent_loc["array"]
	var insert_idx: int = parent_loc["index"] + 1
	grandparent_arr.insert(insert_idx, page_dict)
	_finish_outline_rearrange(page_dict)

# --- Native Tree Drag-and-Drop Handlers ---

func _get_outline_drag_data(at_position: Vector2) -> Variant:
	var item := outline_tree.get_item_at_position(at_position)
	if not item or typeof(item.get_metadata(0)) != TYPE_DICTIONARY:
		return null

	var preview := Label.new()
	preview.text = "  📄 " + item.get_text(0)
	set_drag_preview(preview)
	return { "type": "outline_page", "page": item.get_metadata(0) }

func _can_drop_outline_data(at_position: Vector2, data: Variant) -> bool:
	if typeof(data) != TYPE_DICTIONARY or data.get("type", "") != "outline_page":
		return false

	var target_item := outline_tree.get_item_at_position(at_position)
	if not target_item or typeof(target_item.get_metadata(0)) != TYPE_DICTIONARY:
		return false

	var dragged_page: Dictionary = data["page"]
	var target_page: Dictionary = target_item.get_metadata(0)

	# Prevent dropping a page onto itself or inside one of its own subpages
	if _is_same_or_descendant(dragged_page, target_page):
		return false

	outline_tree.drop_mode_flags = Tree.DROP_MODE_ON_ITEM | Tree.DROP_MODE_INBETWEEN
	return true

func _drop_outline_data(at_position: Vector2, data: Variant) -> void:
	if not _can_drop_outline_data(at_position, data):
		return

	_save_current_canvas_to_active_page()

	var dragged_page: Dictionary = data["page"]
	var target_item := outline_tree.get_item_at_position(at_position)
	var target_page: Dictionary = target_item.get_metadata(0)
	var drop_section := outline_tree.get_drop_section_at_position(at_position)
	# drop_section: -1 = above target_item, 0 = directly onto target_item (make subpage), 1 = below target_item

	var src_loc := _find_page_location(dragged_page, course_data.get("pages", []))
	if src_loc.is_empty():
		return
	src_loc["array"].remove_at(src_loc["index"])

	if drop_section == 0:
		# Dropped directly onto target_page -> append as a child subpage
		if not target_page.has("children"):
			target_page["children"] = []
		target_page["children"].append(dragged_page)
	else:
		# Dropped above (-1) or below (+1) target_page in target_page's sibling array
		var dst_loc := _find_page_location(target_page, course_data.get("pages", []))
		if dst_loc.is_empty():
			course_data["pages"].append(dragged_page)
		else:
			var dst_arr: Array = dst_loc["array"]
			var insert_idx: int = dst_loc["index"] + (1 if drop_section == 1 else 0)
			dst_arr.insert(clampi(insert_idx, 0, dst_arr.size()), dragged_page)

	_finish_outline_rearrange(dragged_page)

func _finish_outline_rearrange(selected_page: Dictionary) -> void:
	rebuild_outline_tree(selected_page)

	# Update target page dropdowns on any Branching widgets currently visible on the canvas
	var targets := get_all_page_targets()
	for child in canvas_container.get_children():
		if child.has_method("set_available_pages"):
			child.call("set_available_pages", targets)

	status_label.text = "Reordered course outline."
