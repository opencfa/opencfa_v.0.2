 ########################################################################## 
 #  app.gd                                                               # 
 ########################################################################## 
 #                         This file is part of:                          # 
 #                             Opencfa                                    # 
 #                       https://github.com/opencfa/opencfa               # 
 ########################################################################## 
 # Copyright (c) 2020-present OpenCFA contributors (see AUTHORS.md). # 
 # Copyright (c) 2020-2026 A.S.Sajith.                  # 
 # See license.md for details
  ########################################################################## 

extends CanvasLayer

@onready var m_paint = $m_paint
@onready var mpaint_nle = $MPaint_NLE

@onready var paint = $Paint_main
@onready var visual_writer = $GraphStoryEditor
@onready var projection_mapper = $ProjMapContainer
@onready var sculpt = $Sculpt


@onready var ai_image_and_text_scene = $AI_tools
@onready var portrait =  $portrait
@onready var ELearnEditor =  $ELearn_EditorMain

@onready var tabs = $Window/Margin/Tabs

@onready var m_paint_activate_btn =$Window2/Margin/Tabs/Mode/HBox1/ActivateMpaint
@onready var paint_activate_btn = $Window2/Margin/Tabs/Mode/HBox3/ActivatePaint
@onready var sculpt_activate_btn =  $Window2/Margin/Tabs/Mode/HBox4/ActivateSculpt
@onready var projmapper_activate_btn =  $Window2/Margin/Tabs/Mode/HBox6/ActivateProjMapper

@onready var mpaint_nle_activate_btn =  $Window2/Margin/Tabs/Mode/HBox2/ActivateMpaintNLEBtn
@onready var VisualWriter_activate_btn =  $Window2/Margin/Tabs/Mode/HBox5/ActivateVisualWriter
@onready var AIImageAndTextScn_activate_btn =  $Window2/Margin/Tabs/Mode/HBox9/ActivateAIImageAndTextScn
@onready var FigStudyBtn_activate_btn =  $Window2/Margin/Tabs/Mode/HBox8/ActivateFigStudyBtn

@onready var ELearnAuthor_activate_btn  = $Window2/Margin/Tabs/Mode/HBox10/ActivateELearnEditor


var borderless: bool
func _ready() -> void:
	borderless = false
	get_tree().get_root().transparent_bg = false
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_TRANSPARENT,false)
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS,borderless)

	deactivate_scenes()

func _shortcut_input(event: InputEvent) -> void:
	#Alt+End
	if event.is_action_pressed("Transparency"):
		print("key pressed")
		if borderless == false:
			DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS,borderless)
			get_tree().get_root().transparent_bg = false
			DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_TRANSPARENT,false)	
			borderless = true
		else:
			DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS,borderless)	
			
			get_tree().get_root().transparent_bg = true
			DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_TRANSPARENT,true)
			borderless = false
		

func deactivate_scenes()->void:
	
		m_paint.mouse_filter = Control.MOUSE_FILTER_IGNORE
		m_paint.process_mode = Node.PROCESS_MODE_DISABLED
		
		
		mpaint_nle.mouse_filter = Control.MOUSE_FILTER_IGNORE
		mpaint_nle.process_mode = Node.PROCESS_MODE_DISABLED
		
		
		paint.mouse_filter = Control.MOUSE_FILTER_IGNORE
		paint.process_mode = Node.PROCESS_MODE_DISABLED
	
		
		projection_mapper.mouse_filter = Control.MOUSE_FILTER_IGNORE
		projection_mapper.process_mode = Node.PROCESS_MODE_DISABLED
	
		
		portrait.process_mode = Node.PROCESS_MODE_DISABLED
		sculpt.process_mode = Node.PROCESS_MODE_DISABLED
		
		ELearnEditor.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ELearnEditor.process_mode = Node.PROCESS_MODE_DISABLED


func _on_show_mpaint_toggled(toggled_on: bool) -> void:
	m_paint.visible = toggled_on
	
func _on_activate_mpaint_toggled(toggled_on: bool) -> void:

	if toggled_on:
		
		tabs.current_tab = 0
		m_paint.mouse_filter = Control.MOUSE_FILTER_PASS
		m_paint.process_mode = Node.PROCESS_MODE_INHERIT
		m_paint_activate_btn.icon = load("res://icons/unlock.svg")
		
	else:
		m_paint.mouse_filter = Control.MOUSE_FILTER_IGNORE
		m_paint.process_mode = Node.PROCESS_MODE_DISABLED
		m_paint_activate_btn.icon = load("res://icons/lock.svg")


func _on_show_mpaint_nle_btn_toggled(toggled_on: bool) -> void:
	mpaint_nle.visible = toggled_on
	

func _on_activate_mpaint_nle_btn_toggled(toggled_on: bool) -> void:

	if toggled_on:
		
		mpaint_nle.mouse_filter = Control.MOUSE_FILTER_PASS
		mpaint_nle.process_mode = Node.PROCESS_MODE_INHERIT
		mpaint_nle_activate_btn.icon = load("res://icons/unlock.svg")
		
	else:
		mpaint_nle.mouse_filter = Control.MOUSE_FILTER_IGNORE
		mpaint_nle.process_mode = Node.PROCESS_MODE_DISABLED
		mpaint_nle_activate_btn.icon= load("res://icons/lock.svg")


