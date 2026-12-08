 ########################################################################## 
 #  ImageEditor.gd                                                               # 
 ########################################################################## 
 #                         This file is part of:                          # 
 #                             Opencfa                                    # 
 #                        https://github.com/opencfa/opencfa              # 
 ########################################################################## 
 # Copyright (c) 2020-present OpenCFA contributors (see AUTHORS.md). # 
 # Copyright (c) 2020-2026 A.S.Sajith.                  # 
 # See license.md for details
  ########################################################################## 


extends BaseEditorWidget

var caption_input: LineEdit
var texture_rect: TextureRect
var file_dialog: FileDialog
var _current_image_path: String = ""

func _setup_widget() -> void:
	var vbox := VBoxContainer.new()
	add_child(vbox)

	vbox.add_child(_build_standard_header("Image Block"))

	var controls := HBoxContainer.new()
	var btn_load := Button.new()
	btn_load.text = "Browse Image..."
	btn_load.pressed.connect(func(): file_dialog.popup_centered(Vector2i(650, 420)))
	controls.add_child(btn_load)

	caption_input = LineEdit.new()
	caption_input.placeholder_text = "Optional image caption..."
	caption_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	controls.add_child(caption_input)
	vbox.add_child(controls)

	texture_rect = TextureRect.new()
	texture_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	texture_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	texture_rect.custom_minimum_size = Vector2(0, 180)
	vbox.add_child(texture_rect)

	file_dialog = FileDialog.new()
	file_dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	file_dialog.access = FileDialog.ACCESS_FILESYSTEM
	file_dialog.filters = PackedStringArray(["*.png, *.jpg, *.jpeg, *.webp ; Image Files"])
	file_dialog.file_selected.connect(_load_image_from_path)
	add_child(file_dialog)

func _load_image_from_path(path: String) -> void:
	_current_image_path = path
	if FileAccess.file_exists(path):
		var img := Image.load_from_file(path)
		if img:
			texture_rect.texture = ImageTexture.create_from_image(img)

func get_widget_data() -> Dictionary:
	return {
		"type": widget_type,
		"path": _current_image_path,
		"caption": caption_input.text
	}

func set_widget_data(data: Dictionary) -> void:
	caption_input.text = data.get("caption", "")
	var path: String = data.get("path", "")
	if path != "":
		_load_image_from_path(path)

func package_assets(data: Dictionary, asset_map: Dictionary) -> void:
	var source_path: String = data.get("path", "")
	if source_path == "" or not FileAccess.file_exists(source_path):
		return
	if not asset_map.has(source_path):
		var ext := source_path.get_extension()
		asset_map[source_path] = "assets/media_%d.%s" % [asset_map.size(), ext]
	data["path"] = asset_map[source_path]
