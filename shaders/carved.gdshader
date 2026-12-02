shader_type spatial;
render_mode diffuse_lambert, specular_disabled;

uniform vec4 pigment : source_color = vec4(0.54, 0.45, 0.51, 1.0);
uniform float density = 53.0;
uniform float grain = 0.18;
uniform float glow = 0.0;
varying vec3 local_point;

float fleck(vec3 p) {
	return fract(sin(dot(p, vec3(12.9898, 78.233, 43.39))) * 43758.5453);
}
void vertex() {
	local_point = VERTEX;
}
void fragment() {
	vec3 pixel = floor(local_point * density + 0.012);
	float chips = fleck(pixel);
	float patches = fleck(floor(pixel / 4.0));
	float tone = 0.92 + grain * ((floor(chips * 4.0) / 3.0 - 0.39) + (patches - 0.35) * 0.65);
	ALBEDO = pigment.rgb * tone;
	ROUGHNESS = 1.0;
	EMISSION = pigment.rgb * (0.11 + glow);
}
void light() {
	float cosine = max(dot(NORMAL, LIGHT), 0.0);
	float bands = 0.26 * step(0.12, cosine) + 0.36 * step(0.43, cosine) + 0.43 * step(0.74, cosine);
	DIFFUSE_LIGHT += ALBEDO * LIGHT_COLOR * ATTENUATION * bands;
}
