shader_type spatial;
render_mode cull_disabled;
uniform sampler2D atlas : source_color, filter_linear_mipmap, repeat_disable;
global uniform float yard_dusk26;
uniform bool cart = false;

void fragment() {
	// Keep the bronze nozzle, hose and base. Water is animated separately
	// by the irrigation clock, so a stopped sprinkler stays completely dry.
	vec4 paint=texture(atlas, UV);
	if (paint.a < .465) { discard; }
	if (cart) {
		// Follow the top edge of the wooden rails. The flowers and parcels
		// above the rim come from the cart's live inventory.
		float rail=min(.226+(UV.x-.832)*.238,.226-(UV.x-.832)*.397);
		if (UV.y < rail && UV.x > max(.755,.836-.398*UV.y)) { discard; }
	} else if ((UV.y < .703 && paint.b >= paint.r * .76)
			|| (UV.y < .594) || (UV.y < .755 && (UV.x < .076 || UV.x > .241))) {
		discard;
	}
	ALBEDO=paint.rgb*.316;
	EMISSION=paint.rgb*mix(vec3(.74),vec3(.62,.54,.49),yard_dusk26);
	ROUGHNESS=.57;
	SPECULAR=.24;
}
