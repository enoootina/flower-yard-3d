shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled;
uniform sampler2D backdrop: hint_screen_texture, filter_linear, repeat_disable;
uniform vec3 hero;
uniform float wetness;
uniform float water_time;
uniform float dusk;
varying vec3 point;
varying vec2 feet;
void vertex() {
	point=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	vec4 floor_point=PROJECTION_MATRIX*VIEW_MATRIX*vec4(hero,1.);
	feet=floor_point.xy/floor_point.w*.5+.5;
}
void fragment() {
	vec2 p=point.xz;
	float wave=sin(p.x*11.+p.y*8.+water_time*2.7)*.0019;
	float shimmer=smoothstep(.75,1.,sin(p.x*6.-p.y*8.+water_time+wave*144.));
	vec3 sky=mix(vec3(.23,.58,.68),vec3(.45,.31,.51),dusk);
	vec3 water=mix(sky,vec3(.88,.96,1.),shimmer*.26);
	// At an orthographic 45 degree angle the line through the feet is the
	// mirror axis. Only sample above this line inside the player's silhouette.
	vec2 ray=normalize(INV_VIEW_MATRIX[2].xz);
	vec2 d=p-hero.xz;
	float along=dot(d,ray);
	float across=abs(dot(d,vec2(ray.y,-ray.x)));
	float mirror=(1.-smoothstep(.32,.68,across))*smoothstep(-.08,.12,along)*(1.-smoothstep(1.48,2.,along));
	vec2 uv=vec2(SCREEN_UV.x+wave,2.*feet.y-SCREEN_UV.y+wave*.48);
	vec3 reflection=textureLod(backdrop,uv,0.).rgb;
	water=mix(water,reflection,mirror*.77);
	ALBEDO=OUTPUT_IS_SRGB?sqrt(water):water;
	ALPHA=.46+.42*wetness;
}
