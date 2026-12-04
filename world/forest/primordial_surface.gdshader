shader_type spatial;
render_mode diffuse_lambert, specular_disabled;

uniform sampler2D marks : filter_nearest_mipmap, repeat_enable;
uniform vec4 pigment : source_color = vec4(1.0);
uniform float wind : hint_range(0.0, 1.0) = 0.25;
uniform float bend = 0.0;
uniform float repeat_scale = 0.76;
uniform bool vary_canopy = false;
varying vec3 texel_anchor;
varying vec3 face_normal;

void vertex() {
	texel_anchor = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	face_normal = normalize(MODEL_NORMAL_MATRIX * NORMAL);
	vec3 origin = MODEL_MATRIX[3].xyz;
	float sway = sin(TIME * 1.8 + origin.x * 0.35 + origin.z * 0.6);
	if (vary_canopy) {
		float habit = fract(sin(dot(origin.xz, vec2(12.9898, 78.233))) * 43758.5453);
		float top = smoothstep(1.20, 3.25, VERTEX.y);
		VERTEX.xz *= mix(1.0, mix(.71, 1.34, habit), top);
		VERTEX.x += (habit - .5) * .98 * top;
		VERTEX.y += (1.0 - habit) * .74 * top;
	}
	float anchor = smoothstep(0.0, vary_canopy ? 2.0 : 0.36, VERTEX.y);
	VERTEX.x += floor(sway * 4.0) * 0.25 * bend * wind * anchor;
	VERTEX.z += sin(TIME * 0.8 + origin.z * 0.3) * bend * wind * 0.3 * anchor;
}

void fragment() {
	vec3 n = abs(face_normal);
	vec2 planar = mix(texel_anchor.xz, texel_anchor.xy, step(n.y, n.z));
	planar = mix(planar, texel_anchor.zy, step(max(n.y, n.z), n.x));
	float weave = texture(marks, planar * repeat_scale).r;
	float pools = texture(marks, planar * 0.18 + vec2(0.1, 0.6)).r;
	vec3 tone = COLOR.rgb * pigment.rgb;
	ALBEDO = tone * (0.64 + 0.52 * weave + 0.2 * pools);
	EMISSION = ALBEDO * 0.033;
	ROUGHNESS = 0.91;
}