func _on_show_sculpt_toggled(toggled_on: bool) -> void:

	sculpt.visible = toggled_on


func _on_activate_sculpt_toggled(toggled_on: bool) -> void:

	if toggled_on:
		
		sculpt.process_mode = Node.PROCESS_MODE_INHERIT
		tabs.current_tab = 6
		sculpt_activate_btn.icon = load("res://icons/unlock.svg")
	else:
		
		sculpt.process_mode = Node.PROCESS_MODE_DISABLED
		sculpt_activate_btn.icon = load("res://icons/lock.svg")


func _on_show_visual_writer_toggled(toggled_on: bool) -> void:
	visual_writer.visible = toggled_on
	
func _on_activate_visual_writer_toggled(toggled_on: bool) -> void:

	if toggled_on:
		visual_writer.mouse_filter = Control.MOUSE_FILTER_PASS
		visual_writer.process_mode = Node.PROCESS_MODE_INHERIT
		VisualWriter_activate_btn.icon = load("res://icons/unlock.svg")
	else:
		visual_writer.mouse_filter = Control.MOUSE_FILTER_IGNORE
		visual_writer.process_mode = Node.PROCESS_MODE_DISABLED
		VisualWriter_activate_btn.icon = load("res://icons/lock.svg")
	

func _on_show_paint_toggled(toggled_on: bool) -> void:
	paint.visible = toggled_on

func _on_activate_paint_toggled(toggled_on: bool) -> void:

	if toggled_on:
	
		paint.mouse_filter = Control.MOUSE_FILTER_PASS
		paint.process_mode = Node.PROCESS_MODE_INHERIT
		tabs.current_tab = 2
		paint_activate_btn.icon = load("res://icons/unlock.svg")
		
	else:
		paint.mouse_filter = Control.MOUSE_FILTER_IGNORE
		paint.process_mode = Node.PROCESS_MODE_DISABLED
		paint_activate_btn.icon = load("res://icons/lock.svg")
		
func _on_show_proj_mapper_toggled(toggled_on: bool) -> void:
	projection_mapper.visible = toggled_on

func _on_activate_proj_mapper_toggled(toggled_on: bool) -> void:
	
	if toggled_on:
			projection_mapper.mouse_filter = Control.MOUSE_FILTER_PASS
			projection_mapper.process_mode = Node.PROCESS_MODE_INHERIT
			tabs.current_tab = 1
			projmapper_activate_btn.icon = load("res://icons/unlock.svg")
	else:
			projection_mapper.mouse_filter = Control.MOUSE_FILTER_IGNORE
			projection_mapper.process_mode = Node.PROCESS_MODE_DISABLED
			projmapper_activate_btn.icon = load("res://icons/lock.svg")


func _on_show_ai_image_and_text_scn_toggled(toggled_on: bool) -> void:
	ai_image_and_text_scene.visible = toggled_on

func _on_activate_ai_image_and_text_scn_toggled(toggled_on: bool) -> void:
	
	if toggled_on:
			ai_image_and_text_scene.mouse_filter = Control.MOUSE_FILTER_PASS
			ai_image_and_text_scene.process_mode = Node.PROCESS_MODE_INHERIT
			tabs.current_tab = 3
			AIImageAndTextScn_activate_btn.icon = load("res://icons/unlock.svg")
			
	else:
			ai_image_and_text_scene.mouse_filter = Control.MOUSE_FILTER_IGNORE
			ai_image_and_text_scene.process_mode = Node.PROCESS_MODE_DISABLED
			AIImageAndTextScn_activate_btn.icon = load("res://icons/lock.svg")


func _on_show_fig_study_btn_toggled(toggled_on: bool) -> void:
	portrait.visible = toggled_on
	
	
func _on_activate_fig_study_btn_toggled(toggled_on: bool) -> void:
	
	if toggled_on:
		portrait.process_mode = Node.PROCESS_MODE_INHERIT
		tabs.current_tab = 4
		FigStudyBtn_activate_btn.icon = load("res://icons/unlock.svg")
		
	else:
		portrait.process_mode = Node.PROCESS_MODE_DISABLED
		FigStudyBtn_activate_btn.icon = load("res://icons/lock.svg")
	


func _on_show_e_learn_ed_toggled(toggled_on: bool) -> void:
	ELearnEditor.visible = toggled_on

func _on_activate_e_learn_editor_toggled(toggled_on: bool) -> void:
	if toggled_on:
		ELearnEditor.process_mode = Node.PROCESS_MODE_INHERIT
		tabs.current_tab = 4
		ELearnAuthor_activate_btn .icon = load("res://icons/unlock.svg")
		
	else:
		ELearnEditor.process_mode = Node.PROCESS_MODE_DISABLED
		ELearnAuthor_activate_btn .icon = load("res://icons/lock.svg")
	
	


func _on_quit_btn_pressed() -> void:
	get_tree().quit()
	pass # Replace with function body.
