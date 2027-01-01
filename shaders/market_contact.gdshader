shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;

uniform vec3 left_heel;
uniform vec3 left_toe;
uniform vec3 right_heel;
uniform vec3 right_toe;
varying vec2 point;

void vertex() {
	point = VERTEX.xz;
}

float contact(vec3 sole) {
	vec2 delta = point - sole.xz;
	float weight = 1.0 - smoothstep(.006, .081, sole.y);
	return weight * (1.0 - smoothstep(.001, .031, dot(delta, delta)));
}

void fragment() {
	vec2 p = point * vec2(1.92, 2.26);
	float body = .29 * (1.0 - smoothstep(.04, 1.0, dot(p, p)));
	float left = max(contact(left_heel), contact(left_toe));
	float right = max(contact(right_heel), contact(right_toe));
	ALBEDO = vec3(.064, .046, .069);
	ALPHA = body + .53 * (1.0 - body) * max(left, right);
}
