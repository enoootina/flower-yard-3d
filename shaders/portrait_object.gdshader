shader_type spatial;
// Use the same lighting family for the objects actually held in the hand.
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
	dye*=1.-recess*vec3(.69,.77,.81);
	dye+=rose*vec3(.067,.017,.007)*max(n.y,.0);
	ALBEDO=dye*.68;
	EMISSION=.272*dye+halo*(1.-recess)*.79;
	SPECULAR=.13+.34*silver;
	ROUGHNESS=.75-.32*silver;
}
