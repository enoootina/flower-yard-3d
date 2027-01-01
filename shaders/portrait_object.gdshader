shader_type spatial;
// Use the same lighting family for the objects actually held in the hand.
uniform bool honeycomb=false;
varying vec3 pigment;
varying vec3 model_pos;
void vertex(){
	pigment=OUTPUT_IS_SRGB?COLOR.rgb:pow(COLOR.rgb,vec3(2.2));
	model_pos=VERTEX;
}
void fragment(){
	vec3 n=normalize(NORMAL);
	float recess=1.-COLOR.a;
	float silver=smoothstep(.71,.95,pigment.r)*smoothstep(.28,.65,pigment.g)*(1.-smoothstep(.18,.56,pigment.b));
	float edge=1.-clamp(dot(n,VIEW),0.,1.);
	float key=max(0.,dot(n,normalize(vec3(-.84,.47,-.18))));
	vec3 halo=vec3(1.,.61,.3)*smoothstep(.07,.82,edge)*key;
	float rose=clamp((pigment.r-pigment.g)*1.6,0.,1.)*smoothstep(.08,.4,pigment.b);
	float grain=dot(model_pos,vec3(73.,394.,138.));
	float weave=sin(grain+1.65*sin(grain*.21))*(1.-smoothstep(1.,4.,fwidth(grain)));
	vec3 dye=pigment*(.957+weave*.024);
	dye*=1.-recess*vec3(.51,.62,.65);
	dye+=rose*vec3(.067,.017,.007)*max(n.y,.0);
	ALBEDO=dye*.67;
	EMISSION=.327*dye+halo*(1.-recess)*.95;
	// Light travels through honey in the recessed cells. Keep the
	// surrounding wood opaque and the wax rims a softer lemon yellow.
	if (honeycomb && abs(model_pos.x)<.167 && abs(model_pos.y)<.084 && model_pos.z>.0151) {
		float wax=smoothstep(.017,.024,model_pos.z);
		float light=.6+.25*sin(44.*model_pos.x+67.*model_pos.y)+.11*cos(107.*model_pos.y);
		vec3 amber=mix(vec3(.86,.339,.005),vec3(1.,.607,.035),light);
		vec3 cell=mix(amber,vec3(1.,.85,.339),wax);
		if (!OUTPUT_IS_SRGB)cell=pow(cell,vec3(2.2));
		ALBEDO=.25*cell;
		EMISSION=cell*.78;
	}
	SPECULAR=.13+.34*silver;
	ROUGHNESS=.75-.32*silver;
}
