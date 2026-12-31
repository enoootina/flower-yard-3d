shader_type spatial;
// Opaque, vertex-painted architecture. Keep coordinates in model space so the
// wood grain follows moving trucks and opening shutters. The night palette
// lifts upward-facing bevels without turning shadowed faces into light sources.
global uniform float yard_wet26;
global uniform float yard_dusk26;
global uniform float yard_quality26;
varying vec3 local;
varying vec3 channels;
void vertex() {
	local=VERTEX;
	float wood=smoothstep(.15,.43,COLOR.r-COLOR.b)*(1.-smoothstep(.41,.64,COLOR.r-COLOR.g));
	float warm=smoothstep(.60,.90,COLOR.r)*smoothstep(.27,.69,COLOR.g-COLOR.b);
	channels=vec3(wood,warm,clamp((MODEL_NORMAL_MATRIX*NORMAL).y,0.,1.));
	if(!OUTPUT_IS_SRGB) COLOR.rgb=pow(COLOR.rgb,vec3(2.2));
}
void fragment() {
	vec3 base=COLOR.rgb;
	float up=channels.z;
	float varnish=channels.x;
	float brass=channels.y;
	float mix_wet=yard_wet26*smoothstep(.25,.97,up);
	float tone=.96+.04*up;
	if(yard_quality26>.5){
		vec2 chart=vec2(local.x+.49*local.z,local.y+.32*local.z);
		float phase=chart.y*68.+sin(chart.x*8.+chart.y*10.)*1.63;
		float grain=.5+.5*sin(phase);
		float edge=1.-smoothstep(.36,1.96,fwidth(phase));
		tone+=edge*varnish*(.054*grain-.028);
		tone*=.903+.097*smoothstep(-.032,.47,local.y);
	}
	float rim=1.-clamp(dot(NORMAL,VIEW),0.,1.);
	ALBEDO=base*tone*(1.-.19*mix_wet);
	ROUGHNESS=mix(.829,.51,brass)-mix_wet*.31;
	SPECULAR=.19+.145*brass+.15*mix_wet;
	EMISSION=vec3(.092,.166,.31)*rim*rim*up*mix_wet*(.25+yard_dusk26*.35);
}
