shader_type spatial;
#include "res://shaders/stone26.gdshaderinc"
// Limestone flags in local metres. The same joint continues across a junction.
// fwidth softens the fine bevels when switching to the overview camera.
uniform vec3 stone : source_color = vec3(.87,.75,.59);
uniform vec3 ochre : source_color = vec3(.80,.51,.30);
uniform float wet = 0.;
varying vec2 p;
void vertex() { p = VERTEX.xz; }
float grain(vec2 coord) {
	vec3 v=fract(coord.xyx*vec3(.1031,.1030,.0973));
	v+=dot(v,v.yzx+33.33);
	return fract((v.x+v.y)*v.z);
}
void fragment() {
	vec2 cell=vec2(.716,.435);
	vec2 uv=(p-vec2(.16,1.56))/cell;
	float row=floor(uv.y);
	uv.x+=mod(row,2.)*.5;
	vec2 tile=floor(uv);
	vec2 local=(fract(uv)-.5)*cell;
	float k=grain(tile);
	float radius=.038+.021*k;
	vec2 d=abs(local)-.5*cell+radius;
	float outer=length(max(d,vec2(0.)))+min(max(d.x,d.y),0.)-radius;
	float aa=clamp(.52*length(fwidth(p)),.003,.045);
	float line=smoothstep(-.008-aa,-.008+aa,outer);
	float bevel=smoothstep(-.025-aa,-.025+aa,outer);
	float trim=step(abs(row-7.5),.51)*smoothstep(-12.45,-11.65,p.x);
	vec3 base=mix(stone,ochre,trim*.43);
	float v=1.+(k-.5)*.123+.013*sin(p.x*7.+p.y*3.+k*10.);
	// Alternate the warm and cool faces of hand-set stone.
	base+=vec3(.014,.005,-.012)*(grain(tile+130.)*2.-1.);
	float speck=grain(floor(p*32.));
	v+=.026*(speck-.5)*(1.-smoothstep(.012,.036,aa));
	float edge=dot(normalize(local+vec2(.0001)),vec2(-.076,-.099));
	vec3 tint=base*v*(1.+bevel*edge);
	tint=mix(tint,base*.62,line);
	// The van uses the same quarter circle as its paired worn tracks.
	vec2 turn=p-vec2(-10.09,-12.15);
	float road=length(min(turn,vec2(0.)))-1.5;
	float rut=1.-smoothstep(.028,.102+aa,abs(abs(road)-.47));
	float drive=(1.-smoothstep(-6.8,-5.17,p.y))*(1.-smoothstep(23.2,24.5,p.x));
	tint*=1.-rut*drive*.137;
	tint*=1.-drive*.084*(1.-smoothstep(.7,1.,abs(road)));
	vec3 atlas=patina(p);
	float mottling=texture(turf_noise,p*.25).r;
	float grit=texture(turf_noise,p*2.35).r;
	float pool=smoothstep(.555,.638,mottling+.11*(grit-.5)+.12*(k-.5))*wet*(1.-line);
	float edge_light=smoothstep(.36,.56,texture(turf_noise,p*.041+vec2(.2,.3)).r);
	float penumbra=mix(1.,.907,edge_light*(1.-yard_dusk26));
	tint*=penumbra*(.86+.15*mottling+.125*grit)*(1.-.48*atlas.r);
	ALBEDO=tint*mix(vec3(1.),vec3(.53,.60,.69),wet)*(1.-.16*pool);
	ROUGHNESS=mix(.87,.435,wet)-.265*pool+.112*line;
	SPECULAR=.215+.19*wet+.152*pool;
	EMISSION=glint26(p,atlas,wet,pool,grit,line);
}
