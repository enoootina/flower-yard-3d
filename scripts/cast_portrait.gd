extends RefCounted
## A common topology keeps facial animation and the cast's head sockets
## compatible. Each sitter has a different sculpt, colour and expression.
const Head=preload("res://scripts/hero_portrait.gd")
const Hair=preload("res://scripts/cast_hair.gd")
const Cloth=preload("res://scripts/couture28.gd")
const GOLD:=Color("#e9a43c")
const DARK:=Color("#472a25")
# Indexed by saved guest id, independent of gallery order.
const GUEST:=["post","chef","tiara","beret","gardener","rain","scholar","child","ribbon","sailor","rider","collector"]
# First vector: cheek width, jaw width, chin length (mm), nose projection (mm).
# Second: eye width, eye opening, outer canthus rise (mm), brow thickness (mm).
# Third: smile width, opening, left/right lift, cheek volume in mm.
# The final two swatches are iris and brow colours.
const SCULPTS:={
	"gatherer":[Vector4(.98,.89,2,-1),Vector4(.99,.97,2,4.2),Vector4(.92,1.08,-1.7,1),"75411e","803614"],
	"porter":[Vector4(1.15,1.39,8,7),Vector4(.749,.632,.5,8.15),Vector4(1.31,.68,2.4,6),"533425","301b1b"],
	"seller":[Vector4(1.04,1.03,-4,2),Vector4(.98,1.01,4,5.3),Vector4(1.16,.94,2.8,5),"512819","27141b"],
	"driver":[Vector4(1.01,1.23,14,16),Vector4(.69,.544,-2,7.6),Vector4(1.22,.50,-1.2,3),"5b4233","af8978"],
	"mill":[Vector4(.96,.91,4,-2),Vector4(.899,.695,3.8,4.4),Vector4(.87,.64,-2.5,1),"67321a","2e1d20"],
	"jam":[Vector4(1.19,1.33,-5,7),Vector4(.702,.631,2,4.9),Vector4(1.14,.77,1.4,10),"62381a","926653"],
	"kettle":[Vector4(1.1,1.25,8,7),Vector4(.796,.644,1,7.7),Vector4(1.27,.83,2.,5),"603313","412018"],
	"perfume":[Vector4(.96,.915,7,3),Vector4(.94,.78,3,4.3),Vector4(.95,.69,2.1,1),"653d25","452017"],
	"post":[Vector4(.97,1.02,6,2),Vector4(.835,.761,1.5,6.5),Vector4(1.06,1.13,1.5,2),"543019","532d19"],
	"chef":[Vector4(1.24,1.4,6,16),Vector4(.76,.58,0,8.8),Vector4(1.35,1.05,1.,11),"693d1c","371b14"],
	"tiara":[Vector4(.95,.87,3,-2),Vector4(.916,.944,2.3,4.45),Vector4(.915,.76,-1.25,2),"78411e","8c3c1b"],
	"beret":[Vector4(1.125,1.28,-7,9),Vector4(.727,.651,.45,4.15),Vector4(1.07,1.17,-.8,8),"553220","957467"],
	"gardener":[Vector4(.99,1.04,7,7),Vector4(.842,.779,2,7.1),Vector4(1.19,.79,2.1,3),"472519","25161a"],
	"rain":[Vector4(.97,.935,-3,-1),Vector4(.959,.969,3,5.35),Vector4(1.02,.92,1.6,4),"4d2819","292026"],
	"scholar":[Vector4(1.,1.14,12,14),Vector4(.73,.61,.5,6.4),Vector4(1.05,.48,1.,1),"543b28","583629"],
	"child":[Vector4(1.075,1.08,-13,-4),Vector4(1.03,1.045,1,4.1),Vector4(1.,1.32,-1.1,7),"815128","7f391b"],
	"ribbon":[Vector4(.985,.96,1,-1),Vector4(.925,.943,2.1,5.75),Vector4(.94,.73,-1.5,3),"67341a","562c18"],
	"sailor":[Vector4(1.14,1.34,6,12),Vector4(.801,.635,-1,8.),Vector4(1.35,.88,1.6,8),"663421","352018"],
	"rider":[Vector4(.98,.92,4,1),Vector4(.965,.877,2.85,5.8),Vector4(1.07,.75,1.9,3),"6a441d","492617"],
	"collector":[Vector4(1.14,1.25,4,17),Vector4(.70,.56,-2,7.),Vector4(1.19,.51,-1.,7),"677c83","d2b69c"]}
