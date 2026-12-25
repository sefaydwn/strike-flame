shader_type canvas_item;
// Ultra-lightweight mobile frosted glass shader (single mipmap LOD sample).
// Designed for smooth 60 FPS on budget/mid-range Android GPUs with GL Compatibility.

uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap, repeat_disable;
uniform vec4 tint_color : source_color = vec4(0.055, 0.085, 0.125, 0.58);
uniform vec4 border_color : source_color = vec4(0.85, 0.94, 1.0, 0.24);
uniform float blur_lod : hint_range(0.0, 4.0) = 1.6;
uniform float corner_radius : hint_range(0.0, 64.0) = 12.0;
uniform float border_width : hint_range(0.0, 4.0) = 1.2;
uniform float sheen_strength : hint_range(0.0, 0.4) = 0.06;
uniform vec2 panel_size = vec2(256.0, 128.0);

float rounded_box_sdf(vec2 p, vec2 b, float r) {
	vec2 q = abs(p) - b + vec2(r);
	return min(max(q.x, q.y), 0.0) + length(max(q, 0.0)) - r;
}

void fragment() {
	vec2 local_px = (UV - vec2(0.5)) * panel_size;
	vec2 half_size = panel_size * 0.5;
	float r = min(corner_radius, min(half_size.x, half_size.y));
	float dist = rounded_box_sdf(local_px, half_size - vec2(0.5), r);

	float mask = 1.0 - smoothstep(-0.75, 0.75, dist);
	if (mask <= 0.002) {
		discard;
	}

	// Single fast mipmap lookup = silky light blur with minimal mobile GPU cost
	vec3 col = textureLod(screen_tex, SCREEN_UV, blur_lod).rgb;

	// Glass tint + subtle top-edge sheen
	float sheen = clamp(1.0 - UV.y * 1.5, 0.0, 1.0) * sheen_strength;
	vec3 glass = mix(col, tint_color.rgb, tint_color.a) + vec3(sheen);

	// Crisp specular glass rim border
	float rim = smoothstep(-border_width - 0.8, -border_width + 0.4, dist);
	float top_boost = mix(0.55, 1.2, clamp(1.0 - UV.y, 0.0, 1.0));
	vec3 final_col = mix(glass, border_color.rgb, rim * border_color.a * top_boost);

	COLOR = vec4(final_col, mask);
}
