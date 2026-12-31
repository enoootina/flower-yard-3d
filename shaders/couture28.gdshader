shader_type spatial;
// Positive UV2.y values control the warm portrait fill. On separate
// surfaces negative values measure distance across a curl or straw coil.
global uniform float yard_dusk26;
uniform sampler2D folio : source_color, filter_linear_mipmap, repeat_disable;
uniform bool portrait_studio = false;
varying vec3 paint;
varying vec3 local_point;

void vertex() {
	paint = OUTPUT_IS_SRGB ? COLOR.rgb : pow(COLOR.rgb, vec3(2.2));
	local_point = VERTEX;
}

void fragment() {
	float coverage = clamp(UV2.x,0.,1.);
	float face = clamp(UV2.y,0.,1.);
	vec3 dyed = mix(paint,texture(folio,UV).rgb,coverage);
	float dusk = clamp(yard_dusk26,0.,1.);
	float edge = 1.-clamp(dot(NORMAL,VIEW),0.,1.);
	float light = clamp(.55-.35*NORMAL.x+.26*NORMAL.y,.02,1.);
	float brassy = smoothstep(.60,.82,paint.r-paint.b)*smoothstep(.42,.78,paint.g);
	float lift = OUTPUT_IS_SRGB ? .79 : 1.;
	float fill = .112+.212*coverage+.229*face;
	float rough = .81-.17*brassy;
	float spec = .118+.138*brassy;
	vec3 rim = vec3(.128,.078,.042)*(.41+dusk);
	if (UV2.y < -1.90) {
		// Darken the join between successive straw bands. The vertical
		// stitches on alternating rows are offset by half a stitch.
		float lengthwise = -UV2.y-2.;
		float row = lengthwise*15.1;
		float dist = fract(row);
		float seam = 1.-smoothstep(.013,.146,min(dist,1.-dist));
		float aa = 1.-smoothstep(.23,.89,fwidth(row));
		float circumference = atan(local_point.z*1.088,local_point.x+.00001)*6.3661977;
		float thread = abs(fract(circumference+floor(row)*.5)-.5);
		float stitch = (1.-smoothstep(.0,.089,thread))*(1.-smoothstep(.16,.71,fwidth(circumference)));
		float ribbon = smoothstep(1.258,1.28,lengthwise)*(1.-smoothstep(1.394,1.421,lengthwise));
		float reeding = .042*sin(dist*6.2831853)+.046*sin(circumference*6.2831853+row*2.15);
		dyed*=.967+aa*(reeding-.247*seam-.228*stitch)*(1.-ribbon*.87);
		dyed+=vec3(.066,.045,.013)*aa*(1.-smoothstep(.005,.135,abs(dist-.189)));
		rim*=1.43;
		rough=.734;
	} else if (UV2.y < -.50) {
		float strand = UV2.y*8.15;
		float fine = 1.-smoothstep(.16,.72,fwidth(strand));
		float ridge = .5+.5*sin(strand*6.2831853);
		dyed *= 1.028+fine*(.17*ridge-.115+.084*sin(17.31*strand));
		dyed += vec3(.038,.016,.005)*ridge*ridge*fine;
		fill += .132;
		rough=.525;
		spec=.303;
		rim*=1.98;
	} else if (face < .01 && coverage > .105) {
		// A twill cross-thread fades to its averaged tone at play distance.
		vec2 grain = UV*vec2(1536.,1024.);
		float phase = dot(grain,vec2(1.9,1.3));
		float visible = 1.-smoothstep(1.23,3.98,fwidth(phase));
		dyed *= 1.+visible*(.022*sin(phase)+.012*cos(grain.y*2.46));
	}
	// A strip light grazing the left edge of the studio softens the
	// silhouette. Subtle cloth falloff keeps the painted details legible.
	vec3 softbox = vec3(0.);
	if (portrait_studio) {
		float textile = 1.-smoothstep(.0,.45,face);
		float facing = clamp(dot(NORMAL,vec3(-.875,.41,-.214)),.0,1.);
		float contour = smoothstep(.16,.91,edge)*facing;
		float glow = contour*(.26+.63*contour);
		float warm = .095*facing*facing;
		softbox = vec3(1.,.616,.285)*(glow+warm)*(OUTPUT_IS_SRGB?.78:1.55);
		float occlusion = clamp(.956+.079*NORMAL.y-.082*edge,.71,1.);
		dyed*=mix(1.,occlusion,textile);
		if (UV2.y<-.50 && UV2.y>-1.90) {
			dyed*=.842;
			softbox*=1.24;
		}
	}
	ALBEDO = dyed*(1.-fill*.88);
	EMISSION = dyed*(vec3(fill)+dusk*lift*vec3(.23,.144,.095)*(1.-.54*coverage))
			+rim*edge*edge*light*lift+softbox;
	ROUGHNESS = rough;
	SPECULAR = spec;
}
