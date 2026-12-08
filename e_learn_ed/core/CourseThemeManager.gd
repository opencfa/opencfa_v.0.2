########################################################################## 
 #  CourseThemeManager.gd                                                              # 
 ########################################################################## 
 #                         This file is part of:                          # 
 #                             Opencfa                                    # 
 #                        https://github.com/opencfa/opencfa            # 
 ########################################################################## 
 # Copyright (c) 2020-present OpenCFA contributors (see AUTHORS.md). # 
 # Copyright (c) 2020-2026 A.S.Sajith.                  # 
 # See license.md for details
  ########################################################################## 


class_name CourseThemeManager
extends RefCounted

const PRESETS := {
	
	"Blue_classic": {
		"name": "Blue Classic",
		"bg_color": "#f4f4f9",
		"surface_color": "#ffffff",
		"header_color": "#1e293b",
		"header_text_color": "#ffffff",
		"text_color": "#1e293b",
		"heading_color": "#0f172a",
		"accent_color": "#0284c7",
		"border_color": "#d1d5db",
		"font_scale": 1.0
	},
	
	"light_academic": {
		"name": "Light Academic (Default)",
		"bg_color": "#f4f5f7",
		"surface_color": "#ffffff",
		"header_color": "#1e293b",
		"header_text_color": "#ffffff",
		"text_color": "#1e293b",
		"heading_color": "#0f172a",
		"accent_color": "#333333",
		"border_color": "#cbd5e1",
		"font_scale": 1.0
	},
	"dark_studio": {
		"name": "Dark Studio",
		"bg_color": "#0f172a",
		"surface_color": "#1e293b",
		"header_color": "#020617",
		"header_text_color": "#f8fafc",
		"text_color": "#e2e8f0",
		"heading_color": "#ffffff",
		"accent_color": "#38bdf8",
		"border_color": "#334155",
		"font_scale": 1.0
	},
	"high_contrast": {
		"name": "High-Contrast Accessibility",
		"bg_color": "#000000",
		"surface_color": "#111111",
		"header_color": "#000000",
		"header_text_color": "#ffff00",
		"text_color": "#ffffff",
		"heading_color": "#ffff00",
		"accent_color": "#00ffcc",
		"border_color": "#ffffff",
		"font_scale": 1.15
	},
	"warm_sepia": {
		"name": "Warm Sepia Reader",
		"bg_color": "#f5efe6",
		"surface_color": "#fbf8f3",
		"header_color": "#4a3b32",
		"header_text_color": "#fdfbf7",
		"text_color": "#3b2f2f",
		"heading_color": "#231919",
		"accent_color": "#b45309",
		"border_color": "#d6c7b2",
		"font_scale": 1.05
	}
}

static func get_default_theme_data() -> Dictionary:
	var d: Dictionary = PRESETS["light_academic"].duplicate(true)
	d["preset_id"] = "light_academic"
	return d
#static func get_default_theme_data() -> Dictionary:
	#var d: Dictionary = PRESETS["Blue_classic"].duplicate(true)
	#d["preset_id"] = "Blue_classic"
	#return d
	
