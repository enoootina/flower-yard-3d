extends RefCounted
## Hair is modelled in the same head space as the gardener. The centre
## paths are in millimetres. Their fourth coordinate is the lock radius.
## UV2.y drives the strand shader, independent of the costume atlas.

const LINING:=[
	[22,4,5,-58],[42,70,69,-55],[87,119,107,-39],
	[122,131,131,-26],[158,136,137,-22],[200,137,142,-18],
	[235,131,139,-13],[267,115,128,-10],[289,97,111,-6],
	[309,75,84,-3],[323,48,55,0],[330,21,28,0],[332,.1,.1,0]]
const ROSE:=Color("#c62551")
const CREAM:=Color("#ffcc7b")

static func connect_rows(a,base:int,n:int)->void:
	for k in n:
		var b:=base+k
		var c:=base+(k+1)%n
		a.indices.append_array(PackedInt32Array([b,c,b+n,b+n,c,c+n]))

static func add(a,v:Vector3,n:Vector3,col:Color,ink:float)->void:
	a.verts.append(v*.001)
	a.normals.append(n.normalized())
	a.colors.append(col)
	a.paint(a.verts.size()-1,Vector2.ZERO,0.,ink)

# The back rolls in at the neckline. The base disappears into the
# temple behind the ears and rejoins the scalp above the eyebrows.
static func shell(a,hair:Color,short:bool,sides:int)->void:
	var first:int=a.verts.size()
	for j in LINING.size():
		var r:Array=LINING[j]
		for k in sides:
			var phi:=TAU*k/sides
			var x:=cos(phi)
			var z:=sin(phi)
			var face:=smoothstep(.0,.85,z)
			var y:float=r[0]
			var taper:=1.-smoothstep(135.,300.,y)
			var roll:=.5+.5*sin(13.*phi+.017*y)
			var back:=1.-smoothstep(-.8,.4,z)
			var p:=Vector3(x*r[1],y,z*r[2]+r[3])
			var fringe:=smoothstep(105.+72.*face,185.+61.*face,y)
			p.z-=maxf(0.,z)*(1.-fringe)*minf(r[2]*.74,89.+17.*face)
			p.z+=maxf(0.,z)*fringe*20.*(1.-smoothstep(267.,331.,y))
			p.x+=x*12.*smoothstep(130.,201.,y)*(1.-smoothstep(245.,305.,y))
			p.y+=face*taper*12.*smoothstep(24.,84.,y)
			if short:
				p.y+=taper*23.
				p.z+=back*9.*taper
			p+=Vector3(x,0,z)*roll*2.
			var c:=hair.darkened(.24-.17*roll).lightened(.041*roll)
			add(a,p,Vector3(x,0,z),c,-1.23+.46*sin(6.*phi+.015*y))
		if j:connect_rows(a,first+(j-1)*sides,sides)
	for j in LINING.size():
		var at:=first+j*sides
		for k in sides:
			var around:Vector3=a.verts[at+(k+1)%sides]-a.verts[at+(k+sides-1)%sides]
			var up:Vector3=a.verts[at+k+(sides if j+1<LINING.size() else 0)]-a.verts[at+k-(sides if j else 0)]
			a.normals[at+k]=up.cross(around).normalized()

# Parallel transport keeps a curl's highlight continuous even at the
# reversal of a hook. The two tips narrow into the adjoining locks.
static func lock(a,hair:Color,controls:Array,steps:int,depth:=.82,n:=7,axis:=Vector3.BACK,cloth:=false)->void:
	var path:=PackedVector3Array()
	var widths:=PackedFloat32Array()
	# Average the adjoining tangents along the curved path. Short
	# corners on a curl need the same attention as its longer sections.
	for i in steps:
		var t:=float(i)*(controls.size()-1)/(steps-1)
		var j:=mini(floori(t),controls.size()-2)
		var v:Vector4=controls[j].cubic_interpolate(controls[j+1],controls[maxi(0,j-1)],controls[mini(j+2,controls.size()-1)],t-j)
		path.append(Vector3(v.x,v.y,v.z))
		widths.append(maxf(.22,v.w))
	if not cloth:
		var spine:=path.duplicate()
		for j in range(1,steps-1):
			var before:=spine[j-1]-spine[j]
			var after:=spine[j+1]-spine[j]
			var radius:=widths[j]
			var fold:=maxf(.0,1.+before.normalized().dot(after.normalized()))
			var blend:=minf(.255,.092+.135*fold)
			path[j]+=((before+after)*blend).limit_length(.204*radius)
			# Allow the outer curve to keep its breadth while smoothing
			# small notches in the profile near the root of a lock.
			widths[j]=lerpf(radius,(widths[j-1]+widths[j+1])*.5,.16)
	var first:int=a.verts.size()
	var across:=Vector3.ZERO
	var last:=Vector3.ZERO
	# Keep auburn, espresso and silver waves distinct in the sun. The
	# glint follows each curl, including braids and the underside of a bun.
	var silver:=smoothstep(.38,.72,hair.g)
	var amber:=Color("#e99551").lerp(Color("#fff2db"),silver)
	var glint:=hair.lerp(amber,.69)
	var root:=hair.darkened(.29-.123*silver)
	var phase:=path[0].x*.016+path[0].z*.034+path[0].y*.017
	for j in steps:
		var t:=float(j)/(steps-1)
		var fwd:=path[mini(j+1,steps-1)]-path[j]
		var rear:=path[j]-path[maxi(j-1,0)]
		var tangent:=(fwd.normalized()+rear.normalized()).normalized()
		if tangent.length_squared()<.2:tangent=fwd.normalized()
		if j==0:
			across=tangent.cross(axis).normalized()
			if across.length_squared()<.2:across=tangent.cross(Vector3.UP).normalized()
		else:across=(Quaternion(last,tangent)*across).normalized()
		last=tangent
		var front:=across.cross(tangent)
		var end:=smoothstep(.72,1.,t)
		var slope:=(widths[maxi(j-1,0)]-widths[mini(j+1,steps-1)])/maxf(.1,path[mini(j+1,steps-1)].distance_to(path[maxi(j-1,0)]))
		var roll:=.19*sin(t*4.3+phase)
		var lift:=.5+.5*cos(t*7.9+phase)
		var roll_axis:=.12*sin(phase+t*5.2)
		for k in n:
			var phi:=TAU*k/n
			var x:=cos(phi)
			var z:=sin(phi)
			var point:=path[j]+widths[j]*(x*across+z*front*depth)
			var normal:=x*across+z*front/depth+tangent*clampf(slope,-1.02,1.02)
			if cloth:
				var light:=.09+.13*x+.16*normal.y
				add(a,point,normal,hair.lerp(glint,clampf(light,.0,.41)).darkened(.12*(1.-z)),.17)
				continue
			# Flatten the inner edge of the lock and curl the lit edge
			# outward. A second, narrower ridge follows the main roll.
			var ridge:=sin(2.*phi+roll_axis*4.1)
			var weight:=smoothstep(.0,.21,t)*(1.-.56*end)
			point+=across*widths[j]*(.106*z*lift+.043*ridge)*weight
			point+=front*widths[j]*(.068*x*lift+.078*z*ridge)*weight
			var flow:=Vector3(point.x,(point.y-175.)*.78,point.z).normalized()
			normal=normal.normalized().lerp(flow,.32 if n<7 else .238)
			normal-=across*(.11*z+.036)*ridge*weight
			# Vary the width of the ridge across the bend. Taper both
			# ends into the adjacent wave instead of leaving a cut tube.
			var edge:=smoothstep(-.89,.75,z+.34*x)
			var falloff:=smoothstep(.0,.19,t)*(1.-.72*end)
			var shine:=pow(absf(sin(t*6.58+phase+.36*x+roll)),5.3)
			var fold:=.5+.5*sin(phi*2.+roll*4.1)
			var streak:=pow(maxf(.0,cos(phi+.72+roll*2.7)),6.)
			var light:=(.051+.143*fold+.50*shine+.14*streak+.09*normal.y)*falloff*edge
			var col:=root.lerp(hair,edge*.76+falloff*.24).lerp(glint,clampf(light,.0,.59))
			var ink:=-1.2-.51*cos(phi+roll)-.047*sin(t*5.35)
			# Deepen creases without losing the silver in the shaded curls.
			var under:=1.-smoothstep(-.55,.62,flow.dot(normal))
			col=col.darkened((.12-.073*silver)*under)
			add(a,point,normal,col,ink)
		if j:connect_rows(a,first+(j-1)*n,n)
	# Seal the roots and tips. An open cut is visible at a grazing angle
	# whenever the neighbouring curl no longer covers the end.
	var tip:=first+(steps-1)*n
	for k in range(1,n-1):
		a.indices.append_array(PackedInt32Array([first,first+k+1,first+k,tip,tip+k,tip+k+1]))