# Adjust the bridge, tip and wings separately. Values are the width
# of the tip and the lift at its centre in millimetres. A rounder tip
# also shades a wider philtrum on the older men.
const NOSE:={
	"porter":Vector2(24,1),"driver":Vector2(28,1),"jam":Vector2(23,1),
	"kettle":Vector2(27,2),"chef":Vector2(31,4),"gardener":Vector2(25,1),
	"beret":Vector2(23,2),"scholar":Vector2(22,-2),"sailor":Vector2(28,2),
	"collector":Vector2(29,4),"child":Vector2(18,2),"mill":Vector2(17,0)}
# Offset in the iris plane in millimetres. The florist follows the
# bouquet, the perfumer studies her flask, the postman looks over the letter.
const LOOK:={
	"gatherer":Vector2(3.2,-2.8),"porter":Vector2(-1.,1.),"seller":Vector2(-2.,.4),
	"driver":Vector2(-.8,1.3),"mill":Vector2(4.5,-2.8),"jam":Vector2(.6,1.),
	"kettle":Vector2(-.5,1.7),"perfume":Vector2(5.7,3.8),"post":Vector2(2.4,1.8),
	"tiara":Vector2(2.8,1.5),"beret":Vector2(3.5,1.6),"gardener":Vector2(2.8,3.1),
	"rain":Vector2(3.4,2.9),"scholar":Vector2(2.,2.),"child":Vector2(3.7,4.0),
	"ribbon":Vector2(2.8,.7),"sailor":Vector2(2.0,2.4),"rider":Vector2(2.5,2.1)}
# A passing glance is shorter than the gaze at a prop in the studio.
# Horizontal/vertical iris offset, brow height and difference between
# left and right brow, all in mm. Keep a little asymmetry at rest.
const GLANCES:={
	"gatherer":Vector4(1.7,-1.,-.7,-1.8), "porter":Vector4(-1.9,1.4,-1.7,2.4),
	"seller":Vector4(-2.2,1.2,.3,-1.8), "driver":Vector4(-.9,2.3,-1.,-2.7),
	"mill":Vector4(2.4,-1.7,.3,1.9), "jam":Vector4(1.4,1.9,.7,-1.2),
	"kettle":Vector4(-1.2,1.4,-1.5,1.8), "perfume":Vector4(3.2,1.6,.6,-1.9),
	"post":Vector4(1.7,1.9,-1.7,2.7), "chef":Vector4(-1.,1.4,-3.4,-1.9),
	"tiara":Vector4(2.2,2.6,.7,-1.3), "beret":Vector4(1.8,1.7,-1.,1.4),
	"gardener":Vector4(2.5,2.7,1.2,2.), "rain":Vector4(2.3,1.9,.2,1.7),
	"scholar":Vector4(-1.7,1.3,-1.8,-2.7), "child":Vector4(1.3,3.8,1.4,-1.1),
	"ribbon":Vector4(1.8,1.5,-1.1,1.3), "sailor":Vector4(-1.1,2.1,-3.5,-1.6),
	"rider":Vector4(2.1,1.9,-.7,2.3), "collector":Vector4(-1.6,1.6,-2.4,-1.2)}
static var materials:Dictionary={}

static func material(role:String,v:int)->ShaderMaterial:
	var key:String=GUEST[v] if role=="customer" else role
	if not materials.has(key):
		var m:=Cloth.material(1).duplicate() as ShaderMaterial
		var data:Array=SCULPTS[key]
		var skin:=Cloth.skin_color(role,v)
		m.set_shader_parameter("gardener",false)
		m.set_shader_parameter("cast_face",true)
		m.set_shader_parameter("complexion",Vector3(skin.r/.996,skin.g/.702,skin.b/.525))
		m.set_shader_parameter("eye_tone",Color(data[3]))
		m.set_shader_parameter("brow_tone",Color(data[4]))
		materials[key]=m
	return materials[key]

