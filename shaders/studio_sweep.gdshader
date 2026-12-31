shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;
// A single seamless sweep, with a soft grounding shadow for shallow angles.
uniform float floor_y = .92;
uniform float world_height = 2.123;
void fragment() {
	vec2 offset = (UV - vec2(.5,.71))*vec2(.91,1.);
	float falloff = exp(-2.51*dot(offset,offset));
	vec3 hue = mix(vec3(.232,.28,.377),vec3(.517,.567,.683),falloff);
	vec2 d = (UV-vec2(.5,floor_y))*world_height;
	d.x *= VIEWPORT_SIZE.x/VIEWPORT_SIZE.y;
	float penumbra = exp(-dot(d*d,vec2(6.7,117.)));
	float contact = exp(-dot(d*d,vec2(19.,957.)));
	hue *= 1.-.18*penumbra-.31*contact;
	ALBEDO = OUTPUT_IS_SRGB ? hue : pow(hue,vec3(2.2));
}
