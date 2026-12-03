shader_type spatial;
render_mode diffuse_toon, specular_schlick_ggx;

uniform sampler2D atlas : source_color, filter_nearest, repeat_disable;
instance uniform int skin = 0;
instance uniform int eyes = 0;

void fragment() {
	vec2 tile = floor(UV * 8.0);
	vec2 palette_uv = UV;
	if (tile.y == 7.0 && tile.x < 3.0) {
		int selection = tile.x < 2.0 ? skin : eyes;
		palette_uv.y -= float(selection) / 8.0;
	}
	float pigment = tile.y * 8.0 + tile.x;
	vec3 color = texture(atlas, palette_uv).rgb;
	bool forged = (pigment >= 1.0 && pigment <= 6.0) || pigment == 38.0;
	float trim = smoothstep(.48, .90, max(max(color.r, color.g), color.b));
	ALBEDO = color * mix(.95, 1.035, trim);
	METALLIC = forged ? 0.31 : 0.0;
	ROUGHNESS = forged ? 0.49 : 0.88;
	if (pigment == 26.0 || pigment == 27.0) {
		EMISSION = color * 0.27;
	}
}
