shader_type spatial;
// Narrow streaks on the barrel crest come from the reflected sky. The
// coloured ridges, timber verge and the matte chimney share this surface.
global uniform float yard_wet26;
global uniform float yard_dusk26;
varying vec3 finish;
void vertex() {
	float up=clamp((MODEL_NORMAL_MATRIX*NORMAL).y,0.,1.);
	float glaze=smoothstep(.04,.21,COLOR.b-COLOR.r);
	float copper=smoothstep(.27,.58,COLOR.r-COLOR.b)*(1.-smoothstep(.36,.6,COLOR.r-COLOR.g));
	finish=vec3(up,glaze,copper);
	if(!OUTPUT_IS_SRGB) COLOR.rgb=pow(COLOR.rgb,vec3(2.2));
}
void fragment(){
	float up=finish.x;
	float glaze=finish.y;
	float copper=finish.z;
	float rain=yard_wet26*smoothstep(.12,.67,up);
	float edge=1.-clamp(dot(NORMAL,VIEW),0.,1.);
	vec3 r=reflect(-VIEW,NORMAL);
	float v=r.y+.126*r.x;
	float spread=clamp(.65*fwidth(v),.014,.117);
	float glint=1.-smoothstep(.009,.051+spread,abs(v-.384));
	float soft=1.-smoothstep(.073,.34,abs(v-.27));
	float shine=edge*edge*(.059+.16*rain)+soft*(.068+.122*rain)+glint*(.205+.42*rain);
	vec3 sky=mix(vec3(.64,.83,.94),vec3(.31,.60,.98),yard_dusk26);
	vec3 gloss=sky*shine*(.09+.78*up)*glaze;
	gloss+=vec3(.91,.462,.218)*copper*(.043+.33*glint)*(.19+.61*up);
	ALBEDO=COLOR.rgb*(1.-.185*rain);
	EMISSION=gloss*(OUTPUT_IS_SRGB ? .90 : .57);
	SPECULAR=.265+.10*glaze+.153*copper+.186*rain;
	ROUGHNESS=mix(.726,.416,glaze)-rain*.213-.151*copper;
}
