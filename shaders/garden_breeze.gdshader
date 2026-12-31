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
varying vec3 blade_normal;

void vertex() {
	// The underside of a turning petal transmits light. Interpolate the
	// same curved normal over both sides of each thin sheet.
	vec3 n=normalize(MODEL_NORMAL_MATRIX*NORMAL);
	if (vertex_paint) n=normalize(mix(n,vec3(0.,1.,0.),.13));
	blade_normal=mat3(VIEW_MATRIX)*n;
	blade=VERTEX;
	leaf=smoothstep(.018,.103,COLOR.g-COLOR.r);
	// The opaque garden meshes reserve a small range of alpha for
	// petal height and another for signed leaf width. Imported models
	// and rigid flowers keep their original interpretation of alpha.
	if (vertex_paint && !textured) {
		float variation=.5+.5*sin(dot(MODEL_MATRIX[3].xz,vec2(4.14,2.38)));
		if (COLOR.a<.24) {
			COLOR.rgb=mix(COLOR.rgb,vec3(1.,.705,.617)*COLOR.r,
				.107*smoothstep(.35,.95,variation));
		}
		COLOR.rgb*=mix(vec3(1.),mix(vec3(.84,.95,1.),vec3(1.09,1.04,.91),variation),leaf);
	}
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
	// Keep the same curved normal on both sides of a waxy leaf. The
	// thinner petal turns toward the light at the rolled edge of its lip.
	if (vertex_paint) NORMAL=normalize(blade_normal);
	float peony=0.;
	float lip=0.;
	float vein=0.;
	if (vertex_paint && !textured && COLOR.a<.94) {
		if (COLOR.a<.24) {
			peony=1.;
			float h=clamp((COLOR.a-.022)/.19,0.,1.);
			lip=smoothstep(.672,1.,h);
			vec3 up=VIEW_MATRIX[1].xyz;
			float back=1.-smoothstep(-.69,.294,dot(NORMAL,VIEW));
			vec3 radial=NORMAL-up*dot(up,NORMAL);
			NORMAL=normalize(NORMAL-radial*back*1.31+up*lip*.166);
			// Soft diffuse shoulder and a pale, translucent rim. Preserve
			// enough green and blue on a red petal under amber lighting.
			paint.rgb*=mix(vec3(.735,.848,.867),vec3(.959,1.,1.),smoothstep(.15,.98,h));
		} else {
			float side=abs(COLOR.a-.56)/.3;
			float aa=clamp(fwidth(COLOR.a)*3.3,.018,.34);
			vein=(1.-smoothstep(.0,.034+aa,side))*.038/(.038+aa);
			paint.rgb+=vec3(.195,.22,.059)*vein;
			paint.rgb*=1.-.118*smoothstep(.76,1.,side);
		}
	}
	float wet=leaf*yard_wet26;
	float edge=1.-abs(dot(NORMAL,VIEW));
	vec3 sky=mix(vec3(.81,.94,1.),vec3(.4,.69,.97),yard_dusk26);
	ALBEDO = paint.rgb * mix(vec3(.81,.87,.85), vec3(1.04,1.02,1.), height_tint);
	ALBEDO *= mix(vec3(1.),vec3(.81,.9,.947),wet);
	ROUGHNESS=mix(roughness,.553,leaf)-.20*wet+.061*vein+.065*peony;
	SPECULAR=.16+.095*leaf+.175*wet-.073*peony;
	vec3 rim=sky*edge*edge*(.012+.033*leaf+.057*wet);
	EMISSION=rim+paint.rgb*mix(.104+.091*yard_dusk26,.035+.052*yard_dusk26,leaf);
	EMISSION+=peony*(paint.rgb*vec3(.052,.126,.118)+
		vec3(1.,.705,.622)*lip*(.052+.044*edge));
	if (wet>.12 && yard_quality26>.5) {
		vec2 uv=(blade.xz+blade.y*vec2(.21,.17))*8.;
		vec2 cell_id=floor(uv);
		vec3 h=fract(cell_id.xyx*vec3(.1031,.1030,.0973));
		h+=dot(h,h.yzx+33.33);
		vec2 drop_pos=fract((h.xx+h.yz)*h.zy);
		vec2 d=fract(uv)-(.16+drop_pos*.68);
		float r=dot(d,d);
		float drop=(1.-smoothstep(.004,.015,r))*step(.68,drop_pos.y)*wet;
		float catchlight=1.-smoothstep(.017,.068,length(d-vec2(.036,-.024)));
		EMISSION+=sky*drop*(.147+.485*smoothstep(-.06,.051,d.x-d.y)+catchlight*.547);
		ROUGHNESS=mix(ROUGHNESS,.095,drop);
	}
	METALLIC = metalness;
}
