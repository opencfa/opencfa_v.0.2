 ########################################################################## 
 #  StandaloneStudioPlayer.gd                                                               # 
 ########################################################################## 
 #                         This file is part of:                          # 
 #                             Opencfa                                    # 
 #                       https://github.com/opencfa/opencfa              # 
 ########################################################################## 
 # Copyright (c) 2020-present OpenCFA contributors (see AUTHORS.md). # 
 # Copyright (c) 2020-2026 A.S.Sajith.                  # 
 # See license.md for details
  ########################################################################## 

extends Control
class_name StandaloneStudioPlayer

signal study_completed(widget_id: String, score: float)

# Layout Containers
var _normal_shell: MarginContainer
var _normal_vbox: VBoxContainer
var _header_bar: PanelContainer
var _title_label: Label
var _status_label: Label
var _fullscreen_btn: Button
var _widget_host: PanelContainer

# Fullscreen Distraction-Free Overlay Layer (works even inside locked SCORM iframes)
var _focus_layer: CanvasLayer
var _focus_backdrop: PanelContainer
var _focus_vbox: VBoxContainer
var _exit_focus_btn: Button

var _active_player_block: BasePlayerBlock
var _is_distraction_free: bool = false
var _current_data: Dictionary = {}


func _ready() -> void:
	_build_ui()
	# If launched standalone without external setup, boot a default Figure Study Studio session
	if _active_player_block == null:
		load_widget_data({
			"type": "figure_study_studio",
			"title": "Independent Figure Study Studio",
			"prompt": "Toggle Fullscreen (F11) for an unobstructed studio easel. Orbit the figure, inspect plumb & 8-head proportions, and sketch on the right.",
			"timer_seconds": 300,
			"show_plumb": true,
			"show_head_grid": true,
			"allow_free_orbit": true
		})


func _build_ui() -> void:
	# Root dark studio background
	var bg := ColorRect.new()
	bg.color = Color(0.08, 0.09, 0.11)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	_normal_shell = MarginContainer.new()
	_normal_shell.set_anchors_preset(Control.PRESET_FULL_RECT)
	_normal_shell.add_theme_constant_override("margin_left", 16)
	_normal_shell.add_theme_constant_override("margin_right", 16)
	_normal_shell.add_theme_constant_override("margin_top", 12)
	_normal_shell.add_theme_constant_override("margin_bottom", 12)
	add_child(_normal_shell)

	_normal_vbox = VBoxContainer.new()
	_normal_vbox.add_theme_constant_override("separation", 10)
	_normal_shell.add_child(_normal_vbox)

	# --- Top Studio Chrome (Hidden in Distraction-Free Mode) ---
	_header_bar = PanelContainer.new()
	var h_style := StyleBoxFlat.new()
	h_style.bg_color = Color(0.13, 0.15, 0.19)
	h_style.set_corner_radius_all(8)
	h_style.set_content_margin_all(10)
	_header_bar.add_theme_stylebox_override("panel", h_style)
	_normal_vbox.add_child(_header_bar)

	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 12)
	_header_bar.add_child(hbox)

	_title_label = Label.new()
	_title_label.text = "Art Studio Workspace"
	_title_label.add_theme_font_size_override("font_size", 17)
	_title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hbox.add_child(_title_label)

	_status_label = Label.new()
	_status_label.text = "Status: In Progress"
	_status_label.add_theme_color_override("font_color", Color(0.65, 0.78, 0.95))
	hbox.add_child(_status_label)

	_fullscreen_btn = Button.new()
	_fullscreen_btn.text = "⛶ Fullscreen Studio (F11)"
	_fullscreen_btn.custom_minimum_size = Vector2(195, 34)
	_fullscreen_btn.pressed.connect(toggle_distraction_free_fullscreen)
	hbox.add_child(_fullscreen_btn)

	# --- Widget Host Container ---
	_widget_host = PanelContainer.new()
	_widget_host.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_widget_host.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var host_style := StyleBoxFlat.new()
	host_style.bg_color = Color(0.11, 0.12, 0.15)
	host_style.set_corner_radius_all(8)
	host_style.set_content_margin_all(12)
	_widget_host.add_theme_stylebox_override("panel", host_style)
	_normal_vbox.add_child(_widget_host)

	# --- Dedicated Fullscreen CanvasLayer (Zero Distractions) ---
	_focus_layer = CanvasLayer.new()
	_focus_layer.layer = 100
	_focus_layer.visible = false
	add_child(_focus_layer)

	_focus_backdrop = PanelContainer.new()
	_focus_backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	var fb_style := StyleBoxFlat.new()
	fb_style.bg_color = Color(0.07, 0.08, 0.10)
	fb_style.set_content_margin_all(10)
	_focus_backdrop.add_theme_stylebox_override("panel", fb_style)
	_focus_layer.add_child(_focus_backdrop)

	_focus_vbox = VBoxContainer.new()
	_focus_vbox.add_theme_constant_override("separation", 6)
	_focus_backdrop.add_child(_focus_vbox)

	# Minimal floating exit bar in top-right corner of fullscreen mode
	var mini_bar := HBoxContainer.new()
	_focus_vbox.add_child(mini_bar)

	var hint_lbl := Label.new()
	hint_lbl.text = "Distraction-Free Studio Mode  •  Press ESC or F11 to exit"
	hint_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hint_lbl.add_theme_font_size_override("font_size", 12)
	hint_lbl.add_theme_color_override("font_color", Color(0.55, 0.62, 0.72))
	mini_bar.add_child(hint_lbl)

	_exit_focus_btn = Button.new()
	_exit_focus_btn.text = "✕ Exit Fullscreen (Esc)"
	_exit_focus_btn.pressed.connect(func(): set_distraction_free_fullscreen(false))
	mini_bar.add_child(_exit_focus_btn)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_F11:
			toggle_distraction_free_fullscreen()
			get_viewport().set_input_as_handled()
		elif event.keycode == KEY_ESCAPE and _is_distraction_free:
			set_distraction_free_fullscreen(false)
			get_viewport().set_input_as_handled()


