shader_type spatial;
render_mode unshaded, cull_disabled, blend_add;

// Animated swirling gothic brazier flame shader with hot white core & crimson-amber tongues
uniform vec3 core_color : source_color = vec3(1.0, 0.92, 0.65);
uniform vec3 outer_color : source_color = vec3(1.0, 0.32, 0.05);
uniform float speed = 3.8;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash(i);
	float b = hash(i + vec2(1.0, 0.0));
	float c = hash(i + vec2(0.0, 1.0));
	float d = hash(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

void vertex() {
	float sway = sin(TIME * speed + VERTEX.y * 5.0 + VERTEX.x * 3.0) * 0.08 * max(0.0, VERTEX.y + 0.3);
	VERTEX.x += sway;
	VERTEX.z += cos(TIME * speed * 1.15 + VERTEX.y * 4.0) * 0.06 * max(0.0, VERTEX.y + 0.3);
}

void fragment() {
	vec2 uv = UV;
	float n1 = noise(vec2(uv.x * 5.0, uv.y * 4.5 - TIME * speed));
	float n2 = noise(vec2(uv.x * 10.0 + 1.7, uv.y * 8.0 - TIME * speed * 1.5));
	float flame = (n1 * 0.65 + n2 * 0.35) * (1.25 - uv.y);
	float mask = smoothstep(0.28, 0.72, flame) * smoothstep(1.0, 0.2, uv.y);
	vec3 col = mix(outer_color, core_color, smoothstep(0.45, 0.95, flame));
	ALBEDO = col * 2.6;
	ALPHA = clamp(mask, 0.0, 1.0);
}
