 ########################################################################## 
 #  TreeStructureSandboxEditor.gd                                                               # 
 ########################################################################## 
 #                         This file is part of:                          # 
 #                             Opencfa                                    # 
 #                        https://github.com/opencfa/opencfa              # 
 ########################################################################## 
 # Copyright (c) 2020-present OpenCFA contributors (see AUTHORS.md). # 
 # Copyright (c) 2020-2026 A.S.Sajith.                  # 
 # See license.md for details
  ########################################################################## 


class_name TreeStructureSandboxEditor
extends BaseEditorWidget
@onready var vb = $VBoxContainer
# ==============================================================================
# CURATED BOTANICAL & ATMOSPHERIC PALETTES
# ==============================================================================
const TREE_COLOR_SCHEMES: Dictionary = {
	"Emerald Oak": {
		"bark_color": "#5d4037",
		"tip_color": "#8d6e63",
		"leaf_color": "#43a047"
	},
	"Autumn Maple": {
		"bark_color": "#4e342e",
		"tip_color": "#795548",
		"leaf_color": "#ef6c00"
	},
	"Sakura Blossom": {
		"bark_color": "#5c4033",
		"tip_color": "#a1887f",
		"leaf_color": "#f48fb1"
	},
	"Silver Birch": {
		"bark_color": "#eceff1",
		"tip_color": "#b0bec5",
		"leaf_color": "#c0ca33"
	},
	"Jacaranda Mist": {
		"bark_color": "#4a3f52",
		"tip_color": "#857296",
		"leaf_color": "#7e57c2"
	},
	"Winter Frost": {
		"bark_color": "#455a64",
		"tip_color": "#90a4ae",
		"leaf_color": "#b2ebf2"
	},
	"Sumi-e Ink": {
		"bark_color": "#212121",
		"tip_color": "#424242",
		"leaf_color": "#37474f"
	}
}

const ATMOSPHERE_PRESETS: Dictionary = {
	"Clear Day": {
		"bg_mode": 0,
		"sky_zenith": "#1e6091",
		"sky_horizon": "#99d98c",
		"sun_color": "#fff3b0",
		"sun_elevation": 0.65,
		"sun_azimuth": 0.74,
		"haze_density": 0.22,
		"ground_near": "#2d6a4f",
		"ground_far": "#52b788",
		"clouds_enabled": true,
		"cloud_count": 6,
		"cloud_speed": 18.0,
		"cloud_altitude": 0.26,
		"cloud_density": 0.85,
		"cloud_scale": 1.0,
		"cloud_color": "#ffffff",
		"lighting_enabled": true,
		"ambient_color": "#c8d6e5",
		"sun_light_energy": 0.85,
		"point_light_energy": 0.25,
		"point_light_color": "#fff59d"
	},
	"Golden Sunset": {
		"bg_mode": 0,
		"sky_zenith": "#2b2d42",
		"sky_horizon": "#f77f00",
		"sun_color": "#fcbf49",
		"sun_elevation": 0.18,
		"sun_azimuth": 0.28,
		"haze_density": 0.55,
		"ground_near": "#1b1b2f",
		"ground_far": "#4a2c40",
		"clouds_enabled": true,
		"cloud_count": 7,
		"cloud_speed": 12.0,
		"cloud_altitude": 0.32,
		"cloud_density": 0.90,
		"cloud_scale": 1.15,
		"cloud_color": "#ffd166",
		"lighting_enabled": true,
		"ambient_color": "#8d6e63",
		"sun_light_energy": 1.15,
		"point_light_energy": 0.65,
		"point_light_color": "#ffab40"
	},
	"Misty Monsoon": {
		"bg_mode": 0,
		"sky_zenith": "#2b3a42",
		"sky_horizon": "#7a8b99",
		"sun_color": "#cfd8dc",
		"sun_elevation": 0.45,
		"sun_azimuth": 0.50,
		"haze_density": 0.78,
		"ground_near": "#1b4332",
		"ground_far": "#405d54",
		"clouds_enabled": true,
		"cloud_count": 10,
		"cloud_speed": 34.0,
		"cloud_altitude": 0.22,
		"cloud_density": 0.92,
		"cloud_scale": 1.35,
		"cloud_color": "#b0bec5",
		"lighting_enabled": true,
		"ambient_color": "#90a4ae",
		"sun_light_energy": 0.55,
		"point_light_energy": 0.45,
		"point_light_color": "#80deea"
	},
	"Starlit Twilight": {
		"bg_mode": 0,
		"sky_zenith": "#0b132b",
		"sky_horizon": "#3a506b",
		"sun_color": "#e0fbfc",
		"sun_elevation": 0.72,
		"sun_azimuth": 0.24,
		"haze_density": 0.20,
		"ground_near": "#0d1b2a",
		"ground_far": "#1c2541",
		"clouds_enabled": true,
		"cloud_count": 4,
		"cloud_speed": 8.0,
		"cloud_altitude": 0.24,
		"cloud_density": 0.45,
		"cloud_scale": 0.9,
		"cloud_color": "#6fffe9",
		"lighting_enabled": true,
		"ambient_color": "#455a64",
		"sun_light_energy": 0.50,
		"point_light_energy": 1.35,
		"point_light_color": "#64ffda"
	},
	"Studio Paper (Unlit)": {
		"bg_mode": 1,
		"sky_zenith": "#f4f1ea",
		"sky_horizon": "#e6e1d3",
		"sun_color": "#ffffff",
		"sun_elevation": 0.8,
		"sun_azimuth": 0.5,
		"haze_density": 0.0,
		"ground_near": "#d6cfc2",
		"ground_far": "#dfdad0",
		"clouds_enabled": false,
		"cloud_count": 0,
		"cloud_speed": 0.0,
		"cloud_altitude": 0.25,
		"cloud_density": 0.0,
		"cloud_scale": 1.0,
		"cloud_color": "#ffffff",
		"lighting_enabled": false,
		"ambient_color": "#ffffff",
		"sun_light_energy": 0.0,
		"point_light_energy": 0.0,
		"point_light_color": "#ffffff"
	}
}

