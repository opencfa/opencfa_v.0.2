########################################################################## 
 #  WidgetDefinition.gd                                                              # 
 ########################################################################## 
 #                         This file is part of:                          # 
 #                             Opencfa                                    # 
 #                       https://github.com/opencfa/opencfa             # 
 ########################################################################## 
 # Copyright (c) 2020-present OpenCFA contributors (see AUTHORS.md). # 
 # Copyright (c) 2020-2026 A.S.Sajith.                  # 
 # See license.md for details
  ########################################################################## 


class_name WidgetDefinition
extends Resource

@export var type_id: String = ""
@export var display_name: String = ""
@export var category: String = "Content"
@export var icon: Texture2D
@export var editor_scene: PackedScene
@export var player_scene: PackedScene
