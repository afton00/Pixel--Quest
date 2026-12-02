shader_type spatial;
render_mode diffuse_lambert, specular_disabled;

uniform sampler2D moss : filter_nearest_mipmap, repeat_enable;
uniform sampler2D soil : filter_nearest_mipmap, repeat_enable;
uniform sampler2D wet : filter_nearest_mipmap, repeat_enable;
varying vec2 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}
void fragment() {
	vec2 block = floor(at * 19.0) / 19.0;
	float blend = sin(block.x * .88 + cos(block.y * .93) * 1.9) + cos(block.y * 1.42 + block.x * .32);
	float grass = texture(moss, block * .41).r;
	float dirt = texture(soil, block * .75).r;
	float silt = texture(wet, block * .73).r;
	float banks = 1.0 - step(1.04 + sin(block.y * 2.3) * .21, abs(block.x + 8.55));
	vec3 canopy = mix(vec3(.086, .135, .125), vec3(.27, .35, .20), grass);
	vec3 loam = mix(vec3(.16, .12, .135), vec3(.37, .29, .17), dirt);
	vec3 mud = mix(vec3(.10, .15, .18), vec3(.24, .29, .27), silt);
	ALBEDO = mix(mix(canopy, loam, step(1.10, blend) * .84), mud, banks * .82);
	EMISSION = ALBEDO * .14;
	ROUGHNESS = 1.0;
}
void light() {
	float floor_light = .31 + .57 * step(.43, dot(NORMAL, LIGHT));
	DIFFUSE_LIGHT += ALBEDO * LIGHT_COLOR * ATTENUATION * floor_light;
}
