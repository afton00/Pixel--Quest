shader_type spatial;
render_mode diffuse_lambert, specular_disabled;

uniform sampler2D moss : filter_nearest_mipmap, repeat_enable;
uniform sampler2D soil : filter_nearest_mipmap, repeat_enable;
uniform sampler2D wet : filter_nearest_mipmap, repeat_enable;
uniform vec4 moss_shadow : source_color = vec4(.20, .33, .24, 1.0);
uniform vec4 moss_light : source_color = vec4(.40, .53, .30, 1.0);
uniform vec4 dirt_color : source_color = vec4(.41, .33, .24, 1.0);
uniform vec4 bank_color : source_color = vec4(.28, .36, .30, 1.0);
varying vec2 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	vec2 pixel = floor(at * 24.0) / 24.0;
	vec2 region = pixel * .087;
	float patch = cos(region.x * 6.1 + cos(region.y * 3.4)) * .29 + sin(region.y * 5.2 - region.x * 2.7) * .31 + .5;
	float grass = texture(moss, pixel * .38).r;
	float field = smoothstep(.18, .86, patch + (grass - .57) * .47);
	float exposed = smoothstep(.72, .91, patch + (grass - .57) * .39);
	vec3 turf = mix(moss_shadow.rgb, moss_light.rgb, field);
	float patch_detail = texture(moss, pixel * .21 + vec2(.28, .44)).r;
	turf *= .78 + grass * .25 + patch_detail * .17;
	turf = mix(turf, moss_light.rgb * vec3(1.02, .88, .68), smoothstep(.68, .84, grass) * .37);
	vec3 loam = dirt_color.rgb * (.82 + texture(soil, pixel * .56).r * .33);
	float shoreline = abs(pixel.x + 8.55);
	float bank = 1.0 - smoothstep(.46, 1.18, shoreline + (grass - .57) * .72 + sin(pixel.y * 1.24) * .18);
	vec3 silt = bank_color.rgb * (.78 + texture(wet, pixel * .72).r * .47);
	ALBEDO = mix(mix(turf, loam, exposed * .73), silt, bank);
	ROUGHNESS = 1.0;
}
