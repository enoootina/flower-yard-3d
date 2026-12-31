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
global uniform float yard_wet26;
global uniform float yard_dusk26;
global uniform float yard_quality26;
global uniform float yard_calm26;
varying float height_tint;
varying vec3 blade;
varying float leaf;

void vertex() {
	blade=VERTEX;
	leaf=smoothstep(.018,.103,COLOR.g-COLOR.r);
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
	VERTEX += inverse(mat3(MODEL_MATRIX)) * (vec3(0.033, 0.002, 0.015) * gust * bend * (1.-yard_calm26));
	height_tint = smoothstep(0.08, 0.85, world.y);
}
void fragment() {
	vec4 paint = tint;
	if (textured) { paint *= texture(pigment, UV); }
	if (vertex_paint) { paint.rgb *= COLOR.rgb; }
	if (paint.a < alpha_cut) { discard; }
	// Blooms stay velvety. Wetness sits on the leaf surface and is
	// anchored to local coordinates, following each blade through the wind.
	float wet=leaf*yard_wet26;
	float edge=1.-abs(dot(NORMAL,VIEW));
	vec3 sky=mix(vec3(.81,.94,1.),vec3(.4,.69,.97),yard_dusk26);
	ALBEDO = paint.rgb * mix(vec3(.81,.87,.85), vec3(1.04,1.02,1.), height_tint);
	ALBEDO *= mix(vec3(1.),vec3(.75,.86,.92),wet);
	ROUGHNESS=mix(roughness,.235,wet);
	SPECULAR=.2+.29*wet;
	vec3 rim=sky*edge*edge*(.012+.085*wet);
	EMISSION=rim+paint.rgb*((1.-leaf)*(.059+.094*yard_dusk26));
	if (wet>.12 && yard_quality26>.5) {
		vec2 uv=(blade.xz+blade.y*vec2(.21,.17))*8.;
		vec2 cell_id=floor(uv);
		vec3 h=fract(cell_id.xyx*vec3(.1031,.1030,.0973));
		h+=dot(h,h.yzx+33.33);
		vec2 drop_pos=fract((h.xx+h.yz)*h.zy);
		vec2 d=fract(uv)-(.16+drop_pos*.68);
		float r=dot(d,d);
		float drop=(1.-smoothstep(.004,.012,r))*step(.59,drop_pos.y)*wet;
		EMISSION+=sky*drop*(.17+.59*smoothstep(-.06,.051,d.x-d.y));
		ROUGHNESS=mix(ROUGHNESS,.095,drop);
	}
	METALLIC = metalness;
}
