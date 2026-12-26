shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
uniform float hold = 0.;
void fragment() {
	vec2 p=abs(UV-.5);
	float d=max(p.x,p.y);
	float edge=1.-smoothstep(.006,.018,abs(d-.438));
	float dash=step(.24,fract((p.x>p.y ? UV.y : UV.x)*8.));
	float corner=step(.32,min(p.x,p.y));
	float halo=exp(-abs(d-.438)*32.);
	float plus=1.-smoothstep(.009,.021,min(max(p.x-.022,p.y-.113),max(p.y-.022,p.x-.113)));
	float pulse=.83+.17*sin(TIME*2.);
	float ink=max(edge*max(corner,dash),plus);
	float bar=(1.-smoothstep(.012,.026,abs(UV.y-.82)))*step(.12,UV.x)*step(UV.x,.12+.76*hold);
	ink=max(ink,bar);
	ALBEDO=mix(vec3(.30,.48,.19),vec3(1.,.98,.86),ink);
	EMISSION=vec3(1.,.66,.25)*ink*pulse;
	ALPHA=clamp(.10*(1.-smoothstep(.39,.45,d))+halo*.26+ink*.92,0.,1.);
}
