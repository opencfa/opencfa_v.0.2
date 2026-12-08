########################################################################## 
 #  CoursePackager.gd                                                              # 
 ########################################################################## 
 #                         This file is part of:                          # 
 #                             Opencfa                                    # 
 #                        https://github.com/opencfa/opencfa              # 
 ########################################################################## 
 # Copyright (c) 2020-present OpenCFA contributors (see AUTHORS.md). # 
 # Copyright (c) 2020-2026 A.S.Sajith.                  # 
 # See license.md for details
  ########################################################################## 


class_name CoursePackager
extends RefCounted

const MANIFEST_FILENAME := "course.json"
const SCORM_TEMPLATE_DIR := "res://e_learn_ed/scorm_template/"

## Packs a multi-page course_data dictionary and its referenced media into a portable .zip bundle.
static func export_course_bundle(zip_output_path: String, course_data: Dictionary) -> Error:
	var packer := ZIPPacker.new()
	var err := packer.open(zip_output_path)
	if err != OK:
		push_error("Failed to open ZIPPacker at: " + zip_output_path)
		return err

	var asset_map: Dictionary = {} # source_disk_path -> archive_relative_path
	var bundled_course: Dictionary = course_data.duplicate(true)
	_rewrite_pages_assets_recursive(bundled_course.get("pages", []), asset_map)

	var json_bytes := JSON.stringify(bundled_course, "\t").to_utf8_buffer()
	packer.start_file(MANIFEST_FILENAME)
	packer.write_file(json_bytes)
	packer.close_file()

	for source_path: String in asset_map.keys():
		var archive_path: String = asset_map[source_path]
		var file_bytes := FileAccess.get_file_as_bytes(source_path)
		if file_bytes.is_empty():
			push_warning("Skipping empty or unreadable asset: " + source_path)
			continue
		packer.start_file(archive_path)
		packer.write_file(file_bytes)
		packer.close_file()

	return packer.close()


## Extracts a .zip course bundle to user://course_cache/<session_id> and returns {base_dir, course_data}.
static func load_course_bundle(zip_path: String, session_id: String = "active_course") -> Dictionary:
	var reader := ZIPReader.new()
	var err := reader.open(zip_path)
	if err != OK:
		push_error("Failed to open ZIPReader at: " + zip_path)
		return {}

	var extract_dir := "user://course_cache/".path_join(session_id)
	_clear_directory(extract_dir)
	DirAccess.make_dir_recursive_absolute(extract_dir)

	for file_path in reader.get_files():
		if file_path.ends_with("/"):
			continue
		var content := reader.read_file(file_path)
		var target_path := extract_dir.path_join(file_path)
		DirAccess.make_dir_recursive_absolute(target_path.get_base_dir())
		var out_file := FileAccess.open(target_path, FileAccess.WRITE)
		if out_file:
			out_file.store_buffer(content)
			out_file.close()

	reader.close()

	var manifest_path := extract_dir.path_join(MANIFEST_FILENAME)
	if not FileAccess.file_exists(manifest_path):
		push_error("Invalid course bundle: missing " + MANIFEST_FILENAME)
		return {}

	var json_text  = FileAccess.get_file_as_string(manifest_path)
	
	var parsed = JSON.parse_string(json_text)
	if typeof(parsed) != TYPE_DICTIONARY:
		push_error("Invalid JSON structure inside " + MANIFEST_FILENAME)
		return {}

	resolve_pages_paths_recursive(parsed.get("pages", []), extract_dir)
	return {
		"base_dir": extract_dir,
		"course_data": parsed
	}


