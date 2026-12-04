shader_type canvas_item;
render_mode unshaded, blend_disabled;

uniform sampler2D screen_world : hint_screen_texture, repeat_disable, filter_nearest;
uniform float pixel_size : hint_range(1, 5, 1) = 2.0;
uniform float tonal_steps : hint_range(4, 64, 1) = 20.0;
uniform bool dithering = false;

float bayer(vec2 point) {
	vec2 c = mod(point, 2.0);
	return (c.x * 2.0 + mod(c.x + c.y, 2.0)) * 0.25 - 0.375;
}

void fragment() {
	vec2 cell = floor(SCREEN_UV / SCREEN_PIXEL_SIZE / pixel_size);
	vec2 sample_uv = (cell * pixel_size + (floor(pixel_size * 0.5) + 0.5)) * SCREEN_PIXEL_SIZE;
	vec3 source = textureLod(screen_world, sample_uv, 0.0).rgb;
	float luminance = dot(source, vec3(0.2126, 0.7152, 0.0722));
	float shadow = 1.0 - smoothstep(0.06, 0.48, luminance);
	float light = smoothstep(0.38, 0.9, luminance);
	vec3 graded = source * mix(vec3(1.0), vec3(0.92, 1.01, 1.06), shadow);
	graded *= mix(vec3(1.0), vec3(1.035, 1.015, 0.955), light);
	graded = clamp(graded + (luminance - 0.42) * 0.055, 0.0, 1.0);
	float noise = dithering ? bayer(cell) * 0.65 : 0.0;
	vec3 bands = floor(graded * tonal_steps + 0.5 + noise) / tonal_steps;
	COLOR = vec4(mix(graded, clamp(bands, 0.0, 1.0), 0.66), 1.0);
}
