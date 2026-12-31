shader_type spatial;
render_mode cull_disabled;
uniform sampler2D atlas : source_color, filter_linear_mipmap, repeat_disable;
global uniform float yard_dusk26;

void fragment() {
	// Keep the bronze nozzle, hose and base. Water is animated separately
	// by the irrigation clock, so a stopped sprinkler stays completely dry.
	vec4 paint=texture(atlas, UV);
	if (paint.a < .465 || (UV.y < .703 && paint.b >= paint.r * .76)
			|| (UV.y < .594) || (UV.y < .755 && (UV.x < .076 || UV.x > .241))) {
		discard;
	}
	ALBEDO=paint.rgb*.316;
	EMISSION=paint.rgb*mix(vec3(.74),vec3(.62,.54,.49),yard_dusk26);
	ROUGHNESS=.57;
	SPECULAR=.24;
}