# A swept part with a pair of overlapping ridges and tapered sideburns.
static func part(a,h:Color,d:float,short:bool,high:bool)->void:
	var bow:=12 if high else 0
	var edge:=13 if short else 0
	lock(a,h,[Vector4(42*d,284,72,5),Vector4(10*d,260+bow,120,40),Vector4(-52*d,233+bow,128,31),
		Vector4(-99*d,221+bow,111,25),Vector4(-134*d,196,74,20),Vector4(-126*d,148,19,1)],14)
	lock(a,h.lightened(.025),[Vector4(42*d,275,96,5),Vector4(8*d,250+bow,148,14),
		Vector4(-61*d,220+bow,145,13),Vector4(-113*d,211+bow,109,14),Vector4(-130*d,175,65,1)],11,.78,6)
	lock(a,h,[Vector4(25*d,276,66,8),Vector4(61*d,248+bow,123,30),
		Vector4(103*d,219+bow,106,26),Vector4(126*d,195,77,18),Vector4(129*d,157,24,2)],12,.96)
	for side in [-1,1]:
		var s:float=side
		lock(a,h.darkened(.04),[Vector4(67*s,263,74,19),Vector4(115*s,207,84,21),
			Vector4(111*s,166,73,14),Vector4(106*s,125+edge,66,1)],9,.8,6)
	if high:
		lock(a,h,[Vector4(44*d,270,57,9),Vector4(-19*d,313,79,44),Vector4(-84*d,297,84,41),
			Vector4(-115*d,252,95,25),Vector4(-106*d,230,101,2)],12,1.)

# Rounded waves along the cheek and occiput. The outer arc remains
# behind the ear, so three-quarter turns still expose the lobe.
static func bob(a,h:Color,bounce:float,neat:=false)->void:
	for j in 7:
		if neat and j in [1,3,5]:continue
		var angle:float=(float(j)-3.)*.45
		var dir:=Vector3(sin(angle),0,-cos(angle))
		var tangent:=Vector3(cos(angle),0,sin(angle))
		var phase:=sin(j*3.47)
		var lift:=bounce+phase*14.
		var path:=[]
		for row in [[267,89,0,20],[217,132,12,43],[149+lift*.47,146,-17,41],[89+lift,148,14,43],[47+lift,133,19,33],[39+lift,113,8,19],[58+lift,102,-8,1]]:
			var p:Vector3=dir*row[1]+tangent*(row[2]+10.*phase)
			path.append(Vector4(p.x,row[0],p.z-11.,row[3]))
		lock(a,h.lightened(.023+.021*phase),path,10 if neat else 11,.91,7,dir)
	for side in [-1.,1.]:
		var s:float=side
		lock(a,h,[Vector4(100*s,259,34,11),Vector4(138*s,184,39,30),Vector4(143*s,143,-8,31),
			Vector4(157*s,84+bounce*.76,9,30),Vector4(143*s,43+bounce*.73,16,26),Vector4(114*s,49+bounce*.71,3,17),
			Vector4(108*s,73+bounce*.7,-8,1)],14,.93)
		lock(a,h.lightened(.045),[Vector4(108*s,223,80,5),Vector4(144*s,173,43,16),Vector4(152*s,125,24,12),
			Vector4(168*s,87+bounce*.81,39,14),Vector4(152*s,55+bounce*.71,32,9),Vector4(136*s,52+bounce*.68,20,1)],10,.72,6)

