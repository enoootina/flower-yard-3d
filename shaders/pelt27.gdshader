shader_type spatial;
render_mode cull_disabled;
global uniform float yard_dusk26;
uniform sampler2D pattern : source_color, filter_linear_mipmap, repeat_disable;
uniform int species=0;
uniform int part=0;
uniform vec2 swatch;
varying vec3 p;
varying vec3 coat;
void vertex(){
	p=VERTEX;
	coat=OUTPUT_IS_SRGB?COLOR.rgb:pow(COLOR.rgb,vec3(2.2));
}
void fragment(){
	vec3 c=coat;
	float lift=.16;
	if(species<0 && part==0){
		bool dog=species==-2;
		vec3 t=p-vec3(0.,.622,.254);
		vec2 face_xy=vec2(t.x,t.y*.92491-t.z*.380188);
		float z=.380188*t.y+.92491*t.z;
		vec2 q=face_xy/(dog?vec2(.289,.246):vec2(.281,.231));
		float a=dog?-.371:-.439;
		vec2 d=vec2(q.x,-q.y)*(dog?vec2(88.,79.):vec2(93.,76.));
		vec2 pt=(dog?vec2(739.,573.):vec2(796.,162.))+mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)))*d;
		vec4 f=texture(pattern,pt/vec2(1536.,1024.));
		float coverage=smoothstep(.034,.12,z)*(1.-smoothstep(.763,.984,length(q)))*f.a;
		c=mix(c,f.rgb,coverage);
		lift+=.484*coverage;
	}else if(species>=0){
		vec2 d=.5+.485*sin(vec2((p.x+p.z)*2.9,p.y*3.1)+vec2(1.7,-.85));
		vec3 f=texture(pattern,(swatch+d*vec2(40.,48.))/vec2(1536.,1024.)).rgb;
		float grain=dot(f,vec3(.29,.57,.14));
		c*=.836+.294*grain;
		if(part==0)c=mix(c,f,.142*smoothstep(.114,.466,c.r));
	}
	float edge=1.-clamp(dot(NORMAL,VIEW),0.,1.);
	ALBEDO=c*(1.-.88*lift);
	EMISSION=c*(vec3(lift)+vec3(.23,.13,.071)*yard_dusk26)+edge*edge*vec3(.037,.021,.014);
	ROUGHNESS=.78;
	SPECULAR=.145;
}
