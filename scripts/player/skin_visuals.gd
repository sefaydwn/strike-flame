extends RefCounted
class_name SkinVisuals
## Procedural CS2/Standoff 2-style weapon skin finish texture generator.
## Generates crisp 128x128 seamless textures once and caches them statically (zero APK bloat, fast GL Compatibility).

static var _cache: Dictionary = {}

static func get_skin_texture(skin_id: String) -> ImageTexture:
	if skin_id == "default" or skin_id.is_empty():
		return null
	if _cache.has(skin_id):
		return _cache[skin_id]
	var sz: int = 128
	var img: Image = Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var data: Dictionary = WeaponDB.get_skin(skin_id)
	var base: Color = data.get("tint", Color("#3a4550"))
	var accent: Color = data.get("accent", Color("#ffffff"))

	for y in range(sz):
		for x in range(sz):
			var u: float = float(x) / float(sz)
			var v: float = float(y) / float(sz)
			var col: Color = base
			match skin_id:
				"carbon":
					# Woven diagonal carbon-fiber twill
					var cell: int = ((x / 4) + (y / 4)) % 2
					var strand: float = absf(sin((float(x) if cell == 0 else float(y)) * 0.78))
					var lum: float = lerpf(0.68, 1.38, strand)
					var edge: float = 0.08 if ((x % 16 == 0) or (y % 16 == 0)) else 0.0
					col = Color(base.r * lum, base.g * lum, base.b * lum, 1.0).lerp(accent, edge * 1.4)
				"desert_camo":
					# Multi-tone organic sandstone camo blobs
					var n1: float = sin(u * TAU * 2.0 + sin(v * TAU * 3.0) * 1.1) + cos(v * TAU * 2.0 - u * TAU)
					if n1 > 0.75:
						col = accent
					elif n1 > -0.15:
						col = base
					else:
						col = base.lightened(0.20)
				"crimson":
					# Crimson Web / circuit veins over glossy dark red
					var w1: float = absf(sin((u * 4.0 + v * 2.0) * PI))
					var w2: float = absf(sin((u * 2.0 - v * 4.0) * PI))
					var vein: float = 1.0 - smoothstep(0.0, 0.075, minf(w1, w2))
					var grad: float = 0.80 + 0.25 * sin((u + v) * TAU)
					col = Color(base.r * grad, base.g * grad, base.b * grad, 1.0).lerp(accent, vein * 0.92)
				"cyber_ice":
					# Diagonal geometric ice facets + crisp glowing edge lines
					var f1: float = fmod(u * 3.0 + v * 2.0, 1.0)
					var f2: float = fmod(u * 2.0 - v * 3.0 + 4.0, 1.0)
					var band: float = 1.0 if f1 < 0.08 or f2 < 0.06 else 0.0
					var shade: float = 0.72 + (0.22 if f1 >= 0.5 else 0.0) + 0.2 * f2
					col = Color(base.r * shade, base.g * shade, base.b * shade, 1.0).lerp(accent, band * 0.88)
				"vector_white":
					# Iconic Asiimov-style matte white / bold orange / charcoal stripes
					var d1: float = u * 0.78 + v * 0.62
					if d1 > 0.44 and d1 < 0.62:
						col = accent # bright tactical orange diagonal slab
					elif d1 > 0.62 and d1 < 0.69:
						col = Color("#161a1f") # dark graphite divider
					elif d1 > 0.16 and d1 < 0.21:
						col = Color("#1a1f26")
					elif d1 > 0.84 and d1 < 0.92:
						col = accent
					else:
						col = base
				"emerald":
					# Flowing emerald wave fade
					var wave: float = 0.5 + 0.5 * sin(u * TAU * 3.0 + cos(v * TAU * 2.0) * 1.6)
					var fine: float = absf(sin((u * 8.0 + v * 8.0) * PI))
					col = accent.lerp(base.lightened(0.22), wave * 0.82).lerp(Color("#9fffe0"), (1.0 - smoothstep(0.0, 0.1, fine)) * 0.22)
				"gold":
					# Brushed anodized gold with dark filigree engraving lines
					var brush: float = 0.92 + 0.12 * sin(float(y) * 1.35 + sin(u * TAU * 4.0) * 0.4)
					var scroll: float = absf(sin(u * TAU * 3.0 + sin(v * TAU * 6.0) * 0.55))
					var eng: float = 1.0 - smoothstep(0.0, 0.08, scroll)
					col = Color(base.r * brush, base.g * brush, base.b * brush, 1.0).lerp(accent, eng * 0.62)
				_:
					var s: float = 0.85 + 0.22 * sin(u * TAU * 4.0 + v * TAU * 2.0)
					col = Color(base.r * s, base.g * s, base.b * s, 1.0)
			img.set_pixel(x, y, col)

	var tex: ImageTexture = ImageTexture.create_from_image(img)
	_cache[skin_id] = tex
	return tex

