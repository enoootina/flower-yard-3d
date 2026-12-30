shader_type spatial;
// Use local positions on the single district surface, including its painted kerbs.
uniform sampler2D turf_noise : repeat_enable, filter_linear_mipmap;
uniform float lanterns=0.;
uniform float wet=0.;
varying vec3 local;
void vertex() { local=VERTEX; }
void fragment(){
	vec3 tint=OUTPUT_IS_SRGB?COLOR.rgb:pow(COLOR.rgb,vec3(2.2));
	vec2 p=local.xz;
	if(local.y<.09 && local.y>-.025){
		float grain=texture(turf_noise,p*1.72).r-.5;
		float wide=texture(turf_noise,p*.055).r-.5;
		float track=abs(abs(p.y)-.94);
		float edge=abs(p.y);
		float meadow=1.-smoothstep(-.01,.008,local.y);
		float road=(1.-smoothstep(1.63,1.77,edge))*step(.015,local.y);
		vec3 varied=tint*(1.+grain*.245+wide*.43);
		varied.g*=1.+.045*sin(3.12*p.x+1.53*p.y+wide*.6);
		varied.b*=1.-wide*.25;
		tint=mix(tint*(1.+grain*.186),varied,meadow);
		tint*=1.-road*(.1*(1.-smoothstep(.1,.33,track))+.14*smoothstep(1.2,1.76,edge));
		tint*=.87+.13*smoothstep(0.,.20,abs(edge-1.77));
		tint*=1.-.13*meadow*(1.-smoothstep(2.8,3.3,edge));
		tint*=1.-wet*(.13+.116*road);
		if(lanterns>0. && edge<5.6){
			// Project the nearest street light onto the path without dynamic lights.
			float row=p.y>0.?3.16:-3.04;
			float lamp=8.+7.*clamp(round((abs(p.x)-8.)/7.),0.,p.y>0.?1.:2.);
			vec2 delta=vec2(abs(p.x)-lamp,p.y-row);
			float falloff=1.-smoothstep(.0,4.52,dot(delta,delta));
			EMISSION=vec3(.43,.231,.072)*lanterns*falloff;
		}
	}
	ALBEDO=tint;
	SPECULAR=.12;
	ROUGHNESS=.9-wet*.314;
}