# --- Load Any Registered Widget or FigureStudyStudio Directly ---
func load_widget_data(data: Dictionary) -> void:
	_current_data = data
	var type_id := str(data.get("type", "figure_study_studio"))
	_title_label.text = str(data.get("title", "Independent Studio Player"))

	if _active_player_block != null:
		_active_player_block.queue_free()
		_active_player_block = null

	var block: BasePlayerBlock = null

	# Attempt lookup via WidgetRegistry if available in autoloads/project
	if Engine.has_singleton("WidgetRegistry") or has_node("/root/WidgetRegistry"):
		var reg := get_node("/root/WidgetRegistry")
		if reg.has_method("create_player_block"):
			block = reg.create_player_block(type_id)

	# Direct fallback instantiation by widget folder convention
	if block == null:
		var pascal_map := {
			"figure_study_studio": "res://widgets/figure_study_studio/FigureStudyStudioPlayer.tscn",
			"sculpt_pad": "res://widgets/sculpt_pad/SculptPadPlayer.tscn",
			"typography_sandbox": "res://widgets/typography_sandbox/TypographySandboxPlayer.tscn"
		}
		var scene_path: String = pascal_map.get(type_id, "")
		if scene_path != "" and ResourceLoader.exists(scene_path):
			var packed := load(scene_path) as PackedScene
			if packed != null:
				block = packed.instantiate() as BasePlayerBlock

	if block == null:
		push_error("StandaloneStudioPlayer: Could not instantiate player block for type '%s'" % type_id)
		return

	_active_player_block = block
	_active_player_block.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_active_player_block.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_widget_host.add_child(_active_player_block)

	# Connect BasePlayerBlock completion signal if present
	if _active_player_block.has_signal("completed"):
		_active_player_block.completed.connect(_on_block_completed)

	_active_player_block.setup(data)


func _on_block_completed(score: float = 100.0) -> void:
	_status_label.text = "✓ Completed (Score: %d%%)" % int(roundf(score))
	_status_label.add_theme_color_override("font_color", Color(0.35, 0.92, 0.55))
	study_completed.emit(str(_current_data.get("type", "")), score)

	# Forward completion to ScormBridge if running inside a SCORM 1.2 LMS package
	if has_node("/root/ScormBridge"):
		var scorm := get_node("/root/ScormBridge")
		if scorm.has_method("set_score"):
			scorm.set_score(score)
		if scorm.has_method("set_completed"):
			scorm.set_completed()


# --- Toggle Distraction-Free Fullscreen Mode (Desktop + SCORM 1.2 Web) ---
func toggle_distraction_free_fullscreen() -> void:
	set_distraction_free_fullscreen(not _is_distraction_free)


func set_distraction_free_fullscreen(enabled: bool) -> void:
	if _is_distraction_free == enabled:
		return
	_is_distraction_free = enabled

	if _is_distraction_free:
		# 1. Reparent the active studio block into the top-level CanvasLayer
		if _active_player_block != null and _active_player_block.get_parent() == _widget_host:
			_widget_host.remove_child(_active_player_block)
			_focus_vbox.add_child(_active_player_block)
		_focus_layer.visible = true
		_fullscreen_btn.text = "✕ Exit Fullscreen (Esc)"

		# 2. Request OS / Browser Fullscreen
		if OS.has_feature("web"):
			JavaScriptBridge.eval("""
				try {
					const el = document.documentElement;
					if (el.requestFullscreen) { el.requestFullscreen(); }
					else if (el.webkitRequestFullscreen) { el.webkitRequestFullscreen(); }
				} catch (e) {}
			""")
		else:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	else:
		# 1. Restore the studio block back to the normal page host
		if _active_player_block != null and _active_player_block.get_parent() == _focus_vbox:
			_focus_vbox.remove_child(_active_player_block)
			_widget_host.add_child(_active_player_block)
		_focus_layer.visible = false
		_fullscreen_btn.text = "⛶ Fullscreen Studio (F11)"

		# 2. Exit OS / Browser Fullscreen
		if OS.has_feature("web"):
			JavaScriptBridge.eval("""
				try {
					if (document.fullscreenElement && document.exitFullscreen) { document.exitFullscreen(); }
					else if (document.webkitFullscreenElement && document.webkitExitFullscreen) { document.webkitExitFullscreen(); }
				} catch (e) {}
			""")
		else:
			if DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN:
				DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
