shader_type spatial;
// Positive UV2.y values control the warm portrait fill. On separate
// surfaces negative values measure distance across a curl or straw coil.
global uniform float yard_dusk26;
global uniform vec2 yard_style33;
uniform sampler2D folio : source_color, filter_linear_mipmap, repeat_disable;
uniform bool portrait_studio = false;
uniform bool tailored_study = false;
uniform bool gardener = false;
uniform bool cast_face = false;
// Iris offset in iris radii, lid closure and return to the resting smile.
uniform vec4 face_motion = vec4(0.);
uniform vec3 complexion = vec3(1.);
uniform vec3 eye_tone : source_color = vec3(.38,.21,.10);
uniform vec3 brow_tone : source_color = vec3(.22,.10,.08);
varying vec3 paint;
varying vec3 local_point;

void vertex() {
	if (face_motion.z > 0. || face_motion.w > 0.) {
		if (CUSTOM0.w > .5) {
			VERTEX += CUSTOM0.xyz * face_motion.z;
			// Keep the iris round as the lid closes over it.
			if (CUSTOM0.w > 2.) UV.y += CUSTOM0.y * face_motion.z * CUSTOM0.w;
		} else {
			VERTEX += CUSTOM0.xyz * face_motion.w;
		}
	}
	paint = OUTPUT_IS_SRGB ? COLOR.rgb : pow(COLOR.rgb, vec3(2.2));
	local_point = VERTEX;
}

