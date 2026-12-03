shader_type spatial;
render_mode diffuse_lambert, specular_disabled;

uniform sampler2D marks : source_color, filter_nearest_mipmap, repeat_enable;
uniform vec4 track_color : source_color = vec4(.38, .31, .22, 1.0);
uniform float cold_height = 90.0;

varying vec3 world_at;
varying vec3 world_normal;

void vertex() {
	world_at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

void fragment() {
	vec3 normal = abs(world_normal);
	vec2 plane = mix(world_at.xz, world_at.xy, step(normal.y, normal.z));
	plane = mix(plane, world_at.zy, step(max(normal.y, normal.z), normal.x));
	vec3 grain = texture(marks, plane * .19).rgb;
	float pattern = dot(grain, vec3(.30, .52, .18));
	float speckle = texture(marks, plane * .061 + vec2(.23, .47)).g;
	vec3 natural = COLOR.rgb * (.74 + pattern * .65 + speckle * .34);
	vec3 path = track_color.rgb * (.66 + pattern * 1.13);
	vec3 terrain = mix(natural, path, COLOR.a);
	float snow = smoothstep(cold_height, cold_height + 3.0, world_at.y + speckle * 2.7) * smoothstep(.62, .96, normal.y);
	vec3 base = mix(terrain, vec3(.66, .74, .78) * (.60 + pattern * .63), snow * (1.0 - COLOR.a * .65));
	float grain_step = floor(pattern * 7.0) / 7.0;
	ALBEDO = pow(max(base, vec3(.02)), vec3(1.62)) * (.67 + .17 * grain_step);
	ROUGHNESS = .91;
}
