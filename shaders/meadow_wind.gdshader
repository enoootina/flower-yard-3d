shader_type spatial;
render_mode cull_disabled, world_vertex_coords;
uniform bool grove = false;
uniform bool snow = false;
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
	if (snow) {
		paint = mix(paint,vec3(.82,.90,.92),.94*smoothstep(.22,.73,NORMAL.y));
	}
}
void fragment(){ALBEDO=paint; ROUGHNESS=.96; SPECULAR=.1;}
