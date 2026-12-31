shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
global uniform float yard_dusk26;
global uniform float yard_wet26;
global uniform float yard_calm26;
uniform sampler2D atlas : source_color, filter_linear_mipmap, repeat_disable;
uniform float wind = 0.0;
uniform float unfolding = 1.0;
uniform float sweep = 0.0;
uniform vec2 approach;
uniform float phase = 0.0;
void vertex(){
	float weight = max(VERTEX.y,0.);
	vec3 base = MODEL_MATRIX[3].xyz;
	float bend = sin(1.7*TIME + base.x*.87+base.z*1.1 + VERTEX.x)*wind*(1.-yard_calm26);
	VERTEX.x += bend*weight*weight;
	VERTEX.xz *= .84+.16*unfolding;
	VERTEX.y *= .45+.55*unfolding;
	if (sweep > .5){
		VERTEX.xz += approach*(.22*phase)*weight;
		VERTEX *= 1.-phase*phase;
	}
}
void fragment(){
	vec4 ink=texture(atlas,UV);
	ALPHA=ink.a;
	ALPHA_SCISSOR_THRESHOLD=.465;
	float dusk=clamp(yard_dusk26,0.,1.);
	float wet=clamp(yard_wet26,0.,1.);
	float brass=smoothstep(.22,.74,ink.r)*smoothstep(.059,.55,ink.r-ink.b);
	vec3 sky=mix(vec3(.74,.746,.748),vec3(.553,.512,.58),dusk);
	vec3 rim=vec3(.034,.022,.015)*pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),3.);
	ALBEDO=ink.rgb*.316;
	SPECULAR=.085+brass*.16+wet*.06;
	ROUGHNESS=.79-.23*brass-.09*wet;
	EMISSION=ink.rgb*(sky+dusk*brass*vec3(.386,.327,.218))+rim;
}
