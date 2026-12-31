shader_type spatial;
render_mode cull_disabled;
global uniform float yard_dusk26;
uniform bool preserve = false;
varying vec3 paint;
void vertex(){
	paint = OUTPUT_IS_SRGB ? COLOR.rgb : pow(COLOR.rgb,vec3(2.2));
}
void fragment(){
	float facing = abs(dot(NORMAL,VIEW));
	float contour = pow(1.-facing,3.);
	float high = .5+.5*NORMAL.y;
	vec3 reflected = vec3(.32,.147,.05)*contour*.44;
	// Indirect light bounced off the oak below moving and stacked inventory.
	ALBEDO=paint;
	EMISSION=paint*vec3(.69,.418,.243)*(.57+.43*high)*(.29+.71*yard_dusk26)+reflected*yard_dusk26;
	ROUGHNESS = preserve ? .285 : .68;
	SPECULAR = preserve ? .49 : .19;
}
