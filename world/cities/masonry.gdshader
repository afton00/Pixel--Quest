shader_type spatial;
render_mode diffuse_lambert, specular_disabled;

uniform bool world_coordinates = true;
uniform sampler2DArray surfaces : repeat_enable, filter_nearest_mipmap;
uniform float densities[24];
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
	int material_layer = int(finish.x + .5);
	float mark = texture(surfaces, vec3(grain_uv * densities[material_layer], float(material_layer))).r;
	float contrast = material_layer == grass_layer || material_layer == leaf_layer ? .98 : .74;
	float tone = 1.0 + (mark - .57) * contrast;
	ALBEDO = COLOR.rgb * tone;
	ROUGHNESS = .93;
	EMISSION = ALBEDO * finish.y;
}

void light() {
	float facing = max(dot(NORMAL, LIGHT), 0.0);
	float bands = .18 * smoothstep(.08, .18, facing) + .32 * smoothstep(.28, .39, facing) + .43 * smoothstep(.56, .69, facing);
	DIFFUSE_LIGHT += LIGHT_COLOR * bands * ATTENUATION * .52;
}