# ==============================================================================
# EMBEDDED PROCEDURAL TREE, TEXTURE ATLAS, 2D LIGHTING & CAMERA2D ENGINE
# ==============================================================================
class BotanicalViewport extends SubViewportContainer:
	var viewport: SubViewport
	var camera: Camera2D
	var bg_canvas: Control
	var tree_canvas: Control
	var canvas_modulate: CanvasModulate
	var sun_light: DirectionalLight2D
	var point_light: PointLight2D

	var trees: Array[Dictionary] = []
	var selected_index: int = 0
	var env_settings: Dictionary = {
		"wind_speed": 1.25,
		"wind_strength": 0.18,
		"turbulence": 0.35,
		"gust_frequency": 0.65,
		"bg_mode": 0,
		"sky_zenith": "#1e6091",
		"sky_horizon": "#99d98c",
		"sun_color": "#fff3b0",
		"sun_elevation": 0.65,
		"sun_azimuth": 0.74,
		"haze_density": 0.22,
		"ground_near": "#2d6a4f",
		"ground_far": "#52b788",
		"clouds_enabled": true,
		"cloud_count": 6,
		"cloud_speed": 18.0,
		"cloud_altitude": 0.26,
		"cloud_density": 0.85,
		"cloud_scale": 1.0,
		"cloud_color": "#ffffff",
		# 2D Lighting Settings
		"lighting_enabled": true,
		"ambient_color": "#c8d6e5",
		"sun_light_energy": 0.85,
		"point_light_energy": 0.25,
		"point_light_color": "#fff59d",
		"point_light_x": 0.50,
		"point_light_y": 0.45,
		"point_light_radius": 2.2,
		# 2D Camera Settings
		"cam_zoom": 1.0,
		"cam_pan_x": 0.0,
		"cam_pan_y": 0.0,
		"show_guides": false
	}

	var sim_time: float = 0.0
	var is_playing: bool = true
	var _is_panning: bool = false
	var _last_mouse_pos: Vector2 = Vector2.ZERO

	# Procedural & Loaded Textures Cache
	var default_bark_tex: ImageTexture
	var default_leaf_atlas_tex: ImageTexture
	var _tex_cache: Dictionary = {} # path -> ImageTexture

	func _init() -> void:
		stretch = true
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		size_flags_vertical = Control.SIZE_EXPAND_FILL
		custom_minimum_size = Vector2(400, 380)
		mouse_filter = Control.MOUSE_FILTER_STOP

		_generate_builtin_textures()

		viewport = SubViewport.new()
		viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		viewport.transparent_bg = false
		viewport.msaa_2d = Viewport.MSAA_4X
		add_child(viewport)

		# 2D Camera with Zoom & Pan
		camera = Camera2D.new()
		camera.anchor_mode = Camera2D.ANCHOR_MODE_FIXED_TOP_LEFT
		camera.enabled = true
		viewport.add_child(camera)

		# Layer 1: Sky, Clouds & Horizon (Light Mask 2 so sky stays bright while trees receive 2D light)
		bg_canvas = _BackdropCanvas.new(self)
		bg_canvas.light_mask = 2
		viewport.add_child(bg_canvas)

		# Layer 2: Lit Trees & Foliage (Light Mask 1)
		tree_canvas = _BotanicalCanvas.new(self)
		tree_canvas.light_mask = 1
		viewport.add_child(tree_canvas)

		# 2D Lighting Rig (affects Light Mask 1)
		canvas_modulate = CanvasModulate.new()
		viewport.add_child(canvas_modulate)

		sun_light = DirectionalLight2D.new()
		sun_light.range_item_cull_mask = 1
		sun_light.blend_mode = Light2D.BLEND_MODE_ADD
		viewport.add_child(sun_light)

		point_light = PointLight2D.new()
		point_light.range_item_cull_mask = 1
		point_light.blend_mode = Light2D.BLEND_MODE_ADD
		point_light.texture = _create_radial_light_texture(256)
		viewport.add_child(point_light)

	func _generate_builtin_textures() -> void:
		# 1. Procedural Bark Fiber Texture (128x128)
		var bark_img := Image.create(128, 128, false, Image.FORMAT_RGBA8)
		var noise := FastNoiseLite.new()
		noise.seed = 77
		noise.frequency = 0.08
		for y in range(128):
			for x in range(128):
				# Vertical furrowed wood grain
				var furrow := noise.get_noise_2d(float(x) * 2.8, float(y) * 0.35)
				var grain := sin(float(x) * 0.45 + furrow * 4.0) * 0.15
				var shade := clampf(0.75 + furrow * 0.25 + grain, 0.35, 1.0)
				bark_img.set_pixel(x, y, Color(shade, shade * 0.96, shade * 0.92, 1.0))
		default_bark_tex = ImageTexture.create_from_image(bark_img)

		# 2. Procedural 2x2 Leaf Texture Atlas (128x128 -> four 64x64 botanical sprites)
		var atlas_img := Image.create(128, 128, false, Image.FORMAT_RGBA8)
		atlas_img.fill(Color(0, 0, 0, 0))
		for tile_y in range(2):
			for tile_x in range(2):
				var tile_id := tile_y * 2 + tile_x
				var ox := tile_x * 64
				var oy := tile_y * 64
				for py in range(64):
					for px in range(64):
						var u := (float(px) - 32.0) / 28.0
						var v := (float(py) - 32.0) / 28.0
						var inside := false
						var vein := 0.0
						match tile_id:
							0: # Classic Ovate Leaf with midrib vein
								var width_profile := sqrt(maxf(0.0, 1.0 - v * v)) * (1.0 - v * 0.25)
								inside = absf(u) <= width_profile * 0.68 and absf(v) <= 0.92
								vein = 1.0 - clampf(absf(u) * 8.0, 0.0, 1.0) * 0.2
							1: # Serrated / Lanceolate Leaf
								var serration := 1.0 + 0.14 * sin(v * 22.0)
								var w_prof := sqrt(maxf(0.0, 1.0 - v * v)) * 0.52 * serration
								inside = absf(u) <= w_prof and absf(v) <= 0.95
								vein = 1.0 - clampf(absf(u) * 9.0, 0.0, 1.0) * 0.22
							2: # Three-Lobed Maple / Oak Leaf
								var angle := atan2(v, u)
								var dist := sqrt(u * u + v * v)
								var lobe_r := 0.62 + 0.28 * cos(angle * 3.0)
								inside = dist <= lobe_r and v < 0.75
								vein = 0.92 + 0.08 * cos(angle * 3.0)
							3: # Botanical Blossom / Needle Cluster
								var d1 := Vector2(u + 0.28, v + 0.22).length()
								var d2 := Vector2(u - 0.30, v + 0.15).length()
								var d3 := Vector2(u + 0.05, v - 0.30).length()
								var d4 := Vector2(u - 0.22, v - 0.25).length()
								inside = d1 < 0.34 or d2 < 0.32 or d3 < 0.35 or d4 < 0.30
								vein = 0.95
						if inside:
							var rim := clampf(1.08 - (u * u + v * v) * 0.18, 0.78, 1.0) * vein
							atlas_img.set_pixel(ox + px, oy + py, Color(rim, rim, rim, 1.0))
		default_leaf_atlas_tex = ImageTexture.create_from_image(atlas_img)

	func _create_radial_light_texture(res: int) -> ImageTexture:
		var img := Image.create(res, res, false, Image.FORMAT_RGBA8)
		var half := float(res) * 0.5
		for y in range(res):
			for x in range(res):
				var d := Vector2(float(x) - half, float(y) - half).length() / half
				var falloff := pow(clampf(1.0 - d, 0.0, 1.0), 2.0)
				img.set_pixel(x, y, Color(1.0, 1.0, 1.0, falloff))
		return ImageTexture.create_from_image(img)

	func resolve_texture(path: String, fallback: ImageTexture) -> Texture2D:
		if path.is_empty():
			return fallback
		if _tex_cache.has(path):
			return _tex_cache[path]

		if FileAccess.file_exists(path):
			var img := Image.load_from_file(path)
			if img and not img.is_empty():
				var tex := ImageTexture.create_from_image(img)
				_tex_cache[path] = tex
				return tex
		elif OS.has_feature("web") and not path.is_absolute_path():
			# Async HTTP fetch for Web / SCORM relative assets
			_tex_cache[path] = fallback
			var http := HTTPRequest.new()
			add_child(http)
			http.request_completed.connect(func(_res: int, code: int, _hdrs: PackedStringArray, body: PackedByteArray):
				if code == 200 and not body.is_empty():
					var img := Image.new()
					var err := img.load_png_from_buffer(body)
					if err != OK:
						err = img.load_jpg_from_buffer(body)
					if err != OK:
						err = img.load_webp_from_buffer(body)
					if err == OK:
						_tex_cache[path] = ImageTexture.create_from_image(img)
						force_redraw()
				http.queue_free()
			)
			http.request("./" + path)
		return fallback

	func _gui_input(event: InputEvent) -> void:
		if event is InputEventMouseButton:
			var mb := event as InputEventMouseButton
			if mb.pressed:
				if mb.button_index == MOUSE_BUTTON_WHEEL_UP:
					set_camera_zoom(float(env_settings.get("cam_zoom", 1.0)) * 1.12)
					accept_event()
				elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
					set_camera_zoom(float(env_settings.get("cam_zoom", 1.0)) / 1.12)
					accept_event()
				elif mb.button_index == MOUSE_BUTTON_MIDDLE or mb.button_index == MOUSE_BUTTON_LEFT:
					_is_panning = true
					_last_mouse_pos = mb.position
					accept_event()
			else:
				if mb.button_index == MOUSE_BUTTON_MIDDLE or mb.button_index == MOUSE_BUTTON_LEFT:
					_is_panning = false
		elif event is InputEventMouseMotion and _is_panning:
			var mm := event as InputEventMouseMotion
			var delta := mm.position - _last_mouse_pos
			_last_mouse_pos = mm.position
			var z := maxf(float(env_settings.get("cam_zoom", 1.0)), 0.1)
			env_settings["cam_pan_x"] = float(env_settings.get("cam_pan_x", 0.0)) - delta.x / z
			env_settings["cam_pan_y"] = float(env_settings.get("cam_pan_y", 0.0)) - delta.y / z
			_sync_camera_and_lights()
			force_redraw()
			accept_event()

	func set_camera_zoom(new_zoom: float) -> void:
		env_settings["cam_zoom"] = clampf(new_zoom, 0.35, 3.5)
		_sync_camera_and_lights()
		force_redraw()

	func reset_camera() -> void:
		env_settings["cam_zoom"] = 1.0
		env_settings["cam_pan_x"] = 0.0
		env_settings["cam_pan_y"] = 0.0
		_sync_camera_and_lights()
		force_redraw()

	func _process(delta: float) -> void:
		if is_playing:
			sim_time += delta
			force_redraw()

	func force_redraw() -> void:
		var vsize := Vector2(viewport.size)
		if vsize.x > 1.0 and vsize.y > 1.0:
			bg_canvas.size = vsize
			tree_canvas.size = vsize
		_sync_camera_and_lights()
		bg_canvas.queue_redraw()
		tree_canvas.queue_redraw()

	func _sync_camera_and_lights() -> void:
		var vsize := Vector2(viewport.size)
		if vsize.x <= 1.0 or vsize.y <= 1.0:
			return

		# Sync Camera2D Zoom & Pan
		var z := clampf(float(env_settings.get("cam_zoom", 1.0)), 0.35, 3.5)
		camera.zoom = Vector2(z, z)
		var pan := Vector2(
			float(env_settings.get("cam_pan_x", 0.0)),
			float(env_settings.get("cam_pan_y", 0.0))
		)
		# Zoom around viewport center
		var center_offset := (vsize * 0.5) * (1.0 - 1.0 / z)
		camera.position = center_offset + pan

		# Sync 2D Lighting System
		var lit: bool = bool(env_settings.get("lighting_enabled", true))
		sun_light.visible = lit
		point_light.visible = lit
		if not lit:
			canvas_modulate.color = Color.WHITE
			return

		canvas_modulate.color = Color(env_settings.get("ambient_color", "#c8d6e5"))

		var sun_col := Color(env_settings.get("sun_color", "#fff3b0"))
		sun_light.color = sun_col
		sun_light.energy = float(env_settings.get("sun_light_energy", 0.85))
		var az := float(env_settings.get("sun_azimuth", 0.74))
		var el := float(env_settings.get("sun_elevation", 0.65))
		var sun_dir := Vector2(0.5 - az, el).normalized()
		sun_light.rotation = sun_dir.angle()

		point_light.color = Color(env_settings.get("point_light_color", "#fff59d"))
		point_light.energy = float(env_settings.get("point_light_energy", 0.25))
		point_light.texture_scale = float(env_settings.get("point_light_radius", 2.2))
		var px := vsize.x * float(env_settings.get("point_light_x", 0.50))
		var py := vsize.y * float(env_settings.get("point_light_y", 0.45))
		# Subtle gentle floating drift on the point light
		point_light.position = Vector2(
			px + sin(sim_time * 0.9) * 14.0,
			py + cos(sim_time * 1.2) * 8.0
		)

	func capture_clean_image() -> Image:
		var prev_guides: bool = env_settings.get("show_guides", false)
		env_settings["show_guides"] = false
		force_redraw()
		await RenderingServer.frame_post_draw
		var img: Image = viewport.get_texture().get_image()
		env_settings["show_guides"] = prev_guides
		force_redraw()
		return img

	# ==========================================================================
	# LAYER 1: ATMOSPHERE, CLOUDS & GROUND BACKDROP
	# ==========================================================================
	class _BackdropCanvas extends Control:
		var host: BotanicalViewport
		var _noise := FastNoiseLite.new()

		func _init(p_host: BotanicalViewport) -> void:
			host = p_host
			_noise.seed = 42
			_noise.frequency = 0.85

		func _draw() -> void:
			var rect := get_rect()
			if rect.size.x <= 1.0 or rect.size.y <= 1.0:
				return

			var env := host.env_settings
			var horizon_y := rect.size.y * 0.84
			var bg_mode: int = int(env.get("bg_mode", 0))

			var c_zenith := Color(env.get("sky_zenith", "#1e6091"))
			var c_horizon := Color(env.get("sky_horizon", "#99d98c"))
			var c_gnd_near := Color(env.get("ground_near", "#2d6a4f"))
			var c_gnd_far := Color(env.get("ground_far", "#52b788"))
			var haze: float = clampf(float(env.get("haze_density", 0.22)), 0.0, 1.0)

			if bg_mode == 1:
				draw_rect(Rect2(Vector2(-2000, -2000), Vector2(rect.size.x + 4000, horizon_y + 2000)), c_zenith.lerp(c_horizon, 0.35))
				draw_rect(Rect2(Vector2(-2000, horizon_y), Vector2(rect.size.x + 4000, rect.size.y + 2000)), c_gnd_near)
				draw_line(Vector2(-2000, horizon_y), Vector2(rect.size.x + 2000, horizon_y), c_gnd_near.darkened(0.15), 2.0)
			else:
				var sky_bands := 18
				for b in range(sky_bands):
					var t0 := float(b) / float(sky_bands)
					var t1 := float(b + 1) / float(sky_bands)
					var band_col := c_zenith.lerp(c_horizon, pow(t0, 1.35))
					var y0 := -1200.0 if b == 0 else t0 * horizon_y
					draw_rect(
						Rect2(Vector2(-2000, y0), Vector2(rect.size.x + 4000, t1 * horizon_y - y0 + 1.0)),
						band_col
					)

				var sun_pos := Vector2(
					rect.size.x * clampf(float(env.get("sun_azimuth", 0.74)), 0.05, 0.95),
					horizon_y * (1.0 - clampf(float(env.get("sun_elevation", 0.65)), 0.02, 0.95))
				)
				var sun_col := Color(env.get("sun_color", "#fff3b0"))
				var base_r := minf(rect.size.x, rect.size.y) * 0.045

				for ring in range(5, 0, -1):
					var r_mult := 1.0 + float(ring) * (0.9 + haze * 1.4)
					var alpha := (0.045 + haze * 0.03) * (1.0 - float(ring) / 6.0)
					draw_circle(sun_pos, base_r * r_mult, Color(sun_col.r, sun_col.g, sun_col.b, alpha))
				draw_circle(sun_pos, base_r, Color(sun_col.r, sun_col.g, sun_col.b, 0.92))

				_draw_distant_ridges(rect.size, horizon_y, c_horizon, c_gnd_far, haze)

			if bool(env.get("clouds_enabled", true)):
				_draw_procedural_clouds(rect.size, horizon_y, env)

			if bg_mode == 0:
				var gnd_bands := 8
				var gnd_h := rect.size.y - horizon_y
				var far_hazy := c_gnd_far.lerp(c_horizon, haze * 0.65)
				for g in range(gnd_bands):
					var gt0 := float(g) / float(gnd_bands)
					var gt1 := float(g + 1) / float(gnd_bands)
					var g_col := far_hazy.lerp(c_gnd_near, pow(gt0, 0.85))
					var h_ext := 1500.0 if g == gnd_bands - 1 else (gt1 - gt0) * gnd_h + 1.0
					draw_rect(
						Rect2(Vector2(-2000, horizon_y + gt0 * gnd_h), Vector2(rect.size.x + 4000, h_ext)),
						g_col
					)

		func _draw_distant_ridges(view_size: Vector2, horizon_y: float, c_horizon: Color, c_far: Color, haze: float) -> void:
			var steps := 48
			var start_x := -600.0
			var total_w := view_size.x + 1200.0
			var step_w := total_w / float(steps)
			var ridge_col := c_far.lerp(c_horizon, 0.45 + haze * 0.4)
			var pts := PackedVector2Array()
			pts.append(Vector2(start_x, horizon_y))
			for s in range(steps + 1):
				var x := start_x + float(s) * step_w
				var n := _noise.get_noise_2d(x * 0.004, 12.5)
				var h := (0.5 + 0.5 * n) * (horizon_y * 0.14)
				pts.append(Vector2(x, horizon_y - h))
			pts.append(Vector2(start_x + total_w, horizon_y))
			draw_colored_polygon(pts, ridge_col)

		func _draw_procedural_clouds(view_size: Vector2, horizon_y: float, env: Dictionary) -> void:
			var count: int = clampi(int(env.get("cloud_count", 6)), 0, 20)
			if count <= 0:
				return
			var speed: float = float(env.get("cloud_speed", 18.0))
			var altitude: float = clampf(float(env.get("cloud_altitude", 0.26)), 0.05, 0.75)
			var density: float = clampf(float(env.get("cloud_density", 0.85)), 0.0, 1.0)
			var c_scale: float = clampf(float(env.get("cloud_scale", 1.0)), 0.4, 2.2)
			var base_col := Color(env.get("cloud_color", "#ffffff"))
			var horizon_col := Color(env.get("sky_horizon", "#99d98c"))

			var span_w := view_size.x + 560.0
			for i in range(count):
				var fi := float(i)
				var depth_factor := 0.55 + 0.45 * fmod(fi * 0.37, 1.0)
				var start_x := fmod(fi * 217.3, span_w)
				var x := fmod(start_x + host.sim_time * speed * depth_factor, span_w) - 280.0
				var y_jitter := sin(fi * 2.4 + host.sim_time * 0.12) * 14.0
				var y := horizon_y * (altitude + fmod(fi * 0.13, 0.24)) + y_jitter

				var puff_r := (26.0 + fmod(fi * 11.0, 18.0)) * c_scale * depth_factor
				var alpha := density * (0.45 + 0.45 * depth_factor)
				var lit_col := Color(base_col.r, base_col.g, base_col.b, alpha)
				var shadow_col := base_col.lerp(horizon_col, 0.38)
				shadow_col.a = alpha * 0.75

				var morph := sin(host.sim_time * 0.45 + fi * 1.7) * 4.0 * c_scale
				var lobes := [
					Vector3(-puff_r * 1.25, puff_r * 0.18, puff_r * 0.72),
					Vector3(-puff_r * 0.55, -puff_r * 0.15 - morph * 0.4, puff_r * 0.95),
					Vector3(puff_r * 0.25, -puff_r * 0.28 + morph * 0.5, puff_r * 1.12),
					Vector3(puff_r * 1.05, -puff_r * 0.05, puff_r * 0.85),
					Vector3(puff_r * 1.65, puff_r * 0.22, puff_r * 0.62)
				]
				for lobe in lobes:
					draw_circle(Vector2(x + lobe.x, y + lobe.y + puff_r * 0.16), lobe.z * 0.96, shadow_col)
				for lobe in lobes:
					draw_circle(Vector2(x + lobe.x, y + lobe.y), lobe.z, lit_col)

	# ==========================================================================
	# LAYER 2: LIT PROCEDURAL TREES (TEXTURED BARK + LEAF ATLAS)
	# ==========================================================================
	class _BotanicalCanvas extends Control:
		var host: BotanicalViewport
		var _noise := FastNoiseLite.new()

		func _init(p_host: BotanicalViewport) -> void:
			host = p_host
			_noise.seed = 42
			_noise.frequency = 0.85

		func _draw() -> void:
			var rect := get_rect()
			if rect.size.x <= 1.0 or rect.size.y <= 1.0:
				return

			var env := host.env_settings
			var horizon_y := rect.size.y * 0.84
			var bg_mode: int = int(env.get("bg_mode", 0))
			var c_horizon := Color(env.get("sky_horizon", "#99d98c"))
			var haze: float = clampf(float(env.get("haze_density", 0.22)), 0.0, 1.0)

			var draw_order: Array[int] = []
			for i in range(host.trees.size()):
				draw_order.append(i)
			draw_order.sort_custom(func(a: int, b: int) -> bool:
				return float(host.trees[a].get("pos_y_offset", 6.0)) < float(host.trees[b].get("pos_y_offset", 6.0))
			)

			for idx in draw_order:
				var t: Dictionary = host.trees[idx]
				var y_off := float(t.get("pos_y_offset", 6.0))
				var root_pos := Vector2(
					rect.size.x * float(t.get("pos_x", 0.5)),
					horizon_y + y_off
				)
				_draw_tree(t, root_pos, idx == host.selected_index and env.get("show_guides", false), c_horizon, haze, bg_mode)

			# Draw subtle PointLight2D gizmo when guides are enabled
			if env.get("show_guides", false) and bool(env.get("lighting_enabled", true)):
				draw_circle(host.point_light.position, 6.0, Color(host.point_light.color.r, host.point_light.color.g, host.point_light.color.b, 0.7))
				draw_arc(host.point_light.position, 12.0, 0.0, TAU, 24, Color(1, 1, 1, 0.45), 1.5)

		func _draw_tree(t: Dictionary, root_pos: Vector2, is_selected: bool, c_horizon: Color, haze: float, bg_mode: int) -> void:
			var max_depth: int = clampi(int(t.get("depth", 7)), 1, 10)
			var trunk_len: float = float(t.get("trunk_length", 85.0))
			var trunk_thick: float = float(t.get("trunk_thickness", 12.0))
			var len_decay: float = float(t.get("length_decay", 0.76))
			var thick_decay: float = float(t.get("thickness_decay", 0.68))

			var base_spread: float = float(t.get("branch_angle", 26.0))
			var left_deg: float = float(t.get("left_branch_angle", base_spread))
			var right_deg: float = float(t.get("right_branch_angle", base_spread))
			var trunk_lean_deg: float = float(t.get("trunk_lean", 0.0))
			var asym_deg: float = float(t.get("asymmetry", 2.0))
			var tropism: float = float(t.get("gravitropism", -0.06))
			var curl: float = float(t.get("curl", 0.0))
			var tree_seed: int = int(t.get("seed", 101))

			var bark_col := Color(t.get("bark_color", "#5d4037"))
			var tip_col := Color(t.get("tip_color", "#8d6e63"))
			var leaf_col := Color(t.get("leaf_color", "#43a047"))

			if bg_mode == 0 and haze > 0.01:
				var y_off := float(t.get("pos_y_offset", 6.0))
				var depth_fade := clampf((16.0 - y_off) / 28.0, 0.0, 0.55) * haze
				bark_col = bark_col.lerp(c_horizon, depth_fade)
				tip_col = tip_col.lerp(c_horizon, depth_fade)
				leaf_col = leaf_col.lerp(c_horizon, depth_fade)

			var leaf_size: float = float(t.get("leaf_size", 8.0))
			var leaf_variance: float = float(t.get("leaf_size_variance", 0.45))
			var leaf_density: float = float(t.get("leaf_density", 0.85))
			var flexibility: float = float(t.get("flexibility", 1.0))

			# Bark & Leaf Atlas Texture Resolution
			var use_bark_tex: bool = bool(t.get("use_bark_texture", true))
			var bark_tex: Texture2D = null
			if use_bark_tex:
				bark_tex = host.resolve_texture(t.get("bark_texture_path", ""), host.default_bark_tex)

			var use_leaf_atlas: bool = bool(t.get("use_leaf_atlas", true))
			var leaf_tex: Texture2D = null
			if use_leaf_atlas:
				leaf_tex = host.resolve_texture(t.get("leaf_atlas_path", ""), host.default_leaf_atlas_tex)
			var atlas_cols: int = maxi(int(t.get("leaf_atlas_cols", 2)), 1)
			var atlas_rows: int = maxi(int(t.get("leaf_atlas_rows", 2)), 1)

			if is_selected:
				draw_circle(root_pos, 7.5, Color(1.0, 0.85, 0.2, 0.9))

			_draw_branch_recursive(
				root_pos,
				-PI * 0.5 + deg_to_rad(trunk_lean_deg),
				trunk_len,
				trunk_thick,
				0,
				max_depth,
				len_decay,
				thick_decay,
				deg_to_rad(left_deg),
				deg_to_rad(right_deg),
				deg_to_rad(asym_deg),
				tropism,
				curl,
				tree_seed,
				bark_col,
				tip_col,
				leaf_col,
				leaf_size,
				leaf_variance,
				leaf_density,
				flexibility,
				0.0,
				bark_tex,
				leaf_tex,
				atlas_cols,
				atlas_rows
			)

		func _draw_branch_recursive(
			pos: Vector2,
			angle: float,
			length: float,
			thickness: float,
			depth: int,
			max_depth: int,
			len_decay: float,
			thick_decay: float,
			left_angle: float,
			right_angle: float,
			asym: float,
			tropism: float,
			curl: float,
			seed_val: int,
			bark_col: Color,
			tip_col: Color,
			leaf_col: Color,
			leaf_size: float,
			leaf_variance: float,
			leaf_density: float,
			flexibility: float,
			phase_accum: float,
			bark_tex: Texture2D,
			leaf_tex: Texture2D,
			atlas_cols: int,
			atlas_rows: int
		) -> void:
			var t_ratio := float(depth) / float(maxi(max_depth, 1))

			var w_speed: float = float(host.env_settings.get("wind_speed", 1.25))
			var w_strength: float = float(host.env_settings.get("wind_strength", 0.18))
			var turb: float = float(host.env_settings.get("turbulence", 0.35))
			var gust_freq: float = float(host.env_settings.get("gust_frequency", 0.65))

			var time_val := host.sim_time * w_speed
			var gust := 0.65 + 0.35 * sin(host.sim_time * gust_freq + pos.x * 0.005)
			var harmonic := sin(time_val * 2.1 - phase_accum * 1.4 + float(seed_val % 17))
			var eddy := _noise.get_noise_2d(pos.x * 0.015 + time_val * 0.7, pos.y * 0.015) * turb

			var bend_factor := pow(t_ratio + 0.15, 1.45) * flexibility
			var wind_deflection := (w_strength * gust * (0.6 + 0.4 * harmonic) + eddy * w_strength) * bend_factor

			var target_grav := -PI * 0.5 if tropism < 0.0 else PI * 0.5
			var grav_pull := wrapf(target_grav - angle, -PI, PI) * absf(tropism) * t_ratio

			var final_angle := angle + wind_deflection + grav_pull + curl * t_ratio
			var dir := Vector2(cos(final_angle), sin(final_angle))
			var perp := Vector2(-dir.y, dir.x)
			var end_pos := pos + dir * length

			var seg_color := bark_col.lerp(tip_col, t_ratio)
			var w0 := maxf(thickness * 0.5, 0.75)
			var w1 := maxf(thickness * thick_decay * 0.5, 0.6)

			# Render Trunk & Branch Segment (Textured Quad or Smooth Vector Line)
			if bark_tex != null and w0 > 1.1:
				var quad := PackedVector2Array([
					pos - perp * w0,
					pos + perp * w0,
					end_pos + perp * w1,
					end_pos - perp * w1
				])
				var v_repeat := maxf(length / 32.0, 0.5)
				var uvs := PackedVector2Array([
					Vector2(0.0, 0.0),
					Vector2(1.0, 0.0),
					Vector2(1.0, v_repeat),
					Vector2(0.0, v_repeat)
				])
				draw_colored_polygon(quad, seg_color, uvs, bark_tex)
			else:
				draw_line(pos, end_pos, seg_color, maxf(thickness, 1.0), true)

			var node_hash = abs((seed_val * 73856093) ^ (depth * 19349663) ^ int(phase_accum * 1000.0))
			var rand_norm := float(node_hash % 1000) / 1000.0

			if depth >= max_depth:
				if leaf_size > 0.5 and rand_norm <= leaf_density:
					var size_mult := clampf(1.0 + (rand_norm - 0.5) * 2.0 * leaf_variance, 0.35, 2.2)
					var actual_size := leaf_size * size_mult
					var l_col := leaf_col.lightened((rand_norm - 0.5) * 0.22)

					if leaf_tex != null:
						# Pick deterministic sub-tile from the Texture Atlas
						var total_tiles := atlas_cols * atlas_rows
						var tile_idx = (node_hash / 7) % total_tiles
						var tx = tile_idx % atlas_cols
						var ty = tile_idx / atlas_cols
						var du := 1.0 / float(atlas_cols)
						var dv := 1.0 / float(atlas_rows)
						var u0 := float(tx) * du
						var v0 := float(ty) * dv

						var half_w := actual_size * 1.15
						var leaf_len := actual_size * 2.3
						var leaf_quad := PackedVector2Array([
							pos - perp * half_w,
							pos + perp * half_w,
							pos + dir * leaf_len + perp * half_w,
							pos + dir * leaf_len - perp * half_w
						])
						var leaf_uvs := PackedVector2Array([
							Vector2(u0, v0 + dv),
							Vector2(u0 + du, v0 + dv),
							Vector2(u0 + du, v0),
							Vector2(u0, v0)
						])
						draw_colored_polygon(leaf_quad, l_col, leaf_uvs, leaf_tex)
					else:
						var p1 := end_pos + dir * actual_size * 1.4
						var p2 := end_pos + dir * (actual_size * 0.4) + perp * (actual_size * 0.55)
						var p3 := end_pos + dir * (actual_size * 0.4) - perp * (actual_size * 0.55)
						draw_colored_polygon(PackedVector2Array([end_pos, p2, p1, p3]), l_col)
				return

			var avg_spread := (left_angle + right_angle) * 0.5
			var jitter := (rand_norm - 0.5) * avg_spread * 0.35
			var next_len := length * len_decay * (0.92 + rand_norm * 0.16)
			var next_thick := thickness * thick_decay

			_draw_branch_recursive(
				end_pos, final_angle - left_angle + asym + jitter, next_len, next_thick,
				depth + 1, max_depth, len_decay, thick_decay, left_angle, right_angle, asym,
				tropism, curl, seed_val + 11, bark_col, tip_col, leaf_col,
				leaf_size, leaf_variance, leaf_density, flexibility, phase_accum + 0.55,
				bark_tex, leaf_tex, atlas_cols, atlas_rows
			)

			_draw_branch_recursive(
				end_pos, final_angle + right_angle + asym - jitter, next_len * 0.96, next_thick,
				depth + 1, max_depth, len_decay, thick_decay, left_angle, right_angle, asym,
				tropism, curl, seed_val + 29, bark_col, tip_col, leaf_col,
				leaf_size, leaf_variance, leaf_density, flexibility, phase_accum + 0.72,
				bark_tex, leaf_tex, atlas_cols, atlas_rows
			)

			if depth < 2 and rand_norm > 0.55:
				_draw_branch_recursive(
					end_pos, final_angle + asym * 0.5, next_len * 0.88, next_thick * 0.85,
					depth + 1, max_depth, len_decay, thick_decay, left_angle, right_angle, asym,
					tropism, curl, seed_val + 53, bark_col, tip_col, leaf_col,
					leaf_size, leaf_variance, leaf_density, flexibility, phase_accum + 0.4,
					bark_tex, leaf_tex, atlas_cols, atlas_rows
				)


