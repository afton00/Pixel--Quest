shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform vec4 tint : source_color = vec4(.7, .5, .9, 1);
uniform sampler2D motes : filter_nearest, repeat_enable;
uniform float progress : hint_range(0, 1) = 0.0;
uniform int symbol = 0;
uniform float pixels = 48.0;

void fragment() {
	vec2 point = (floor(UV * pixels) + .5) / pixels * 2.0 - 1.0;
	float radius = length(point);
	float turn = atan(point.y, point.x);
	float grit = texture(motes, point * 1.6 + vec2(progress * .93, -progress * .24)).r;
	float wave = abs(radius - (.20 + progress * .68));
	float circle = 1.0 - step(.055 + grit * .068, wave);
	float angle = abs(turn - progress * .87);
	float slip = abs(radius - .67 + progress * .23);
	float blade_width = .019 + .081 * (1.0 - smoothstep(.36, 1.19, angle));
	float blade = (1.0 - step(blade_width, slip)) * step(angle, 1.19);
	float wake = (1.0 - step(.065, abs(radius - .52 + progress * .20))) * step(angle, .96);
	float sparks = step(.78, cos(turn * 22.0)) * step(.72, grit) * step(.55, radius) * step(radius, .86);
	float slash = max(blade, max(wake * .43, sparks * .62));
	float spikes = step(.77, cos(turn * 6.0 + progress * 3.0)) * step(progress * .47, radius) *
		(1.0 - step(.84 + grit * .09, radius));
	float lines = (1.0 - step(.10, abs(point.x) + sin(point.y * 8.8) * .067)) *
		(1.0 - step(.90, abs(point.y)));
	float mask = circle;
	if (symbol == 1) { mask = slash; }
	if (symbol == 2) { mask = max(circle * .68, spikes); }
	if (symbol == 3) { mask = max(lines, circle * .47); }
	if (symbol == 4) { mask = spikes * step(.46, grit); }
	if (symbol == 5) { mask = max(circle, slash * .61); }
	if (symbol == 6) { mask = circle * step(.37, grit); }
	if (symbol == 7) { mask = max(spikes, circle); }
	if (symbol == 8) { mask = 1.0 - step(.24 + grit * .08, abs(point.x) + abs(point.y) * .60); }
	if (symbol == 9) { mask = max(spikes, circle * .55); }
	if (symbol == 10) { mask = max(.70 * circle, max(lines, (1.0 - step(.075, abs(point.y))) * (1.0 - step(.44, abs(point.x))))); }
	if (symbol == 11) { mask = max(circle, max(lines * .58, spikes * .75)); }
	if (symbol == 12) { mask = max(circle, (1.0 - step(.88, radius)) * .22); }
	if (symbol == 13) { mask = slash * step(.49, grit); }
	float highlight = step(.78, grit) * .58;
	if (symbol == 1) { highlight = max(blade * .72, sparks); }
	if (symbol == 14) {
		float tip = abs(point.x + sin(8.0 * point.y - 12.0 * progress) * .14);
		float rise = clamp((point.y + .62) / 1.4, 0.0, 1.0);
		float width = (.58 - .53 * rise) * (.74 + grit * .40);
		mask = (1.0 - step(width, tip)) * step(-.63, point.y) * (1.0 - step(.75, point.y));
		highlight = max(highlight, (1.0 - step(width * .51, tip)) * (1.0 - rise) * .84);
	}
	ALBEDO = mix(tint.rgb, vec3(1.0, .95, .83), highlight);
	ALPHA = mask * (1.0 - smoothstep(.38, 1.0, progress));
}
