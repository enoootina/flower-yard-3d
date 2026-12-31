shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, depth_test_disabled, cull_back, shadows_disabled;
void fragment() {
	// No depth texture copy on mobile. farm_day enables the effect
	// only when the line of sight crosses a solid counter.
	float rim=1.-clamp(dot(NORMAL,VIEW),0.,1.);
	ALBEDO=mix(vec3(.78,.385,.056),vec3(1.,.925,.57),rim);
	ALPHA=.135+.54*rim*rim;
}