# ==============================================================================
# EDITOR WIDGET IMPLEMENTATION
# ==============================================================================
var botanical_view: BotanicalViewport
var tree_selector: OptionButton
var tree_count_spin: SpinBox
var scheme_selector: OptionButton
var bg_mode_selector: OptionButton
var clouds_enabled_check: CheckBox
var lighting_enabled_check: CheckBox
var use_bark_tex_check: CheckBox
var use_leaf_atlas_check: CheckBox
var atlas_cols_spin: SpinBox
var atlas_rows_spin: SpinBox
var bark_tex_label: Label
var leaf_tex_label: Label

var sliders: Dictionary = {}
var color_pickers: Dictionary = {}
var env_sliders: Dictionary = {}
var env_colors: Dictionary = {}
var prompt_edit: TextEdit
var goal_edit: LineEdit
var hide_gui_check: CheckBox
var allow_add_trees_check: CheckBox

var texture_file_dialog: FileDialog
var preset_file_dialog: FileDialog
var export_dir_dialog: FileDialog
var render_frames_spin: SpinBox
var render_fps_spin: SpinBox
var status_label: Label
var _is_loading_ui: bool = false
var _pending_tex_target: String = "" # "bark_texture_path" or "leaf_atlas_path"

static func default_tree(index: int = 0) -> Dictionary:
	var offsets := [0.5, 0.26, 0.74, 0.38, 0.62, 0.16, 0.84, 0.44, 0.56, 0.21, 0.79, 0.33]
	var y_offsets := [8.0, 4.0, 12.0, 2.0, 14.0, 6.0, 10.0, 0.0, 16.0, 5.0, 9.0, 3.0]
	var scales := [1.0, 0.82, 0.88, 0.74, 0.78, 0.70, 0.72, 0.68, 0.85, 0.76, 0.80, 0.72]
	var scheme_names := TREE_COLOR_SCHEMES.keys()
	var chosen_scheme: String = scheme_names[index % scheme_names.size()]
	var pal: Dictionary = TREE_COLOR_SCHEMES[chosen_scheme]
	var s: float = scales[index % scales.size()]
	return {
		"name": "Tree %d" % (index + 1),
		"color_scheme": chosen_scheme,
		"pos_x": offsets[index % offsets.size()],
		"pos_y_offset": y_offsets[index % y_offsets.size()],
		"seed": 101 + index * 37,
		"depth": 7,
		"trunk_length": 88.0 * s,
		"trunk_thickness": 14.0 * s,
		"trunk_lean": 0.0,
		"length_decay": 0.76,
		"thickness_decay": 0.68,
		"branch_angle": 26.0,
		"left_branch_angle": 26.0,
		"right_branch_angle": 26.0,
		"asymmetry": 2.0,
		"gravitropism": -0.06,
		"curl": 0.0,
		"leaf_size": 8.0,
		"leaf_size_variance": 0.45,
		"leaf_density": 0.85,
		"flexibility": 1.0,
		"bark_color": pal["bark_color"],
		"tip_color": pal["tip_color"],
		"leaf_color": pal["leaf_color"],
		"use_bark_texture": true,
		"bark_texture_path": "",
		"use_leaf_atlas": true,
		"leaf_atlas_path": "",
		"leaf_atlas_cols": 2,
		"leaf_atlas_rows": 2
	}

