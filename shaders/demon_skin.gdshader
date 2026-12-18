shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

// Modern PBR Demon Flesh / Armored Monster Shader:
// Procedural organic bump micro-detail, pulsing molten/arcane subsurface veins,
// dramatic Fresnel rim-lighting, cryo frost overlay, and combat hit-flash!
uniform vec3 base_color : source_color = vec3(0.42, 0.12, 0.10);
uniform vec3 vein_color : source_color = vec3(1.0, 0.38, 0.08);
uniform float metallic_val : hint_range(0.0, 1.0) = 0.18;
uniform float roughness_val : hint_range(0.0, 1.0) = 0.52;
uniform float hit_flash : hint_range(0.0, 1.0) = 0.0;
uniform float chill_amount : hint_range(0.0, 1.0) = 0.0;

float hash3(vec3 p) {
	return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453);
}

float noise3(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float n000 = hash3(i);
	float n100 = hash3(i + vec3(1,0,0));
	float n010 = hash3(i + vec3(0,1,0));
	float n110 = hash3(i + vec3(1,1,0));
	float n001 = hash3(i + vec3(0,0,1));
	float n101 = hash3(i + vec3(1,0,1));
	float n011 = hash3(i + vec3(0,1,1));
	float n111 = hash3(i + vec3(1,1,1));
	return mix(
		mix(mix(n000, n100, f.x), mix(n010, n110, f.x), f.y),
		mix(mix(n001, n101, f.x), mix(n011, n111, f.x), f.y),
		f.z
	);
}

varying vec3 local_pos;

void vertex() {
	local_pos = VERTEX;
}

void fragment() {
	float n = noise3(local_pos * 5.5);
	float n2 = noise3(local_pos * 13.0);
	float vein = smoothstep(0.68, 0.84, abs(n - 0.5) * 2.0 + n2 * 0.25);
	float pulse = 0.65 + 0.35 * sin(TIME * 3.2 + local_pos.y * 4.0);

	float fresnel = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	vec3 col = base_color * mix(0.75, 1.25, n);
	col = mix(col, vec3(0.32, 0.78, 0.98), chill_amount * 0.65);
	col = mix(col, vec3(1.0, 0.96, 0.90), hit_flash);

	ALBEDO = col;
	METALLIC = metallic_val;
	ROUGHNESS = clamp(roughness_val + (n2 - 0.5) * 0.2 - chill_amount * 0.25, 0.12, 0.92);
	EMISSION = vein_color * (vein * 1.4 * pulse + fresnel * 0.95) + vec3(1.0, 0.92, 0.85) * hit_flash * 1.8;
}
