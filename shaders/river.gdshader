shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx;

uniform sampler2D ripples : filter_nearest_mipmap, repeat_enable;
uniform vec4 abyss : source_color = vec4(.045, .125, .225, 1.0);
uniform vec4 surface : source_color = vec4(.19, .44, .49, 1.0);
uniform vec4 salt : source_color = vec4(.68, .88, .79, 1.0);
uniform vec2 cross_axis = vec2(1.0, 0.0);
uniform float channel_center = -10.30;
uniform float breadth = 1.65;
varying vec2 world_plane;

void vertex() {
	world_plane = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	vec2 current = vec2(-cross_axis.y, cross_axis.x);
	vec2 at = vec2(dot(world_plane, cross_axis) - channel_center, dot(world_plane, current));
	vec2 pixel = floor(at * 23.0) / 23.0;
	float clock = floor(TIME * 10.0) / 10.0;
	float bank = clamp(abs(pixel.x) / max(breadth, .01), 0.0, 1.0);
	float wave = texture(ripples, pixel * vec2(.69, .38) - vec2(.012, .20) * clock).r;
	float detail = texture(ripples, pixel * vec2(.32, .78) - vec2(.01, .28) * clock).r;
	float shelf = smoothstep(.49, .97, bank + (detail - .49) * .20);
	float sediment = texture(ripples, pixel * vec2(1.7, 1.17)).r;
	vec3 water = mix(abyss.rgb, surface.rgb, shelf * .92 + .07);
	water *= .87 + wave * .25;
	water = mix(water, surface.rgb * vec3(1.06, .87, .72), shelf * smoothstep(.62, .86, sediment) * .32);
	float wave_phase = pixel.y * 4.26 + pixel.x * 1.83 - clock * 2.31 + detail * 2.2;
	float ribbon = smoothstep(.89, .98, cos(wave_phase)) * smoothstep(.48, .66, detail);
	float crest = max(step(.73, wave) * smoothstep(.47, .64, detail), ribbon * .54);
	float foam = step(.94 + (detail - .49) * .19, bank) * smoothstep(.48, .73, wave);
	float glint = crest * (.20 + salt.g * .13) + foam * .68;
	ALBEDO = mix(water, salt.rgb, min(glint, .77));
	EMISSION = water * .14 + salt.rgb * glint * .075;
	ROUGHNESS = .67 - crest * .19;
	SPECULAR = .34;
}