# The outside plait swings away from the head, the inside one rolls
# forward over the shoulder. The final twist goes through the knot.
static func braid(a,h:Color,child:bool)->void:
	for side in [-1.,1.]:
		var s:float=side
		var scale:=1.217 if child else 1.25
		var length:=(120. if side<0. else 113.) if child else 177.
		var tip:=101.-length
		var width:=(267. if side<0. else 171.) if child else 150.
		var reach:=(-15. if side<0. else 105.) if child else 133.
		var root:=138. if child else 145.
		var swing:=-8. if child else -13.
		lock(a,h,[Vector4(87*s,215,-62,21),Vector4(134*s,133,-31,55),
			Vector4(root*s,99,13,43),Vector4((root+4.)*s,72,37,22),Vector4((root+4.)*s,62,52,1)],10)
		for j in 3:
			var path:=[]
			for i in 16:
				var t:=i/15.
				var theta:=t*TAU*1.67+TAU*j/3.
				var size:=scale*(1.-.4*t)
				var x:=lerpf(root,width,t)-swing*sin(t*PI)+sin(theta)*20.*size
				var z:=lerpf(20.,reach,smoothstep(.0 if child else .29,.87 if child else .97,t))+cos(theta*2.)*13.4*size
				path.append(Vector4(x*s,101.-length*t,z,18.5*size))
			lock(a,h.lightened(.036*j),path,23,.91,6)
		var ribbon:=Color("#e62737") if child else ROSE
		var spread:=1.34 if child else 1.03
		var x:=s*width
		var curl:=65 if child else 16
		lock(a,h,[Vector4(x,tip+10,reach,11),Vector4(x+s*curl*.36,tip-15,reach+2,29*scale),
			Vector4(x+s*curl*.96,tip-41*scale,reach+8,19*scale),Vector4(x+s*curl,tip-77*scale,reach+3,1)],8)
		for j in [-1,1]:
			lock(a,ribbon,[Vector4(x,tip,reach+15,6),Vector4(x+j*22*spread,tip+17-j*6,reach+24,18),
				Vector4(x+j*34*spread,tip+26-j*6,reach+14,16),Vector4(x+j*25*spread,tip+6,reach+4,10),
				Vector4(x,tip,reach+8,4)],8,.72,6,Vector3.BACK,true)
			lock(a,ribbon,[Vector4(x,tip,reach+13,5),Vector4(x+17*j,tip-11,reach+20,7),
				Vector4(x+31*j*spread,tip-30+j*7,reach+12,11)],5,.42,5,Vector3.BACK,true)
		lock(a,ribbon.lightened(.08),[Vector4(x,tip+12,reach+6,3),Vector4(x,tip,reach+7,27),
			Vector4(x,tip-11,reach+6,2)],5,1.,7,Vector3.BACK,true)

# Spiral clusters, either a cropped cap or the seller's loose ringlets.
static func curls(a,h:Color,loose:bool)->void:
	var count:=10 if loose else 9
	for i in count:
		var theta:=TAU*i/count
		var forward:=Vector3(sin(theta),0,-cos(theta))
		var tangent:=Vector3(cos(theta),0,sin(theta))
		var front:=smoothstep(.0,.88,forward.z)
		var mid:=lerpf(203. if loose else 265.,276.,front)
		var radius:=lerpf(167. if loose else 124.,94.,front)
		var size:=1.-front*.35
		var path:=[]
		for j in 9:
			var t:=j*.125
			var phi:=t*7.26+.73+.43*sin(theta*5.)
			var v:=forward*(radius+27.*sin(PI*t))+tangent*size*34.*cos(phi)
			var radius_scale:=smoothstep(-.038,.22,t)*(1.-.961*smoothstep(.76,1.,t))
			path.append(Vector4(v.x,mid+(36.*sin(phi)+18.*sin(2.4*i))*size,v.z,
				size*(41.-t*17.)*radius_scale))
		lock(a,h.lightened(.053*(.5+.5*cos(3.2*i))),path,10,.99,6,forward)
	if loose:
		for side in [-1,1]:
			var s:float=side
			# Keep the earring below an open curl over the temple.
			lock(a,h.lightened(.082),[Vector4(113*s,239,57,9),Vector4(135*s,210,90,25),
				Vector4(153*s,170,75,27),Vector4(130*s,143,65,21),
				Vector4(121*s,160,79,11),Vector4(131*s,166,73,1)],12,.96,7)
		for j in 7:
			var phi:=(j-3.)*.52
			var outward:=Vector3(sin(phi),0,-cos(phi))
			var swing:=maxf(.0,-sin(phi))
			var v:=outward*(166.+27.*swing)
			var d:=Vector3(cos(phi),0,sin(phi))*32.
			lock(a,h,[Vector4(v.x*.79,199,v.z*.79,29),Vector4(v.x+d.x,142,v.z+d.z,48),
				Vector4(v.x-d.x,93,v.z-d.z,47),Vector4(v.x,48.-17.*swing,v.z,43),
				Vector4(v.x+d.x,64,v.z+d.z,16),Vector4(v.x,83,v.z,2)],10,.99,7,outward)

static func tied(a,h:Color,pony:bool,rider:bool)->void:
	var length:=1. if pony else (.78 if rider else 1.04)
	var side:=-1.
	for j in 6:
		var theta:=TAU*j/6.
		var x:=cos(theta)
		var z:=sin(theta)
		var path:=[]
		for row in [[231,-117,21,34,32],[245,-149,69,55,42],[219,-185,103,54,46],
				[167,-192,112,53,43],[112,-175,101,44,37],[59,-175,127,33,26],[46,-194,136,18,9],[68,-201,134,7,1]]:
			var y:float=228.+(row[0]-228.)*length+10.*x
			var dx:float=row[2]*((1.33 if rider else 1.23) if pony else (1.13 if rider else .91))
			if not pony:
				if row[0]<168:y+=25.
				if not rider:y+=14.*sin(PI*row[0]/149.)-13.
			elif rider:y-=24.*(1.-smoothstep(66.,209.,row[0]))
			var fullness:=1. if pony else 1.16
			path.append(Vector4((dx+x*row[3]*fullness)*side,y,row[1]+z*row[3]*fullness,row[4]*fullness))
		lock(a,h.lightened(.016+.016*z),path,12,.91,7,Vector3(x*side,0,z))
	if pony:
		var dye:=Color("#699b81") if rider else Color("#d62d39")
		lock(a,dye,[Vector4(side*33,259,-143,32),Vector4(side*36,245,-150,58),Vector4(side*35,224,-155,36)],6,1.,9,Vector3.BACK,true)

