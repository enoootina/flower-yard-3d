shader_type spatial;
render_mode cull_disabled;
global uniform float yard_dusk26;
global uniform float yard_quality26;
varying vec3 local;
varying vec3 ink;
varying vec2 tile;
void vertex(){
	local=VERTEX;
	vec3 c=COLOR.rgb;
	ink=OUTPUT_IS_SRGB?c:pow(c,vec3(2.2));
	tile=vec2(smoothstep(.22,.476,c.r-c.g)*smoothstep(.15,.43,c.g-c.b),
		smoothstep(.89,.99,c.r)*smoothstep(.22,.29,c.g-c.b));
}
void fragment(){
	float grain=local.y*117.+sin(local.x*7.+local.z*7.7+local.y*14.14)*1.571;
	float ring=.5+.5*sin(grain);
	float wood=tile.x*(1.-smoothstep(.48,2.94,fwidth(grain)))*yard_quality26;
	ALBEDO=ink*(.916+.10*wood*ring);
	SPECULAR=.268;
	ROUGHNESS=.623+.24*wood;
	EMISSION=ink*vec3(1.,.795,.617)*(.065+.072*yard_dusk26+tile.y*(.25+.41*yard_dusk26));
}
