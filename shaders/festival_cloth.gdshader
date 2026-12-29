shader_type spatial;
render_mode cull_disabled;
void vertex() {
	// Pennants are stitched to the line at local y=0.
	float free_end = smoothstep(0.0, 0.30, -VERTEX.y);
	float phase = TIME * 2.8 + MODEL_MATRIX[3].x * 0.45 + VERTEX.x * 2.6;
	VERTEX.z += free_end * (0.055 + 0.11 * sin(phase));
	VERTEX.y += free_end * 0.035 * cos(phase);
}
void fragment() {
	ALBEDO = OUTPUT_IS_SRGB ? COLOR.rgb : pow(COLOR.rgb, vec3(2.2));
	ROUGHNESS = 0.91;
}