# Soft curls over the ear on short cuts. A swept-back forelock leaves
# the brows open beneath visors, caps and felt hats.
static func brush(a,h:Color,d:float,full:bool,silver:bool)->void:
	for side in [-1,1]:
		var s:float=side
		lock(a,h,[Vector4(72*s,267,42,19),Vector4(111*s,221,69,32),Vector4(122*s,174,55,16),
			Vector4(106*s,140,61,6),Vector4(111*s,135,58,1)],10,.8,7)
		lock(a,h,[Vector4(114*s,249,51,14),Vector4(128*s,222,31,32),
			Vector4(142*s,184,-8,24),Vector4(138*s,153,-11,19),Vector4(118*s,168,-34,1)],10,.82,7)
	if silver:
		# A wide silver wave lies just below the cap. The tips tuck
		# above the ear and run back into the sideburns.
		lock(a,h,[Vector4(79*d,260.,80.,6.),Vector4(63*d,251.,122.,22.),
			Vector4(3*d,235.,143.,25.),Vector4(-58*d,230.,133.,23.),
			Vector4(-99*d,210.,111.,15.),Vector4(-119*d,197.,71.,1.)],18,.86,8)
		lock(a,h.lightened(.16),[Vector4(65*d,255.,100.,1.),Vector4(46*d,244.,140.,11.),
			Vector4(-12*d,225.,156.,10.),Vector4(-75*d,219.,133.,7.),Vector4(-96*d,212.,106.,1.)],12,.74,6)
		lock(a,h,[Vector4(42*d,262.,94.,6.),Vector4(81*d,229.,114.,23.),
			Vector4(106*d,210.,98.,21.),Vector4(121*d,190.,78.,8.),Vector4(124*d,181.,47.,1.)],12,.96)
		return
	for j in 4:
		var x:=float(j)*40.-61.
		var puff:=9. if full else -7.
		var y:=puff-absf(x)*.13+sin(2.1*j)*6.
		var z:=absf(x)*.26
		lock(a,h.lightened(.031*(j%2)),[Vector4((x+13.)*d,268.+y,61.-z,8),
			Vector4((x+27.)*d,259+y,117.-z,27),Vector4((x+8.)*d,248+y,141.-z,29),
			Vector4((x-25.)*d,245.+y,141.-z,21),Vector4((x-50.)*d,224.+y,119.-z,3)],11,.94,7)
	if full:
		lock(a,h,[Vector4(84*d,248,52,16),Vector4(91*d,247,88,37),Vector4(57*d,278,122,36),
			Vector4(20*d,279,138,26),Vector4(9*d,243,142,15),Vector4(26*d,232,121,1)],14,.86,7)

# The direction of the part, height of the forelock and roll above the
# temple are separate controls. Tuck both ends back into the existing bob.
static func sweep(a,h:Color,sign_side:float,kind:String)->void:
	var wave:Vector3={
		"tiara":Vector3(10.,19.,8.), "ribbon":Vector3(15.,23.,13.),
		"rider":Vector3(7.,10.,7.), "rain":Vector3(5.,17.,5.)
	}.get(kind,Vector3.ZERO)
	for side in [-1.,1.]:
		var s:float=side
		var length:=1. if side==sign_side else .74
		for j in 3:
			var rise:=j*21.
			var drift:=(1.-length)*89.
			var crest:=wave.x*(1.-.24*j)
			var curl:=wave.y*(1. if length==1. else -.51)
			var edge:=wave.z*(1.-.31*j)
			lock(a,h.lightened(.022*j),[Vector4((23.-wave.y)*sign_side,260.+rise*.35+crest,80,11),
				Vector4((32.-curl*.55)*s,248.+rise+crest,134.-rise*.25+edge,39.-2.*j),
				Vector4((83.-rise*.31+curl*.24)*s,238.+rise-drift*.53-crest*.37,130.-rise*.32+edge,26.+3.*j),
				Vector4((123.+curl*.34)*s,208.+rise*.78-drift*.39+curl*.51,96.-rise*.35,21.+3.*j),
				Vector4(137*s,203.-17.*length+rise,28.+rise*.23,25.),
				Vector4(110*s,249.+rise*.46,-45.,3)],13,.89)
		lock(a,h,[Vector4(100*s,259,21,6),Vector4(128*s,189,29,25),Vector4(116*s,162,69,16),
			Vector4(104*s,125,66,8),Vector4(110*s,136,48,1)],11,.94)

# A strand spiralling back to its root. Keep the centre of each curl
# distinct from the roll it emerges from, including along the hairline.
static func coil(a,h:Color,at:Vector3,s:float,r:float,w:float,phase:float,turn:=1.,steps:=11)->void:
	var path:=[]
	for i in 8:
		var t:=i/7.
		var phi:=phase+t*turn*7.37
		var rr:=r*(1.-.83*pow(t,1.38))
		var roll:=.078*sin(phase*4.+at.z*.071)
		var p:=at+Vector3(s*rr*cos(phi)*(1.+roll),rr*sin(phi)*(1.-roll),.40*r*sin(PI*t)+t*r*1.03)
		var width:=w*clampf(1.025*(1.-pow(t,2.6)),.076,1.)
		path.append(Vector4(p.x,p.y,p.z,width))
	var first:int=a.verts.size()
	lock(a,h,path,steps,.89,6,Vector3.BACK)
	# The inner wall sits in shadow. Keep rim lighting on the outer roll.
	for i in range(first,a.verts.size()):
		var d:Vector3=a.verts[i]*1000.-at
		var occlusion:=1.-smoothstep(.42,.94,Vector2(d.x,d.y).length()/r)
		var normal:Vector3=a.normals[i]
		a.normals[i]=normal.lerp(Vector3.BACK,.81*occlusion).normalized()
		a.colors[i]=a.colors[i].darkened((.12 if h.r>.64 else .39)*occlusion)
	# Recess the hair at the centre of the spiral, closing the sightline
	# through freestanding curls even when the head turns.
	var core:int=a.verts.size()
	var base:=at+Vector3.BACK*(r*.54)
	var dark:=h.darkened(.145 if h.r>.64 else .36)
	add(a,base+Vector3.BACK*(r*.34),Vector3.BACK,dark,-1.23)
	add(a,base-Vector3.BACK*(r*1.02),Vector3.FORWARD,dark,-1.23)
	for j in 6:
		var theta:=j*TAU/6.
		var v:=Vector3(cos(theta),sin(theta),0.)
		add(a,base+v*r*.85,Vector3.BACK+v*.45,dark,-1.23)
	for j in 6:
		var p:=core+2+j
		var q:=core+2+(j+1)%6
		a.indices.append_array(PackedInt32Array([core,q,p,core+1,p,q]))

