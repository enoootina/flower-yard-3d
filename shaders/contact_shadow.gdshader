shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
void fragment() {
	vec2 p = (UV - vec2(0.5)) * 2.0;
	float d = dot(p,p);
	ALBEDO = vec3(.064,.046,.069);
	ALPHA = 0.568 * (1.0-smoothstep(0.10,1.0,d));
}
