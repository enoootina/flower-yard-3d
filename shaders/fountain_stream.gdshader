shader_type spatial;
void vertex() {
	// Each MultiMesh instance carries a fixed phase and a radial direction.
	float t = fract(INSTANCE_CUSTOM.r + TIME * 0.91);
	vec2 dir = INSTANCE_CUSTOM.gb * 2.0 - 1.0;
	VERTEX += vec3(dir.x * (0.10 + 0.64*t), 0.83 + 0.64*4.0*t*(1.0-t) - 0.44*t, dir.y * (0.10 + 0.64*t));
}
void fragment() {
	ALBEDO = OUTPUT_IS_SRGB ? vec3(0.42,0.82,0.88) : vec3(0.15,0.68,0.76);
	ROUGHNESS = 0.22;
	SPECULAR = 0.65;
}
