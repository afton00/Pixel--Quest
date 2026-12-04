shader_type spatial;
render_mode diffuse_toon, specular_schlick_ggx;

uniform sampler2D atlas : source_color, filter_nearest, repeat_disable;
instance uniform int skin = 0;
instance uniform int eyes = 0;
instance uniform vec4 class_tint : source_color = vec4(1.0);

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
	ALBEDO = tile.y < 7.0 ? mix(color, color * (class_tint.rgb * 0.86 + 0.22), 0.64 * step(0.01, length(class_tint.rgb - vec3(1.0)))) : color;
	METALLIC = forged ? 0.23 : 0.0;
	ROUGHNESS = forged ? 0.64 : 0.91;
	if (pigment == 26.0 || pigment == 27.0) {
		EMISSION = color * 0.27;
	}
}
