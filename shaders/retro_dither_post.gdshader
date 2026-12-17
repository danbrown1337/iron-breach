shader_type canvas_item;

// Neo-retro boomer-shooter post-processing pass (Prodeus / Ultrakill inspired)
// Applies subtle pixel resolution scaling, 4x4 Bayer dithering, and color depth quantization.
uniform sampler2D screen_texture : hint_screen_texture, filter_nearest;
uniform bool enabled = true;
uniform float pixel_scale : hint_range(1.0, 4.0) = 2.0;
uniform float color_levels : hint_range(8.0, 64.0) = 28.0;
uniform float dither_strength : hint_range(0.0, 1.0) = 0.35;

float bayer4(ivec2 p) {
	const float m[16] = float[16](
		 0.0,  8.0,  2.0, 10.0,
		12.0,  4.0, 14.0,  6.0,
		 3.0, 11.0,  1.0,  9.0,
		15.0,  7.0, 13.0,  5.0
	);
	int idx = (p.y & 3) * 4 + (p.x & 3);
	return (m[idx] / 16.0) - 0.5;
}

void fragment() {
	if (!enabled) {
		COLOR = texture(screen_texture, SCREEN_UV);
	} else {
		vec2 vp = 1.0 / SCREEN_PIXEL_SIZE;
		vec2 virtual_res = max(vec2(320.0, 180.0), floor(vp / pixel_scale));
		vec2 snapped_uv = (floor(SCREEN_UV * virtual_res) + 0.5) / virtual_res;
		vec3 col = texture(screen_texture, snapped_uv).rgb;

		ivec2 pix = ivec2(floor(SCREEN_UV * virtual_res));
		float d = bayer4(pix) * dither_strength / color_levels;
		col = clamp(floor((col + d) * color_levels + 0.5) / color_levels, 0.0, 1.0);
		COLOR = vec4(col, 1.0);
	}
}
