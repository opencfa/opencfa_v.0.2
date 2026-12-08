########################################################################## 
 #  ScormBridge.gd                                                              # 
 ########################################################################## 
 #                         This file is part of:                          # 
 #                             Opencfa                                    # 
 #                        https://github.com/opencfa/opencfa              # 
 ########################################################################## 
 # Copyright (c) 2020-present OpenCFA contributors (see AUTHORS.md). # 
 # Copyright (c) 2020-2026 A.S.Sajith.                  # 
 # See license.md for details
  ########################################################################## 


extends Node

const MAX_SUSPEND_BYTES := 4096
const LOCAL_FALLBACK_PATH := "user://scorm_local_state.json"

var _is_initialized := false
var _state: Dictionary = {
	"page_idx": 0,
	"visited_pages": [],
	"completed_blocks": {}, # "pageIdx_blockIdx" -> score or true
	"highest_score": 0.0
}

func _ready() -> void:
	if OS.has_feature("web"):
		_inject_scorm_helper()
		initialize()
	_load_persisted_state()

func _inject_scorm_helper() -> void:
	var js := """
	window.godotScorm = {
		api: null,
		findAPI: function(win) {
			let attempts = 0;
			while ((win.API == null) && (win.parent != null) && (win.parent != win)) {
				attempts++;
				if (attempts > 10) return null;
				win = win.parent;
			}
			return win.API;
		},
		init: function() {
			this.api = this.findAPI(window);
			if (!this.api && window.opener) this.api = this.findAPI(window.opener);
			if (this.api) {
				this.api.LMSInitialize("");
				const status = this.api.LMSGetValue("cmi.core.lesson_status");
				if (!status || status === "not attempted" || status === "") {
					this.api.LMSSetValue("cmi.core.lesson_status", "incomplete");
					this.api.LMSCommit("");
				}
				return true;
			}
			return false;
		},
		getValue: function(key) {
			if (this.api) {
				return String(this.api.LMSGetValue(key) || "");
			}
			return "";
		},
		setValue: function(key, val) {
			if (this.api) {
				this.api.LMSSetValue(key, String(val));
				this.api.LMSCommit("");
			}
		},
		finish: function() {
			if (this.api) {
				this.api.LMSCommit("");
				this.api.LMSFinish("");
			}
		}
	};
	"""
	JavaScriptBridge.eval(js, true)

func initialize() -> void:
	if OS.has_feature("web"):
		_is_initialized = bool(JavaScriptBridge.eval("window.godotScorm.init()"))

# --- Bookmarking & Suspend Data Persistence ---

func save_bookmark_and_state(page_idx: int) -> void:
	_state["page_idx"] = page_idx
	var visited: Array = _state.get("visited_pages", [])
	if not visited.has(page_idx):
		visited.append(page_idx)
		_state["visited_pages"] = visited

	_commit_state()

func record_block_completion(block_key: String, score: float = 100.0) -> void:
	var completed: Dictionary = _state.get("completed_blocks", {})
	completed[block_key] = score
	_state["completed_blocks"] = completed

	if score > float(_state.get("highest_score", 0.0)):
		_state["highest_score"] = score

	_commit_state()

func is_block_completed(block_key: String) -> bool:
	return _state.get("completed_blocks", {}).has(block_key)

func get_saved_block_score(block_key: String) -> float:
	return float(_state.get("completed_blocks", {}).get(block_key, 0.0))

func get_bookmarked_page() -> int:
	return int(_state.get("page_idx", 0))

func get_visited_pages() -> Array:
	return _state.get("visited_pages", [])

func reset_progress() -> void:
	_state = {
		"page_idx": 0,
		"visited_pages": [],
		"completed_blocks": {},
		"highest_score": 0.0
	}
	_commit_state()

func _commit_state() -> void:
	var page_str := str(_state.get("page_idx", 0))
	var json_str := JSON.stringify(_state)

	if json_str.to_utf8_buffer().size() > MAX_SUSPEND_BYTES:
		push_warning("SCORM suspend_data exceeded 4096 bytes; truncating visited_pages.")
		_state["visited_pages"] = []
		json_str = JSON.stringify(_state)

	if _is_initialized:
		# JSON.stringify in GDScript safely escapes quotes for JS string literals
		var escaped_json := JSON.stringify(json_str)
		JavaScriptBridge.eval("window.godotScorm.setValue('cmi.core.lesson_location', '%s')" % page_str)
		JavaScriptBridge.eval("window.godotScorm.setValue('cmi.suspend_data', %s)" % escaped_json)
	else:
		# Desktop / local preview fallback so bookmarking can be tested offline
		var f := FileAccess.open(LOCAL_FALLBACK_PATH, FileAccess.WRITE)
		if f:
			f.store_string(json_str)
			f.close()

