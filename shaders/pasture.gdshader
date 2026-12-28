shader_type spatial;
uniform sampler2D turf_noise : repeat_enable, filter_linear_mipmap;
uniform vec3 meadow_dark : source_color = vec3(.16,.42,.24);
uniform vec3 meadow_light : source_color = vec3(.54,.71,.32);
uniform vec3 soil : source_color = vec3(.57,.40,.25);
varying vec2 land;
void vertex() { land=(MODEL_MATRIX*vec4(VERTEX,1.)).xz; }
void fragment(){
	float broad=texture(turf_noise,land*.043).r;
	float fine=texture(turf_noise,land*.78).r;
	float speck=texture(turf_noise,land*2.7).r;
	float turf=clamp(broad*.75+fine*.35,0.,1.);
	vec3 grass=mix(meadow_dark,meadow_light,turf);
	float path=abs(land.y-2.93-.20*sin(land.x*.62));
	float trail=(1.-smoothstep(1.66,2.10,path+(fine-.5)*.49))*smoothstep(-22.,-18.,land.x)*(1.-smoothstep(28.,38.,land.x));
	vec2 rows=vec2(abs(mod(land.x+2.35,4.7)-2.35)*.48,(land.y+2.56)*.71);
	float bed=(1.-smoothstep(.76,1.16,length(rows)+.22*(fine-.5)))*(1.-smoothstep(6.3,7.3,abs(land.x)));
	ALBEDO=mix(grass,soil,clamp(trail+bed*.20,0.,1.))*(.87+.22*speck);
	ROUGHNESS=.97;
	SPECULAR=.12;
}
