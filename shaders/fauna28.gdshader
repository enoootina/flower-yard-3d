shader_type spatial;
global uniform float yard_dusk26;
uniform sampler2D pattern : source_color, filter_linear_mipmap, repeat_disable;
varying vec3 coat;
varying vec3 point;
void vertex() {
	coat = OUTPUT_IS_SRGB?COLOR.rgb:pow(COLOR.rgb,vec3(2.2));
	point = VERTEX;
}
void fragment() {
	float coverage = clamp(UV2.x,0.,1.);
	vec3 c = mix(coat, texture(pattern,UV).rgb,coverage);
	float light=.155+.433*coverage+UV2.y;
	float strand=dot(point,vec3(183.,17.,294.));
	float hairline=(1.-smoothstep(1.13,3.8,fwidth(strand)))*.029;
	c*=1.+hairline*sin(strand+sin(73.*point.y)*1.32);
	float edge=1.-clamp(dot(NORMAL,VIEW),0.,1.);
	ALBEDO=c*(1.-.881*min(1.,light));
	EMISSION=c*(vec3(light)+vec3(.232,.165,.096)*yard_dusk26)+edge*edge*vec3(.083,.041,.018);
	ROUGHNESS=.694;
	SPECULAR=.16;
}