static func build(a,role:String,v:int,mood:String,blink:bool)->void:
	var name:String=GUEST[v] if role=="customer" else role
	var skin:=Cloth.skin_color(role,v)
	var hair:=Cloth.hair_color(role,v)
	if name=="driver":hair=Color("#dac5b6")
	if name=="beret":hair=Color("#cdb5a8")
	if name=="scholar":hair=Color("#69514a")
	var male:=name in ["post","chef","gardener","scholar","sailor","collector","porter","driver","kettle"]
	var data:Array=SCULPTS[name]
	var skull:Vector4=data[0]
	var eyes:Vector4=data[1]
	var smile:Vector4=data[2]
	var portrait:=mood=="portrait"
	var greeting:=mood=="welcome"
	var glance:Vector4=GLANCES.get(name,Vector4.ZERO)
	var beaming:=mood=="joy" or ((portrait or greeting) and name not in ["driver","collector","scholar"])
	var closed:=blink or (portrait and name in ["chef","collector"])
	Head.face(a,"joy" if beaming else ("smile" if portrait or greeting else mood),closed,false,not closed)
	# The live greeting uses the same recessed mouth and dental arch
	# as the studio pose but the jaw is less open and the eyes still blink.
	if greeting:
		smile.y=lerpf(.42,smile.y,.58)
		smile.x=lerpf(.91,smile.x,.79)
	elif mood=="joy":
		# Keep individual asymmetry, even when the jaw opens further
		# than the greeting. Raise the cheeks with the corners.
		smile.y=lerpf(1.,smile.y,.34)+.046
		smile.x=lerpf(1.,smile.x,.78)
	var surface_end:int=a.verts.size()
	var gaze:Vector2=LOOK.get(name,Vector2.ZERO) if portrait else Vector2(glance.x,glance.y)
	if closed:gaze=Vector2.ZERO
	var tint:=Vector3(skin.r,skin.g/.702,skin.b/.525)
	var bronze:=name in ["gardener","seller"]
	var rosy:=name in ["driver","beret","jam","chef","collector","kettle","sailor"]
	var nose:Vector2=NOSE.get(name,Vector2(21.,.0))*.001
	# Paint the upper lid independently of the brow. The latter is a
	# tapered three-dimensional arc which follows the forehead in profile.
	for i in surface_end:
		var p:Vector3=a.verts[i]
		var ax:=absf(p.x)
		var fill:Vector2=a.dye[i]
		var c:Color=a.colors[i]
		if p.z>.04 and fill.x>.0 and p.y>.105:
			var pad:=smoothstep(.107,.12,p.y)*(1.-smoothstep(.18,.214,p.y))
			var tx:float=(p.x-.057*signf(p.x))*(1./eyes.x-1.)
			var ty:float=(.149-p.y)*(1./eyes.y-1.)+eyes.z*.001*(ax-.057)/.03
			# Keep the corners of the eyelids fixed when looking aside.
			var focus:=Vector2((ax-.053)/(.035*eyes.x),(p.y-.149)/(.029*eyes.y))
			var amount:=.001*(1.-smoothstep(.50,1.05,focus.length()))
			var shift:=Vector2(tx-amount*gaze.x,ty+amount*gaze.y).rotated(.117)*438.*pad
			a.atlas[i]+=shift/Vector2(1536.,1024.)
			if male:a.dye[i].x*=1.-smoothstep(.057+.021*eyes.x,.057+.032*eyes.x,ax)
			if closed:
				var patch:=Vector2((ax-.057)/.048,(p.y-.153)/.029)
				a.dye[i].x*=smoothstep(.92,1.27,patch.length())
			a.dye[i].x*=1.-smoothstep(.149+.022*eyes.y,.149+.039*eyes.y,p.y)
		# Let the skin at each temple and cheek take its own pigment.
		# Under the eye, feather the almond shape into the cheek instead
		# of carrying the texture all the way down to the edge of the lip.
		if fill.x>.0:
			var eye_area:=Vector2((ax-.056)/(.041*eyes.x),(p.y-.15)/(.033*eyes.y))
			var eye_mask:=1.-smoothstep(.70,1.13,eye_area.length())
			var midface:=(1.-smoothstep(.004,.043,ax))*smoothstep(.085,.102,p.y)
			var coverage:=.03 if bronze else .37
			a.dye[i].x*=maxf(eye_mask,maxf(coverage,midface*(.21 if bronze else .74)))
		# Large, sculpted noses need their own nostril line, rather than a
		# second pair of nostrils baked into the original tiny button nose.
		var nose_weight:=smoothstep(.0,7.,skull.w)*(1.-smoothstep(.017,.041,ax))*(1.-smoothstep(.111,.133,p.y))
		if nose_weight>.0 and fill.x>.0:
			var nose_uv:=Vector2(832.,189.35)+Vector2(p.x,.103-p.y).rotated(.117)*389.
			a.atlas[i]=a.atlas[i].lerp(nose_uv/Vector2(1536.,1024.),nose_weight)
			a.dye[i].x*=1.-.28*nose_weight
		if c.r<.24 and fill.y<=1.:
			if p.y>.20 or p.z<.02:c=hair.darkened(.24)
		else:
			var weight:=.64 if fill.y>1. else 1.
			# White teeth retain the same enamel under different complexions.
			if absf(fill.y-1.72)<.001:weight=.0
			c=c.lerp(Color(c.r*tint.x,c.g*tint.y,c.b*tint.z),weight)
			if name=="porter" and p.z>.0 and fill.y<=1.:
				# Keep the shave line below the corners of the grin and
				# graduate it into the dark sideburns at the ear.
				var line:=.027+.067*smoothstep(.02,.114,ax)
				var grain:=.78+.115*sin(1204.*p.x+507.*p.y)*cos(1722.*p.y)
				var stubble:float=(1.-smoothstep(line-.012,line+.023,p.y))*grain
				c=c.lerp(Color("#61352b"),stubble)
			if fill.y<=1. and p.z>.04 and p.y<.166:
				var cheek:=exp(-Vector2((ax-.073)/.036,(p.y-.106)/.025).length_squared())
				var tip:=exp(-Vector2(ax/nose.x,(p.y-.105-nose.y)/.016).length_squared())
				var gleam:=exp(-Vector2((p.x+.009)/.012,(p.y-.112-nose.y)/.007).length_squared())
				var blush:=.26 if rosy else (.152 if male else .133)
				var amount:=blush*(cheek+1.37*tip)
				a.dye[i].x*=1.-1.32*amount
				c=c.lerp(Color("#f97553"),amount)
				c=c.lerp(Color("#ffe7c0"),.29*gleam)
				if nose_weight>.0:
					var nostril:=exp(-Vector2((ax-.013)/.007,(p.y-.094)/.0048).length_squared())
					c=c.lerp(skin.darkened(.175),nose_weight*nostril)
		a.colors[i]=c
	var brow:=Color(data[4])
	var laughing:=portrait or mood=="joy"
	for side in [-1.,1.]:
		var s:float=side
		var start:=.023 if male else .026
		var end:=.089 if male else .084
		var radius:=eyes.w*(.00096 if male else .00110)
		var base:=.1875 if male else .1935
		var arch:=.012 if name in ["seller","jam","gardener","chef","rain","rider","child","ribbon"] else .009
		if laughing:base+=.001*(glance.z*.56+s*glance.w)+(.002 if s<0. else .005)
		elif mood!="sad":base+=.001*(glance.z+s*glance.w)+(.002 if greeting else .0)
		if name=="porter":base-=.006
		if name in ["mill","seller","tiara"]:base-=.007
		var path:=[]
		var radii:=[]
		for k in 9:
			var u:=k/8.
			var x:=s*lerpf(start,end,u)
			var y:=base+arch*sin(PI*u)-.005*u*u+(.008 if mood=="sad" else -.004)*(1.-u)
			if name in ["porter","post","kettle"]:y+=.004*u
			if name in ["driver","collector"]:y+=.001*cos(PI*u*3.)
			# Join the tapered ends to the skin when viewed in profile.
			var relief:=.0016-.0032*pow(absf(2.*u-1.),3.)
			path.append(Vector3(x,y,Head.surface(x,y)+relief))
			# Taper the ends into the brow instead of stopping at a
			# squared cut across the inner third of the forehead.
			radii.append(radius*sqrt(1.001-pow((u-.35)/.65,2.))*smoothstep(-.029,.247,u))
		stroke(a,path,radii,brow,6)
		if not male and not closed:
			var lash_start:int=a.verts.size()
			for k in 2:
				var x:float=s*(.057+(.024-.0038*k)*eyes.x)
				var y:float=.15+(.005+.004*k)*eyes.y+eyes.z*.00068
				var p:=Vector3(x,y,Head.surface(x,y)+.002)
				# The two tips sweep away from a shared lid line.
				var root:=p-Vector3(.001*s,.002,.001)
				var mid:=p+Vector3(.0056*s,.0033,.0011)
				var tip:=p+Vector3((.012-.002*k)*s,.009+.003*k,.0004)
				stroke(a,[root,mid,tip],[.00255,.00182,.00014],Color("#351b1b"),4)
			a.set_meta(&"lash_left" if s<0. else &"lash_right",Vector2i(lash_start,a.verts.size()))
		if name in ["driver","collector","beret","scholar","jam","sailor"]:
			creases(a,s,skin,name in ["driver","collector"])
	if not closed:
		Head.cornea(a,eyes,gaze,male)
	var marks_end:int=a.verts.size()
	sculpt(a,surface_end,marks_end,skull,smile,name,portrait,beaming,closed,mood=="smile" or greeting,mood=="joy")
	Hair.build(a,role,v,hair)
	if name in ["kettle","scholar","sailor"]:
		beard(a,hair,name)
	if name in ["driver","kettle","chef","scholar","sailor","collector"]:
		moustache(a,hair,name,laughing or greeting)
	if name in ["perfume","beret","scholar"]:
		glasses(a,name)
	if name in ["seller","perfume","mill","tiara","beret","rain","ribbon","rider"]:
		for side in [-1,1]:
			var p:=Vector3((.118 if name=="beret" else .113)*side,.089,.059)
			if name in ["seller","ribbon"]:
				ring(a,p-Vector3.UP*.012,.013,.017,.0026,GOLD,14)
			else:a.shape("petal",p,Vector3(.018,.019,.018),Color("#fff4d8") if name=="beret" else GOLD)

