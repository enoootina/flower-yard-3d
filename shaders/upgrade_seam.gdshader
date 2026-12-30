shader_type spatial;
render_mode cull_disabled;
uniform bool old_skin = false;
uniform float edge = -1.;
varying vec3 paint;
varying float height;
void vertex() {
	paint = OUTPUT_IS_SRGB ? COLOR.rgb : pow(COLOR.rgb, vec3(2.2));
	height = VERTEX.y;
}
void fragment() {
	// Two opaque parts meet at the same seam. Neither the old walls nor the
	// new ones need a transparent pass, even when the facade is layered.
	if ((old_skin && height < edge) || (!old_skin && height >= edge)) {
		discard;
	}
	float trim = 1.0 - smoothstep(.015,.083,abs(height-edge));
	ALBEDO = mix(paint,vec3(1.,.69,.2),trim*.58);
	EMISSION = trim*vec3(.69,.32,.034);
	ROUGHNESS = .87;
	SPECULAR = .12;
}
