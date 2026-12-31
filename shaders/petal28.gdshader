shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
// Each bloom has its own hinge stored as a horizontal offset. UV2
// measures across and along the physical petal or blade, even as it folds.
uniform float unfolding = 1.;
uniform float phase = 0.;
uniform vec2 approach;
uniform float sweep = 0.;
uniform float breeze = 0.;
global uniform float yard_wet26;
global uniform float yard_dusk26;
global uniform float yard_calm26;
global uniform float yard_quality26;
varying vec3 look;
varying vec3 pigment;
varying float category;

void vertex() {
	category=COLOR.a;
	vec3 tint=COLOR.rgb;
	vec3 root=MODEL_MATRIX[3].xyz;
	if (unfolding < .999 && category > .48) {
		float offset=.095+.062*sin(VERTEX.x-UV.x+VERTEX.z-UV.y);
		float fold=1.-smoothstep(offset,offset+.815,unfolding);
		VERTEX.xz-=UV*fold*.815;
		VERTEX.y+=length(UV)*fold*.67;
	}
	if (sweep > .5){
		float t=smoothstep(.0,.68,phase-.31*clamp(.5-dot(VERTEX.xz,approach)*.54,0.,1.));
		VERTEX.xz+=approach*(.28*VERTEX.y)*sin(t*3.141593);
		VERTEX*=1.-t*t;
	}
	if (breeze>.0) {
		float a=dot(root.xz,vec2(.738,.919));
		float wave=sin(TIME*1.72+a+VERTEX.z*.42)+.21*sin(TIME*2.7-a*.61+VERTEX.x);
		float shift=breeze*wave*max(0.,VERTEX.y)*(1.-yard_calm26);
		VERTEX.xz+=vec2(.94,.39)*shift;
	}
	pigment=OUTPUT_IS_SRGB?tint:pow(tint,vec3(2.2));
	look=mat3(VIEW_MATRIX)*normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
void fragment() {
	vec3 d=normalize(look);
	vec3 up=VIEW_MATRIX[1].xyz;
	// Leaves and petals transmit some skylight through their underside.
	bool petal=category>.48&&category<.76;
	bool leaf=category>.19&&category<.48;
	bool fruit=category>.76;
	float t=UV2.y;
	float u=UV2.x;
	float wet=yard_wet26;
	float dusk=yard_dusk26;
	vec3 base=pigment;
	float shine=.105;
	float rough=.818;
	float under=1.-smoothstep(-.46,.21,dot(d,VIEW));
	float lip=0.;
	float ambient=.068;
	if (leaf||petal) {
		d=normalize(d*(1.-under*.48)+up*(under*.45+.085));
		float a=clamp(fwidth(u),.015,.5);
		float violet=abs(u);
		float edge=smoothstep(.82,1.,violet);
		if (leaf){
			float midrib=(1.-smoothstep(.0,.022+a,violet))*.045/(a+.02);
			float lateral=abs(fract(t*5.1-abs(u)*.717+.13*u*u)-.5);
			float veins=(1.-smoothstep(.0,.045,lateral))*(1.-smoothstep(.024,.092,a));
			base+=vec3(.195,.161,.032)*(midrib+.27*veins)*smoothstep(.0,.21,t);
			base*=1.-.103*edge;
			rough=.499-.163*wet;
			shine=.225+.085*wet;
			lip=edge*.187;
		} else {
			float ribs=(.41+.36*sin(u*13.+t)+.19*sin(u*24.8-2.*t))*(1.-smoothstep(.061,.32,a));
			base*=.954+.08*ribs;
			lip=(.53+.47*ribs)*smoothstep(.818,1.,t);
			base+=vec3(.116,.083,.061)*lip;
			rough=.643-.092*wet;
			ambient=.231;
		}
	} else if(fruit) {
		rough=.386;
		shine=.362;
		ambient=.167;
	} else {
		// Subtle furrows run along each bent limb and its boughs.
		base*=.963+.059*sin(u*49.7+sin(t*3.18)+sin(u*32.-t*3.1));
	}
	float rim=1.-abs(clamp(dot(d,VIEW),-1.,1.));
	ALBEDO=base*(petal?.731:(leaf?.789:.802));
	NORMAL=d;
	ROUGHNESS=rough;
	SPECULAR=shine;
	EMISSION=base*vec3(1.,.959,1.04)*(ambient+.121*dusk)+
		vec3(1.,.715,.427)*(.016+.043*lip)*rim*rim;
	if (leaf && wet>.06 && yard_quality26>.5) {
		vec2 uv=UV2*vec2(2.79,4.76);
		vec2 cell=floor(uv);
		vec3 h=fract(cell.xyx*vec3(.1031,.103,.0973));
		h+=dot(h,h.yzx+33.33);
		vec2 drop=fract((h.xx+h.yz)*h.zy);
		vec2 q=fract(uv)-(.16+drop*.68);
		float cover=(1.-smoothstep(.003,.017,dot(q,q)))*step(.623,drop.y)*wet;
		float sparkle=1.-smoothstep(.003,.078,length(q+vec2(.046,-.034)));
		EMISSION+=vec3(.685,.891,.984)*cover*(.082+sparkle*.85+.43*smoothstep(-.05,.11,q.x));
		ROUGHNESS=mix(ROUGHNESS,.076,cover);
	}
}