static func generate_random_forest(count: int) -> Array[Dictionary]:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var forest: Array[Dictionary] = []
	var scheme_names := TREE_COLOR_SCHEMES.keys()
	var primary_scheme: String = scheme_names[rng.randi() % scheme_names.size()]
	var secondary_scheme: String = scheme_names[rng.randi() % scheme_names.size()]

	for i in range(count):
		var chosen_scheme := primary_scheme if rng.randf() < 0.65 else secondary_scheme
		var pal: Dictionary = TREE_COLOR_SCHEMES[chosen_scheme]

		var band := (float(i) + 0.5) / float(maxi(count, 1))
		var pos_x := clampf(band + rng.randf_range(-0.07, 0.07), 0.06, 0.94)
		var y_offset := rng.randf_range(-6.0, 22.0)
		var depth_scale := lerpf(0.58, 1.12, (y_offset + 6.0) / 28.0)

		var archetype := rng.randi() % 4
		var left_ang := 25.0
		var right_ang := 25.0
		var grav := -0.06
		var len_decay := 0.76
		var lean := rng.randf_range(-6.0, 6.0)
		var leaf_sz := rng.randf_range(6.5, 11.5)

		match archetype:
			0:
				left_ang = rng.randf_range(24.0, 38.0)
				right_ang = rng.randf_range(24.0, 38.0)
				grav = rng.randf_range(-0.12, 0.02)
				len_decay = rng.randf_range(0.73, 0.80)
			1:
				left_ang = rng.randf_range(11.0, 20.0)
				right_ang = rng.randf_range(11.0, 20.0)
				grav = rng.randf_range(-0.26, -0.14)
				len_decay = rng.randf_range(0.78, 0.84)
			2:
				left_ang = rng.randf_range(28.0, 44.0)
				right_ang = rng.randf_range(28.0, 44.0)
				grav = rng.randf_range(0.14, 0.30)
				len_decay = rng.randf_range(0.75, 0.82)
			3:
				left_ang = rng.randf_range(12.0, 22.0)
				right_ang = rng.randf_range(30.0, 48.0)
				lean = rng.randf_range(4.0, 14.0)
				grav = rng.randf_range(-0.08, 0.06)

		var avg_ang := (left_ang + right_ang) * 0.5
		forest.append({
			"name": "Forest Tree %d" % (i + 1),
			"color_scheme": chosen_scheme,
			"pos_x": pos_x,
			"pos_y_offset": y_offset,
			"seed": rng.randi_range(1, 999),
			"depth": clampi(6 + (1 if depth_scale > 0.85 else 0), 5, 7),
			"trunk_length": rng.randf_range(68.0, 112.0) * depth_scale,
			"trunk_thickness": rng.randf_range(10.0, 17.0) * depth_scale,
			"trunk_lean": lean,
			"length_decay": len_decay,
			"thickness_decay": rng.randf_range(0.64, 0.72),
			"branch_angle": avg_ang,
			"left_branch_angle": left_ang,
			"right_branch_angle": right_ang,
			"asymmetry": rng.randf_range(-6.0, 6.0),
			"gravitropism": grav,
			"curl": rng.randf_range(-0.08, 0.08),
			"leaf_size": leaf_sz * depth_scale,
			"leaf_size_variance": rng.randf_range(0.3, 0.65),
			"leaf_density": rng.randf_range(0.65, 0.98),
			"flexibility": rng.randf_range(0.65, 1.45),
			"bark_color": pal["bark_color"],
			"tip_color": pal["tip_color"],
			"leaf_color": pal["leaf_color"],
			"use_bark_texture": true,
			"bark_texture_path": "",
			"use_leaf_atlas": true,
			"leaf_atlas_path": "",
			"leaf_atlas_cols": 2,
			"leaf_atlas_rows": 2
		})
	return forest

