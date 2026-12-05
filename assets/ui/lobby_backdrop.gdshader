shader_type canvas_item;

void fragment() {
	vec2 uv = UV;
	vec3 top = vec3(0.105, 0.145, 0.205);
	vec3 bottom = vec3(0.055, 0.075, 0.105);
	float vertical = smoothstep(0.0, 1.0, uv.y);
	vec3 color = mix(top, bottom, vertical);
	float center_glow = exp(-distance(uv, vec2(0.55, 0.43)) * 3.2);
	color += vec3(0.11, 0.13, 0.16) * center_glow;
	float vignette = 1.0 - smoothstep(0.22, 0.95, distance(uv, vec2(0.5, 0.48)));
	color *= 0.72 + vignette * 0.28;
	float grid = step(0.985, fract((uv.x + uv.y * 0.24) * 54.0));
	color += vec3(0.035) * grid * (1.0 - vertical) * 0.28;
	COLOR = vec4(color, 1.0);
}
