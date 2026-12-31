shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
global uniform float yard_dusk26;
global uniform float yard_wet26;
uniform sampler2D atlas : source_color, filter_linear_mipmap, repeat_disable;
uniform int part = 0;
varying vec3 p;
varying vec3 col;
varying vec3 face;
varying vec3 kinds;
void vertex(){
	p=VERTEX;
	face=NORMAL;
	col=OUTPUT_IS_SRGB?COLOR.rgb:pow(COLOR.rgb,vec3(2.2));
	kinds.x=smoothstep(.03,.24,COLOR.b-COLOR.r);
	kinds.y=smoothstep(.17,.37,COLOR.r-COLOR.b)*(1.-smoothstep(.42,.57,COLOR.b));
	kinds.z=smoothstep(.17,.35,COLOR.g-COLOR.r);
}
vec3 pixel(vec2 pxy){return texture(atlas,pxy/vec2(1536.,1024.)).rgb;}
void fragment(){
	vec3 c=col;
	float wet=clamp(yard_wet26,0.,1.);
	float dusk=clamp(yard_dusk26,0.,1.);
	float gloss=.0;
	float sun=clamp(.53-.32*NORMAL.x+.37*NORMAL.y,.02,1.);
	float edge=1.-clamp(dot(NORMAL,VIEW),0.,1.);
	vec3 r=reflect(-VIEW,NORMAL);
	float vertical=step(.45,abs(face.y));
	vec2 grain=vec2(p.x+p.z*1.082,p.y+vertical*p.z);
	if(abs(face.y)<.64&&abs(p.x)>1.06)grain=grain.yx;
	vec2 wave=.5-.482*cos(grain*vec2(5.1,14.4)+vec2(0.,.34*sin(grain.x*5.)));
	vec3 oak=pixel(vec2(272.+wave.x*220.,396.+wave.y*13.+wave.x*11.));
	c*=mix(vec3(1.),clamp(oak/vec3(.69,.309,.074),vec3(.67),vec3(1.44)),kinds.y*.64);
	if(part==1){
		// The ridge and water courses meet across both sloping roof planes.
		float x=abs(p.x)/1.6035;
		float row=fract(4.*max(x-.035,0.));
		float column=fract((p.z+1.101)*8./2.09);
		float rounded=sin(column*3.141593);
		vec3 jade=mix(vec3(.002,.016,.034),vec3(.009,.094,.145),rounded);
		jade*=.6+.4*smoothstep(.0,.13,row);
		jade+=vec3(.021,.065,.123)*pow(rounded,9.)*smoothstep(.43,.88,row);
		float border=smoothstep(.905,.98,row);
		jade*=1.-border*.58;
		c=mix(c,jade*(.61+.45*max(face.y,0.)),kinds.x*.95);
		gloss=kinds.x;
	} else if(part==2){
		// Each moving leaf receives its own oblique painted wood panel.
		vec2 st=clamp(vec2((abs(p.x)-.018)/.681,(.75-p.y)/1.5),0.,1.);
		vec2 top=mix(vec2(319.,464.),vec2(223.,499.),st.x);
		vec2 bottom=mix(vec2(319.,715.),vec2(223.,758.),st.x);
		vec3 teal=pixel(mix(top,bottom,st.y));
		if(abs(face.z)>.57&&abs(p.z)<.055)c=mix(c,teal,.86);
		c=mix(c,vec3(.013,.079,.070),kinds.z*.67);
	} else {
		// Pearl petals on the actual turned bronze medallion.
		vec2 local=(p.xy-vec2(0.,2.423))/.315;
		if(p.z>.95&&length(local)<1.02){
			c=mix(c,pixel(vec2(416.,325.)+local*vec2(66.,-66.)),.92);
			gloss=.35;
		}
		if(p.y<.319&&p.z>.85){
			vec2 uv=vec2(365.,805.)+wave*vec2(30.,14.);
			c=mix(c,pixel(uv),.32);
		}
	}
	float outer=clamp(.56+p.z*.5,.06,1.);
	// Ambient occlusion at the footing, below the eaves and in the pantry.
	float hood=1.-smoothstep(1.69,2.14,p.y);
	float reveal=mix(.48,1.,smoothstep(-.69,.67,p.z));
	if(part==0){
		float toe=.67+.33*smoothstep(.02,.4,p.y);
		float recess=mix(reveal,1.,smoothstep(1.1,1.27,abs(p.x)));
		c*=toe*mix(1.,recess,hood)*(.77+.23*hood);
	}
	float bounce=(.196+.34*dusk)*(.48+sun*.52);
	float spec=pow(max(0.,1.-abs(r.y+.164*r.x-.37)),18.);
	ALBEDO=c*(.74-.15*dusk);
	EMISSION=c*bounce*mix(vec3(1.01,1.,.945),vec3(1.28,.94,.62),dusk*(1.-gloss))+
		vec3(.21,.41,.69)*gloss*(spec*.203+.29*edge*edge)*(.53+wet*.38)+
		vec3(.094,.031,.009)*kinds.y*outer*(.22+.66*dusk);
	SPECULAR=.148+.156*gloss+.09*wet;
	ROUGHNESS=.72-.36*gloss-.11*wet;
}