func _setup_widget() -> void:
	var vbox = vb
	vbox.size_flags_horizontal =Control.SIZE_EXPAND_FILL
	vbox.size_flags_vertical =Control.SIZE_EXPAND_FILL
	vbox.custom_minimum_size = Vector2(0,4)
	vbox.add_child(_build_standard_header("Tree Form & Motion"))

	# Top Action Bar: Grove, Camera Zoom/Pan Controls, Random Forest, Save/Load
	var top_bar := HFlowContainer.new()
	top_bar.add_theme_constant_override("h_separation", 8)
	top_bar.add_theme_constant_override("v_separation", 6)
	vbox.add_child(top_bar)

	tree_selector = OptionButton.new()
	tree_selector.custom_minimum_size = Vector2(125, 0)
	tree_selector.item_selected.connect(_on_tree_selected)
	top_bar.add_child(tree_selector)

	var count_lbl := Label.new()
	count_lbl.text = "Trees:"
	top_bar.add_child(count_lbl)

	tree_count_spin = SpinBox.new()
	tree_count_spin.min_value = 1
	tree_count_spin.max_value = 15
	tree_count_spin.value = 1
	tree_count_spin.custom_minimum_size = Vector2(72, 0)
	tree_count_spin.value_changed.connect(_on_tree_count_changed)
	top_bar.add_child(tree_count_spin)

	var random_forest_btn := Button.new()
	random_forest_btn.text = "🌲 Random Forest"
	random_forest_btn.pressed.connect(_on_random_forest_pressed)
	top_bar.add_child(random_forest_btn)

	var dup_tree_btn := Button.new()
	dup_tree_btn.text = "Duplicate"
	dup_tree_btn.pressed.connect(_on_duplicate_tree)
	top_bar.add_child(dup_tree_btn)

	# 2D Camera Controls
	var zoom_in_btn := Button.new()
	zoom_in_btn.text = "🔍+"
	zoom_in_btn.tooltip_text = "Zoom In (or Mouse Wheel Up)"
	zoom_in_btn.pressed.connect(func():
		botanical_view.set_camera_zoom(float(botanical_view.env_settings.get("cam_zoom", 1.0)) * 1.18)
	)
	top_bar.add_child(zoom_in_btn)

	var zoom_out_btn := Button.new()
	zoom_out_btn.text = "🔍-"
	zoom_out_btn.tooltip_text = "Zoom Out (or Mouse Wheel Down)"
	zoom_out_btn.pressed.connect(func():
		botanical_view.set_camera_zoom(float(botanical_view.env_settings.get("cam_zoom", 1.0)) / 1.18)
	)
	top_bar.add_child(zoom_out_btn)

	var reset_cam_btn := Button.new()
	reset_cam_btn.text = "Reset View"
	reset_cam_btn.tooltip_text = "Reset Camera Zoom & Pan (Drag canvas to pan)"
	reset_cam_btn.pressed.connect(func():
		botanical_view.reset_camera()
	)
	top_bar.add_child(reset_cam_btn)

	var play_btn := Button.new()
	play_btn.text = "⏯ Play/Pause"
	play_btn.pressed.connect(func():
		botanical_view.is_playing = not botanical_view.is_playing
	)
	top_bar.add_child(play_btn)

	var save_preset_btn := Button.new()
	save_preset_btn.text = "💾 Save"
	save_preset_btn.pressed.connect(_on_save_preset_pressed)
	top_bar.add_child(save_preset_btn)

	var load_preset_btn := Button.new()
	load_preset_btn.text = "📂 Load"
	load_preset_btn.pressed.connect(_on_load_preset_pressed)
	top_bar.add_child(load_preset_btn)

	# Main Split
	var split := HSplitContainer.new()
	split.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	split.custom_minimum_size = Vector2(0, 430)
	vbox.add_child(split)

	botanical_view = BotanicalViewport.new()
	botanical_view.env_settings["show_guides"] = true
	split.add_child(botanical_view)

	var tabs := TabContainer.new()
	tabs.custom_minimum_size = Vector2(375, 0)
	tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	split.add_child(tabs)

	# ==========================================================================
	# TAB 1: Tree Form & Branching Angles
	# ==========================================================================
	var form_scroll := ScrollContainer.new()
	form_scroll.name = "Tree Form"
	tabs.add_child(form_scroll)
	var form_box := VBoxContainer.new()
	form_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	form_scroll.add_child(form_box)

	var scheme_row := HBoxContainer.new()
	form_box.add_child(scheme_row)
	var scheme_lbl := Label.new()
	scheme_lbl.text = "Color Scheme:"
	scheme_lbl.custom_minimum_size = Vector2(115, 0)
	scheme_row.add_child(scheme_lbl)

	scheme_selector = OptionButton.new()
	scheme_selector.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for s_name in TREE_COLOR_SCHEMES.keys():
		scheme_selector.add_item(s_name)
	scheme_selector.add_item("Custom")
	scheme_selector.item_selected.connect(_on_scheme_selected)
	scheme_row.add_child(scheme_selector)

	var color_row := HBoxContainer.new()
	form_box.add_child(color_row)
	_add_tree_color(color_row, "bark_color", "Bark")
	_add_tree_color(color_row, "tip_color", "Twigs")
	_add_tree_color(color_row, "leaf_color", "Leaves")

	form_box.add_child(HSeparator.new())

	_add_master_spread_slider(form_box)
	_add_tree_slider(form_box, "left_branch_angle", "Left Branch Angle (°)", 2.0, 75.0, 0.5)
	_add_tree_slider(form_box, "right_branch_angle", "Right Branch Angle (°)", 2.0, 75.0, 0.5)
	_add_tree_slider(form_box, "trunk_lean", "Trunk Lean (°)", -35.0, 35.0, 0.5)
	_add_tree_slider(form_box, "asymmetry", "Crown Bias (°)", -25.0, 25.0, 0.5)

	form_box.add_child(HSeparator.new())

	_add_tree_slider(form_box, "pos_x", "Horizontal Position", 0.04, 0.96, 0.01)
	_add_tree_slider(form_box, "pos_y_offset", "Depth Offset (Y)", -10.0, 26.0, 1.0)
	_add_tree_slider(form_box, "seed", "Genetic Seed", 1, 999, 1)
	_add_tree_slider(form_box, "depth", "Branching Depth", 2, 9, 1)
	_add_tree_slider(form_box, "trunk_length", "Trunk Length", 30.0, 160.0, 1.0)
	_add_tree_slider(form_box, "trunk_thickness", "Trunk Thickness", 2.0, 28.0, 0.5)
	_add_tree_slider(form_box, "length_decay", "Length Ratio", 0.55, 0.90, 0.01)
	_add_tree_slider(form_box, "thickness_decay", "Taper Ratio", 0.45, 0.88, 0.01)
	_add_tree_slider(form_box, "gravitropism", "Gravitropism", -0.45, 0.45, 0.01)
	_add_tree_slider(form_box, "curl", "Branch Curl", -0.25, 0.25, 0.01)
	_add_tree_slider(form_box, "flexibility", "Wood Flexibility", 0.0, 2.5, 0.05)

	# ==========================================================================
	# TAB 2: Bark Textures & Leaf Texture Atlas
	# ==========================================================================
	var tex_scroll := ScrollContainer.new()
	tex_scroll.name = "Textures & Atlas"
	tabs.add_child(tex_scroll)
	var tex_box := VBoxContainer.new()
	tex_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tex_scroll.add_child(tex_box)

	var bark_hdr := Label.new()
	bark_hdr.text = "🪵 Trunk & Branch Bark Texture:"
	tex_box.add_child(bark_hdr)

	use_bark_tex_check = CheckBox.new()
	use_bark_tex_check.text = "Enable Bark Texture Mapping"
	use_bark_tex_check.button_pressed = true
	use_bark_tex_check.toggled.connect(func(pressed: bool):
		if _is_loading_ui or botanical_view.trees.is_empty(): return
		botanical_view.trees[botanical_view.selected_index]["use_bark_texture"] = pressed
		botanical_view.force_redraw()
	)
	tex_box.add_child(use_bark_tex_check)

	var bark_btn_row := HBoxContainer.new()
	tex_box.add_child(bark_btn_row)
	var load_bark_btn := Button.new()
	load_bark_btn.text = "Load Bark PNG..."
	load_bark_btn.pressed.connect(_on_browse_texture.bind("bark_texture_path"))
	bark_btn_row.add_child(load_bark_btn)

	var clear_bark_btn := Button.new()
	clear_bark_btn.text = "Use Built-in Bark"
	clear_bark_btn.pressed.connect(func():
		if botanical_view.trees.is_empty(): return
		botanical_view.trees[botanical_view.selected_index]["bark_texture_path"] = ""
		_sync_ui_from_selected_tree()
		botanical_view.force_redraw()
	)
	bark_btn_row.add_child(clear_bark_btn)

	bark_tex_label = Label.new()
	bark_tex_label.text = "Source: Procedural Bark Grain"
	tex_box.add_child(bark_tex_label)

	tex_box.add_child(HSeparator.new())

	var leaf_hdr := Label.new()
	leaf_hdr.text = "🍃 Foliage Texture Atlas & Variable Sizing:"
	tex_box.add_child(leaf_hdr)

	use_leaf_atlas_check = CheckBox.new()
	use_leaf_atlas_check.text = "Enable Leaf Texture Atlas"
	use_leaf_atlas_check.button_pressed = true
	use_leaf_atlas_check.toggled.connect(func(pressed: bool):
		if _is_loading_ui or botanical_view.trees.is_empty(): return
		botanical_view.trees[botanical_view.selected_index]["use_leaf_atlas"] = pressed
		botanical_view.force_redraw()
	)
	tex_box.add_child(use_leaf_atlas_check)

	var atlas_grid_row := HBoxContainer.new()
	tex_box.add_child(atlas_grid_row)
	var cols_lbl := Label.new()
	cols_lbl.text = "Atlas Cols:"
	atlas_grid_row.add_child(cols_lbl)
	atlas_cols_spin = SpinBox.new()
	atlas_cols_spin.min_value = 1
	atlas_cols_spin.max_value = 8
	atlas_cols_spin.value = 2
	atlas_cols_spin.value_changed.connect(func(v: float):
		if _is_loading_ui or botanical_view.trees.is_empty(): return
		botanical_view.trees[botanical_view.selected_index]["leaf_atlas_cols"] = int(v)
		botanical_view.force_redraw()
	)
	atlas_grid_row.add_child(atlas_cols_spin)

	var rows_lbl := Label.new()
	rows_lbl.text = "Rows:"
	atlas_grid_row.add_child(rows_lbl)
	atlas_rows_spin = SpinBox.new()
	atlas_rows_spin.min_value = 1
	atlas_rows_spin.max_value = 8
	atlas_rows_spin.value = 2
	atlas_rows_spin.value_changed.connect(func(v: float):
		if _is_loading_ui or botanical_view.trees.is_empty(): return
		botanical_view.trees[botanical_view.selected_index]["leaf_atlas_rows"] = int(v)
		botanical_view.force_redraw()
	)
	atlas_grid_row.add_child(atlas_rows_spin)

	var leaf_btn_row := HBoxContainer.new()
	tex_box.add_child(leaf_btn_row)
	var load_leaf_btn := Button.new()
	load_leaf_btn.text = "Load Leaf Atlas PNG..."
	load_leaf_btn.pressed.connect(_on_browse_texture.bind("leaf_atlas_path"))
	leaf_btn_row.add_child(load_leaf_btn)

	var clear_leaf_btn := Button.new()
	clear_leaf_btn.text = "Use Built-in 2x2 Atlas"
	clear_leaf_btn.pressed.connect(func():
		if botanical_view.trees.is_empty(): return
		botanical_view.trees[botanical_view.selected_index]["leaf_atlas_path"] = ""
		botanical_view.trees[botanical_view.selected_index]["leaf_atlas_cols"] = 2
		botanical_view.trees[botanical_view.selected_index]["leaf_atlas_rows"] = 2
		_sync_ui_from_selected_tree()
		botanical_view.force_redraw()
	)
	leaf_btn_row.add_child(clear_leaf_btn)

	leaf_tex_label = Label.new()
	leaf_tex_label.text = "Source: Procedural 2x2 Botanical Atlas"
	tex_box.add_child(leaf_tex_label)

	_add_tree_slider(tex_box, "leaf_size", "Base Leaf Size", 0.0, 22.0, 0.5)
	_add_tree_slider(tex_box, "leaf_size_variance", "Leaf Size Variance", 0.0, 1.0, 0.05)
	_add_tree_slider(tex_box, "leaf_density", "Foliage Density", 0.0, 1.0, 0.05)

	# ==========================================================================
	# TAB 3: 2D Lighting, Atmosphere, Clouds & Wind
	# ==========================================================================
	var env_scroll := ScrollContainer.new()
	env_scroll.name = "Lighting & Sky"
	tabs.add_child(env_scroll)
	var env_box := VBoxContainer.new()
	env_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	env_scroll.add_child(env_box)

	var atmo_preset_lbl := Label.new()
	atmo_preset_lbl.text = "Atmospheric & Lighting Presets:"
	env_box.add_child(atmo_preset_lbl)

	var atmo_flow := HFlowContainer.new()
	env_box.add_child(atmo_flow)
	for p_name in ATMOSPHERE_PRESETS.keys():
		var pb := Button.new()
		pb.text = p_name
		pb.pressed.connect(_apply_atmosphere_preset.bind(p_name))
		atmo_flow.add_child(pb)

	lighting_enabled_check = CheckBox.new()
	lighting_enabled_check.text = "Enable 2D Directional + Point Lighting"
	lighting_enabled_check.button_pressed = true
	lighting_enabled_check.toggled.connect(func(pressed: bool):
		if _is_loading_ui: return
		botanical_view.env_settings["lighting_enabled"] = pressed
		botanical_view.force_redraw()
	)
	env_box.add_child(lighting_enabled_check)

	_add_env_slider(env_box, "sun_light_energy", "Sun Light Energy", 0.0, 2.0, 0.05)
	_add_env_slider(env_box, "point_light_energy", "Canopy Point Light", 0.0, 2.5, 0.05)
	_add_env_slider(env_box, "point_light_radius", "Point Light Radius", 0.5, 5.0, 0.1)
	_add_env_slider(env_box, "point_light_x", "Point Light X", 0.05, 0.95, 0.01)
	_add_env_slider(env_box, "point_light_y", "Point Light Y", 0.05, 0.90, 0.01)

	var light_col_row := HBoxContainer.new()
	env_box.add_child(light_col_row)
	_add_env_color(light_col_row, "ambient_color", "Ambient")
	_add_env_color(light_col_row, "sun_color", "Sun Light")
	_add_env_color(light_col_row, "point_light_color", "Point Light")

	env_box.add_child(HSeparator.new())

	var bg_row := HBoxContainer.new()
	env_box.add_child(bg_row)
	var bg_lbl := Label.new()
	bg_lbl.text = "Background Style:"
	bg_lbl.custom_minimum_size = Vector2(130, 0)
	bg_row.add_child(bg_lbl)

	bg_mode_selector = OptionButton.new()
	bg_mode_selector.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bg_mode_selector.add_item("Procedural Atmosphere & Horizon", 0)
	bg_mode_selector.add_item("Minimal Studio Backdrop", 1)
	bg_mode_selector.item_selected.connect(func(idx: int):
		if _is_loading_ui: return
		botanical_view.env_settings["bg_mode"] = idx
		botanical_view.force_redraw()
	)
	bg_row.add_child(bg_mode_selector)

	_add_env_slider(env_box, "sun_elevation", "Sun / Moon Altitude", 0.02, 0.95, 0.01)
	_add_env_slider(env_box, "sun_azimuth", "Sun / Moon Position", 0.05, 0.95, 0.01)
	_add_env_slider(env_box, "haze_density", "Atmospheric Haze", 0.0, 1.0, 0.02)

	var sky_col_row := HBoxContainer.new()
	env_box.add_child(sky_col_row)
	_add_env_color(sky_col_row, "sky_zenith", "Zenith")
	_add_env_color(sky_col_row, "sky_horizon", "Horizon")
	_add_env_color(sky_col_row, "cloud_color", "Clouds")

	clouds_enabled_check = CheckBox.new()
	clouds_enabled_check.text = "Enable Dynamic Animated Clouds"
	clouds_enabled_check.button_pressed = true
	clouds_enabled_check.toggled.connect(func(pressed: bool):
		if _is_loading_ui: return
		botanical_view.env_settings["clouds_enabled"] = pressed
		botanical_view.force_redraw()
	)
	env_box.add_child(clouds_enabled_check)

	_add_env_slider(env_box, "cloud_count", "Cloud Count", 0, 16, 1)
	_add_env_slider(env_box, "cloud_speed", "Cloud Drift Speed", -80.0, 80.0, 1.0)
	_add_env_slider(env_box, "wind_speed", "Wind Speed", 0.0, 4.0, 0.05)
	_add_env_slider(env_box, "wind_strength", "Wind Force", 0.0, 0.65, 0.01)
	_add_env_slider(env_box, "turbulence", "Eddy Turbulence", 0.0, 1.5, 0.05)

	# ==========================================================================
	# TAB 4: Lesson, Exhibition Mode & PNG Sequence Render
	# ==========================================================================
	var pedal_scroll := ScrollContainer.new()
	pedal_scroll.name = "Lesson & Export"
	tabs.add_child(pedal_scroll)
	var pedal_box := VBoxContainer.new()
	pedal_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pedal_scroll.add_child(pedal_box)

	var prompt_lbl := Label.new()
	prompt_lbl.text = "Learner Exercise Instructions:"
	pedal_box.add_child(prompt_lbl)

	prompt_edit = TextEdit.new()
	prompt_edit.custom_minimum_size = Vector2(0, 76)
	prompt_edit.text = "Zoom and pan around the forest, sculpt branching angles, experiment with bark/leaf atlas textures and 2D lighting moods, then mark your artwork complete."
	pedal_box.add_child(prompt_edit)

	var goal_lbl := Label.new()
	goal_lbl.text = "Artistic / Botanical Challenge Prompt:"
	pedal_box.add_child(goal_lbl)

	goal_edit = LineEdit.new()
	goal_edit.text = "Create a twilight forest scene with textured bark, varied leaf sizes, and warm canopy lighting."
	pedal_box.add_child(goal_edit)

	allow_add_trees_check = CheckBox.new()
	allow_add_trees_check.text = "Allow learners to change tree count & generate random forests"
	allow_add_trees_check.button_pressed = true
	pedal_box.add_child(allow_add_trees_check)

	hide_gui_check = CheckBox.new()
	hide_gui_check.text = "Exhibition / Installation Mode (Hide all Player GUI controls)"
	hide_gui_check.button_pressed = false
	pedal_box.add_child(hide_gui_check)

	pedal_box.add_child(HSeparator.new())

	var render_title := Label.new()
	render_title.text = "Render Clean PNG Sequence (No GUI):"
	pedal_box.add_child(render_title)

	var render_cfg := HBoxContainer.new()
	pedal_box.add_child(render_cfg)

	var f_lbl := Label.new()
	f_lbl.text = "Frames:"
	render_cfg.add_child(f_lbl)
	render_frames_spin = SpinBox.new()
	render_frames_spin.min_value = 1
	render_frames_spin.max_value = 600
	render_frames_spin.value = 60
	render_cfg.add_child(render_frames_spin)

	var fps_lbl := Label.new()
	fps_lbl.text = "FPS:"
	render_cfg.add_child(fps_lbl)
	render_fps_spin = SpinBox.new()
	render_fps_spin.min_value = 12
	render_fps_spin.max_value = 60
	render_fps_spin.value = 30
	render_cfg.add_child(render_fps_spin)

	var render_btn := Button.new()
	render_btn.text = "🎬 Render PNG Sequence to Disk..."
	render_btn.pressed.connect(_on_render_sequence_pressed)
	pedal_box.add_child(render_btn)

	status_label = Label.new()
	status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status_label.text = "Tip: Drag canvas to pan, use mouse wheel to zoom."
	vbox.add_child(status_label)

	# Initialize Default Grove
	botanical_view.trees = [default_tree(0)]
	_refresh_tree_selector()
	_sync_ui_from_selected_tree()
	_sync_env_ui()

