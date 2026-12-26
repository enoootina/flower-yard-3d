shader_type spatial;
render_mode cull_disabled;
varying vec3 paint;
void vertex(){
	vec3 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	float bend=clamp(VERTEX.y*3.,0.,1.);
	VERTEX.xz+=vec2(.045,.018)*bend*bend*(sin(TIME*1.55+p.x*.9+p.z*.55)+.35*sin(TIME*2.3+p.z));
	paint=pow(COLOR.rgb,vec3(2.2));
}
void fragment(){ALBEDO=paint; ROUGHNESS=.96; SPECULAR=.1;}
