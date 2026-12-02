shader_type spatial;
render_mode specular_disabled;
varying vec2 world_plane;

void vertex() {
	world_plane = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}
void fragment() {
	vec2 cell = floor(world_plane * 19.0) / 19.0;
	float waves = sin(cell.y * 5.2 + cell.x * 10.4 - TIME * 1.2);
	float cross_wave = cos(cell.x * 13.0 - cell.y * 3.7 + TIME * 0.55);
	float foam = step(1.67, waves + cross_wave) * 0.37;
	float edge = step(0.18, abs(cell.x + 10.3) - 1.29) * 0.19;
	vec3 pigment = mix(vec3(0.045, 0.16, 0.22), vec3(0.36, 0.53, 0.57), foam + edge);
	ALBEDO = pigment;
	EMISSION = pigment * 0.35;
	ROUGHNESS = 0.86;
}
