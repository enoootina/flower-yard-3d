shader_type spatial;
render_mode cull_disabled, world_vertex_coords;
uniform bool grove = false;
uniform bool snow = false;
uniform int quarter = 0;
uniform float wind = 1.;
varying vec3 paint;
void vertex() {
	vec3 base = MODEL_MATRIX[3].xyz;
	float height = VERTEX.y - base.y;
	float gust = sin(TIME * 1.65 + VERTEX.x * .83 + VERTEX.z * .62)
		+ .3 * sin(TIME * 2.45 - VERTEX.z * 1.2);
	float force = grove ? .137 * smoothstep(.54,5.1,height) : .064 * smoothstep(.05,.25,height);
	VERTEX.xz += vec2(1.,.52) * (gust * force * wind);
	paint = OUTPUT_IS_SRGB ? COLOR.rgb : pow(COLOR.rgb,vec3(2.2));
	float leaf = smoothstep(.011,.082,COLOR.g - COLOR.r);
	if (quarter == 2) {
		// Variegate individual trees and clusters, not each triangle.
		float patch = .5+.5*sin(base.z*2.15+base.x*1.83);
		vec3 russet = mix(vec3(.82,.32,.14), vec3(.99,.76,.19),patch);
		paint = mix(paint, OUTPUT_IS_SRGB ? russet : pow(russet,vec3(2.2)), leaf*.73);
	} else if (quarter == 1) {
		paint *= mix(vec3(1.),vec3(.80,.98,1.12),leaf);
	} else if (quarter == 3) {
		paint = mix(paint,vec3(.72,.86,.92),leaf*(grove ? .32 : .61));
	}
	if (snow || quarter == 3) {
		paint = mix(paint,vec3(.82,.90,.92),.94*smoothstep(.22,.73,NORMAL.y));
	}
}
void fragment(){ALBEDO=paint; ROUGHNESS=.96; SPECULAR=.1;}
