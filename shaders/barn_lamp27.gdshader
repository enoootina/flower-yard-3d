shader_type spatial;
global uniform float yard_dusk26;
varying float pane;
void vertex(){
	pane=smoothstep(.85,.93,COLOR.g);
	if(!OUTPUT_IS_SRGB) COLOR.rgb=pow(COLOR.rgb,vec3(2.2));
}
void fragment(){
	float core=1.-smoothstep(.027,.41,1.-dot(NORMAL,VIEW));
	float dusk=yard_dusk26;
	vec3 glass=mix(vec3(1.,.345,.065),vec3(1.,.821,.378),core);
	ALBEDO=COLOR.rgb;
	EMISSION=dusk*(glass*(1.2+core*1.04)*pane+vec3(.099,.039,.006));
	ROUGHNESS=mix(.47,.19,pane);
	SPECULAR=.41;
}
