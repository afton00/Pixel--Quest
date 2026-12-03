shader_type spatial;
render_mode diffuse_lambert, specular_disabled, cull_disabled;

uniform sampler2D ripples : filter_nearest_mipmap, repeat_enable;
uniform vec4 spring : source_color = vec4(0.09, 0.38, 0.37, 1.0);
uniform vec4 glint : source_color = vec4(0.39, 0.73, 0.67, 1.0);
uniform bool vertical = false;
varying vec3 surface_at;
varying vec3 flow_normal;

void vertex() {
	surface_at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	flow_normal = abs(MODEL_NORMAL_MATRIX * NORMAL);
}

void fragment() {
	vec2 at = surface_at.xz;
	bool fall = vertical && flow_normal.y < 0.6;
	if (fall) {
		at = vec2(mix(surface_at.x, surface_at.z, step(flow_normal.z, flow_normal.x)), surface_at.y);
	}
	float strip = vertical ? floor(TIME * 13.0) / 16.0 : floor(TIME * 3.0) / 16.0;
	vec2 pixel = floor(at * 12.0) / 12.0;
	vec2 flow = fall ? vec2(0.0, strip) : vec2(vertical ? -strip : strip, -strip * 0.4);
	float streak = texture(ripples, pixel * (vertical ? vec2(1.95, 0.19) : vec2(0.5, 1.1)) + flow).r;
	float flecks = texture(ripples, pixel * 1.15 - flow * 0.46).r;
	float crest = step(vertical ? 0.65 : 0.74, streak) * 0.53 + step(0.75, flecks) * 0.28;
	ALBEDO = mix(spring.rgb, glint.rgb, 0.17 + crest);
	EMISSION = ALBEDO * (vertical ? 0.18 : 0.092);
	ROUGHNESS = 0.52;
}
