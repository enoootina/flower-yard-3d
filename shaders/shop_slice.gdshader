shader_type spatial;
// Matching height masks keep the deck in one pass whilst the walls open.
uniform float seam=5.0;
uniform bool interior=false;
varying float height;
void vertex() {
	height=VERTEX.y;
}
void fragment() {
	if ((height < seam) == interior) {
		discard;
	}
	vec3 ink=OUTPUT_IS_SRGB?COLOR.rgb:pow(COLOR.rgb,vec3(2.2));
	ALBEDO=ink;
	ROUGHNESS=.82;
	EMISSION=vec3(.50,.21,.057)*(1.-smoothstep(.0,.08,abs(height-seam)));
}
