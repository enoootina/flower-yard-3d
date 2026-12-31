shader_type spatial;
// A shared opaque pass keeps the hat shadow soft on the face. The same
// shader on the player's clothes has a separate response for linen and brass.
global uniform float yard_dusk26;
uniform bool garment = false;
varying vec3 paint;
varying float front;
varying float gleam;
void vertex() {
	paint = OUTPUT_IS_SRGB ? COLOR.rgb : pow(COLOR.rgb, vec3(2.2));
	front = garment ? 1.0 : smoothstep(-.23,.38,VERTEX.z);
	gleam = garment ? smoothstep(.60,.85,COLOR.r-COLOR.b)*smoothstep(.46,.78,COLOR.g) :
		smoothstep(.91,.993,COLOR.b)*front;
}
void fragment() {
	float edge = 1.0-clamp(dot(VIEW,NORMAL),0.,1.);
	float diffuse = clamp(.57 + dot(NORMAL,vec3(-.32,.19,.25)),.15,1.);
	float sun = clamp(.49-.46*NORMAL.x+.19*NORMAL.y,.02,1.);
	float rim = edge * edge;
	float dusk = clamp(yard_dusk26,0.,1.);
	float lift = OUTPUT_IS_SRGB ? .79 : 1.;
	vec3 fill = vec3(.32,.213,.148)*dusk + vec3(.073,.063,.054);
	vec3 bounce = vec3(.108,.083,.061)*rim*sun*(.45+dusk);
	ALBEDO = paint*(.86+.14*diffuse);
	EMISSION = paint*(lift*fill*front*diffuse+vec3(.04*rim + (garment ? .085 : .37)*gleam)) + bounce*lift;
	SPECULAR = .155+.129*gleam;
	ROUGHNESS = .773-.244*gleam;
}
