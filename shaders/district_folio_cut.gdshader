shader_type spatial;
render_mode cull_disabled;
uniform sampler2D atlas : source_color, filter_linear_mipmap, repeat_disable;
uniform float cut = 0.0;

void fragment() {
	float pattern = fract(dot(mod(floor(FRAGCOORD.xy),vec2(4.0)),vec2(0.25,0.5625)));
	if (pattern < cut) { discard; }
	// The textured site and the vertex-painted garden upgrades share a mask.
	if (dot(UV, UV) > 0.0) {
		vec4 tex = texture(atlas, UV);
		if (tex.a < 0.47) { discard; }
		ALBEDO = tex.rgb * 0.36;
		EMISSION = tex.rgb * 0.73;
	} else {
		ALBEDO = OUTPUT_IS_SRGB ? COLOR.rgb : pow(COLOR.rgb, vec3(2.2));
	}
	ROUGHNESS = 0.88;
}
