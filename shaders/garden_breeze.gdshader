shader_type spatial;
render_mode cull_disabled;
uniform sampler2D pigment : source_color, hint_default_white, filter_linear_mipmap_anisotropic;
uniform vec4 tint : source_color = vec4(1.0);
uniform bool textured = false;
uniform bool vertex_paint = false;
uniform float roughness = 0.8;
uniform float metalness = 0.0;
uniform float alpha_cut = 0.01;
uniform float unfolding = 1.;
varying float height_tint;

void vertex() {
	// Authored mesh colours are sRGB. Compatibility already shades in sRGB.
	// Forward+ and Mobile need the linear colour before interpolation.
	if (vertex_paint && !OUTPUT_IS_SRGB) {
		vec3 rgb = COLOR.rgb;
		COLOR.rgb = mix(pow((rgb + 0.055) / 1.055, vec3(2.4)),
			rgb / 12.92, lessThanEqual(rgb, vec3(0.04045)));
	}
	if (unfolding < .9999) {
		float fold = 1. - smoothstep(UV2.y, .744+UV2.y, unfolding);
		VERTEX.xz -= UV*(.728*fold);
		VERTEX.y += (.659*length(UV)-.227*UV2.x)*fold;
	}
	vec3 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float bend = smoothstep(0.06, 0.85, world.y);
	float gust = sin(TIME * 1.65 + world.x * 0.83 + world.z * 0.62)
		+ 0.3 * sin(TIME * 2.45 - world.z * 1.20);
	VERTEX += inverse(mat3(MODEL_MATRIX)) * (vec3(0.033, 0.002, 0.015) * gust * bend);
	height_tint = smoothstep(0.08, 0.85, world.y);
}
void fragment() {
	vec4 paint = tint;
	if (textured) { paint *= texture(pigment, UV); }
	if (vertex_paint) { paint.rgb *= COLOR.rgb; }
	if (paint.a < alpha_cut) { discard; }
	ALBEDO = paint.rgb * mix(vec3(0.83,0.89,0.86), vec3(1.07,1.04,0.98), height_tint);
	ROUGHNESS = roughness;
	METALLIC = metalness;
}
