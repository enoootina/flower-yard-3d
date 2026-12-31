// One compact atlas for AO, indirect lantern light and elongated wet reflections.
#ifndef DISTRICT26
uniform sampler2D yard_atlas : filter_linear,repeat_disable,hint_default_black;
#endif
uniform sampler2D turf_noise : filter_linear_mipmap,repeat_enable;
global uniform float yard_dusk26;
global uniform float yard_wet26;
global uniform float yard_quality26;
global uniform float yard_calm26;
#ifndef DISTRICT26
vec3 patina(vec2 point) {
	return texture(yard_atlas,(point+vec2(16.,18.))/vec2(64.,48.)).rgb;
}
#endif
// Small raised variations in damp flagstones. The sky colour on puddles is
// an analytic reflection, so the pavement needs no extra screen copy.
vec3 glint26(vec2 p,vec3 atlas,float wet,float pool,float grain,float rough) {
	vec3 light=vec3(.44,.149,.032)*atlas.g*yard_dusk26*(1.-.35*atlas.r);
	if(wet>.01 && yard_quality26>.5){
		float n=texture(turf_noise,p*.19+vec2(.31,.18)).r;
		float leaf=smoothstep(.35,.52,n+.19*(grain-.5));
		float edge=1.-abs(pool*2.-1.);
		// Keep sky reflections dimmer than the lanterns and soften the
		// contour of a puddle where the two materials meet.
		float shine=wet*(.065+pool*.51+.145*edge);
		vec3 sky=mix(vec3(.30,.444,.6),vec3(.107,.141,.294),yard_dusk26);
		vec3 reflected=mix(sky,vec3(.94,.404,.119),atlas.b*yard_dusk26);
		light+=reflected*shine*(.16+.84*leaf)*(1.-rough);
		light+=vec3(.69,.41,.19)*atlas.b*yard_dusk26*wet*(.032+.21*pool+.096*grain);
	}
	return OUTPUT_IS_SRGB?sqrt(light)*.67:light;
}
