shader_type spatial;
// Glazed ceramic catches narrow highlights on the rolled lips of the tiles.
// The broad band is the sky reflected in the glaze, without screen sampling.
global uniform float yard_wet26;
global uniform float yard_dusk26;
varying float up;
void vertex() {
	up = max((MODEL_NORMAL_MATRIX * NORMAL).y, 0.);
}
void fragment(){
	vec3 c = OUTPUT_IS_SRGB ? COLOR.rgb : pow(COLOR.rgb, vec3(2.2));
	float rain = yard_wet26 * smoothstep(.16, .69, up);
	float fresnel = 1.0 - clamp(dot(NORMAL, VIEW), 0., 1.);
	float shine = fresnel * fresnel;
	vec3 r = reflect(-VIEW, NORMAL);
	float band = 1. - smoothstep(.06, .235, abs(r.y - .38));
	float highlight = shine*(.19 + rain * .65) + band * rain * .17;
	vec3 sky = mix(vec3(.64,.83,.94),vec3(.29,.50,.96),yard_dusk26);
	ALBEDO = c * (1.-.25*rain);
	EMISSION = sky * highlight * (.11+.57*up) * (OUTPUT_IS_SRGB ? 1.:.59);
	SPECULAR = .33+rain*.34;
	ROUGHNESS = mix(.51,.175,rain);
}