## Exports a SCORM 1.2 .zip package containing imsmanifest.xml, course.json, assets/, and the Web player template.
static func export_scorm_package(zip_output_path: String, course_data: Dictionary) -> Error:
	var packer := ZIPPacker.new()
	var err := packer.open(zip_output_path)
	if err != OK:
		push_error("Failed to create SCORM zip at: " + zip_output_path)
		return err

	var exported_files: Array[String] = []
	var asset_map: Dictionary = {}

	var scorm_course: Dictionary = course_data.duplicate(true)
	_rewrite_pages_assets_recursive(scorm_course.get("pages", []), asset_map)

	var json_bytes := JSON.stringify(scorm_course, "\t").to_utf8_buffer()
	_write_bytes_to_zip(packer, MANIFEST_FILENAME, json_bytes, exported_files)

	for source_path: String in asset_map.keys():
		var archive_path: String = asset_map[source_path]
		var file_bytes := FileAccess.get_file_as_bytes(source_path)
		if not file_bytes.is_empty():
			_write_bytes_to_zip(packer, archive_path, file_bytes, exported_files)

	_pack_template_dir(packer, SCORM_TEMPLATE_DIR, "", exported_files)

	var manifest_xml := _build_scorm_12_manifest(
		scorm_course.get("title", "Godot eLearning Course"),
		exported_files
	)
	packer.start_file("imsmanifest.xml")
	packer.write_file(manifest_xml.to_utf8_buffer())
	packer.close_file()

	return packer.close()


#static func resolve_pages_paths_recursive(pages: Array, base_dir: String) -> void:
	#for page: Dictionary in pages:
		#for block: Dictionary in page.get("blocks", []):
		####################################################
			#for path_key in ["path", "before_path", "after_path"]:
				#_resolve_single_asset_path_key(block, path_key, base_dir)
			#for item in block.get("items", []):
				#if typeof(item) == TYPE_DICTIONARY:
					#_resolve_single_asset_path_key(item, "path", base_dir)
		#
		####################################################
			#var rel_path: String = block.get("path", "")
			#if rel_path != "" and not rel_path.is_absolute_path():
				#block["path"] = base_dir.path_join(rel_path)
		#resolve_pages_paths_recursive(page.get("children", []), base_dir)


#static func _rewrite_pages_assets_recursive(pages: Array, asset_map: Dictionary) -> void:
	#for page: Dictionary in pages:
		#for block: Dictionary in page.get("blocks", []):
			#var source_path: String = block.get("path", "")
			#if source_path != "" and FileAccess.file_exists(source_path):
				#if not asset_map.has(source_path):
					#var ext := source_path.get_extension()
					#asset_map[source_path] = "assets/media_%d.%s" % [asset_map.size(), ext]
				#block["path"] = asset_map[source_path]
			##for block: Dictionary in page.get("blocks", []):
			#for path_key in ["path", "before_path", "after_path"]:
				#_map_single_asset_path_key(block, path_key, asset_map)
			#for item in block.get("items", []):
				#if typeof(item) == TYPE_DICTIONARY:
					#_map_single_asset_path_key(item, "path", asset_map)
		#_rewrite_pages_assets_recursive(page.get("children", []), asset_map)


static func _pack_template_dir(packer: ZIPPacker, base_dir: String, rel_dir: String, exported_files: Array[String]) -> void:
	var full_dir := base_dir.path_join(rel_dir)
	var dir := DirAccess.open(full_dir)
	if not dir:
		push_warning("SCORM template directory missing (export PlayerMain to res://scorm_template/ first): " + full_dir)
		return

	dir.list_dir_begin()
	var file_name := dir.get_next()
	while file_name != "":
		if not file_name.begins_with(".") and not file_name.ends_with(".import"):
			var rel_path := rel_dir.path_join(file_name)
			if dir.current_is_dir():
				_pack_template_dir(packer, base_dir, rel_path, exported_files)
			else:
				var bytes := FileAccess.get_file_as_bytes(base_dir.path_join(rel_path))
				_write_bytes_to_zip(packer, rel_path, bytes, exported_files)
		file_name = dir.get_next()


static func _write_bytes_to_zip(packer: ZIPPacker, archive_path: String, bytes: PackedByteArray, exported_files: Array[String]) -> void:
	packer.start_file(archive_path)
	packer.write_file(bytes)
	packer.close_file()
	exported_files.append(archive_path)