# Tiny converging lines leave the lower lid in the direction of the cheek.
static func creases(a,s:float,skin:Color,deep:bool)->void:
	var ink:=skin.lerp(Color("#8c3a21"),.24 if deep else .171)
	for j in (3 if deep else 2):
		var path:=[]
		for k in 5:
			var t:=k*.25
			var x:=s*(.074+.024*t+.001*j)
			var y:=.135+.003*t+.003*j+.004*t*(j-1.)-.002*sin(PI*t)
			path.append(Vector3(x,y,Head.surface(x,y)+.00195))
		stroke(a,path,[.0001,.00058,.00067,.00056,.0001],ink,4,false,true)

# Sculpt intact tissue, including the continuous rings inside the mouth.
# Only the outer jaw expands on a broad face. The lips keep their own scale.
static func sculpt(a,surface_end:int,marks_end:int,skull:Vector4,smile:Vector4,name:String,portrait:bool,beaming:bool,closed:bool,smiling:bool,joy:bool)->void:
	var at_rest:=smiling and not beaming
	var horizontal:=smile.x if portrait or beaming else lerpf(1.,smile.x,.85 if at_rest else .57)
	var lift:=.00183*smile.y if at_rest else .0
	var tilt:=.00039*smile.z-.00073 if at_rest else .0
	var nose:Vector2=NOSE.get(name,Vector2(21.,.0))*.001
	var tip_rise:=.103+nose.y
	var tip_weight:=smoothstep(.0,11.,skull.w)
	for i in marks_end:
		var p:Vector3=a.verts[i]
		var n:Vector3=a.normals[i]
		var ax:=absf(p.x)
		var y:=p.y
		var x:=p.x
		var front:=smoothstep(.025,.092,p.z)
		var near:=1.-smoothstep(.059,.098,ax)
		var jaw:=1.-smoothstep(.014,.110,y)
		var cheek:=smoothstep(.026,.070,y)*(1.-smoothstep(.09,.17,y))
		var cheek_vol:=exp(-Vector2((ax-.073)/.037,(y-.101)/.029).length_squared())*front
		var tip:=exp(-Vector2(x/nose.x,(y-tip_rise)/.0225).length_squared())*front
		var bridge:=exp(-Vector2(x/.019,(y-.125)/.035).length_squared())*front
		var chin:=1.-smoothstep(.011,.056,y)
		var width:=1.+(skull.y-1.)*jaw+(skull.x-1.)*cheek
		# Ears sit on the side wall. Do not expand the ear itself.
		var ear:=smoothstep(.067,.097,ax)*(1.-smoothstep(.047,.094,p.z))*smoothstep(.058,.103,y)
		width=lerpf(width,1.+(skull.x-1.)*.39,ear)
		var lip:float=front*near*(1.-smoothstep(.074,.097,y))*smoothstep(.017,.041,y)
		var scale_x:=lerpf(width,horizontal,lip)
		p.x*=scale_x
		# Sculpt the alae and bridge without changing the front of the mouth.
		p.x+=x*tip*skull.w*.028
		p.y+=nose.y*tip
		p.z+=.001*front*(smile.w*cheek_vol+skull.w*(.918*tip+.32*bridge)+chin*skull.z*.36)
		p.z+=.004*tip*smoothstep(.0,.012,ax)*tip_weight
		n.x/=scale_x
		n.x+=.001*(skull.w*tip*x/(nose.x*nose.x)+smile.w*cheek_vol*(ax-.073)*signf(x)/.00112)
		n.y+=.001*(skull.w*tip*(y-tip_rise)/.00051+smile.w*cheek_vol*(y-.101)/.00092)
		var soft:=exp(-Vector2(ax/.029,(y-.095)/.022).length_squared())*front
		n.y*=1.-.46*soft
		# Softly turn the cheek beneath the smile. The silhouette keeps
		# the sitter's full cheek volume, but the specular lobe follows
		# the oval of the face rather than each closely spaced lip ring.
		if i<surface_end and a.dye[i].y<=1. and y<.148 and p.z>.04:
			var wash:=front*smoothstep(.038,.081,y)*(1.-smoothstep(.102,.144,y))
			var rim:=smoothstep(.014,.052,ax)
			var normal:=Vector3(p.x*.81,(y-.133)*.55,p.z+.022).normalized()
			n=n.normalized().lerp(normal,wash*(.24+.60*rim))
		p.y-=.001*skull.z*chin
		var fullness:=2.8 if joy else (1.9 if portrait or beaming else (1.45 if at_rest else .7))
		p.y+=.0015*cheek_vol*fullness
		if at_rest and lip>.0:
			# Carry the lip corners back and up into the cheek, moving the
			# folds and the surrounding tissue together. Keep the seam intact.
			var turn:=smoothstep(.007,.036,ax)
			var corner:=turn*lip
			p.y+=corner*(lift+tilt*signf(x))
			p.z-=.00135*corner
			var u:=clampf((ax-.007)/.029,0.,1.)
			n.x+=6.*u*(1.-u)*lip*signf(x)*(.00135*n.z-(lift+tilt*signf(x))*n.y)/.029
		if name=="child":
			p.y-=.008*smoothstep(.108,.14,y)*(1.-smoothstep(.185,.24,y))
		if beaming and p.z>.083 and ax<.069 and y<.089:
			var oral:bool=a.dye[i].y>1.
			var stretch:=1. if oral else lip
			p.y+=stretch*((y-.068)*(smile.y-1.)+.001*smile.z*x/.041)
			if absf(a.dye[i].y-1.72)<.001:
				var relief:=.069+.0073*pow(x/.0369,2.)-y
				var enamel:=1.28 if name in ["porter","kettle","sailor","jam","gardener"] else 1.11
				if not portrait:enamel*=.89
				p.y-=clampf(relief,.0,.0066)*(enamel-smile.y)
				a.colors[i]=a.colors[i].lightened(.116)
			if absf(a.dye[i].y-1.92)<.001:
				a.colors[i]=a.colors[i].lightened(.13)
		if closed and i<surface_end and a.dye[i].y>.60 and a.dye[i].y<.62 and y>.131 and y<.169 and ax<.094 and p.z>.083:
			# A closed laughing lid arches up. A blink relaxes down.
			if name=="collector" and portrait:
				p.y+=.017*(1.-pow((ax-.057)/.031,2.))
		a.verts[i]=p
		a.normals[i]=n.normalized()

