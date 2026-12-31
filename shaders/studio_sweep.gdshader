shader_type canvas_item;
render_mode unshaded;
// A single seamless sweep, with a soft grounding shadow for shallow angles.
uniform float floor_y = .92;
uniform float world_height = 2.123;
void fragment() {
	vec2 offset = (UV - vec2(.5,.71))*vec2(.91,1.);
	float falloff = exp(-2.51*dot(offset,offset));
	vec3 hue = mix(vec3(.232,.28,.377),vec3(.517,.567,.683),falloff);
	vec2 d = (UV-vec2(.5,floor_y))*world_height;
	d.x *= SCREEN_PIXEL_SIZE.y/SCREEN_PIXEL_SIZE.x;
	float penumbra = exp(-dot(d*d,vec2(4.5,124.)));
	float contact = exp(-dot(d*d,vec2(13.,998.)));
	hue *= 1.-.22*penumbra-.39*contact;
	COLOR = vec4(hue,1.);
}
