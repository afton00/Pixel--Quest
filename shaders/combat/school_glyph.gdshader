shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled, depth_draw_never, blend_add;

uniform sampler2D atlas : source_color, filter_nearest, repeat_disable;
uniform vec2 cell;
uniform vec4 tint : source_color;
uniform float age : hint_range(0.0, 1.0);

void fragment() {
	vec2 pixel = (floor(UV * 48.0) + 0.5) / 48.0;
	float value = texture(atlas, (cell + pixel) * 0.25).r;
	float cover = smoothstep(0.13, 0.66, value);
	float dissolve = fract(sin(dot(floor(pixel * 48.0), vec2(8.712, 31.935))) * 1279.147);
	float fade = smoothstep(0.0, 0.14, age) * (1.0 - smoothstep(0.49, 1.0, age));
	ALBEDO = tint.rgb * mix(0.64, 1.0, value);
	ALPHA = tint.a * cover * fade * smoothstep(age * 0.68 - 0.27, age * 0.68, dissolve);
}
