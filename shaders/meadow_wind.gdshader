shader_type spatial;
render_mode cull_disabled, world_vertex_coords;
uniform bool grove = false;
uniform bool snow = false;
uniform int quarter = 0;
uniform float wind = 1.;
global uniform float yard_wet26;
global uniform float yard_dusk26;
varying vec3 paint;
varying float dew;
varying vec3 face_normal;
void vertex() {
	vec3 base = MODEL_MATRIX[3].xyz;
	float height = VERTEX.y - base.y;
	float patch_tone = .5+.5*sin(base.z*2.15+base.x*1.83);
	float gust = sin(TIME * 1.65 + VERTEX.x * .83 + VERTEX.z * .62)
		+ .3 * sin(TIME * 2.45 - VERTEX.z * 1.2 + patch_tone);
	float force = grove ? .137 * smoothstep(.54,5.1,height) : .064 * smoothstep(.028,.25,height);
	VERTEX.xz += vec2(1.,.52) * (gust * force * wind * (.73+.46*patch_tone));
	vec3 dye = COLOR.rgb;
	float leaf = smoothstep(.011,.082,dye.g - dye.r);
	// Thin painted blades share their upward lighting normal on both sides.
	// An automatic back-face flip at a bent knee made the lower half black.
	vec3 up=vec3(0.,1.,0.);
	vec3 lit=grove ? NORMAL : normalize(mix(NORMAL,up,.60));
	face_normal=mat3(VIEW_MATRIX)*lit;
	float top = grove ? smoothstep(1.7,5.3,height) : smoothstep(.015,.23,height);
	// The underside of the crown and roots stay cool, the tips catch sunlight.
	vec3 shade = mix(vec3(.63,.76,.80),vec3(1.09,1.06,1.),top);
	dye *= mix(vec3(1.),shade*mix(vec3(.87,.97,1.07),vec3(1.05,1.,.86),patch_tone),leaf);
	if (quarter == 2) {
		vec3 russet = mix(vec3(.82,.32,.14), vec3(.99,.76,.19),patch_tone);
		dye = mix(dye,russet * (.78+.22*top), leaf*.73);
	} else if (quarter == 1) {
		dye *= mix(vec3(1.),vec3(.80,.98,1.12),leaf);
	} else if (quarter == 3) {
		dye = mix(dye,vec3(.72,.86,.92),leaf*(grove ? .32 : .61));
	}
	float sky = smoothstep(.16,.76,NORMAL.y);
	dew=yard_wet26*sky*top*leaf;
	if (snow || quarter == 3) {
		dew=0.;
		dye = mix(dye,vec3(.89,.95,.97),.95*sky);
	}
	paint = OUTPUT_IS_SRGB ? dye : pow(max(dye,vec3(0.)),vec3(2.2));
}
void fragment(){
	NORMAL=normalize(face_normal);
	ALBEDO=paint*mix(vec3(1.),vec3(.77,.85,.93),dew);
	ROUGHNESS=mix(.88,.43,dew);
	SPECULAR=.16+.25*dew;
	EMISSION=paint*(vec3(.02,.05,.10)*yard_dusk26+vec3(grove ? .018 : .066));
}
