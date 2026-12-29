shader_type spatial;
render_mode cull_disabled;
uniform sampler2D roof_print : source_color,hint_default_white;
uniform vec4 dye : source_color=vec4(1.);
uniform float cut=0.;
uniform bool painted=false;
void fragment(){
	float pattern=fract(dot(mod(floor(FRAGCOORD.xy),vec2(4.)),vec2(0.25,0.5625)));
	if(pattern<cut){discard;}
	vec3 vertex_tint=OUTPUT_IS_SRGB?COLOR.rgb:pow(COLOR.rgb,vec3(2.2));
	ALBEDO=dye.rgb*texture(roof_print,UV).rgb*(painted?vertex_tint:vec3(1.));
	ROUGHNESS=.88;
}
