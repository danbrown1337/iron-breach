class_name PBRMaterialLib
extends RefCounted
## Modern Forward+ Procedural PBR Material Generator (Albedo + Normal Map + Roughness + Emission).
## Uses FastNoiseLite + Image.bump_map_to_normal_map() so Gothic stone, riveted dark iron,
## wet catacomb flagstone, and cracked secret masonry catch real-time torchlight & shadows!

static var _cache: Dictionary = {}


static func get_gothic_stone(tint: Color = Color(0.28, 0.27, 0.26), accent: Color = Color(0.75, 0.35, 0.12)) -> StandardMaterial3D:
	var key: String = "stone_%s_%s" % [tint.to_html(), accent.to_html()]
	if _cache.has(key):
		return _cache[key]

	var sz: int = 256
	var noise := FastNoiseLite.new()
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency = 0.055
	noise.fractal_octaves = 4

	var albedo_img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var bump_img := Image.create(sz, sz, false, Image.FORMAT_RF)
	var rough_img := Image.create(sz, sz, false, Image.FORMAT_L8)

	for y in range(sz):
		var row: int = y / 64
		var local_y: int = y % 64
		var x_off: int = 64 if (row % 2 == 1) else 0
		for x in range(sz):
			var local_x: int = (x + x_off) % 128
			var n: float = noise.get_noise_2d(float(x), float(y)) * 0.5 + 0.5
			var is_mortar: bool = local_y < 4 or local_x < 4
			var h: float = 0.15 if is_mortar else clampf(0.55 + (n - 0.5) * 0.65, 0.2, 1.0)
			if local_y == 4 or local_x == 4:
				h *= 0.72

			var col: Color = tint.darkened(0.45) if is_mortar else tint * lerpf(0.78, 1.18, n)
			# Subtle carved gothic metal trim line
			if y >= 224 and y <= 236:
				col = col.lerp(accent * 0.55, 0.45)
				h = 0.85

			albedo_img.set_pixel(x, y, Color(clampf(col.r, 0.0, 1.0), clampf(col.g, 0.0, 1.0), clampf(col.b, 0.0, 1.0), 1.0))
			bump_img.set_pixel(x, y, Color(h, h, h, 1.0))
			var rv: float = 0.92 if is_mortar else clampf(0.48 + (1.0 - n) * 0.35, 0.32, 0.88)
			rough_img.set_pixel(x, y, Color(rv, rv, rv, 1.0))

	bump_img.bump_map_to_normal_map(4.5)
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = ImageTexture.create_from_image(albedo_img)
	mat.normal_enabled = true
	mat.normal_texture = ImageTexture.create_from_image(bump_img)
	mat.normal_scale = 1.25
	mat.roughness_texture = ImageTexture.create_from_image(rough_img)
	mat.metallic = 0.12
	mat.uv1_triplanar = true
	mat.uv1_scale = Vector3(0.24, 0.24, 0.24)
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_cache[key] = mat
	return mat


static func get_wet_flagstone(tint: Color = Color(0.18, 0.18, 0.19)) -> StandardMaterial3D:
	var key: String = "floor_%s" % tint.to_html()
	if _cache.has(key):
		return _cache[key]

	var sz: int = 256
	var noise := FastNoiseLite.new()
	noise.frequency = 0.035
	noise.fractal_octaves = 3

	var albedo_img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var bump_img := Image.create(sz, sz, false, Image.FORMAT_RF)
	var rough_img := Image.create(sz, sz, false, Image.FORMAT_L8)

	for y in range(sz):
		for x in range(sz):
			var n: float = noise.get_noise_2d(float(x), float(y)) * 0.5 + 0.5
			var seam: bool = (x % 64) < 3 or (y % 64) < 3
			var puddle: bool = n > 0.64 and not seam
			var col: Color = tint.darkened(0.5) if seam else (tint.darkened(0.22) if puddle else tint * lerpf(0.84, 1.15, n))
			var h: float = 0.1 if seam else (0.52 if puddle else 0.55 + n * 0.35)
			var rv: float = 0.90 if seam else (0.14 if puddle else lerpf(0.45, 0.78, 1.0 - n))
			albedo_img.set_pixel(x, y, Color(col.r, col.g, col.b, 1.0))
			bump_img.set_pixel(x, y, Color(h, h, h, 1.0))
			rough_img.set_pixel(x, y, Color(rv, rv, rv, 1.0))

	bump_img.bump_map_to_normal_map(3.8)
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = ImageTexture.create_from_image(albedo_img)
	mat.normal_enabled = true
	mat.normal_texture = ImageTexture.create_from_image(bump_img)
	mat.roughness_texture = ImageTexture.create_from_image(rough_img)
	mat.metallic = 0.18
	mat.uv1_triplanar = true
	mat.uv1_scale = Vector3(0.28, 0.28, 0.28)
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_cache[key] = mat
	return mat


static func get_carved_iron(tint: Color = Color(0.16, 0.17, 0.20), glow: Color = Color(0.0, 0.0, 0.0)) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = tint
	mat.metallic = 0.78
	mat.roughness = 0.34
	if glow.r + glow.g + glow.b > 0.01:
		mat.emission_enabled = true
		mat.emission = glow
		mat.emission_energy_multiplier = 2.4
	return mat


static func get_cracked_secret_stone() -> StandardMaterial3D:
	var mat: StandardMaterial3D = get_gothic_stone(Color(0.32, 0.25, 0.22), Color(0.98, 0.55, 0.14)).duplicate()
	mat.emission_enabled = true
	mat.emission = Color(0.95, 0.42, 0.10)
	mat.emission_energy_multiplier = 0.45
	return mat
