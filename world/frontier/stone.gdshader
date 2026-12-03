shader_type spatial;
render_mode diffuse_lambert, specular_disabled;

uniform sampler2D marks : source_color, filter_nearest_mipmap, repeat_enable;
uniform float strata_strength = 0.0;
varying vec3 at_world;
varying vec3 face;

void vertex() {
	at_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	face = abs(normalize(MODEL_NORMAL_MATRIX * NORMAL));
}

void fragment() {
	vec2 projected = mix(at_world.xy, at_world.zy, step(face.z, face.x));
	projected = mix(projected, at_world.xz, step(max(face.x, face.z), face.y));
	float grain = texture(marks, projected * .38).r;
	float bed = mod(floor((at_world.y + grain * .4) * 1.9), 5.0);
	float stripe = 1.0 - strata_strength * (step(2.8, bed) * .3 + step(3.8, bed) * .14);
	float seams = step(.12, fract(at_world.y * 3.0 + at_world.x * .032 + grain * .48));
	vec3 tone = pow(max(COLOR.rgb, vec3(.01)), vec3(1.8));
	ALBEDO = tone * stripe * mix(.82, 1.0, seams) * (.52 + grain * .83);
	ROUGHNESS = .97;
}
