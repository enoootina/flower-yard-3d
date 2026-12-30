shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_add, shadows_disabled;
void fragment() {
	vec2 p = (UV - vec2(.5))*2.;
	float distance2 = dot(p,p);
	ALBEDO = vec3(1.,.51,.13);
	ALPHA = .29 * (1.-smoothstep(.0,1.,distance2)) * (1.-smoothstep(.0,.7,distance2));
}
