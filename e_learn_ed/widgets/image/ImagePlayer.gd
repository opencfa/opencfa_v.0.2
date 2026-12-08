 ########################################################################## 
 #  ImagePlayer.gd                                                               # 
 ########################################################################## 
 #                         This file is part of:                          # 
 #                             Opencfa                                    # 
 #                        https://github.com/opencfa/opencfa              # 
 ########################################################################## 
 # Copyright (c) 2020-present OpenCFA contributors (see AUTHORS.md). # 
 # Copyright (c) 2020-2026 A.S.Sajith.                  # 
 # See license.md for details
  ########################################################################## 


extends BasePlayerBlock

func setup(data: Dictionary) -> void:
	var texture_rect := TextureRect.new()
	texture_rect.expand_mode = TextureRect.EXPAND_FIT_WIDTH_PROPORTIONAL
	texture_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	texture_rect.custom_minimum_size = Vector2(0, 280)
	add_child(texture_rect)

	var img_path: String = data.get("path", "")
	if img_path != "":
		if OS.has_feature("web") and not img_path.is_absolute_path():
			_fetch_web_image(img_path, texture_rect)
		elif FileAccess.file_exists(img_path):
			var img := Image.load_from_file(img_path)
			if img:
				texture_rect.texture = ImageTexture.create_from_image(img)

	var caption: String = data.get("caption", "")
	if caption != "":
		var cap_lbl := Label.new()
		cap_lbl.text = caption
		cap_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cap_lbl.add_theme_color_override("font_color", Color("#475569"))
		cap_lbl.add_theme_font_size_override("font_size", 13)
		add_child(cap_lbl)

func _fetch_web_image(rel_url: String, target: TextureRect) -> void:
	var http := HTTPRequest.new()
	add_child(http)
	http.request_completed.connect(func(_res: int, code: int, _hdrs: PackedStringArray, body: PackedByteArray):
		if code == 200:
			var img := Image.new()
			var ext := rel_url.get_extension().to_lower()
			var err := OK
			if ext == "png":
				err = img.load_png_from_buffer(body)
			elif ext == "jpg" or ext == "jpeg":
				err = img.load_jpg_from_buffer(body)
			elif ext == "webp":
				err = img.load_webp_from_buffer(body)
			if err == OK:
				target.texture = ImageTexture.create_from_image(img)
		http.queue_free()
	)
	http.request("./" + rel_url)
