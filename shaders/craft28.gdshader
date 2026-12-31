shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
global uniform float yard_dusk26;
global uniform float yard_wet26;
uniform sampler2D badge : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
varying vec3 loc;
varying vec3 axes;
void vertex(){
	loc=VERTEX;
	axes=abs(NORMAL);
}
void fragment(){
	if(!FRONT_FACING) NORMAL=-NORMAL;
	vec3 dye=OUTPUT_IS_SRGB?COLOR.rgb:pow(COLOR.rgb,vec3(2.2));
	float p=COLOR.a;
	float glint=.0;
	float gloss=.25;
	if(p<.08){
		dye=texture(badge,UV).rgb;
		gloss=.55;
	}else if(p<.24){
		gloss=.76;
		glint=.46;
	}else if(p<.42){
		EMISSION=vec3(1.,.51,.115)*(.32+yard_dusk26*1.93);
		gloss=.66;
	}else if(p<.57){
		float w=loc.y+(loc.x*axes.y+loc.z*axes.x)*.83;
		float grain=w*62.+1.3*sin(6.7*loc.x+loc.y*8.6+loc.z*4.)+.4*sin(w*34.);
		dye*=.983+.046*sin(grain)+.017*sin(2.73*grain);
	}else if(p<.74){
		gloss=.8;
		float rim=1.-clamp(dot(NORMAL,VIEW),0.,1.);
		dye+=vec3(.17,.13,.09)*rim*rim;
	}else if(p<.91){
		float stripe=sin(loc.z*29.+loc.y*32.);
		dye*=.98+.018*stripe;
		RIM=.18;
	}
	ALBEDO=dye*mix(.79,1.,smoothstep(.0,.4,loc.y));
	ROUGHNESS=clamp(1.-gloss-.14*yard_wet26,.15,.9);
	METALLIC=glint;
	SPECULAR=.36+.17*gloss;
}
