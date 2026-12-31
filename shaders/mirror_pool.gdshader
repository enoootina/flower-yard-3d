shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled;
uniform sampler2D backdrop: hint_screen_texture, filter_linear, repeat_disable;
uniform vec3 hero;
uniform float wetness;
uniform float water_time;
uniform float dusk;
uniform vec4 lake_wake=vec4(0.);
uniform float drops=0.;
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
	vec3 sky=mix(vec3(.25,.46,.54),vec3(.16,.196,.38),dusk);
	vec3 water=mix(sky,vec3(.88,.96,1.),shimmer*.26);
	// At an orthographic 45 degree angle the line through the feet is the
	// mirror axis. Only sample above this line inside the player's silhouette.
	vec2 ray=normalize(INV_VIEW_MATRIX[2].xz);
	vec2 d=p-hero.xz;
	float along=dot(d,ray);
	float across=abs(dot(d,vec2(ray.y,-ray.x)));
	float mirror=(1.-smoothstep(.32,.68,across))*smoothstep(-.08,.12,along)*(1.-smoothstep(1.48,2.,along));
	if(lake_wake.w<.5) {
		float clouds=.5+.24*sin(p.x*3.47+sin(p.y*8.))+.16*cos(p.y*5.1-p.x*2.);
		float light=smoothstep(.45,.91,clouds);
		water=mix(water*.73,mix(vec3(.64,.74,.85),vec3(.87,.341,.13),dusk),light*.39);
		if(drops>.5){
			vec2 local=p*1.39;
			float elapsed=fract(water_time*.91+fract(sin(dot(floor(local),vec2(65.3,17.4)))*812.34));
			float d=length(fract(local)-.5)-elapsed*.44;
			float glint=(1.-smoothstep(.007,.033,abs(d)))*(1.-elapsed);
			water+=vec3(.31)*glint;
			wave+=.009*glint;
		}
	}
	if(lake_wake.w>.5) {
		// Coordinates relative to the boat keep the V-shaped wake attached
		// to the actual heading, independently of camera orbit.
		float back=-dot(d,lake_wake.xy);
		float side=abs(dot(d,vec2(lake_wake.y,-lake_wake.x)));
		float edge=side-.51-.352*back;
		float foam=1.-smoothstep(.05,.23,abs(edge+.041*sin(water_time*5.+back*6.)));
		float fringe=.39+.61*smoothstep(-.64,.52,cos(back*8.-water_time*5.2));
		foam*=smoothstep(-.74,.19,back)*(1.-smoothstep(.82,4.,back))*fringe*lake_wake.z;
		float stripe=sin((p.x+p.y*.63)*3.+water_time*.72);
		float crest=smoothstep(.87,1.,stripe)*(.5+.5*cos(p.y*6.-water_time*2.4));
		water=mix(water,vec3(.83,.99,1.),clamp(.17*crest+.73*foam,0.,1.));
		wave+=.006*foam+.001*stripe;
		if(drops>.5) {
			vec2 cell=p*1.63;
			float age=fract(water_time*.95+fract(sin(dot(floor(cell),vec2(65.3,17.4)))*812.34));
			float ring=abs(length(fract(cell)-.5)-age*.46);
			water+=vec3(.21)*(1.-smoothstep(.01,.048,ring))*(1.-age);
		}
	}
	vec2 uv=vec2(SCREEN_UV.x+wave,2.*feet.y-SCREEN_UV.y+wave*.48);
	vec3 reflection=textureLod(backdrop,uv,0.).rgb;
	water=mix(water,reflection,mirror*.77);
	ALBEDO=OUTPUT_IS_SRGB?sqrt(water):water;
	ALPHA=lake_wake.w>.5?.46+.42*wetness:.27+.38*wetness;
}
