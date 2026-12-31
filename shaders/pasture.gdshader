shader_type spatial;
#include "res://shaders/stone26.gdshaderinc"
uniform vec3 meadow_dark : source_color = vec3(.16,.42,.24);
uniform vec3 meadow_light : source_color = vec3(.54,.71,.32);
uniform vec3 soil : source_color = vec3(.57,.40,.25);
uniform bool island=false;
uniform float wet=0.;
uniform float plot_edge=35.65;
float lagoon(vec2 p){
	float shore=-12.6+.24*sin(p.y*1.35);
	return (1.-smoothstep(shore-.6,shore,p.x))*(1.-smoothstep(2.4,3.5,abs(p.y-1.4)));
}
varying vec2 land;
void vertex() { land=(MODEL_MATRIX*vec4(VERTEX,1.)).xz; if(island) VERTEX.y=mix(VERTEX.y,-.025,lagoon(land)); }
void fragment(){
	float broad=texture(turf_noise,land*.043).r;
	float fine=texture(turf_noise,land*.78).r;
	float speck=texture(turf_noise,land*2.7).r;
	float blades26=texture(turf_noise,land*vec2(6.7,2.3)+fine*.038).r;
	float turf=smoothstep(-.028,.913,broad*.52+fine*.27+speck*.16);
	float patches=smoothstep(.295,.71,texture(turf_noise,land*.089+vec2(.028,.12)).r);
	vec3 ao=patina(land);
	vec3 grass=mix(meadow_dark,meadow_light,turf);
	float path=abs(land.y-2.93-.20*sin(land.x*.62));
	float trail=(1.-smoothstep(1.12,1.56,path+(fine-.5)*.49))*smoothstep(-22.,-18.,land.x)*(1.-smoothstep(plot_edge-.37,plot_edge+.06,land.x));
	// One scalloped ribbon of rich turf through the starting flower meadow.
	float strip=abs(land.y+1.65-.18*sin(land.x*1.24))+.17*(fine-.5);
	float lawn=(1.-smoothstep(.85,1.51,strip))*smoothstep(-10.4,-9.6,land.x)*(1.-smoothstep(6.1,7.2,land.x));
	ALBEDO=mix(grass,soil,trail)*mix(1.,.79,lawn)*(.87+.22*speck);
	// Twin wheel ruts curve with the compacted market path.
	float ruts=1.-smoothstep(.085,.202,abs(path-.514)+(fine-.5)*.084);
	float blades=.5+.5*sin(land.x*2.39+land.y*1.61+broad*1.17);
	ALBEDO*=1.-.109*ruts*trail-.047*blades*(1.-trail);
	ALBEDO*=mix(vec3(.865,.918,.925),vec3(1.053,1.039,.987),patches);
	ALBEDO*=(.752+.409*blades26)*(1.-.54*ao.r);
	ALBEDO*=1.-.18*max(yard_wet26,wet);
	ALBEDO*=mix(vec3(1.),vec3(.65,.82,.955),yard_dusk26);
	vec3 glow=ao.g*yard_dusk26*vec3(.247,.105,.022)*(.63+.46*blades26)*(1.-.62*ao.r);
	EMISSION=OUTPUT_IS_SRGB?sqrt(glow)*.64:glow;
	ROUGHNESS=mix(.97,.64,wet);
	if(island){
		float water=lagoon(land);
		float ripple=.5+.5*sin(land.x*4.+land.y*6.+TIME*1.7);
		ALBEDO=mix(ALBEDO,mix(vec3(.055,.48,.51),vec3(.18,.67,.61),ripple*.35),water);
		ROUGHNESS=mix(ROUGHNESS,.32,water);
	}
	SPECULAR=.12;
}
