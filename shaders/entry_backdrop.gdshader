shader_type canvas_item;
void fragment() {
	vec2 uv = UV;
	float halo = clamp(1.0 - length((uv - vec2(0.73, 0.43)) * vec2(1.1, 0.9)) * 2.35, 0.0, 1.0);
	float hatch = step(0.85, fract((uv.x + uv.y) * 94.0)) * 0.023;
	float fleck = fract(sin(dot(floor(uv * vec2(300.0, 200.0)), vec2(18.13, 81.37))) * 39758.6);
	vec3 dark = vec3(0.064, 0.059, 0.088);
	vec3 color = dark + vec3(0.19, 0.11, 0.13) * halo + (fleck - 0.5) * 0.026 + hatch;
	COLOR = vec4(color, 1.0);
}
