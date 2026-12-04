shader_type spatial;
render_mode specular_disabled;

uniform sampler2D ripples : filter_nearest_mipmap, repeat_enable;
uniform vec4 abyss : source_color = vec4(.045, .125, .225, 1.0);
uniform vec4 surface : source_color = vec4(.19, .44, .49, 1.0);
uniform vec4 salt : source_color = vec4(.57, .79, .68, 1.0);
uniform float center_x = -10.30;
uniform float breadth = 1.65;
uniform vec2 current = vec2(0.07, 0.19);
varying vec2 world_plane;

void vertex() {
	world_plane = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}
void fragment() {
	vec2 cell = floor(world_plane * 28.0) / 28.0;
	float clock = floor(TIME * 9.0) / 9.0;
	float edge = clamp(abs(cell.x - center_x) / breadth, 0.0, 1.0);
	float ripple = texture(ripples, cell * vec2(.70, .45) - current * clock).r;
	float shimmer = texture(ripples, cell * vec2(.33, .76) + vec2(.14, .09) * clock).r;
	float breakup = sin(cell.y * 4.34 - clock * 2.0);
	float foam = step(.91 + breakup * .057, edge) * step(.39, ripple);
	float glint = step(.82, ripple) * step(.55, shimmer);
	vec3 water = mix(abyss.rgb, surface.rgb, clamp(smoothstep(.30,.97,edge) + ripple * .28, 0.0, 1.0));
	ALBEDO = mix(water, salt.rgb, max(foam * .75, glint * .44));
	EMISSION = ALBEDO * .36;
	ROUGHNESS = 1.0;
}