static func stroke(a,path:Array,radii:Array,col:Color,steps:int,hairy:=false,flush:=false)->void:
	var start:int=a.verts.size()
	for i in path.size():
		var dir:Vector3=(path[mini(path.size()-1,i+1)]-path[maxi(0,i-1)]).normalized()
		var up:=Vector3.BACK.slide(dir).normalized()
		if up.length_squared()<.2:up=Vector3.UP.slide(dir).normalized()
		var across:=up.cross(dir)
		for j in steps:
			var t:=TAU*j/steps
			var n:=cos(t)*up+sin(t)*across
			a.verts.append(path[i]+n*radii[i])
			# The fine lines lie along the skin, unlike a raised wire
			# rim. Use the cheek normal to keep the fine tips continuous.
			a.normals.append(Vector3(path[i].x*5.7,.0,.93).normalized() if flush else n)
			var ink:=col if flush else col.darkened(.15-.12*n.y)
			if hairy:
				var gloss:=pow(maxf(.0,n.dot(Vector3(-.2,.56,.804))),5.)
				var ripple:=.55+.45*cos(path[i].x*86.+sin(t)*1.4)
				ink=ink.lightened(.21*gloss*ripple)
			elif col==GOLD or col==DARK:
				var light:=pow(maxf(.0,n.dot(Vector3(-.52,.62,.58))),4.)
				ink=ink.lerp(Color("#ffedb9"),light*(.64 if col==GOLD else .42))
			a.colors.append(ink)
			a.paint(a.verts.size()-1,Vector2.ZERO,0.,-1.23-.54*sin(t) if hairy else .39)
		if i:Head.join(a,start+(i-1)*steps,steps)