static func build_godot_theme(theme_data: Dictionary) -> Theme:
	var t := Theme.new()
	var scale: float = clampf(float(theme_data.get("font_scale", 1.0)), 0.75, 1.75)
	##f4f5f7
	var bg := Color(theme_data.get("bg_color", "#f4f5f7"))
	var surface := Color(theme_data.get("surface_color", "#ffffff"))#"#ffffff"
	var text_col := Color(theme_data.get("text_color", "#1e293b"))
	var accent := Color(theme_data.get("accent_color", "#2563eb"))
	var border := Color(theme_data.get("border_color", "#cbd5e1"))

	# Base font scaling across standard controls
	t.default_font_size = int(round(16.0 * scale))
	t.set_font_size("normal_font_size", "RichTextLabel", int(round(16.0 * scale)))
	t.set_font_size("bold_font_size", "RichTextLabel", int(round(16.0 * scale)))
	t.set_font_size("font_size", "Label", int(round(16.0 * scale)))
	t.set_font_size("font_size", "Button", int(round(15.0 * scale)))
	t.set_font_size("font_size", "CheckBox", int(round(15.0 * scale)))

	# Text colors
	t.set_color("default_color", "RichTextLabel", text_col)
	t.set_color("font_color", "Label", text_col)
	t.set_color("font_color", "CheckBox", text_col)
	t.set_color("font_hover_color", "CheckBox", accent)
	t.set_color("font_pressed_color", "CheckBox", text_col)

	# Card / PanelContainer styling
	var panel_sb := StyleBoxFlat.new()
	panel_sb.bg_color = surface
	panel_sb.border_color = border
	panel_sb.set_border_width_all(1)
	panel_sb.set_corner_radius_all(8)
	panel_sb.content_margin_left = 16
	panel_sb.content_margin_right = 16
	panel_sb.content_margin_top = 14
	panel_sb.content_margin_bottom = 14
	t.set_stylebox("panel", "PanelContainer", panel_sb)

	# Primary Button styling
	var btn_normal := StyleBoxFlat.new()
	btn_normal.bg_color = accent
	btn_normal.set_corner_radius_all(6)
	btn_normal.content_margin_left = 14
	btn_normal.content_margin_right = 14
	btn_normal.content_margin_top = 8
	btn_normal.content_margin_bottom = 8

	var btn_hover := btn_normal.duplicate()
	btn_hover.bg_color = accent.lightened(0.15)

	var btn_disabled := btn_normal.duplicate()
	btn_disabled.bg_color = border.darkened(0.1)

	var btn_text := Color.BLACK if accent.get_luminance() > 0.55 else Color.WHITE
	t.set_stylebox("normal", "Button", btn_normal)
	t.set_stylebox("hover", "Button", btn_hover)
	t.set_stylebox("pressed", "Button", btn_hover)
	t.set_stylebox("disabled", "Button", btn_disabled)
	t.set_color("font_color", "Button", btn_text)
	t.set_color("font_hover_color", "Button", btn_text)
	t.set_color("font_pressed_color", "Button", btn_text)
	t.set_color("font_disabled_color", "Button", text_col.lerp(bg, 0.5))

	####################################################
	# Editor-specific input & Tree styling (LineEdit, TextEdit, Tree)
	var input_sb := StyleBoxFlat.new()
	input_sb.bg_color = bg.lerp(surface, 0.5)
	input_sb.border_color = border
	input_sb.set_border_width_all(1)
	input_sb.set_corner_radius_all(4)
	input_sb.content_margin_left = 8
	input_sb.content_margin_right = 8
	input_sb.content_margin_top = 6
	input_sb.content_margin_bottom = 6

	var input_focus_sb := input_sb.duplicate()
	input_focus_sb.border_color = accent
	input_focus_sb.set_border_width_all(2)

	for ctrl_type in ["LineEdit", "TextEdit"]:
		t.set_stylebox("normal", ctrl_type, input_sb)
		t.set_stylebox("focus", ctrl_type, input_focus_sb)
		t.set_color("font_color", ctrl_type, text_col)
		t.set_color("font_placeholder_color", ctrl_type, text_col.lerp(bg, 0.45))
		t.set_color("caret_color", ctrl_type, accent)

	# Course Outline Tree styling
	var tree_sb := StyleBoxFlat.new()
	tree_sb.bg_color = surface
	tree_sb.border_color = border
	tree_sb.set_border_width_all(1)
	tree_sb.set_corner_radius_all(6)
	tree_sb.content_margin_left = 6
	tree_sb.content_margin_right = 6
	tree_sb.content_margin_top = 6
	tree_sb.content_margin_bottom = 6

	var tree_selected_sb := StyleBoxFlat.new()
	tree_selected_sb.bg_color = accent
	tree_selected_sb.set_corner_radius_all(4)

	t.set_stylebox("panel", "Tree", tree_sb)
	t.set_stylebox("selected", "Tree", tree_selected_sb)
	t.set_stylebox("selected_focus", "Tree", tree_selected_sb)
	t.set_color("font_color", "Tree", text_col)
	t.set_color("font_selected_color", "Tree", btn_text)
	####################################################
	return t