static func apply_to_material(mat: StandardMaterial3D, skin_id: String, is_accent: bool = false) -> void:
	if skin_id == "default" or skin_id.is_empty():
		return
	var skin: Dictionary = WeaponDB.get_skin(skin_id)
	if is_accent:
		mat.albedo_color = mat.albedo_color.lerp(skin.get("accent", mat.albedo_color), 0.72)
		return
	var tex: ImageTexture = get_skin_texture(skin_id)
	if tex != null:
		mat.albedo_texture = tex
		mat.albedo_color = Color.WHITE
		mat.uv1_triplanar = true
		mat.uv1_scale = Vector3(2.4, 2.4, 2.4)
	else:
		mat.albedo_color = skin.get("tint", mat.albedo_color)
	if float(skin.get("metallic", -1.0)) >= 0.0:
		mat.metallic = float(skin.get("metallic"))
	if float(skin.get("roughness", -1.0)) >= 0.0:
		mat.roughness = float(skin.get("roughness"))

static func get_surface_texture(kind: String) -> ImageTexture:
	var key: String = "surf_" + kind
	if _cache.has(key):
		return _cache[key]
	var sz: int = 128
	var img: Image = Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	for y in range(sz):
		for x in range(sz):
			var u: float = float(x) / float(sz)
			var v: float = float(y) / float(sz)
			var h: float = fract(sin(float(x * 127 + y * 311) * 0.137) * 43758.5453)
			var lum: float = 1.0
			match kind:
				"gunmetal":
					# Fine horizontal brushed steel grain + subtle machining lines
					var streak: float = 0.5 + 0.5 * sin(float(y) * 1.65 + sin(u * TAU * 3.0) * 0.45)
					var micro: float = (h - 0.5) * 0.11
					lum = clampf(0.86 + (streak - 0.5) * 0.14 + micro, 0.72, 1.12)
				"polymer":
					# Stippled matte tactical grip texture
					var grid: float = sin(u * TAU * 24.0) * cos(v * TAU * 24.0)
					var peb: float = (h - 0.5) * 0.16
					lum = clampf(0.90 + grid * 0.07 + peb, 0.74, 1.08)
				"wood":
					# Flowing laminate wood grain fibers
					var rings: float = sin((v * 9.0 + sin(u * TAU * 2.0) * 0.45) * TAU)
					var fiber: float = sin(u * TAU * 18.0 + float(y) * 0.35) * 0.06
					lum = clampf(0.88 + rings * 0.12 + fiber + (h - 0.5) * 0.06, 0.68, 1.14)
				"glove":
					# Woven ripstop tactical glove fabric weave
					var wx: float = sin(float(x) * 1.5708)
					var wy: float = sin(float(y) * 1.5708)
					var cell: float = 0.08 if ((x + y) % 2 == 0) else -0.05
					lum = clampf(0.91 + (wx * wy) * 0.06 + cell * 0.5 + (h - 0.5) * 0.06, 0.76, 1.10)
				"fabric":
					# Heavy outdoor canvas / ripstop tarp weave with periodic seam ribs
					var warp: float = sin(float(x) * 1.0472) * 0.06
					var weft: float = sin(float(y) * 1.0472) * 0.06
					var seam: float = -0.10 if (x % 32 == 0 or y % 32 == 0) else (0.04 if (x % 32 == 1 or y % 32 == 1) else 0.0)
					lum = clampf(0.92 + warp + weft + seam + (h - 0.5) * 0.10, 0.76, 1.10)
				"painted_metal":
					# Powder-coated industrial steel with subtle rolled streaks & speckle wear
					var roll: float = sin(float(y) * 0.85 + sin(u * TAU * 2.0) * 0.35) * 0.045
					var spec: float = (h - 0.5) * 0.11
					var edge_wear: float = 0.05 if ((x % 64 < 2) or (y % 64 < 2)) else 0.0
					lum = clampf(0.93 + roll + spec + edge_wear, 0.80, 1.08)
				_:
					lum = 1.0
			img.set_pixel(x, y, Color(lum, lum, lum, 1.0))
	var tex: ImageTexture = ImageTexture.create_from_image(img)
	_cache[key] = tex
	return tex