static func ring(a,c:Vector3,w:float,h:float,wire:float,col:Color,steps:int,square:=.0)->void:
	var path:=[]
	var radii:=[]
	for i in steps+1:
		var t:=TAU*i/steps
		var radius:=1.+square*pow(sin(2.*t),2.)
		var p:=c+Vector3(w*cos(t),h*sin(t),0)*radius
		if w>.025:p.z-=.026*pow(p.x/.105,2.)
		path.append(p)
		radii.append(wire*(1.+.117*sin(t)))
	stroke(a,path,radii,col,5)

static func glasses(a,kind:String)->void:
	var col:=GOLD if kind=="perfume" else DARK
	var frame:Vector3={
		"perfume":Vector3(.046,.039,.0026),"scholar":Vector3(.046,.038,.0039),
		"beret":Vector3(.045,.044,.0027)}[kind]
	for s in [-1.,1.]:
		ring(a,Vector3(s*.056,.148,.154),frame.x,frame.y,frame.z,col,23,.091 if kind=="scholar" else .0)
		stroke(a,[Vector3(s*.10,.151,.131),Vector3(s*.125,.15,.092),Vector3(s*.129,.141,.029)],[frame.z*1.14,frame.z,frame.z*.76],col,5)
	stroke(a,[Vector3(-.011,.146,.153),Vector3(0,.154,.157),Vector3(.011,.146,.153)],[.003,.003,.003],col,6)