static func temple(a,h:Color,s:float,height:float,length:float,reach:float)->void:
	lock(a,h.lightened(.041),[
		Vector4(69*s,height+20,77,1),Vector4(104*s,height+3,105,14),
		Vector4(112*s,height-length*.28,94,12),Vector4(103*s,height-length*.56,92,7),
		Vector4(reach*s,height-length*.81,72,5),Vector4((reach-8.)*s,height-length,79,1)],12,.67,6)

# Thread a smaller lock between each pair of large waves. The lower
# curls are near the neck, leaving the space behind the earlobe open.
static func bustle(a,h:Color,s:float,lat:float,mass:float,low:float)->void:
	var p:=Vector3(s*(lat+8.),low,10.)
	coil(a,h.lightened(.04),p,s,mass,13.,-.38,1.08)
	coil(a,h.lightened(.018),p+Vector3(s*9,34.,-37.),s,mass*.91,15.,.41,-1.05)
	lock(a,h.lightened(.043),[
		Vector4(129*s,214,21,5),Vector4(156*s,190,42,18),
		Vector4(158*s,153,43,17),Vector4((lat+13.)*s,low+19,35,15),
		Vector4((lat+5.)*s,low+4,33,9),Vector4((lat-1.)*s,low+13,22,1)],13,.74,6)

# A narrow hair ribbon tied at the crown rather than a second headband.
static func ribbon(a,h:Color,s:float,long:=false)->void:
	var drop:=83. if long else .0
	var spread:=1.45 if long else 1.
	for side in [-1,1]:
		var d:float=side
		lock(a,h,[Vector4(100*s,235,-142,8),Vector4((125.+d*12.)*s,249,-158,21),
			Vector4((153.+d*17.)*s,236,-154,19),Vector4(111*s,222,-148,5)],8,.72,6,Vector3.BACK,true)
		lock(a,h,[Vector4(115*s,225,-156,7),Vector4((149.+8.*d)*s,185-drop*.28,-181,14*spread),
			Vector4((158.+d*21.)*s,144-drop*.64,-196,17*spread),Vector4((150.+36.*d)*s,119.-d*17.-drop,-205.+d*23.,17*spread)],8,.35,5,Vector3.BACK,true)

