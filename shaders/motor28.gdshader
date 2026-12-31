shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

// The mesh stores a finish index in vertex alpha so the entire body is one draw.
varying vec3 local;
varying vec3 tint;
varying float finish;
void vertex(){
	local = VERTEX;
	tint = OUTPUT_IS_SRGB ? COLOR.rgb : pow(COLOR.rgb,vec3(2.2));
	finish = round(COLOR.a * 8.0);
}
void fragment(){
	vec3 c = tint;
	float metal = .06;
	float gloss = .42;
	vec3 shine = vec3(0.);
	vec3 r = reflect(-VIEW,NORMAL);
	float edge = pow(clamp(1.0-dot(NORMAL,VIEW),0.0,1.0),2.6);
	float light = smoothstep(.49,.6, r.y + r.x*.28);
	if (finish < .5){
		metal = .16;
		gloss = .29;
		shine = vec3(.24,.34,.45)*edge*.42 + vec3(.04,.04,.05)*light;
	}else if (finish < 1.5){
		metal = .54;
		gloss = .235;
		shine = c*(.19+light*.23) + vec3(.45,.32,.2)*edge;
	}else if (finish < 2.5){
		float h = (INV_VIEW_MATRIX * vec4(r,0.)).y;
		float line = fract(local.x*.97+local.z*.82-local.y*.7);
		float stripe = smoothstep(.77,.8,line)*(1.-smoothstep(.88,.9,line));
		stripe += smoothstep(.91,.929,line)*(1.-smoothstep(.94,.965,line));
		shine = mix(vec3(.015,.031,.052), vec3(.17,.33,.49),smoothstep(.25,.85,h)) + vec3(.1,.14,.15)*(stripe+edge*1.6);
		metal=.31;
		gloss=.17;
	}else if (finish < 3.5){
		gloss = .8;
		c *= .93+.07*sin(64.*local.y + sin(15.*local.z+local.x*9.));
	}else if (finish < 4.5){
		gloss = .24;
		shine = c*.62;
	}else{
		gloss = .74;
	}
	ALBEDO=c;
	METALLIC=metal;
	ROUGHNESS=gloss;
	EMISSION=shine;
}
