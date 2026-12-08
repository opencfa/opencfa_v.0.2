
 ########################################################################## 
 #   BasePlayerBlock.gd                                                               # 
 ########################################################################## 
 #                         This file is part of:                          # 
 #                             Opencfa                                    # 
 #                        https://github.com/opencfa/opencfa              # 
 ########################################################################## 
 # Copyright (c) 2020-present OpenCFA contributors (see AUTHORS.md). # 
 # Copyright (c) 2020-2026 A.S.Sajith.                  # 
 # See license.md for details
  ########################################################################## 
class_name BasePlayerBlock
extends VBoxContainer

signal block_completed(block_key: String)
signal request_jump_to_page(target_page_id: String)

var block_key: String = ""

func setup(_data: Dictionary) -> void:
	push_error("setup() must be overridden in " + name)

func _notify_completed(score: float = 100.0) -> void:
	if block_key != "":
		ScormBridge.record_block_completion(block_key, score)
	block_completed.emit(block_key)
