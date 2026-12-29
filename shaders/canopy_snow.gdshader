shader_type spatial;
render_mode depth_draw_never;
varying float upward;
void vertex(){
	upward = normalize(MODEL_NORMAL_MATRIX * NORMAL).y;
	VERTEX += NORMAL * 0.006;
}
void fragment(){
	if(upward < 0.22) discard;
	ALBEDO = vec3(0.82,0.90,0.92);
	ALPHA = smoothstep(0.22,0.73,upward)*0.95;
	ROUGHNESS = 0.94;
}