static func moustache(a,hair:Color,name:String,laughing:bool)->void:
	var size:Vector3={
		"driver":Vector3(1.61,1.73,1.67),"collector":Vector3(1.43,1.89,1.68),
		"scholar":Vector3(1.13,1.03,.86),"chef":Vector3(1.56,1.96,2.07),
		"sailor":Vector3(1.44,1.58,1.16),"kettle":Vector3(1.24,1.37,.94)}[name]
	for side in [-1.,1.]:
		var s:float=side
		var path:=[]
		var radii:=[]
		for row in [[.0,.086,.153,.006],[.007,.089,.154,.009],[.016,.090,.151,.011],
				[.026,.089,.146,.0115],[.036,.086,.141,.010],[.045,.085,.138,.0088],
				[.054,.086,.137,.007],[.061,.090,.135,.005],[.065,.095,.134,.0035],
				[.066,.100,.133,.002],[.062,.104,.131,.0003]]:
			var x:float=s*row[0]*size.x
			var t:=absf(x)/.1
			var y:float=.086+(row[1]-.086)*size.z+(.004 if laughing else .001)
			y+=.003*sin(4.5*t)*s*t
			# Bury the roots under the nose bridge. The paired halves
			# overlap in depth and meet without a vertical cut.
			var z:float=row[2]-.012*t*t+.009*(size.x-1.)
			z-=.011*(1.-smoothstep(.0,.018,absf(x)))
			if row[0]==.0:x=-.0028*s
			# Narrow the shallow cleft under the philtrum.
			x-=s*.0024*(1.-smoothstep(.0,.018,absf(x)))
			path.append(Vector3(x,y,z))
			radii.append(row[3]*size.y)
		var colour:=hair.lightened(.11 if name in ["driver","collector"] else .04)
		stroke(a,path,radii,colour,8 if name=="scholar" else 10,true)