static func _build_scorm_12_manifest(course_title: String, file_list: Array[String]) -> String:
	var safe_title := course_title.xml_escape()
	var course_id := "COURSE_" + str(int(Time.get_unix_time_from_system()))

	var file_nodes := ""
	for f: String in file_list:
		file_nodes += '\t\t\t<file href="%s"/>\n' % f.xml_escape()

	return """<?xml version="1.0" encoding="UTF-8"?>
<manifest identifier="%s" version="1.0"
	xmlns="http://www.imsproject.org/xsd/imscp_rootv1p1p2"
	xmlns:adlcp="http://www.adlnet.org/xsd/adlcp_rootv1p2"
	xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance"
	xsi:schemaLocation="http://www.imsproject.org/xsd/imscp_rootv1p1p2 imscp_rootv1p1p2.xsd
						http://www.adlnet.org/xsd/adlcp_rootv1p2 adlcp_rootv1p2.xsd">
	<metadata>
		<schema>ADL SCORM</schema>
		<schemaversion>1.2</schemaversion>
	</metadata>
	<organizations default="ORG_1">
		<organization identifier="ORG_1">
			<title>%s</title>
			<item identifier="ITEM_1" identifierref="RES_1" isvisible="true">
				<title>%s</title>
			</item>
		</organization>
	</organizations>
	<resources>
		<resource identifier="RES_1" type="webcontent" adlcp:scormtype="sco" href="index.html">
%s		</resource>
	</resources>
</manifest>""" % [course_id, safe_title, safe_title, file_nodes]


static func _clear_directory(path: String) -> void:
	var dir := DirAccess.open(path)
	if not dir:
		return
	dir.list_dir_begin()
	var file_name := dir.get_next()
	while file_name != "":
		if file_name != "." and file_name != "..":
			var full_path := path.path_join(file_name)
			if dir.current_is_dir():
				_clear_directory(full_path)
			DirAccess.remove_absolute(full_path)
		file_name = dir.get_next()
	dir.list_dir_end()
				
	#file_name = dir.get_next()

static func _rewrite_pages_assets_recursive(pages: Array, asset_map: Dictionary) -> void:
	for page: Dictionary in pages:
		for block: Dictionary in page.get("blocks", []):
			for path_key in ["path", "before_path", "after_path","video_path"]:
				_map_single_asset_path_key(block, path_key, asset_map)
			for item in block.get("items", []):
				if typeof(item) == TYPE_DICTIONARY:
					_map_single_asset_path_key(item, "path", asset_map)
		_rewrite_pages_assets_recursive(page.get("children", []), asset_map)


static func _map_single_asset_path_key(dict: Dictionary, key: String, asset_map: Dictionary) -> void:
	var source_path: String = dict.get(key, "")
	if source_path != "" and FileAccess.file_exists(source_path):
		if not asset_map.has(source_path):
			var ext := source_path.get_extension()
			asset_map[source_path] = "assets/media_%d.%s" % [asset_map.size(), ext]
		dict[key] = asset_map[source_path]


static func resolve_pages_paths_recursive(pages: Array, base_dir: String) -> void:
	for page: Dictionary in pages:
		for block: Dictionary in page.get("blocks", []):
			for path_key in ["path", "before_path", "after_path","video_path"]:
				_resolve_single_asset_path_key(block, path_key, base_dir)
			for item in block.get("items", []):
				if typeof(item) == TYPE_DICTIONARY:
					_resolve_single_asset_path_key(item, "path", base_dir)
		resolve_pages_paths_recursive(page.get("children", []), base_dir)


static func _resolve_single_asset_path_key(dict: Dictionary, key: String, base_dir: String) -> void:
	var rel_path: String = dict.get(key, "")
	if rel_path != "" and not rel_path.is_absolute_path() and not rel_path.begins_with("res://"):
		dict[key] = base_dir.path_join(rel_path)
