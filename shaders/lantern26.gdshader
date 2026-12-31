shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_add, shadows_disabled;
global uniform float yard_dusk26;
void vertex() {
	vec3 at=(VIEW_MATRIX*MODEL_MATRIX[3]).xyz;
	POSITION=PROJECTION_MATRIX*vec4(at+vec3(VERTEX.xy,.16),1.);
}
void fragment() {
	vec2 p=UV*2.-1.;
	float v=clamp(1.-length(p),0.,1.);
	float halo=v*v*v;
	ALBEDO=vec3(1.,.345,.068)+vec3(.43,.39,.17)*halo;
	ALPHA=yard_dusk26*halo*(.48+.38*halo);
}