void fragment() {
	float coverage = clamp(UV2.x,0.,1.);
	float face = clamp(UV2.y,0.,1.);
	vec3 dye = texture(folio,UV).rgb;
	vec2 texel = vec2(1./1536.,1./1024.);
	vec2 px = UV / texel;
	float footprint = max(fwidth(px.x),fwidth(px.y));
	// Resolve small painted catchlights only for a magnified face.
	// Keep the mip chain untouched during play and for distant faces.
	if (portrait_studio && face>.74 && coverage>.1 && footprint<1.) {
		vec3 around = (textureLod(folio,UV+vec2(texel.x,.0),.0).rgb
			+textureLod(folio,UV-vec2(texel.x,.0),.0).rgb
			+textureLod(folio,UV+vec2(.0,texel.y),.0).rgb
			+textureLod(folio,UV-vec2(.0,texel.y),.0).rgb)*.25;
		dye = clamp(dye+.44*(dye-around)*(1.-smoothstep(.48,1.,footprint)),vec3(.012),vec3(1.));
	}
	// One high-resolution eye and nose study shared by the human cast.
	// Keep the whites, pupil and catchlights independent of skin tone.
	if (cast_face && coverage > .001) {
		vec2 eye = vec2(abs(local_point.x)-.057,local_point.y-.15);
		float patch = 1.-smoothstep(.76,1.08,length(eye/vec2(.036,.030)));
		float iris = (1.-smoothstep(.022,.028,length(eye)))*smoothstep(.028,.22,dye.r)*(1.-smoothstep(.54,.77,dye.r));
		// Tint skin right up to the lash line. Preserve only the sclera,
		// iris and corneal reflections, even on darker complexions.
		float peach = smoothstep(.075,.26,dye.r-dye.b)*smoothstep(.27,.72,dye.r);
		patch *= 1.-peach*smoothstep(.011,.026,length(eye));
		vec3 base = dye*(OUTPUT_IS_SRGB?complexion:pow(complexion,vec3(2.2)));
		vec3 detail = mix(dye,eye_tone*(dye.r*1.93+.09),iris*.79);
		float brow = smoothstep(.177,.196,local_point.y)*(1.-smoothstep(.21,.56,dye.r));
		dye = mix(mix(base,detail,patch),brow_tone*(.64+dye.r),brow*.86);
	}
	vec3 dyed = mix(paint,dye,coverage);
	if ((gardener || cast_face) && face>.12) {
		// The hat is open underneath and reflects warm light onto the
		// cheeks. Preserve the dark pupil and the white of the eye.
		float skin = smoothstep(.075,.24,dyed.r-dyed.b);
		float turn = clamp(.48-.50*NORMAL.y+.32*NORMAL.x,.0,1.);
		dyed*=mix(vec3(1.),vec3(.998,1.011,1.027)-vec3(.081,.091,.072)*turn,skin);
		dyed+=vec3(.019,.013,.012)*skin*(1.-turn);
	}
	float dusk = clamp(yard_dusk26,0.,1.);
	float edge = 1.-clamp(dot(NORMAL,VIEW),0.,1.);
	float light = clamp(.55-.35*NORMAL.x+.26*NORMAL.y,.02,1.);
	float brassy = smoothstep(.60,.82,paint.r-paint.b)*smoothstep(.42,.78,paint.g);
	float lift = OUTPUT_IS_SRGB ? .79 : 1.;
	float fill = .112+.212*coverage+.229*face;
	float rough = .78-.27*brassy;
	float spec = .118+.138*brassy;
	vec3 rim = vec3(.128,.078,.042)*(.41+dusk);
	if (UV2.y < -4.85) {
		// Honey-coloured tulle. At a distance shade the average of all
		// the threads instead of drawing a flickering sub-pixel pattern.
		vec2 knot = vec2(UV.x*86.+UV.y*27., UV.x*86.-UV.y*27.);
		float density = 1.-smoothstep(.15,.83,length(fwidth(knot)));
		vec2 gap = abs(fract(knot)-.5);
		float net = 1.-smoothstep(.035,.19,min(gap.x,gap.y));
		float mesh_light = mix(.29,net,density);
		vec3 ground = mix(vec3(.39,.343,.337),vec3(.558,.49,.426),UV.y);
		dyed = mix(OUTPUT_IS_SRGB?ground:pow(ground,vec3(2.2)),paint,.053+.85*mesh_light);
		fill = .49;
		spec = .12;
		rough = .8;
	} else if (UV2.y < -1.90) {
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
		// The underside receives a warm reflection off the face and hair.
		if (gardener && lengthwise<.875) {
			float brim=smoothstep(.35,.8,lengthwise);
			dyed+=vec3(.17,.085,.029)*brim;
			fill+=.19*brim;
		}
		rim*=1.43;
		rough=.734;
	} else if (UV2.y < -.50) {
		float strand = UV2.y*8.15;
		float fine = 1.-smoothstep(.16,.72,fwidth(strand));
		float ridge = .5+.5*sin(strand*6.2831853);
		float wisp = sin(6.2831853*strand*2.35+local_point.y*9.);
		float fine_hair = 1.-smoothstep(.09,.48,fwidth(strand*2.35));
		dyed*=1.+.092*wisp*fine_hair;
		dyed *= 1.028+fine*(.17*ridge-.115+.084*sin(17.31*strand))*((gardener || cast_face)?.45:1.);
		dyed += vec3(.038,.016,.005)*ridge*ridge*fine;
		if (gardener || cast_face) {
			// A broad highlight along each wave, with a darker root and
			// softer tips at the neck. Use head space so it follows the pose.
			float height = local_point.y + .26*local_point.x - .14*local_point.z;
			float wave = .5+.5*cos(height*48.+UV2.y*2.7+sin(local_point.x*46.)*.42);
			float gloss = wave*wave*smoothstep(-.40,.77,NORMAL.y+.62*NORMAL.z);
			dyed *= .86+.17*smoothstep(.00,.09,local_point.y);
			dyed += vec3(.064,.037,.020)*gloss*(.79+.21*ridge);
		}
		fill += .132;
		rough=.525;
		spec=.303;
		rim*=1.98;
	} else if (face < .01 && coverage > .105) {
		// A twill cross-thread fades to its averaged tone at play distance.
		vec2 grain = UV*vec2(1536.,1024.);
		float phase = dot(grain,vec2(1.9,1.3));
		float visible = 1.-smoothstep(1.23,3.98,fwidth(phase));
		dyed *= 1.+visible*(.022*sin(phase)+.012*cos(grain.y*2.46))*(gardener?.55:1.);
		if (gardener) {
			float linen=smoothstep(.54,.91,dyed.g)*smoothstep(.41,.78,dyed.b);
			float denim=smoothstep(.02,.13,dyed.b-dyed.r);
			float occlusion=clamp(.65-.47*NORMAL.y+.38*edge,.0,1.);
			dyed*=1.-.145*occlusion*linen;
			dyed=mix(dyed,dyed*vec3(1.08,1.043,1.021),denim);
			rough=mix(rough,.64,denim);
		}
	}
	// A strip light grazing the left edge of the studio softens the
	// silhouette. Subtle cloth falloff keeps the painted details legible.
	vec3 softbox = vec3(0.);
	if (portrait_studio) {
		float textile = 1.-smoothstep(.0,.45,face);
		// A feathered warm strip reflects along the left outline,
		// with a softer, narrower cold edge on the unlit side.
		float facing = clamp(dot(NORMAL,vec3(-.905,.363,-.141)),.0,1.);
		float contour = smoothstep(.12,.79,edge)*facing;
		float glow = contour*(.41+.84*contour);
		float warm = .058*facing*facing;
		float back = smoothstep(.42,.93,edge)*max(.0,NORMAL.x);
		float backlight = smoothstep(.08,.72,edge)*max(.0,NORMAL.y);
		softbox = vec3(1.,.673,.352)*(glow+warm)*(OUTPUT_IS_SRGB?1.13:1.95);
		softbox += vec3(.128,.118,.144)*back + vec3(.144,.108,.069)*backlight;
		softbox*=1.-.53*face;
		float occlusion = clamp(.956+.079*NORMAL.y-.082*edge,.71,1.);
		dyed*=mix(1.,occlusion,textile);
		if (UV2.y<-.50 && UV2.y>-1.90) {
			dyed*=.875;
			// The hat shields the upper part of the hair from the strip light.
			float under_brim=smoothstep(.159,.238,local_point.y);
			softbox*=gardener?mix(.85,.28,under_brim):1.12;
		}
	}
	if (tailored_study) {
		// Twill and double-weft weave evaluated at two fabric scales.
		// Suppress the finer threads before they alias at market distance.
		float cloth=1.-smoothstep(.0,.32,face);
		vec3 n=normalize(NORMAL);
		float side=mix(.0,.86,clamp(-n.y*.62-n.x*.31+.51,.0,1.));
		if (UV2.y>-.45 && cloth>.1 && !cast_face) {
			vec2 uv=vec2(local_point.x+.71*local_point.z,local_point.y+.39*local_point.z);
			vec2 thread=vec2(uv.x+.33*uv.y,uv.y-.18*uv.x)*235.;
			float grain=1.-smoothstep(.28,1.14,length(fwidth(thread)));
			float cloth_noise=.032*sin(6.283*thread.x)+.022*cos(6.283*thread.y);
			cloth_noise+=.015*sin(3.14*thread.x+9.42*thread.y);
			float band=sin(dot(uv,vec2(87.,-233.))+.67*sin(uv.y*72.));
			float thread_light=1.-smoothstep(.18,1.,length(fwidth(thread*.40)));
			float yarn=sin(dot(thread,vec2(2.6,.69))+.71*sin(thread.y*1.9))*.031;
			yarn+=.018*cos(dot(thread,vec2(.31,2.1)));
			dyed*=1.+grain*cloth_noise+.014*band+thread_light*yarn;
			dyed*=1.014-.185*side;
			dyed+=.039*pow(edge,1.67)*(.53+.47*n.y);
			float accent=smoothstep(.03,.17,max(dyed.r,dyed.b)-dyed.g);
			float gray=dot(dyed,vec3(.2126,.7152,.0722));
			// A soft shoulder for ivory cloth, so the weave remains
			// visible on the tops of sleeves in the direct key light.
			dyed=mix(dyed,vec3(gray),.078*accent);
			dyed*=1.-.084*smoothstep(.57,.98,gray);
			spec=mix(.11,.35,brassy);
			rough=mix(.805,.5,brassy);
			fill*=.70;
		}
		if (face>.01 && UV2.y<1.01) {
			float under_chin=smoothstep(.0,.46,-n.y);
			dyed*=vec3(1.,.998,.986)*(1.-.088*under_chin);
			dyed+=vec3(.026,.009,.003)*edge;
			// Broad bounce off the cheeks. Avoid a hard terminator
			// where the eyelid meets the malar ridge, even in profile.
			vec2 cheek=vec2((abs(local_point.x)-.068)/.051,(local_point.y-.104)/.046);
			float blush=exp(-dot(cheek,cheek))*smoothstep(.043,.102,local_point.z);
			float skin=smoothstep(.12,.29,dyed.r-dyed.b)*smoothstep(.28,.65,dyed.r);
			float bounce=skin*smoothstep(.44,.93,face);
			float wash=blush*bounce;
			dyed+=wash*vec3(.044,.018,.009)+bounce*vec3(.017,.014,.008);
			NORMAL=normalize(vec3(n.x,n.y*(1.-.47*wash),n.z));
			fill=mix(fill*.93,.639+.134*blush,bounce);
			spec*=1.-.51*bounce;
		}
		if (UV2.y<-.50 && UV2.y>-1.9) {
			dyed*=.95+.13*smoothstep(.0,.54,n.y);
			spec=.335;
			rough=.484;
		}
		softbox*=.85;
	}
	// Occlusion increases along the inside of the lips. The lamp cannot
	// illuminate the back of the mouth through the cheeks in profile.
	// Creases are measured on the bind mesh. A short warm bounce
	// preserves the colour of the cloth in the darkest folds.
	float seam = clamp(1.-COLOR.a,0.,1.);
	// The portrait bake also includes hair, cast shadows under hats and
	// contact between the hands and the cut flowers. Diffuse skin wraps
	// around the cheek bone. Gold and silk keep a smaller, harder glint.
	vec3 N=normalize(NORMAL);
	float incidence=clamp(dot(N,normalize(vec3(.47,.67,.705))),0.,1.);
	float grazing=max(.0,dot(N,normalize(vec3(-.84,.49,-.215))));
	float reverse=max(.0,dot(N,normalize(vec3(.89,.30,-.24))));
	float cloth_mask=1.-smoothstep(.0,.32,face);
	float skin_mask=smoothstep(.055,.269,dyed.r-dyed.b)*smoothstep(.12,.67,face);
	float hair_mask=UV2.y<-.50 && UV2.y>-1.9?1.:0.;
	float crease=seam*(portrait_studio?1.06:.92);
	float shade = crease*(OUTPUT_IS_SRGB?.659:.901)*(1.-.32*face);
	dyed *= vec3(1.)-vec3(.869,.974,1.)*shade;
	spec *= 1.-.78*seam;
	softbox *= 1.-.83*seam;
	rim *= 1.-.85*seam;
	// Amber light from the basket and neck illuminates shadowed skin.
	// Keep the pores and blush in head space as the camera moves.
	float under=clamp(.53-.55*N.y+.18*N.x,0.,1.);
	float lit=smoothstep(.08,.955,incidence);
	vec3 rose=vec3(.061,-.026,-.032);
	float warm=skin_mask*(1.-seam*.77);
	float cheek_light=exp(-dot((vec2(abs(local_point.x),local_point.y)-vec2(.073,.113))/vec2(.043,.027),
	                     (vec2(abs(local_point.x),local_point.y)-vec2(.073,.113))/vec2(.043,.027)));
	dyed+=rose*warm*cheek_light;
	dyed*=mix(vec3(1.),vec3(1.026,.965,.927),under*warm);
	dyed+=vec3(.031,.018,.009)*lit*warm;
	spec*=1.-.56*skin_mask;
	if (portrait_studio) {
		// Fabric fibres soften the transition from key light to penumbra.
		// The two broad sources preserve value in the face and the dark folds.
		float sheen=pow(max(.0,edge),2.68);
		float edge_hot=smoothstep(.028,.82,edge)*grazing;
		float velvet=(.052+.12*brassy)*sheen*max(.0,.45+.6*N.y);
		dyed*=mix(.91,1.085,lit)+.041*sheen;
		dyed*=1.-.051*under*cloth_mask;
		float luminous=clamp(.73+.39*face+.22*hair_mask,.0,1.12)*(1.-seam*.90);
		softbox=softbox*1.03+vec3(1.,.63,.285)*luminous*(.465*edge_hot+.051*grazing);
		softbox+=luminous*(vec3(.283,.291,.453)*reverse*sheen+vec3(.90,.73,.60)*velvet);
		softbox+=warm*vec3(.041,.032,.026)*pow(incidence,4.);
		fill*=mix(.97,.79,under)*(1.-.21*seam);
		if(hair_mask>.5) {
			float roll=dot(N,normalize(vec3(.12,.75,.70)));
			float sweep=.5+.5*cos((local_point.y+.28*local_point.x-.24*local_point.z)*68.+1.8*UV2.y);
			softbox+=vec3(.16,.097,.067)*smoothstep(.42,.93,roll)*sweep*sweep*(1.-seam);
			dyed*=.98+.11*lit;
			spec=.264;
			rough=.53;
		}
	}
	// Separate the upper silhouette in play as well as in the gallery.
	if (!portrait_studio) {
		float gold = smoothstep(.31,.9,edge)*max(0.,-.91*NORMAL.x+.39*NORMAL.y);
		softbox += vec3(.231,.157,.075)*gold*(1.-seam)*(1.-.69*face);
		// Side bounce under hats and a soft backlight on hair and linen.
		// Use skin pigment for the bounce to preserve the cast's skin tones.
		// The eyes and the inside of the mouth have their own lighting below.
		if (yard_style33.x > .0) {
			float amount = yard_style33.x * (1.-.84*seam);
			float amber = yard_style33.y;
			float bloom = (OUTPUT_IS_SRGB?.83:1.) * amount;
			float flesh = skin_mask*(1.-smoothstep(.96,1.05,UV2.y));
			float sky = clamp(.4+.56*N.y+.36*N.x,.0,1.);
			float lift_face = flesh*(.39+.61*under);
			fill += amount*(.165*lift_face+.056*cloth_mask+.084*hair_mask);
			softbox += bloom*dyed*(vec3(.225,.151,.117)*lift_face
				+ vec3(.085,.096,.133)*sky*(1.-.83*flesh));
			float band = smoothstep(.08,.84,edge)*grazing;
			vec3 tint = mix(vec3(1.,.795,.576),vec3(1.,.53,.205),amber);
			softbox += bloom*tint*(.27+.26*amber)*band*(.59+.42*hair_mask+.28*cloth_mask);
			softbox += bloom*vec3(.07,.102,.164)*reverse*edge*(1.-.67*flesh);
			dyed *= 1.+(.071*lit-.052*under)*amount*cloth_mask;
			spec *= 1.-.37*flesh*amount;
		}
	}
	float mouth = (gardener || cast_face) ? clamp(UV2.y-1.,0.,1.) : 0.;
	rim *= 1.-mouth;
	softbox *= 1.-mouth;
	spec *= 1.-mouth;
	fill = mix(fill,.94,mouth);
	ALBEDO = dyed*(1.-fill*.88);
	EMISSION = dyed*(vec3(fill)+dusk*lift*vec3(.23,.144,.095)*(1.-.54*coverage))
			+rim*edge*edge*light*lift+softbox;
	ROUGHNESS = rough;
	SPECULAR = spec;
	// Cornea marker. UV follows the iris, the second UV records normalized
	// distance to the eyelid. A blink removes this dome with its lashes.
	if (UV2.y>2.85 && (gardener || cast_face)) {
		vec2 q=(UV-vec2(.5))*4.-face_motion.xy;
		float aperture=UV2.y-3.;
		float r=length(q);
		float aa=clamp(.47*fwidth(r),.014,.29);
		float top=smoothstep(-.18,.66,q.y);
		float ring=1.-smoothstep(.97-aa,1.+aa,r);
		float pupil=1.-smoothstep(.52-aa,.58+aa,r);
		float edge_lash=smoothstep(.934-.096*top-aa*.31,.995-.079*top+aa*.37,aperture);
		float spec_pin=1.-smoothstep(.123-aa*.38,.156+aa*.62,length(q-vec2(-.325,.374)));
		float lower_pin=1.-smoothstep(.032-aa*.34,.066+aa*.58,length(q-vec2(.379,-.426)));
		float gleam=.23*exp(-dot(q-vec2(.05,.46),q-vec2(.05,.46))*8.6);
		float radians_fibre=atan(q.y,q.x+.0001);
		float fibres=.07*sin(31.*radians_fibre+.64*sin(53.*radians_fibre)+4.2*r)*(1.-smoothstep(.016,.099,aa));
		vec3 hue=cast_face?(OUTPUT_IS_SRGB?eye_tone:pow(max(vec3(.001),eye_tone),vec3(.4545))):vec3(.45,.218,.088);
		vec3 walnut=hue*(.83-.44*q.y+fibres)+vec3(.206,.109,.032)*smoothstep(.01,.8,-q.y);
		walnut=mix(walnut,vec3(.123,.044,.029),smoothstep(.77,1.04,r));
		walnut=mix(walnut,vec3(.074,.029,.046),pupil);
		vec3 enamel=vec3(1.,.959,.887)-vec3(.083,.127,.133)*smoothstep(.66,1.,aperture);
		vec3 glass=mix(enamel,walnut,ring);
		glass*=1.-.34*top*smoothstep(.40,.98,aperture);
		glass+=vec3(.77,.78,.85)*gleam;
		glass=mix(glass,vec3(1.,1.,.978),max(spec_pin,.88*lower_pin));
		glass=mix(glass,mix(vec3(.321,.107,.079),vec3(.107,.036,.041),top),edge_lash);
		glass=mix(glass,vec3(.21,.081,.065),smoothstep(.77,.96,face_motion.z));
		vec3 finish_eye=OUTPUT_IS_SRGB?glass:pow(glass,vec3(2.2));
		ALBEDO=.14*finish_eye;
		EMISSION=.87*finish_eye;
		ROUGHNESS=.35;
		SPECULAR=.034;
	}
}
