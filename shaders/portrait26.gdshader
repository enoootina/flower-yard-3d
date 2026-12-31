shader_type spatial;
// One opaque surface for hair, skin and eyes. A little warm reflected fill
// on the front of the face keeps expressions readable under the brim at dusk.
global uniform float yard_dusk26;
varying vec3 paint;
varying float front;
varying float gleam;
void vertex() {
	paint = OUTPUT_IS_SRGB ? COLOR.rgb : pow(COLOR.rgb, vec3(2.2));
	front = smoothstep(-.23,.38,VERTEX.z);
	gleam = smoothstep(.91,.993,COLOR.b)*front;
}
void fragment() {
	float edge = 1.0-clamp(dot(VIEW,NORMAL),0.,1.);
	vec3 fill = vec3(.23,.146,.094)*yard_dusk26;
	fill *= front*(OUTPUT_IS_SRGB ? .79 : 1.);
	ALBEDO = paint;
	EMISSION = paint*(fill+vec3(.039*front+.07*edge*edge+.50*gleam));
	SPECULAR = .16;
	ROUGHNESS = .78;
}
