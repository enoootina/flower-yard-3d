shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, depth_test_disabled, cull_back, shadows_disabled;
uniform sampler2D opaque_depth : hint_depth_texture, filter_nearest, repeat_disable;
void fragment() {
	// Reverse Z. Distances are linear for the orthographic farm camera.
	float gap=textureLod(opaque_depth,SCREEN_UV,0.).x-FRAGCOORD.z;
	float metres=gap*abs(INV_PROJECTION_MATRIX[2][2]);
	if(metres<.68) discard;
	float rim=1.-clamp(dot(NORMAL,VIEW),0.,1.);
	ALBEDO=mix(vec3(.82,.47,.108),vec3(1.,.945,.61),rim);
	ALPHA=.49+.46*rim;
}
