shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, depth_test_disabled, cull_back, shadows_disabled;
void fragment() {
	// No depth texture copy on mobile. farm_day enables the effect
	// only when the line of sight crosses a solid counter.
	float rim=1.-clamp(dot(NORMAL,VIEW),0.,1.);
	vec3 dye=OUTPUT_IS_SRGB?COLOR.rgb:pow(COLOR.rgb,vec3(2.2));
	ALBEDO=mix(dye,vec3(1.,.71,.26),.31+.37*rim*rim);
	ALPHA=.69;
}
