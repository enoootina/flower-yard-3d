shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

// The mesh stores a finish index in vertex alpha so the entire body is one draw.
global uniform float yard_dusk26;
global uniform float yard_wet26;
varying vec3 local;
varying vec3 tint;
varying float finish;
void vertex(){
	local = VERTEX;
	tint = OUTPUT_IS_SRGB ? COLOR.rgb : pow(COLOR.rgb,vec3(2.2));
	finish = round(COLOR.a * 8.0);
}
void fragment(){
	if (!FRONT_FACING) NORMAL=-NORMAL;
	vec3 c = tint;
	float metal = .06;
	float rough = .42;
	vec3 shine = vec3(0.);
	vec3 r = (INV_VIEW_MATRIX * vec4(reflect(-VIEW,NORMAL),0.)).xyz;
	vec3 n = (INV_VIEW_MATRIX * vec4(NORMAL,0.)).xyz;
	float edge = pow(clamp(1.0-dot(NORMAL,VIEW),0.0,1.0),2.6);
	float height = local.y + .055*sin(local.x*3.+local.z*3.2);
	float gleam = smoothstep(.47,.80, r.y + r.x*.28);
	float line = 1.-smoothstep(.0,.116,abs(.43-r.y-r.x*.27));
	float sky = 1.-.78*yard_dusk26;
	float upward = clamp(.5+.5*n.y,0.,1.);
	if (finish < .5){
		// Subtle rolled enamel gradient and a warm secondary reflection.
		c *= (.841+.157*smoothstep(.22,1.94,height))*(.74+.28*upward);
		metal = .17;
		rough = .264-.062*yard_wet26;
		shine = (.04+.093*upward)*c;
		shine += vec3(.24,.34,.45)*edge*.42 + vec3(.049,.065,.09)*gleam;
		shine += vec3(.113,.097,.083)*line;
	}else if (finish < 1.5){
		// Brass mouldings pick up narrow reflected bands around each curve.
		c *= .87+.15*upward;
		metal = .59;
		rough = .214;
		shine = c*(.139+gleam*.264+.121*n.y) + vec3(.45,.32,.2)*edge;
		shine += vec3(.55,.367,.12)*line;
	}else if (finish < 2.5){
		if (UV.x > .5){
			vec2 pane = UV - vec2(1.,0.);
			// A broad sky reflection, with fine glints from each edge of the
			// pane. View-dependent offsets make it travel as the truck turns.
			float u = fract((pane.x-.17*pane.y+.046*r.x+.023*r.z+.026)*1.78);
			float skyband = smoothstep(.042,.073,u)*(1.-smoothstep(.321,.372,u));
			float streak = smoothstep(.406,.425,u)*(1.-smoothstep(.452,.479,u));
			float high = smoothstep(.08,.96,pane.y);
			shine = mix(vec3(.008,.015,.029),vec3(.062,.127,.237),.68*high+.32*smoothstep(-.63,.88,r.y));
			shine += vec3(.121,.168,.201)*(skyband+.61*streak)*(.47+.73*high);
			shine += vec3(.165,.193,.227)*edge;
			c *= .77;
		}else{
			float u = fract(local.x*.97+local.z*.82-local.y*.7);
			float stripe = smoothstep(.754,.789,u)*(1.-smoothstep(.857,.873,u));
			stripe += smoothstep(.901,.925,u)*(1.-smoothstep(.936,.965,u));
			float lift = smoothstep(1.18,2.13,height);
			shine = mix(vec3(.012,.017,.041),vec3(.096,.169,.252),.25*lift+.75*smoothstep(.16,.912,r.y));
			shine += vec3(.088,.107,.131)*(stripe*.71+edge*1.52);
		}
		metal=.31;
		rough=.16;
	}else if (finish < 3.5){
		rough = .64;
		float grain = 78.*local.y + sin(15.*local.z+local.x*9.);
		c *= .919+.067*sin(grain)+.029*sin(2.53*grain);
	}else if (finish < 4.5){
		rough = .24;
		shine = c*(.43+yard_dusk26*1.28);
	}else if (finish > 5.5){
		// Convex amber glass over a bright headlight reflector.
		float core = smoothstep(.08,.98,max(0.,dot(VIEW,NORMAL)));
		c *= .18;
		rough = .137;
		shine = mix(vec3(1.12,.259,.004),vec3(2.84,1.96,.724),core);
		shine *= 1.+.38*yard_dusk26;
	}else{
		rough = .743;
		c *= .84+.16*upward;
		shine = c*.115*edge;
	}
	ALBEDO=c;
	METALLIC=metal;
	ROUGHNESS=rough;
	SPECULAR=.41;
	EMISSION=shine*((finish>3.5 && finish<4.5) || finish>5.5 ? 1. : sky);
}
