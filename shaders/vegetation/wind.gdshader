shader_type spatial;
render_mode diffuse_lambert, specular_disabled;

uniform sampler2D fibers : filter_nearest_mipmap, repeat_enable;
uniform vec4 green : source_color;
uniform float bend : hint_range(0, .2) = .065;
varying vec3 local_uv;
varying vec3 original_normal;
varying float breeze;

void vertex() {
	local_uv = VERTEX;
	original_normal = NORMAL;
	vec3 origin = MODEL_MATRIX[3].xyz;
	breeze = sin(TIME * 1.65 + origin.x * 1.42 + origin.z * .7);
	float height = smoothstep(-.45, .35, VERTEX.y);
	VERTEX.x += breeze * height * bend;
	VERTEX.z += sin(TIME * .94 + origin.z) * height * bend * .6;
}
void fragment() {
	vec2 planar = mix(local_uv.xy, local_uv.xz, step(.65, abs(original_normal.y)));
	float fleck = texture(fibers, planar * .88).r;
	ALBEDO = green.rgb * (.52 + fleck * .76 + breeze * .025);
	EMISSION = ALBEDO * .041;
	ROUGHNESS = 1.0;
}
void light() {
	float levels = .33 * step(.13, dot(NORMAL, LIGHT)) + .69 * step(.58, dot(NORMAL, LIGHT));
	DIFFUSE_LIGHT += ALBEDO * LIGHT_COLOR * ATTENUATION * levels;
}
