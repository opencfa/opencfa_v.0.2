 ########################################################################## 
 #  CalloutStyles.gd                                                               # 
 ########################################################################## 
 #                         This file is part of:                          # 
 #                             Opencfa                                    # 
 #                        https://github.com/opencfa/opencfa              # 
 ########################################################################## 
 # Copyright (c) 2020-present OpenCFA contributors (see AUTHORS.md). # 
 # Copyright (c) 2020-2026 A.S.Sajith.                  # 
 # See license.md for details
  ########################################################################## 


class_name CalloutStyles
extends RefCounted

enum Type { INFO = 0, TIP = 1, WARNING = 2, IMPORTANT = 3 }

const PRESETS := {
	Type.INFO: {
		"label": "Info",
		"bg_color": Color("#e8f4fd"),
		"border_color": Color("#2196f3"),
		"text_color": Color("#0d3c61")
	},
	Type.TIP: {
		"label": "Tip",
		"bg_color": Color("#edf7ed"),
		"border_color": Color("#4caf50"),
		"text_color": Color("#1e4620")
	},
	Type.WARNING: {
		"label": "Warning",
		"bg_color": Color("#fff4e5"),
		"border_color": Color("#ff9800"),
		"text_color": Color("#663c00")
	},
	Type.IMPORTANT: {
		"label": "Important",
		"bg_color": Color("#fdeded"),
		"border_color": Color("#f44336"),
		"text_color": Color("#5f2120")
	}
}

static func apply_panel_style(panel: PanelContainer, type_idx: int) -> Dictionary:
	var preset: Dictionary = PRESETS.get(type_idx, PRESETS[Type.INFO])

	var sb := StyleBoxFlat.new()
	sb.bg_color = preset["bg_color"]
	sb.border_color = preset["border_color"]
	sb.border_width_left = 6
	sb.border_width_top = 1
	sb.border_width_right = 1
	sb.border_width_bottom = 1
	sb.corner_radius_top_right = 6
	sb.corner_radius_bottom_right = 6
	sb.content_margin_left = 16
	sb.content_margin_right = 16
	sb.content_margin_top = 12
	sb.content_margin_bottom = 12

	panel.add_theme_stylebox_override("panel", sb)
	return preset
