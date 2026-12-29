shader_type spatial;
render_mode cull_disabled;
uniform float phase = 0.;
uniform vec2 approach = vec2(1.,0.);
void vertex(){
	float side = dot(VERTEX.xz, approach);
	float progress = smoothstep(0.,0.46,phase - 0.53*clamp(0.5-side*0.52,0.,1.));
	VERTEX.xz += approach * VERTEX.y * 0.32 * sin(progress*3.14159);
	VERTEX.y *= 1.-0.98*progress;
}
void fragment(){
	ALBEDO = OUTPUT_IS_SRGB ? COLOR.rgb : pow(COLOR.rgb, vec3(2.2));
	ROUGHNESS = 0.87;
}
