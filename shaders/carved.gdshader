shader_type spatial;
render_mode diffuse_lambert, specular_disabled;

uniform sampler2D marks : repeat_enable, filter_nearest_mipmap;
uniform vec4 pigment : source_color = vec4(0.54, 0.45, 0.51, 1.0);
uniform float tile_scale = 0.88;
uniform float grain = 0.72;
uniform float glow = 0.0;
uniform bool scenery = false;
varying vec3 surface_at;
varying vec3 plane;

void vertex() {
	surface_at = scenery ? (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz : VERTEX;
	plane = scenery ? normalize(MODEL_NORMAL_MATRIX * NORMAL) : NORMAL;
}
void fragment() {
	vec3 direction = abs(normalize(plane));
	vec2 uv = surface_at.xy;
	if (direction.y >= direction.x && direction.y >= direction.z) {
		uv = surface_at.xz;
	} else if (direction.x > direction.z) {
		uv = surface_at.zy;
	}
	float drawn_pixel = texture(marks, uv * tile_scale).r;
	float tone = mix(1.0, 0.46 + drawn_pixel * 0.80, grain);
	ALBEDO = pigment.rgb * tone;
	ROUGHNESS = 0.93;
	EMISSION = ALBEDO * (0.04 + glow);
}
void light() {
	float facing = max(dot(NORMAL, LIGHT), 0.0);
	float bands = .19 * step(.10, facing) + .40 * step(.34, facing) + .53 * step(.68, facing);
	DIFFUSE_LIGHT += ALBEDO * LIGHT_COLOR * bands * ATTENUATION;
}
