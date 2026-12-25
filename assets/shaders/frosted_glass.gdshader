shader_type canvas_item;
// Mobile-safe Standoff 2 / CS2 Panorama frosted glass blur shader for Godot 4.5 GL Compatibility.
// Combines fast mipmap LOD sampling with subtle multi-tap smoothing, rounded SDF corners,
// tinted glass sheen, and a crisp top-edge specular rim highlight.

uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap, repeat_disable;
uniform vec4 tint_color : source_color = vec4(0.055, 0.085, 0.125, 0.56);
uniform vec4 border_color : source_color = vec4(0.85, 0.94, 1.0, 0.24);
uniform float blur_lod : hint_range(0.0, 5.0) = 2.6;
uniform float corner_radius : hint_range(0.0, 64.0) = 12.0;
uniform float border_width : hint_range(0.0, 4.0) = 1.2;
uniform float sheen_strength : hint_range(0.0, 0.4) = 0.08;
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

	// Fast mobile mipmap blur + subtle cross-tap smoothing to avoid blocky artifacts on GL Compatibility
	vec2 px_off = SCREEN_PIXEL_SIZE * (1.8 + blur_lod * 1.4);
	vec3 col = textureLod(screen_tex, SCREEN_UV, blur_lod).rgb * 0.40;
	col += textureLod(screen_tex, SCREEN_UV + vec2(px_off.x, 0.0), blur_lod).rgb * 0.15;
	col += textureLod(screen_tex, SCREEN_UV - vec2(px_off.x, 0.0), blur_lod).rgb * 0.15;
	col += textureLod(screen_tex, SCREEN_UV + vec2(0.0, px_off.y), blur_lod).rgb * 0.15;
	col += textureLod(screen_tex, SCREEN_UV - vec2(0.0, px_off.y), blur_lod).rgb * 0.15;

	// Glass tint + diagonal top-left sheen gradient
	float sheen = clamp(1.0 - (UV.y * 1.35 + UV.x * 0.25), 0.0, 1.0) * sheen_strength;
	vec3 glass = mix(col, tint_color.rgb, tint_color.a) + vec3(sheen);

	// Crisp specular glass rim border (brighter on top edge like frosted glass)
	float rim = smoothstep(-border_width - 0.8, -border_width + 0.4, dist);
	float top_boost = mix(0.55, 1.25, clamp(1.0 - UV.y, 0.0, 1.0));
	vec3 final_col = mix(glass, border_color.rgb, rim * border_color.a * top_boost);

	COLOR = vec4(final_col, mask);
}
