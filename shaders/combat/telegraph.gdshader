shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform vec4 warning : source_color = vec4(.96, .27, .17, 1);
uniform float radius = 3.05;
uniform float half_band = 0.83;
uniform bool channel = false;
varying vec3 point;

void vertex() {
	point = VERTEX;
}
void fragment() {
	vec2 cell = floor(point.xz * 13.0) / 13.0;
	float edge = channel ? min(radius - max(abs(cell.x), abs(cell.y)), half_band - min(abs(cell.x),abs(cell.y))) : radius - length(cell);
	float border = 1.0 - step(.135, edge);
	float grid = step(.54, fract((cell.x - cell.y) * 3.2 + floor(TIME * 10.0) * .15));
	ALBEDO = mix(warning.rgb * .72, warning.rgb, border);
	ALPHA = mix(.28 + grid * .13, .88, border);
}