static func beard(a,hair:Color,name:String)->void:
	var base:int=a.verts.size()
	var short:=name=="scholar"
	var sailor:=name=="sailor"
	var count:=24 if short else (48 if sailor else 36)
	# Lower lip, rounded chin, sideburns and the upper cut of the beard
	# all share an arc. Turn both edges back into the skin.
	for row in 7:
		for i in count:
			var t:=2.*i/(count-1)-1.
			var angle:=t*1.563
			var w:=absf(t)
			var line:=.036+.091*pow(w,1.58)+.002*cos(14.*angle)
			var bottom:=(-.016 if short else (-.052 if sailor else -.025))+.063*w*w
			# Tuck the return behind the jaw at each ear so an oblique
			# view never reveals the flat end of the beard surface.
			var end:=smoothstep(.846,1.,w)
			bottom+=end*(.045 if sailor else .021)
			var h:float=[.0,.03,.19,.53,.81,1.,1.02][row]
			var width:float=[.048,.079,.095,.106,.114,.112,.096][row]
			var depth:float=[.02,.083,.101,.112,.119,.118,.096][row]
			var swell:=sin(h*PI)*(.014 if short else (.045 if sailor else .025))
			var strand:=.5+.5*cos(angle*26.+h+.43*sin(9.*angle-1.6*h))
			swell+=.003*strand
			if sailor:
				var wave:=cos(16.*angle+1.4*h)
				swell+=.007*(1.-h)+.004*wave
				bottom+=.005*wave-.006*w
				line+=.011*smoothstep(.15,.55,w)-.033*smoothstep(.72,1.,w)
			var p:=Vector3(sin(angle)*(width+swell),lerpf(bottom,line,h),.014+cos(angle)*(depth+swell))
			p.x*=1.-.33*end
			p.z+=.003*end
			var wave_dir:=angle+.116*sin(26.*angle+h)
			var n:=Vector3(sin(wave_dir),h*1.5-.91,cos(wave_dir)).normalized()
			if row==0:n=Vector3.DOWN
			a.verts.append(p)
			a.normals.append(n)
			var gloss:=.03+.11*strand+.044*maxf(.0,sin(11.*angle+h*4.))
			if short:gloss+=.16*smoothstep(.38,.84,w)
			a.colors.append(hair.lightened(gloss).darkened(.14*(1.-h)))
			a.paint(a.verts.size()-1,Vector2.ZERO,0.,-.78-.72*w-.064*strand)
			if i and row:
				var q:=base+row*count+i
				a.indices.append_array(PackedInt32Array([q-count-1,q-1,q-count,q-count,q-1,q]))