func _load_persisted_state() -> void:
	var raw_json := ""
	var raw_location := ""

	if _is_initialized:
		raw_location = str(JavaScriptBridge.eval("window.godotScorm.getValue('cmi.core.lesson_location')"))
		raw_json = str(JavaScriptBridge.eval("window.godotScorm.getValue('cmi.suspend_data')"))
	elif FileAccess.file_exists(LOCAL_FALLBACK_PATH):
		raw_json = load_from_file(LOCAL_FALLBACK_PATH)
		#raw_json = FileAccess.get_file_as_text(LOCAL_FALLBACK_PATH)

	if raw_json != "":
		var parsed = JSON.parse_string(raw_json)
		if typeof(parsed) == TYPE_DICTIONARY:
			_state.merge(parsed, true)

	if raw_location != "" and raw_location.is_valid_int():
		_state["page_idx"] = int(raw_location)

# --- Score & Completion Reporting ---

func report_score(raw_score: float, max_score: float = 100.0, passed: bool = true) -> void:
	if not _is_initialized:
		return
	var status := "passed" if passed else "failed"
	JavaScriptBridge.eval("window.godotScorm.setValue('cmi.core.score.min', '0')")
	JavaScriptBridge.eval("window.godotScorm.setValue('cmi.core.score.max', '%s')" % max_score)
	JavaScriptBridge.eval("window.godotScorm.setValue('cmi.core.score.raw', '%s')" % raw_score)
	JavaScriptBridge.eval("window.godotScorm.setValue('cmi.core.lesson_status', '%s')" % status)

func mark_completed() -> void:
	if _is_initialized:
		JavaScriptBridge.eval("window.godotScorm.setValue('cmi.core.lesson_status', 'completed')")

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and _is_initialized:
		_commit_state()
		JavaScriptBridge.eval("window.godotScorm.finish()")


func load_from_file(filepath:String):
	var file = FileAccess.open(filepath, FileAccess.READ)	
	var content = file.get_as_text()
	return content
#########################################################################
#Without persistent state
#extends Node
#
#var _is_initialized := false
#
#func _ready() -> void:
	#if OS.has_feature("web"):
		#_inject_scorm_helper()
		#initialize()
#
#func _inject_scorm_helper() -> void:
	#var js := """
	#window.godotScorm = {
		#api: null,
		#findAPI: function(win) {
			#let attempts = 0;
			#while ((win.API == null) && (win.parent != null) && (win.parent != win)) {
				#attempts++;
				#if (attempts > 10) return null;
				#win = win.parent;
			#}
			#return win.API;
		#},
		#init: function() {
			#this.api = this.findAPI(window);
			#if (!this.api && window.opener) this.api = this.findAPI(window.opener);
			#if (this.api) {
				#this.api.LMSInitialize("");
				#this.api.LMSSetValue("cmi.core.lesson_status", "incomplete");
				#this.api.LMSCommit("");
				#return true;
			#}
			#return false;
		#},
		#setValue: function(key, val) {
			#if (this.api) {
				#this.api.LMSSetValue(key, String(val));
				#this.api.LMSCommit("");
			#}
		#},
		#finish: function() {
			#if (this.api) {
				#this.api.LMSCommit("");
				#this.api.LMSFinish("");
			#}
		#}
	#};
	#"""
	#JavaScriptBridge.eval(js, true)
#
#func initialize() -> void:
	#if OS.has_feature("web"):
		#_is_initialized = bool(JavaScriptBridge.eval("window.godotScorm.init()"))
#
#func report_score(raw_score: float, max_score: float = 100.0, passed: bool = true) -> void:
	#if not _is_initialized:
		#return
	#var status := "passed" if passed else "failed"
	#JavaScriptBridge.eval("window.godotScorm.setValue('cmi.core.score.min', '0')")
	#JavaScriptBridge.eval("window.godotScorm.setValue('cmi.core.score.max', '%s')" % max_score)
	#JavaScriptBridge.eval("window.godotScorm.setValue('cmi.core.score.raw', '%s')" % raw_score)
	#JavaScriptBridge.eval("window.godotScorm.setValue('cmi.core.lesson_status', '%s')" % status)
#
#func mark_completed() -> void:
	#if _is_initialized:
		#JavaScriptBridge.eval("window.godotScorm.setValue('cmi.core.lesson_status', 'completed')")
#
#func _notification(what: int) -> void:
	#if what == NOTIFICATION_WM_CLOSE_REQUEST and _is_initialized:
		#JavaScriptBridge.eval("window.godotScorm.finish()")