static func fract(v: float) -> float:
	return v - floorf(v)

static var _pbr_cache: Dictionary = {}

static func _load_pbr_tex(path: String) -> Texture2D:
	if _pbr_cache.has(path):
		return _pbr_cache[path] as Texture2D
	var tex: Texture2D = null
	if ResourceLoader.exists(path):
		tex = ResourceLoader.load(path) as Texture2D
	_pbr_cache[path] = tex
	return tex

static func apply_surface_detail(mat: StandardMaterial3D, kind: String, uv_scale: float = 1.0, albedo_tint: Color = Color.WHITE) -> void:
	var pbr_key: String = ""
	var default_metal: float = -1.0
	var default_rough: float = 0.5
	var nrm_scale: float = 0.75
	var use_rim: bool = false
	match kind:
		"gunmetal":
			pbr_key = "gunmetal"
			default_metal = 0.88
			default_rough = 0.88
			nrm_scale = 0.72
			use_rim = true
		"dark_steel":
			pbr_key = "dark_steel"
			default_metal = 0.80
			default_rough = 0.92
			nrm_scale = 0.78
			use_rim = true
		"chrome":
			pbr_key = "chrome_steel"
			default_metal = 0.96
			default_rough = 0.85
			nrm_scale = 0.62
			use_rim = true
		"polymer":
			pbr_key = "polymer"
			default_metal = 0.06
			default_rough = 0.95
			nrm_scale = 0.88
		"wood":
			pbr_key = "walnut_wood"
			default_metal = 0.0
			default_rough = 0.92
			nrm_scale = 0.76
		"olive":
			pbr_key = "olive_chassis"
			default_metal = 0.06
			default_rough = 0.92
			nrm_scale = 0.68

	if not pbr_key.is_empty():
		var base_dir: String = "res://assets/textures/weapons/" + pbr_key
		var alb: Texture2D = _load_pbr_tex(base_dir + "_albedo.jpg")
		var nrm: Texture2D = _load_pbr_tex(base_dir + "_normal.jpg")
		var rgh: Texture2D = _load_pbr_tex(base_dir + "_roughness.jpg")
		if alb != null:
			mat.albedo_texture = alb
			mat.albedo_color = albedo_tint
			mat.uv1_triplanar = true
			mat.uv1_scale = Vector3(uv_scale, uv_scale, uv_scale)
			if nrm != null:
				mat.normal_enabled = true
				mat.normal_texture = nrm
				mat.normal_scale = nrm_scale
			if rgh != null:
				mat.roughness_texture = rgh
				mat.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
				mat.roughness = default_rough
			if default_metal >= 0.0:
				mat.metallic = default_metal
			if use_rim:
				mat.rim_enabled = true
				mat.rim = 0.24
				mat.rim_tint = 0.35
			return

	var tex: ImageTexture = get_surface_texture(kind)
	if tex == null:
		return
	mat.albedo_texture = tex
	mat.uv1_triplanar = true
	mat.uv1_scale = Vector3(uv_scale, uv_scale, uv_scale)
	match kind:
		"gunmetal":
			mat.roughness = maxf(mat.roughness, 0.28)
		"polymer":
			mat.roughness = maxf(mat.roughness, 0.62)
		"wood":
			mat.roughness = maxf(mat.roughness, 0.58)
		"glove":
			mat.roughness = maxf(mat.roughness, 0.74)
		"fabric":
			mat.roughness = maxf(mat.roughness, 0.86)
		"painted_metal":
			mat.roughness = maxf(mat.roughness, 0.46)

