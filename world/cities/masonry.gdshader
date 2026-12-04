shader_type spatial;
render_mode diffuse_lambert, specular_disabled;

uniform bool world_coordinates = true;
uniform sampler2DArray surfaces : repeat_enable, filter_nearest_mipmap;
uniform float densities[25];
uniform int grass_layer;
uniform int leaf_layer;
varying vec3 world_point;
varying vec3 world_normal;
varying vec2 finish;

void vertex() {
	world_point = world_coordinates ? (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz : VERTEX;
	world_normal = world_coordinates ? normalize(MODEL_NORMAL_MATRIX * NORMAL) : NORMAL;
	finish = UV2;
}

void fragment() {
	vec3 direction = abs(normalize(world_normal));
	vec2 grain_uv = world_point.xy;
	if (direction.y >= direction.x && direction.y >= direction.z) {
		grain_uv = world_point.xz;
	} else if (direction.x > direction.z) {
		grain_uv = world_point.zy;
	}
	int layer = int(finish.x + .5);
	float mark = texture(surfaces, vec3(grain_uv * densities[layer], float(layer))).r;
	float contrast = layer == grass_layer || layer == leaf_layer ? .98 : .74;
	float tone = 1.0 + (mark - .57) * contrast;
	ALBEDO = COLOR.rgb * tone;
	ROUGHNESS = .93;
	EMISSION = ALBEDO * (.04 + finish.y);
}

void light() {
	float facing = max(dot(NORMAL, LIGHT), 0.0);
	float bands = .19 * step(.10, facing) + .40 * step(.34, facing) + .53 * step(.68, facing);
	DIFFUSE_LIGHT += ALBEDO * LIGHT_COLOR * bands * ATTENUATION;
}
