shader_type spatial;
render_mode cull_front, unshaded, shadows_disabled, fog_disabled;

uniform vec4 ink : source_color = vec4(0.08, 0.065, 0.10, 1.0);
uniform float width = 0.0085;

void vertex() {
	VERTEX += NORMAL * width;
}
void fragment() {
	ALBEDO = ink.rgb;
}
