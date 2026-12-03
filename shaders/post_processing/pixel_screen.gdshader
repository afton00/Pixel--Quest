shader_type canvas_item;
render_mode unshaded, blend_disabled;

uniform sampler2D screen_world : hint_screen_texture, repeat_disable, filter_nearest;
uniform float pixel_size : hint_range(1, 5, 1) = 2.0;
uniform float tonal_steps : hint_range(4, 64, 1) = 42.0;
uniform bool dithering = false;

float bayer(vec2 point) {
	vec2 c = mod(point, 2.0);
	return (c.x * 2.0 + mod(c.x + c.y, 2.0)) * 0.25 - 0.375;
}

void fragment() {
	vec2 cell = floor(SCREEN_UV / SCREEN_PIXEL_SIZE / pixel_size);
	vec2 sample_uv = (cell * pixel_size + max(floor(pixel_size * 0.5), 0.5)) * SCREEN_PIXEL_SIZE;
	vec3 source = textureLod(screen_world, sample_uv, 0.0).rgb;
	float luminance = dot(source, vec3(.2126, .7152, .0722));
	float noise = dithering ? bayer(cell) * .36 * smoothstep(.16, .38, luminance) : 0.0;
	float band = floor(luminance * tonal_steps + 0.5 + noise) / tonal_steps;
	COLOR = vec4(clamp(source + vec3((band - luminance) * .48), 0.0, 1.0), 1.0);
}