# Individual edges and shapes are part of the hairstyle, even when
# viewed from the back during play. Coordinates in millimetres.
static func finish_style(a,h:Color,kind:String)->void:
	match kind:
		"seller":
			for side in [-1,1]:
				var s:float=side
				for j in 4:
					var v:=Vector3(s*(182.+15.*sin(j*3.1+s)-11.*s),74.+j*49.+12.*s,29.+17.*sin(.9+j*2.7))
					coil(a,h.lightened(.028+.017*(j%2)),v,s,29.-1.*j,21.,j*.37,.91 if j%2 else -1.,10)
				coil(a,h.lightened(.027),Vector3(s*92.,232.+s*15.,114.),s,26.,17.,1.4,-1.05,10)
		"gardener":
			for j in 7:
				var u:=(j-3.)*.39
				var x:=sin(u)*150.
				var y:=219.+cos(u)*52.+17.*sin(j*4.3)+x*.103
				var z:=cos(u)*129.
				coil(a,h.lightened(.023+.027*(j%2)),Vector3(x,y,z),1.,25.+(j%3)*3.,18.,j*.7,(-1. if j%2 else 1.),12)
			for side in [-1,1]:
				var s:float=side
				coil(a,h,Vector3(s*145,193,52),s,21.,15.,.51,-1.)
				coil(a,h.lightened(.019),Vector3(s*143,154,-18),s,26.,18.,-1.)
				coil(a,h.lightened(.043),Vector3(s*124,128,-47),s,18.,19.,.51,-1.)
				coil(a,h,Vector3(s*118,277,49),s,31.,21.,-.88,1.1)
				coil(a,h.lightened(.026),Vector3(s*66,294+s*8.,113),s,24.,17.,1.4+s*.73,-1.15)
				coil(a,h,Vector3(s*53,233+s*8.,134),s,24.,16.,.49+s*.43,1.01)
			lock(a,h,[Vector4(58,270,119,20),Vector4(51,305,118,36),Vector4(-26,329,88,36),Vector4(-71,313,126,22),Vector4(-69,271,148,1)],15,.85)
		"mill","tiara","beret","jam":
			var low:float={"mill":70.,"tiara":95.,"beret":99.,"jam":121.}[kind]
			for side in [-1,1]:
				var s:float=side
				bustle(a,h,s,151. if kind=="mill" else 144.,22. if kind=="beret" else 26.,low+s*8.)
				if kind!="jam":temple(a,h,s,232.-s*11.,97. if kind=="mill" else 82.,119.)
			if kind=="mill":
				lock(a,h.lightened(.025),[Vector4(-88,240,-74,15),Vector4(-150,191,-59,38),
					Vector4(-169,153,-40,42),Vector4(-181,123,-26,40),Vector4(-173,88,-22,35),
					Vector4(-143,80,-13,23),Vector4(-151,112,2,1)],14,.86)
				coil(a,h.lightened(.055),Vector3(-173,119,4),-1.,29.,18.,.53,-1.03)
			elif kind=="tiara":
				for j in 3:
					coil(a,h.lightened(.054),Vector3(-137.+18.*j,206.+24.*j,54.+19.*j),-1.,19.,11.,j*1.6)
			elif kind=="jam":
				coil(a,h.lightened(.027),Vector3(-73,239,125),-1.,24.,16.,.8,-1.)
				coil(a,h,Vector3(32,262,103),1.,24.,18.,.53)
			elif kind=="beret":
				coil(a,h,Vector3(-108,213,94),-1.,19.,11.,.23,-1.)
				lock(a,h.lightened(.061),[Vector4(-112,219,88,4),Vector4(-93,222,127,19),
					Vector4(-68,224,145,21),Vector4(-25,251,146,18),
					Vector4(-37,269,126,12),Vector4(-45,282,104,1)],11,.91,6)
			else:
				lock(a,h,[Vector4(88,258,64,16),Vector4(35,279,128,26),Vector4(-21,258,152,19),
					Vector4(-107,233,118,14),Vector4(-111,180,88,3)],18,.72,6)
		"driver","scholar","collector":
			if kind=="scholar":
				# His forelock lifts high and folds back over a silver temple.
				lock(a,h.lightened(.11),[Vector4(32,277,46,15),Vector4(-5,315,79,37),
					Vector4(-50,319,106,42),Vector4(-81,265,131,34),Vector4(-120,249,103,23),
					Vector4(-144,253,75,13),Vector4(-149,272,54,1)],15,.9,6)
				lock(a,h.lightened(.31),[Vector4(-11,325,73,3),Vector4(-39,317,127,11),
					Vector4(-71,262,156,11),Vector4(-106,236,120,9),Vector4(-139,241,86,2)],12,.71,6)
				coil(a,h.lightened(.18),Vector3(110,246,74),1.,35.,19.,2.34,-.81,10)
			for side in [-1,1]:
				var s:float=side
				var dye:=h.lightened(.23 if kind=="scholar" else .067)
				lock(a,dye,[
					Vector4(64*s,245,65,6),Vector4(110*s,213,91,16),
					Vector4(115*s,184,74,15),Vector4(144*s,168,53,13),
					Vector4(153*s,174,42,6),Vector4(143*s,192,47,1)],13,.91,6)
				if kind!="scholar":
					coil(a,dye,Vector3(s*130,132,-20),s,25.,13.,-.35,-1.02)
					if kind=="driver":
						lock(a,h,[Vector4(106*s,179,-46,6),Vector4(153*s,139,-65,23),
							Vector4(148*s,117,-49,21),Vector4(117*s,129,-38,3)],10,.76,6)
		"porter","post","kettle","sailor","chef":
			var count:=3 if kind in ["porter","post","kettle"] else 2
			for side in [-1,1]:
				var s:float=side
				for j in count:
					var y:=132.+40.*j+(16. if kind=="chef" else .0)
					var v:=Vector3(s*(127.+9.*(j%2)),y,-43.+49.*j)
					var r:=23. if kind in ["post","kettle"] else 17.
					coil(a,h.lightened(.03+.021*(j%2)),v,s,r,17.,j*.8,-1.1)
				if kind!="chef":
					lock(a,h,[Vector4(48*s,184,-121,17),Vector4(76*s,141,-133,34),
						Vector4(117*s,110,-89,28),Vector4(116*s,84,-58,9),Vector4(101*s,98,-30,1)],10,.86,6)
			if kind!="chef":
				coil(a,h.lightened(.06),Vector3(-68.,228.,113.),-1.,19.,12.,-1.)
				coil(a,h,Vector3(-27.,252.,127.),1.,22.,14.,2.)
		"perfume":
			for j in 3:
				coil(a,h.lightened(.048),Vector3(-125.-j*15.,100.+j*31.,-94.+j*21.),-1.,24.,16.,j*.4)
			for j in 3:
				coil(a,h.lightened(.022+j*.021),Vector3(-146.+j*6.,69.+j*33.,-109.-j*5.),-1.,31.,24.,j*1.14,-1.03,10)
			lock(a,h.lightened(.068),[Vector4(-39,288,93,15),Vector4(-103,242,100,22),
				Vector4(-147,209,71,26),Vector4(-156,188,-3,27),Vector4(-119,213,-70,18),
				Vector4(-108,226,-130,4)],11,.86,6)
			for j in 5:
				var u:=j*TAU/5.
				a.shape("petal",Vector3(-.172+.017*cos(u),.155+.017*sin(u),-.009),Vector3(.026,.023,.025),Color("#c46fb2"))
			a.shape("petal",Vector3(-.183,.158,.004),Vector3(.017,.017,.018),CREAM)
			temple(a,h,-1.,231.,97.,118.)
		"ribbon":
			lock(a,h.lightened(.048),[Vector4(-48,259,-111,12),Vector4(-122,287,-159,27),
				Vector4(-171,264,-141,42),Vector4(-181,228,-122,37),Vector4(-155,201,-103,26),
				Vector4(-176,158,-123,24),Vector4(-184,146,-159,1)],15,.91,6)
			coil(a,h,Vector3(-156,137,-166),-1.,37.,26.,.68)
			coil(a,h.lightened(.079),Vector3(-158,241,-116),-1.,30.,17.,.54,-1.)
			ribbon(a,Color("#6876ac"),-1.,true)
			coil(a,h.lightened(.04),Vector3(-145.,241.,-139.),-1.,39.,23.,.28)
			coil(a,h.lightened(.05),Vector3(-167.,208.,-97.),-1.,24.,12.,-.43)
			coil(a,h.lightened(.06),Vector3(123.,211.,78.),1.,21.,10.,.15,-1.)
			temple(a,h,-1.,228.,84.,139.)
		"rain":
			lock(a,h.lightened(.09),[Vector4(-132,100,-129,22),Vector4(-161,59,-148,26),
				Vector4(-170,37,-166,16),Vector4(-198,32,-153,9),Vector4(-208,51,-141,1)],11,.91)
			# Narrow red band following the crest of the hair.
			var band:=[]
			for i in 12:
				var u:=i*PI/11.
				band.append(Vector4(154.*cos(u),143.+191.*sin(u),-4.+38.*cos(u)*cos(u),10.))
			lock(a,Color("#ce2937"),band,16,.91,6,Vector3.BACK,true)
			ribbon(a,Color("#c7382b"),-1.)
			temple(a,h,-1.,218.,99.,119.)
			temple(a,h,1.,228.,99.,111.)
			lock(a,h.lightened(.055),[Vector4(-97,217,-113,23),Vector4(-144,210,-162,39),Vector4(-187,161,-149,32),
				Vector4(-169,104,-133,33),Vector4(-152,82,-142,23),Vector4(-183,59,-162,14),Vector4(-206,77,-189,1)],16)
		"rider":
			coil(a,h.lightened(.021),Vector3(-199,57,-126),-1.,25.,16.,1.4,-1.07)
			lock(a,h.lightened(.033),[Vector4(-175,177,-152,14),Vector4(-208,122,-138,32),
				Vector4(-223,80,-157,30),Vector4(-198,19,-142,27),Vector4(-209,-25,-116,13),
				Vector4(-226,-28,-128,3)],13,.87)
			for j in 4:
				var x:float=-132.-17.*j
				lock(a,h.lightened(.034*(j%3)),[
					Vector4(-89,238,-127,10),Vector4(x*.98,220,-154.+j*6,39),
					Vector4(x,174,-179.+j*16,33),Vector4(x+17.,140.,-125.+j*19,28),
					Vector4(x-19.,91.,-139.+j*18,23),Vector4(x-23.,45.-j*7.,-153.+j*22,19),
					Vector4(x+7.,28.-j*7.,-127.+j*18,15),Vector4(x+19.,52.-j*7.,-108.+j*16,1)],16,.91,6)
			temple(a,h,-1.,235.,109.,123.)
			coil(a,h.lightened(.064),Vector3(135.,202.,74.),1.,19.,11.,.02,-1.)
		"gatherer","child":
			for side in [-1,1]:
				var s:float=side
				lock(a,h.lightened(.09),[Vector4(s*67.,231.,106.,2.),Vector4(s*113.,203.,88.,11.),
					Vector4(s*128.,165.,68.,9.),Vector4(s*115.,148.,84.,6.),
					Vector4(s*113.,157.,79.,1.)],10,.68,5)
				lock(a,h.lightened(.04),[Vector4(s*45.,233.,-126.,8.),Vector4(s*119.,175.,-122.,33.),
					Vector4(s*132.,120.,-95.,38.),Vector4(s*130.,91.,-41.,28.),Vector4(s*125.,78.,7.,6.)],9,.77,5)
			for side in [-1,1]:
				var s:float=side
				temple(a,h,s,222.+s*10.,91. if kind=="gatherer" else 84.,116.)
				coil(a,h.lightened(.044),Vector3(130*s,129,-4),s,22.,13.,1.,-.91,10)
				lock(a,h.lightened(.061),[Vector4(49*s,237,132,11),Vector4(92*s,219.+(s*7. if kind=="child" else 5.),121,15),
					Vector4(132*s,199,89,13),Vector4(139*s,151,66,8),Vector4(123*s,158,66,1)],11,.62,6)

