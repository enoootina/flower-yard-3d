shader_type spatial;
// Shared opaque fabric/skin pass. UV points into the approved drawings and
// UV2 carries blend coverage and the strength of the head's warm fill.
global uniform float yard_dusk26;
uniform sampler2D folio : source_color, filter_linear_mipmap, repeat_disable;
varying vec3 paint;

void vertex() {
	paint = OUTPUT_IS_SRGB ? COLOR.rgb : pow(COLOR.rgb, vec3(2.2));
}

void fragment() {
	float coverage = clamp(UV2.x,0.,1.);
	float face = clamp(UV2.y,0.,1.);
	vec3 dyed = mix(paint,texture(folio,UV).rgb,coverage);
	float dusk = clamp(yard_dusk26,0.,1.);
	float edge = 1.-clamp(dot(NORMAL,VIEW),0.,1.);
	float light = clamp(.55-.35*NORMAL.x+.26*NORMAL.y,.02,1.);
	float brassy = smoothstep(.60,.82,paint.r-paint.b)*smoothstep(.42,.78,paint.g);
	float lift = OUTPUT_IS_SRGB ? .79 : 1.;
	// Preserve the painted gradients in shade while the folds remain responsive
	// to actual lights and the silhouette catches the warm sunset.
	float fill = .105+.215*coverage+.21*face;
	ALBEDO = dyed*(1.-fill*.88);
	EMISSION = dyed*(vec3(fill)+dusk*lift*vec3(.23,.144,.095)*(1.-.54*coverage))
			+ vec3(.128,.078,.042)*edge*edge*light*lift*(.41+dusk);
	ROUGHNESS = .81-.17*brassy;
	SPECULAR = .117+.144*brassy;
}