func _add_master_spread_slider(parent: Control) -> void:
	var row := HBoxContainer.new()
	parent.add_child(row)
	var lbl := Label.new()
	lbl.text = "Symmetrical Spread (°)"
	lbl.custom_minimum_size = Vector2(145, 0)
	row.add_child(lbl)

	var slider := HSlider.new()
	slider.min_value = 4.0
	slider.max_value = 70.0
	slider.step = 0.5
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(slider)

	var val_lbl := Label.new()
	val_lbl.custom_minimum_size = Vector2(44, 0)
	val_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(val_lbl)

	slider.value_changed.connect(func(v: float):
		val_lbl.text = "%.1f" % v
		if _is_loading_ui or botanical_view.trees.is_empty():
			return
		var t: Dictionary = botanical_view.trees[botanical_view.selected_index]
		t["branch_angle"] = v
		t["left_branch_angle"] = v
		t["right_branch_angle"] = v
		_is_loading_ui = true
		if sliders.has("left_branch_angle"):
			sliders["left_branch_angle"]["slider"].value = v
			sliders["left_branch_angle"]["label"].text = "%.2f" % v
		if sliders.has("right_branch_angle"):
			sliders["right_branch_angle"]["slider"].value = v
			sliders["right_branch_angle"]["label"].text = "%.2f" % v
		_is_loading_ui = false
		botanical_view.force_redraw()
	)
	sliders["branch_angle"] = {"slider": slider, "label": val_lbl, "step": 0.5}

