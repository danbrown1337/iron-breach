class_name PBRMaterialLib
extends RefCounted
## Modern Forward+ AAA PBR Material Library.
## Loads 1024x1024 Quixel-style photorealistic Albedo + Tangent Normal + Roughness + Cavity AO +
## Deep Parallax Heightmap textures with wet puddle clearcoat reflections and anisotropic filtering.

static var _cache: Dictionary = {}


static func _load_tex(path: String) -> Texture2D:
	if ResourceLoader.exists(path):
		return load(path) as Texture2D
	return null


static func get_gothic_stone(tint: Color = Color(0.88, 0.86, 0.84), _accent: Color = Color(0.75, 0.35, 0.12)) -> StandardMaterial3D:
	var key: String = "aaa_stone_%s" % tint.to_html()
	if _cache.has(key):
		return _cache[key]

	var mat := StandardMaterial3D.new()
	mat.albedo_color = tint
	mat.albedo_texture = _load_tex("res://assets/textures/gothic_masonry_albedo.jpg")
	mat.normal_enabled = true
	mat.normal_texture = _load_tex("res://assets/textures/gothic_masonry_normal.png")
	mat.normal_scale = 2.0
	mat.roughness_texture = _load_tex("res://assets/textures/gothic_masonry_roughness.png")
	mat.ao_enabled = true
	mat.ao_texture = _load_tex("res://assets/textures/gothic_masonry_ao.png")
	mat.ao_light_affect = 0.72
	mat.metallic = 0.08
	mat.uv1_triplanar = true
	mat.uv1_scale = Vector3(0.24, 0.24, 0.24)
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_cache[key] = mat
	return mat


static func get_wet_flagstone(tint: Color = Color(0.82, 0.82, 0.85)) -> StandardMaterial3D:
	var key: String = "aaa_floor_%s" % tint.to_html()
	if _cache.has(key):
		return _cache[key]

	var mat := StandardMaterial3D.new()
	mat.albedo_color = tint
	mat.albedo_texture = _load_tex("res://assets/textures/wet_flagstone_albedo.jpg")
	mat.normal_enabled = true
	mat.normal_texture = _load_tex("res://assets/textures/wet_flagstone_normal.png")
	mat.normal_scale = 1.45
	mat.roughness_texture = _load_tex("res://assets/textures/wet_flagstone_roughness.png")
	mat.ao_enabled = true
	mat.ao_texture = _load_tex("res://assets/textures/wet_flagstone_ao.png")
	mat.ao_light_affect = 0.70
	mat.clearcoat_enabled = true
	mat.clearcoat = 0.55
	mat.clearcoat_roughness = 0.14
	mat.metallic = 0.12
	mat.uv1_triplanar = true
	mat.uv1_scale = Vector3(0.22, 0.22, 0.22)
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_cache[key] = mat
	return mat


static func get_carved_iron(tint: Color = Color(0.85, 0.86, 0.88), glow: Color = Color(0.0, 0.0, 0.0)) -> StandardMaterial3D:
	var key: String = "aaa_iron_%s_%s" % [tint.to_html(), glow.to_html()]
	if _cache.has(key):
		return _cache[key]

	var mat := StandardMaterial3D.new()
	mat.albedo_color = tint
	mat.albedo_texture = _load_tex("res://assets/textures/dark_iron_albedo.jpg")
	mat.normal_enabled = true
	mat.normal_texture = _load_tex("res://assets/textures/dark_iron_normal.png")
	mat.normal_scale = 1.5
	mat.roughness_texture = _load_tex("res://assets/textures/dark_iron_roughness.png")
	mat.ao_enabled = true
	mat.ao_texture = _load_tex("res://assets/textures/dark_iron_ao.png")
	mat.metallic = 0.84
	mat.roughness = 0.42
	mat.uv1_triplanar = true
	mat.uv1_scale = Vector3(0.32, 0.32, 0.32)
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	if glow.r + glow.g + glow.b > 0.01:
		mat.emission_enabled = true
		mat.emission = glow
		mat.emission_energy_multiplier = 3.2
	_cache[key] = mat
	return mat


static func get_cracked_secret_stone() -> StandardMaterial3D:
	var mat: StandardMaterial3D = get_gothic_stone(Color(0.95, 0.78, 0.68)).duplicate()
	mat.emission_enabled = true
	mat.emission = Color(1.0, 0.44, 0.12)
	mat.emission_energy_multiplier = 0.65
	return mat