static func build(a,role:String,variant:int,hair:Color)->void:
	var kind:=role
	if role=="customer":
		kind=["post","chef","tiara","beret","gardener","rain","scholar","child","ribbon","sailor","rider","collector"][variant]
	var short:=kind in ["porter","driver","kettle","post","chef","gardener","scholar","sailor","collector"]
	var high:=kind=="mill"
	var sign_side:=-1. if kind in ["jam","chef","collector","tiara","rider","child","post","kettle"] else 1.
	# The extra spirals cover most of the lining. Spend those vertices
	# inside the curls rather than under them.
	var lining_sides:=20
	if kind in ["seller","gardener","perfume","tiara","gatherer","child","ribbon","driver","kettle"]:
		lining_sides=16
	shell(a,hair,short,lining_sides)
	if short and kind!="gardener":
		brush(a,hair,sign_side,kind=="scholar",kind in ["collector","driver"])
		if kind in ["sailor","kettle","post","chef","driver","collector"]:
			# The older men wear a swept silver wave over the ear. Tuck
			# the dark curls further back under the workmen's caps.
			for side in [-1,1]:
				var s:float=side
				var reach:=1. if kind in ["driver","collector"] else -12.
				lock(a,hair.lightened(.061),[Vector4(88*s,237,50,5),Vector4(117*s,201,87,20),
					Vector4(140*s,173,68,17),Vector4(147*s,156-reach,25,11),
					Vector4(132*s,174-reach,6,2)],11,.94)
		if kind=="post":
			lock(a,hair,[Vector4(29,254,87,5),Vector4(-22,235,127,23),
				Vector4(-71,217,137,19),Vector4(-103,201,91,9),Vector4(-122,209,46,2)],12,.71)
		if kind=="chef":
			lock(a,hair,[Vector4(12,261,87,9),Vector4(54,256,123,29),
				Vector4(92,226,123,26),Vector4(123,181,70,21),Vector4(112,164,45,2)],10,.8)
	elif kind in ["rain","rider","tiara","perfume","ribbon","jam"]:
		sweep(a,hair,sign_side,kind)
		if kind in ["rain","rider","ribbon","perfume"]:
			for side in [-1,1]:
				var s:float=side
				var height:=26. if kind=="rain" else 14.
				lock(a,hair,[Vector4(79*s,278,82,12),Vector4(131*s,254,48,30),
					Vector4(140*s,228,-24,24),Vector4(124*s,212,-81,20),Vector4(97*s,223,-106,2)],10,.76)
				# A slim loose strand along the ear.
				lock(a,hair.lightened(.058),[Vector4(117*s,224,70,4),Vector4(134*s,181,81,12),
					Vector4(111*s,154,87,9),Vector4(101*s,144-height,78,6),Vector4(113*s,136-height,70,1)],10,.76,6)
	else:
		part(a,hair,sign_side,short,high)
	match kind:
		"gatherer","child":braid(a,hair,kind=="child")
		"seller","gardener":curls(a,hair,kind=="seller")
		"mill":bob(a,hair,5.)
		"beret":bob(a,hair,18.)
		"tiara","jam":bob(a,hair,39.)
		"scholar","driver":bob(a,hair,61.,kind=="scholar")
		"collector":bob(a,hair,72.)
		"rain","rider","perfume","ribbon":
			tied(a,hair,kind in ["rain","rider"],kind in ["rider","ribbon"])
		_:
			for side in [-1.,1.]:
				var s:float=side
				lock(a,hair,[Vector4(89*s,236,-56,19),Vector4(117*s,168,-63,31),Vector4(130*s,129,-58,27),
					Vector4(112*s,87,-45,15),Vector4(95*s,91,-24,1)],10,.94,7,Vector3(s,0,0))
	finish_style(a,hair,kind)
	# Individual flyaways leave the hairline, then roll back into the
	# large lock above the ear. They share the head mesh and shadow.
	var accent:=hair.lerp(Color("#ffcd84"),.14)
	match kind:
		"gatherer","child":
			lock(a,accent,[Vector4(21,253,141,2),Vector4(39,233,163,9),
				Vector4(84,212,145,7),Vector4(112,201,107,5),
				Vector4(115,185,93,4),Vector4(108,179,93,1)],10,.71,5)
		"ribbon","tiara":
			lock(a,accent,[Vector4(-13,276,145,1),Vector4(-42,242,164,9),
				Vector4(-86,221,150,7),Vector4(-121,212,116,7),
				Vector4(-137,218,87,5),Vector4(-131,233,74,1)],10,.62,5)
		"mill","jam":
			for j in 2:
				var d:=j*12.
				lock(a,accent,[Vector4(37,278+d,117,1),Vector4(16,261+d,151,9),
					Vector4(-21,240+d,166,9),Vector4(-70,233+d,150,7),
					Vector4(-113,220+d,121,5),Vector4(-121,197+d,98,1)],13,.8,6)
			if kind=="mill":
				coil(a,hair.lightened(.058),Vector3(-153.,108.,35.),-1.,31.,16.,.48,-1.16)
		"rain","rider":
			lock(a,hair.lerp(accent,.55),[Vector4(13,260,141,2),Vector4(46,234,178,9),
				Vector4(81,225,162,9),Vector4(116,213,124,7),
				Vector4(144,219,83,4),Vector4(147,236,63,1)],12,.77,5)
		"post","porter","sailor","kettle","chef":
			var width:=.82 if kind=="chef" else 1.
			lock(a,hair.lightened(.041),[Vector4(-80,244,97,5),Vector4(-93,217,127,13),
				Vector4(-124,196,98,13),Vector4(-141,166,66,8),
				Vector4(-127,158,57,4),Vector4(-116,174,56,1)],12,.86,6)
			lock(a,accent,[Vector4(87,217,82,2),Vector4(62,222,144,14),
				Vector4(27,233,159,11),Vector4(-10,231,157,8),
				Vector4(-39,216,126,5),Vector4(-38,222,110,1)],12,.84*width,6)
			if kind in ["post","porter","kettle"]:
				for s in [-1,1]:
					coil(a,hair.lightened(.031),Vector3(128.*s,139.+s*4.,-44.),s,24.,18.,-.82+s,1.15)
				lock(a,hair.lightened(.061),[Vector4(48.,267.,114.,2.),Vector4(69.,249.,153.,14.),
					Vector4(109.,208.,121.,18.),Vector4(139.,208.,93.,10.),
					Vector4(143.,219.,71.,4.),Vector4(126.,228.,76.,1.)],14,.76,6)
		"driver","collector":
			lock(a,hair.lightened(.29),[Vector4(87.,238.,92.,2.),Vector4(107.,206.,108.,13.),
				Vector4(133.,188.,84.,14.),Vector4(155.,181.,62.,8.),
				Vector4(161.,194.,36.,4.),Vector4(154.,211.,26.,1.)],12,.72,6)
	# Small counter-curves break the repeated scallop of the cap edge.
	# Anchor both ends into a larger wave so they survive a profile view.
	match kind:
		"post":
			lock(a,hair.lightened(.08),[Vector4(-9,248,129,9),Vector4(-48,231,157,15),
				Vector4(-99,217,129,12),Vector4(-129,192,99,10),Vector4(-147,201,65,6),
				Vector4(-139,222,48,1)],14,.84,6)
			coil(a,hair.lightened(.062),Vector3(-138.,163.,53.),-1.,18.,11.,.27,-.88,10)
		"chef":
			for s in [-1.,1.]:
				coil(a,hair.lightened(.047),Vector3(131.*s,163.+4.*s,46.),s,20.,14.,.44+s,-.95,10)
		"sailor":
			lock(a,hair.lightened(.068),[Vector4(59,243,92,3),Vector4(32,228,147,20),
				Vector4(-31,222,151,15),Vector4(-67,233,133,11),Vector4(-87,209,111,1)],12,.78,6)
		"collector":
			lock(a,hair.lightened(.134),[Vector4(-68,239,102,7),Vector4(-90,209,118,16),
				Vector4(-115,183,101,15),Vector4(-149,174,62,11),Vector4(-145,193,44,1)],13,.86,6)
		"ribbon":
			lock(a,hair.lightened(.079),[Vector4(15,278,132,2),Vector4(-10,248,171,12),
				Vector4(-73,214,155,9),Vector4(-119,213,122,6),Vector4(-133,229,83,1)],12,.78,6)
		"rider":
			lock(a,hair.lightened(.098),[Vector4(-44,278,113,5),Vector4(-81,234,154,11),
				Vector4(-119,211,121,11),Vector4(-141,214,97,5),Vector4(-136,233,79,1)],12,.78,6)
		"rain":
			lock(a,hair.lightened(.071),[Vector4(18,264,135,2),Vector4(-9,239,168,10),
				Vector4(-62,211,149,10),Vector4(-95,196,131,8),Vector4(-119,177,93,4),
				Vector4(-102,154,78,1)],13,.69,6)