func _add_tree_slider(parent: Control, key: String, label_text: String, min_v: float, max_v: float, step_v: float) -> void:
	var row := HBoxContainer.new()
	parent.add_child(row)
	var lbl := Label.new()
	lbl.text = label_text
	lbl.custom_minimum_size = Vector2(145, 0)
	row.add_child(lbl)

	var slider := HSlider.new()
	slider.min_value = min_v
	slider.max_value = max_v
	slider.step = step_v
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(slider)

	var val_lbl := Label.new()
	val_lbl.custom_minimum_size = Vector2(44, 0)
	val_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(val_lbl)

	slider.value_changed.connect(func(v: float):
		val_lbl.text = "%.2f" % v if step_v < 1.0 else "%d" % int(v)
		if _is_loading_ui or botanical_view.trees.is_empty():
			return
		botanical_view.trees[botanical_view.selected_index][key] = int(v) if step_v >= 1.0 else v
		botanical_view.force_redraw()
	)
	sliders[key] = {"slider": slider, "label": val_lbl, "step": step_v}

func _add_tree_color(parent: Control, key: String, label_text: String) -> void:
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(box)
	var lbl := Label.new()
	lbl.text = label_text
	box.add_child(lbl)
	var picker := ColorPickerButton.new()
	picker.custom_minimum_size = Vector2(0, 26)
	picker.color_changed.connect(func(c: Color):
		if _is_loading_ui or botanical_view.trees.is_empty():
			return
		botanical_view.trees[botanical_view.selected_index][key] = "#" + c.to_html(false)
		botanical_view.trees[botanical_view.selected_index]["color_scheme"] = "Custom"
		scheme_selector.select(scheme_selector.item_count - 1)
		botanical_view.force_redraw()
	)
	box.add_child(picker)
	color_pickers[key] = picker

func _add_env_slider(parent: Control, key: String, label_text: String, min_v: float, max_v: float, step_v: float) -> void:
	var row := HBoxContainer.new()
	parent.add_child(row)
	var lbl := Label.new()
	lbl.text = label_text
	lbl.custom_minimum_size = Vector2(135, 0)
	row.add_child(lbl)

	var slider := HSlider.new()
	slider.min_value = min_v
	slider.max_value = max_v
	slider.step = step_v
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(slider)

	var val_lbl := Label.new()
	val_lbl.custom_minimum_size = Vector2(44, 0)
	val_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(val_lbl)

	slider.value_changed.connect(func(v: float):
		val_lbl.text = "%.2f" % v if step_v < 1.0 else "%d" % int(v)
		if _is_loading_ui:
			return
		botanical_view.env_settings[key] = int(v) if step_v >= 1.0 else v
		botanical_view.force_redraw()
	)
	env_sliders[key] = {"slider": slider, "label": val_lbl, "step": step_v}

func _add_env_color(parent: Control, key: String, label_text: String) -> void:
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(box)
	var lbl := Label.new()
	lbl.text = label_text
	box.add_child(lbl)
	var picker := ColorPickerButton.new()
	picker.custom_minimum_size = Vector2(0, 26)
	picker.color_changed.connect(func(c: Color):
		if _is_loading_ui:
			return
		botanical_view.env_settings[key] = "#" + c.to_html(false)
		botanical_view.force_redraw()
	)
	box.add_child(picker)
	env_colors[key] = picker

func _on_browse_texture(target_key: String) -> void:
	_pending_tex_target = target_key
	if OS.has_feature("web"):
		status_label.text = "Use Desktop authoring build to attach custom PNG textures."
		return

	if not texture_file_dialog:
		texture_file_dialog = FileDialog.new()
		texture_file_dialog.access = FileDialog.ACCESS_FILESYSTEM
		texture_file_dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
		texture_file_dialog.add_filter("*.png, *.jpg, *.jpeg, *.webp", "Image Textures")
		texture_file_dialog.file_selected.connect(func(path: String):
			if botanical_view.trees.is_empty(): return
			botanical_view.trees[botanical_view.selected_index][_pending_tex_target] = path
			_sync_ui_from_selected_tree()
			botanical_view.force_redraw()
			status_label.text = "Loaded texture: " + path.get_file()
		)
		add_child(texture_file_dialog)
	texture_file_dialog.popup_centered(Vector2i(640, 440))

func _on_scheme_selected(idx: int) -> void:
	if _is_loading_ui or botanical_view.trees.is_empty():
		return
	var scheme_name := scheme_selector.get_item_text(idx)
	if not TREE_COLOR_SCHEMES.has(scheme_name):
		return
	var pal: Dictionary = TREE_COLOR_SCHEMES[scheme_name]
	var t: Dictionary = botanical_view.trees[botanical_view.selected_index]
	t["color_scheme"] = scheme_name
	t["bark_color"] = pal["bark_color"]
	t["tip_color"] = pal["tip_color"]
	t["leaf_color"] = pal["leaf_color"]
	_sync_ui_from_selected_tree()
	botanical_view.force_redraw()

func _apply_atmosphere_preset(preset_name: String) -> void:
	if not ATMOSPHERE_PRESETS.has(preset_name):
		return
	botanical_view.env_settings.merge(ATMOSPHERE_PRESETS[preset_name], true)
	_sync_env_ui()
	botanical_view.force_redraw()

func _refresh_tree_selector() -> void:
	tree_selector.clear()
	for i in range(botanical_view.trees.size()):
		tree_selector.add_item(botanical_view.trees[i].get("name", "Tree %d" % (i + 1)), i)
	botanical_view.selected_index = clampi(botanical_view.selected_index, 0, maxi(botanical_view.trees.size() - 1, 0))
	if tree_selector.item_count > 0:
		tree_selector.select(botanical_view.selected_index)

	_is_loading_ui = true
	tree_count_spin.value = botanical_view.trees.size()
	_is_loading_ui = false

func _sync_ui_from_selected_tree() -> void:
	if botanical_view.trees.is_empty():
		return
	_is_loading_ui = true
	var t: Dictionary = botanical_view.trees[botanical_view.selected_index]
	for key in sliders:
		var item: Dictionary = sliders[key]
		var fallback: float = float(t.get("branch_angle", 26.0)) if key in ["left_branch_angle", "right_branch_angle"] else 0.0
		var val: float = float(t.get(key, fallback))
		item["slider"].value = val
		item["label"].text = "%.2f" % val if item["step"] < 1.0 else "%d" % int(val)
	for key in color_pickers:
		color_pickers[key].color = Color(t.get(key, "#ffffff"))

	use_bark_tex_check.button_pressed = bool(t.get("use_bark_texture", true))
	var b_path: String = t.get("bark_texture_path", "")
	bark_tex_label.text = "Source: " + (b_path.get_file() if not b_path.is_empty() else "Procedural Bark Grain")

	use_leaf_atlas_check.button_pressed = bool(t.get("use_leaf_atlas", true))
	atlas_cols_spin.value = int(t.get("leaf_atlas_cols", 2))
	atlas_rows_spin.value = int(t.get("leaf_atlas_rows", 2))
	var l_path: String = t.get("leaf_atlas_path", "")
	leaf_tex_label.text = "Source: " + (l_path.get_file() if not l_path.is_empty() else "Procedural 2x2 Botanical Atlas")

	var s_name: String = t.get("color_scheme", "Custom")
	var matched := false
	for i in range(scheme_selector.item_count):
		if scheme_selector.get_item_text(i) == s_name:
			scheme_selector.select(i)
			matched = true
			break
	if not matched:
		scheme_selector.select(scheme_selector.item_count - 1)
	_is_loading_ui = false

