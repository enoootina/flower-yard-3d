shader_type spatial;
render_mode cull_disabled;
uniform sampler2D pigment : source_color, hint_default_white, filter_linear_mipmap_anisotropic;
uniform vec4 tint : source_color = vec4(1.0);
uniform bool textured = false;
uniform bool vertex_paint = false;
uniform float roughness = 0.8;
uniform float metalness = 0.0;
uniform float alpha_cut = 0.01;
varying float height_tint;

void vertex() {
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
	if (vertex_paint) { paint.rgb *= pow(COLOR.rgb, vec3(2.2)); }
	if (paint.a < alpha_cut) { discard; }
	ALBEDO = paint.rgb * mix(vec3(0.83,0.89,0.86), vec3(1.07,1.04,0.98), height_tint);
	ROUGHNESS = roughness;
	METALLIC = metalness;
}
