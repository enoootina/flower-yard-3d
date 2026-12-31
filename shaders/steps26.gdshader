shader_type spatial;
#include "res://shaders/stone26.gdshaderinc"
varying vec3 at;
varying float top;
void vertex(){
	at=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	top=smoothstep(.68,.98,NORMAL.y);
}
void fragment(){
	vec3 stone=OUTPUT_IS_SRGB?COLOR.rgb:pow(COLOR.rgb,vec3(2.2));
	vec3 atlas=patina(at.xz);
	float grain=texture(turf_noise,at.xz*.53).r;
	float pool=smoothstep(.54,.72,grain+.24*(texture(turf_noise,at.xz*1.7).r-.5))*top*yard_wet26;
	ALBEDO=stone*(.91+.14*grain)*(1.-.39*atlas.r)*(1.-.28*yard_wet26);
	ROUGHNESS=mix(.88,.31,yard_wet26)-.17*pool;
	SPECULAR=.24+.31*yard_wet26;
	EMISSION=glint26(at.xz,atlas,yard_wet26,pool,grain,1.-top);
	float n=texture(turf_noise,at.xz*vec2(4.,8.)).r;
	float light=yard_dusk26*yard_wet26*atlas.b*top*(.11+.28*pool+.57*smoothstep(.57,.78,n));
	EMISSION+=vec3(.58,.218,.048)*light;
}
