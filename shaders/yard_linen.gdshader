shader_type spatial;
render_mode cull_disabled;
varying vec2 thread;
void vertex(){thread=VERTEX.xy+VERTEX.zz*0.5;}
void fragment() {
	vec3 base = OUTPUT_IS_SRGB ? COLOR.rgb : pow(COLOR.rgb, vec3(2.2));
	float warp = sin(thread.x * 90.0) * sin(thread.y * 64.0);
	ALBEDO = base * (0.985 + 0.015 * warp);
	ROUGHNESS = 0.94;
}
