shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;

uniform vec4 hazard : source_color = vec4(1.0, 0.35, 0.09, 1.0);
uniform float charge : hint_range(0.0, 1.0) = 0.0;
uniform int outline_form = 0;
uniform float span = 4.0;
uniform float breadth = 1.0;
uniform float inner_radius = 0.0;
uniform bool moving_zone = false;
varying vec2 floor_grid;
varying vec2 shape_point;

void vertex() {
	floor_grid = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
	shape_point = VERTEX.xz;
}

float boundary(vec2 point) {
	float radial = length(point);
	float edge = span - radial;
	if (outline_form == 1) {
		edge = min(edge, radial - breadth);
	} else if (outline_form == 2) {
		edge = min(edge, radial * (breadth - atan(abs(point.x), point.y)));
		if (inner_radius > 0.0) {
			edge = min(edge, radial - inner_radius);
		}
	} else if (outline_form == 3) {
		edge = min(breadth - abs(point.x), min(point.y, span - point.y));
	} else if (outline_form == 4) {
		edge = min(breadth - abs(point.x), span - abs(point.y));
	} else if (outline_form == 5) {
		edge = max(min(breadth - abs(point.x), span - abs(point.y)),
			min(span - abs(point.x), breadth - abs(point.y)));
	}
	return edge;
}

void fragment() {
	vec2 pixel = floor(floor_grid * 10.0);
	float marks = step(2.0, mod(pixel.x + pixel.y, 5.0));
	if (moving_zone) {
		marks = max(marks * 0.72, step(6.0, mod(pixel.x - pixel.y - floor(charge * 34.0), 9.0)));
	}
	float edge = boundary(shape_point);
	float border = 1.0 - step(0.13, edge);
	float ink = step(0.13, edge) * (1.0 - step(0.23, edge));
	vec3 fill = mix(hazard.rgb * 0.54, hazard.rgb, marks);
	ALBEDO = mix(mix(fill, hazard.rgb * 0.24, ink), min(vec3(1.0), hazard.rgb * 1.32 + 0.13), border);
	ALPHA = max(mix(0.38, 0.71, charge) * mix(0.76, 1.0, marks), max(border * 0.98, ink * 0.78));
}