func _sync_env_ui() -> void:
	_is_loading_ui = true
	var env := botanical_view.env_settings
	bg_mode_selector.select(clampi(int(env.get("bg_mode", 0)), 0, 1))
	clouds_enabled_check.button_pressed = bool(env.get("clouds_enabled", true))
	lighting_enabled_check.button_pressed = bool(env.get("lighting_enabled", true))
	for key in env_sliders:
		var item: Dictionary = env_sliders[key]
		var val: float = float(env.get(key, 0.0))
		item["slider"].value = val
		item["label"].text = "%.2f" % val if item["step"] < 1.0 else "%d" % int(val)
	for key in env_colors:
		env_colors[key].color = Color(env.get(key, "#ffffff"))
	_is_loading_ui = false

func _on_tree_selected(idx: int) -> void:
	botanical_view.selected_index = idx
	_sync_ui_from_selected_tree()
	botanical_view.force_redraw()

func _on_tree_count_changed(new_count: float) -> void:
	if _is_loading_ui:
		return
	var target := clampi(int(new_count), 1, 15)
	while botanical_view.trees.size() < target:
		botanical_view.trees.append(default_tree(botanical_view.trees.size()))
	while botanical_view.trees.size() > target:
		botanical_view.trees.pop_back()
	botanical_view.selected_index = clampi(botanical_view.selected_index, 0, target - 1)
	_refresh_tree_selector()
	_sync_ui_from_selected_tree()
	botanical_view.force_redraw()

func _on_random_forest_pressed() -> void:
	var count := clampi(int(tree_count_spin.value), 1, 15)
	if count == 1:
		count = 5
	botanical_view.trees = generate_random_forest(count)
	botanical_view.selected_index = 0
	_refresh_tree_selector()
	_sync_ui_from_selected_tree()
	botanical_view.force_redraw()
	status_label.text = "Generated a procedural random forest of %d diverse trees." % count

func _on_duplicate_tree() -> void:
	if botanical_view.trees.is_empty():
		return
	var copy: Dictionary = botanical_view.trees[botanical_view.selected_index].duplicate(true)
	copy["name"] = "Tree %d" % (botanical_view.trees.size() + 1)
	copy["pos_x"] = clampf(float(copy.get("pos_x", 0.5)) + 0.10, 0.05, 0.95)
	copy["seed"] = int(copy.get("seed", 101)) + 19
	botanical_view.trees.append(copy)
	botanical_view.selected_index = botanical_view.trees.size() - 1
	_refresh_tree_selector()
	_sync_ui_from_selected_tree()
	botanical_view.force_redraw()

# ==============================================================================
# SAVE / LOAD PRESET
# ==============================================================================
func _on_save_preset_pressed() -> void:
	var payload := JSON.stringify({
		"trees": botanical_view.trees,
		"env_settings": botanical_view.env_settings
	}, "\t")

	if OS.has_feature("web"):
		var b64 := Marshalls.utf8_to_base64(payload)
		var js := """
			(function() {
				const a = document.createElement('a');
				a.href = 'data:application/json;base64,%s';
				a.download = 'tree_forest_preset.json';
				document.body.appendChild(a);
				a.click();
				document.body.removeChild(a);
			})();
		""" % b64
		JavaScriptBridge.eval(js)
		status_label.text = "Downloaded tree_forest_preset.json via browser."
		return

	if not preset_file_dialog:
		preset_file_dialog = FileDialog.new()
		preset_file_dialog.access = FileDialog.ACCESS_FILESYSTEM
		preset_file_dialog.add_filter("*.json", "Tree & Forest Preset JSON")
		add_child(preset_file_dialog)

	for conn in preset_file_dialog.file_selected.get_connections():
		preset_file_dialog.file_selected.disconnect(conn.callable)

	preset_file_dialog.file_mode = FileDialog.FILE_MODE_SAVE_FILE
	preset_file_dialog.current_file = "tree_forest_preset.json"
	preset_file_dialog.file_selected.connect(func(path: String):
		var f := FileAccess.open(path, FileAccess.WRITE)
		if f:
			f.store_string(payload)
			status_label.text = "Saved preset to: " + path
	)
	preset_file_dialog.popup_centered(Vector2i(640, 440))

func _on_load_preset_pressed() -> void:
	if OS.has_feature("web"):
		status_label.text = "Web upload: Use Desktop build for native file browsing."
		return

	if not preset_file_dialog:
		preset_file_dialog = FileDialog.new()
		preset_file_dialog.access = FileDialog.ACCESS_FILESYSTEM
		preset_file_dialog.add_filter("*.json", "Tree & Forest Preset JSON")
		add_child(preset_file_dialog)

	for conn in preset_file_dialog.file_selected.get_connections():
		preset_file_dialog.file_selected.disconnect(conn.callable)

	preset_file_dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	preset_file_dialog.file_selected.connect(func(path: String):
		if not FileAccess.file_exists(path):
			return
		var parsed = JSON.parse_string(FileAccess.get_file_as_string(path))
		if typeof(parsed) == TYPE_DICTIONARY and parsed.has("trees"):
			botanical_view.trees.clear()
			for item in parsed["trees"]:
				botanical_view.trees.append(item)
			if parsed.has("env_settings"):
				botanical_view.env_settings.merge(parsed["env_settings"], true)
			_refresh_tree_selector()
			_sync_ui_from_selected_tree()
			_sync_env_ui()
			botanical_view.force_redraw()
			status_label.text = "Loaded preset from: " + path
	)
	preset_file_dialog.popup_centered(Vector2i(640, 440))

# ==============================================================================
# RENDER NUMBERED PNG SEQUENCE WITHOUT GUI
# ==============================================================================
func _on_render_sequence_pressed() -> void:
	if OS.has_feature("web"):
		status_label.text = "PNG sequence disk export requires the Desktop authoring app."
		return

	if not export_dir_dialog:
		export_dir_dialog = FileDialog.new()
		export_dir_dialog.access = FileDialog.ACCESS_FILESYSTEM
		export_dir_dialog.file_mode = FileDialog.FILE_MODE_OPEN_DIR
		export_dir_dialog.dir_selected.connect(_execute_png_sequence_render)
		add_child(export_dir_dialog)

	export_dir_dialog.popup_centered(Vector2i(640, 440))

func _execute_png_sequence_render(output_dir: String) -> void:
	var total_frames: int = int(render_frames_spin.value)
	var fps: float = float(render_fps_spin.value)
	var dt: float = 1.0 / maxf(fps, 1.0)
	var was_playing: bool = botanical_view.is_playing
	botanical_view.is_playing = false

	for frame_idx in range(total_frames):
		status_label.text = "Rendering clean frame %d / %d..." % [frame_idx + 1, total_frames]
		var img: Image = await botanical_view.capture_clean_image()
		var file_path := output_dir.path_join("tree_frame_%04d.png" % frame_idx)
		img.save_png(file_path)
		botanical_view.sim_time += dt

	botanical_view.is_playing = was_playing
	status_label.text = "Rendered %d PNG frames (no GUI) to %s" % [total_frames, output_dir]

# ==============================================================================
# BaseEditorWidget CONTRACT & CoursePackager ASSET BUNDLING
# ==============================================================================
func get_widget_data() -> Dictionary:
	# Mirror custom texture paths into standard "items" array so CoursePackager bundles them automatically
	var bundled_items: Array[Dictionary] = []
	for i in range(botanical_view.trees.size()):
		var t: Dictionary = botanical_view.trees[i]
		var b_path: String = t.get("bark_texture_path", "")
		if not b_path.is_empty():
			bundled_items.append({"tree_index": i, "slot": "bark", "path": b_path})
		var l_path: String = t.get("leaf_atlas_path", "")
		if not l_path.is_empty():
			bundled_items.append({"tree_index": i, "slot": "leaf", "path": l_path})

	return {
		"type": widget_type,
		"trees": botanical_view.trees.duplicate(true),
		"items": bundled_items,
		"env_settings": botanical_view.env_settings.duplicate(true),
		"prompt": prompt_edit.text,
		"challenge_goal": goal_edit.text,
		"hide_gui": hide_gui_check.button_pressed,
		"allow_add_trees": allow_add_trees_check.button_pressed
	}

func set_widget_data(data: Dictionary) -> void:
	botanical_view.trees.clear()
	var saved_trees: Array = data.get("trees", [default_tree(0)])
	for t in saved_trees:
		botanical_view.trees.append(t.duplicate(true))
	if botanical_view.trees.is_empty():
		botanical_view.trees.append(default_tree(0))

	# Restore any resolved asset paths from "items"
	for item in data.get("items", []):
		var idx: int = int(item.get("tree_index", -1))
		if idx >= 0 and idx < botanical_view.trees.size():
			if item.get("slot") == "bark":
				botanical_view.trees[idx]["bark_texture_path"] = item.get("path", "")
			elif item.get("slot") == "leaf":
				botanical_view.trees[idx]["leaf_atlas_path"] = item.get("path", "")

	if data.has("env_settings"):
		botanical_view.env_settings.merge(data["env_settings"], true)
	botanical_view.env_settings["show_guides"] = true

	prompt_edit.text = data.get("prompt", "")
	goal_edit.text = data.get("challenge_goal", "")
	hide_gui_check.button_pressed = bool(data.get("hide_gui", false))
	allow_add_trees_check.button_pressed = bool(data.get("allow_add_trees", true))

	_refresh_tree_selector()
	_sync_ui_from_selected_tree()
	_sync_env_ui()
	botanical_view.force_redraw()

func package_assets(data: Dictionary, asset_map: Dictionary) -> void:
	for item in data.get("items", []):
		var p: String = item.get("path", "")
		if not p.is_empty() and FileAccess.file_exists(p):
			if not asset_map.has(p):
				asset_map[p] = "assets/media_%d.%s" % [asset_map.size(), p.get_extension()]
			item["path"] = asset_map[p]
			var idx: int = int(item.get("tree_index", -1))
			if idx >= 0 and idx < data.get("trees", []).size():
				if item.get("slot") == "bark":
					data["trees"][idx]["bark_texture_path"] = asset_map[p]
				elif item.get("slot") == "leaf":
					data["trees"][idx]["leaf_atlas_path"] = asset_map[p]
