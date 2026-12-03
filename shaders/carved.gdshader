shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx;

uniform sampler2D marks : repeat_enable, filter_nearest_mipmap;
uniform vec4 pigment : source_color = vec4(0.54, 0.45, 0.51, 1.0);
uniform float tile_scale = 0.88;
uniform float grain = 0.72;
uniform float polish = 0.0;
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
	float tone = 1.0 + (drawn_pixel - 0.57) * grain * 0.72;
	ALBEDO = pigment.rgb * tone;
	ROUGHNESS = 0.88 - polish;
	METALLIC = polish;
	EMISSION = ALBEDO * glow;
}
void light() {
	float facing = max(dot(NORMAL, LIGHT), 0.0);
	float bands = .18 * smoothstep(.08, .18, facing) + .32 * smoothstep(.28, .39, facing) + .43 * smoothstep(.56, .69, facing);
	DIFFUSE_LIGHT += LIGHT_COLOR * bands * ATTENUATION * 0.52;
	vec3 half_angle = normalize(LIGHT + VIEW);
	SPECULAR_LIGHT += LIGHT_COLOR * ATTENUATION * polish * smoothstep(.89, .97, dot(NORMAL, half_angle)) * facing;
}
