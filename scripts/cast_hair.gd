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
static func shell(a,hair:Color,short:bool)->void:
	const N:=20
	var first:int=a.verts.size()
	for j in LINING.size():
		var r:Array=LINING[j]
		for k in N:
			var phi:=TAU*k/N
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
		if j:connect_rows(a,first+(j-1)*N,N)
	for j in LINING.size():
		var at:=first+j*N
		for k in N:
			var around:Vector3=a.verts[at+(k+1)%N]-a.verts[at+(k+N-1)%N]
			var up:Vector3=a.verts[at+k+(N if j+1<LINING.size() else 0)]-a.verts[at+k-(N if j else 0)]
			a.normals[at+k]=up.cross(around).normalized()

# Parallel transport keeps a curl's highlight continuous even at the
# reversal of a hook. The two tips narrow into the adjoining locks.
static func lock(a,hair:Color,controls:Array,steps:int,depth:=.82,n:=7,axis:=Vector3.BACK,cloth:=false)->void:
	var path:=PackedVector3Array()
	var widths:=PackedFloat32Array()
	for i in steps:
		var t:=float(i)*(controls.size()-1)/(steps-1)
		var j:=mini(floori(t),controls.size()-2)
		var v:Vector4=controls[j].cubic_interpolate(controls[j+1],controls[maxi(0,j-1)],controls[mini(j+2,controls.size()-1)],t-j)
		path.append(Vector3(v.x,v.y,v.z))
		widths.append(maxf(.22,v.w))
	var first:int=a.verts.size()
	var across:=Vector3.ZERO
	var last:=Vector3.ZERO
	var glint:=hair.lerp(CREAM,.63)
	for j in steps:
		var t:=float(j)/(steps-1)
		var tangent:Vector3=(path[mini(j+1,steps-1)]-path[maxi(j-1,0)]).normalized()
		if j==0:
			across=tangent.cross(axis).normalized()
			if across.length_squared()<.2:across=tangent.cross(Vector3.UP).normalized()
		else:across=(Quaternion(last,tangent)*across).normalized()
		last=tangent
		var front:=across.cross(tangent)
		var end:=smoothstep(.72,1.,t)
		var slope:=(widths[maxi(j-1,0)]-widths[mini(j+1,steps-1)])/maxf(.1,path[mini(j+1,steps-1)].distance_to(path[maxi(j-1,0)]))
		for k in n:
			var phi:=TAU*k/n
			var x:=cos(phi)
			var z:=sin(phi)
			var point:=path[j]+widths[j]*(x*across+z*front*depth)
			var normal:=x*across+z*front/depth+tangent*clampf(slope,-1.24,1.24)
			var sheen:=pow(maxf(.0,sin(t*8.+.54*x+.08*controls.size())),3.)
			var light:=.055+.40*sheen+.09*x+.062*normal.y
			var col:=hair.lerp(glint,clampf(light,.0,.58)).darkened(.144*(1.-z)+.156*end)
			var ink:=-1.18-.48*x-.097*sin(t*4.9)
			add(a,point,normal,col,.17 if cloth else ink)
		if j:connect_rows(a,first+(j-1)*n,n)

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
static func bob(a,h:Color,bounce:float)->void:
	for j in 7:
		var angle:float=(float(j)-3.)*.45
		var dir:=Vector3(sin(angle),0,-cos(angle))
		var tangent:=Vector3(cos(angle),0,sin(angle))
		var phase:=sin(j*3.47)
		var lift:=bounce+phase*12.
		var path:=[]
		for row in [[270,89,0,20],[206,141,14,43],[127,145,-18,42],[76+lift,153,16,42],[39+lift,132,21,31],[51+lift,108,-1,1]]:
			var p:Vector3=dir*row[1]+tangent*(row[2]+10.*phase)
			path.append(Vector4(p.x,row[0],p.z-11.,row[3]))
		lock(a,h.lightened(.022+.021*phase),path,10,.89,7,dir)
	for side in [-1.,1.]:
		var s:float=side
		lock(a,h,[Vector4(100*s,259,34,11),Vector4(138*s,184,39,30),Vector4(143*s,129,-1,31),
			Vector4(162*s,83+bounce,14,31),Vector4(134*s,43+bounce,38,28),Vector4(103*s,49+bounce,13,16),
			Vector4(108*s,73+bounce,4,1)],14,.93)
		lock(a,h.lightened(.045),[Vector4(108*s,223,80,5),Vector4(144*s,173,43,16),Vector4(152*s,125,24,12),
			Vector4(171*s,87+bounce,42,15),Vector4(150*s,55+bounce,57,10),Vector4(136*s,52+bounce,57,1)],10,.72,6)

static func braid(a,h:Color,child:bool)->void:
	for side in [-1.,1.]:
		var s:float=side
		var scale:=.73 if child else 1.
		var length:=139. if child else 184.
		var tip:=101.-length
		var width:=178. if child else 117.
		lock(a,h,[Vector4(87*s,215,-62,21),Vector4(126*s,133,-29,42),Vector4(137*s,91,16,37),Vector4(135*s,63,69,24),Vector4(135*s,57,75,1)],8)
		for j in 3:
			var path:=[]
			for i in 16:
				var t:=i/15.
				var theta:=t*TAU*1.67+TAU*j/3.
				var size:=scale*(1.-.4*t)
				var x:=lerpf(136.,width,t)+sin(theta)*19.*size
				var z:=lerpf(20.,146.,smoothstep(.0,.87,t))+cos(theta*2.)*12.*size
				path.append(Vector4(x*s,101.-length*t,z,21.*size))
			lock(a,h.lightened(.027*j),path,23,.91,6)
		var ribbon:=ROSE.lightened(.19 if child else .0)
		var end:=Vector3(s*width,tip,146)
		lock(a,h,[Vector4(end.x,tip+10,146,11),Vector4(end.x,tip-19,148,23*scale),Vector4(end.x+s*16,tip-50*scale,146,1)],6)
		for j in [-1,1]:
			lock(a,ribbon,[Vector4(end.x,tip,161,7),Vector4(end.x+14*j,tip+5,162,13),
				Vector4(end.x+25*j,tip+11,160,1)],5,.69,6,Vector3.BACK,true)
		lock(a,ribbon,[Vector4(end.x,tip+8,152,1),Vector4(end.x,tip,152,21*scale),Vector4(end.x,tip-8,152,1)],5,.96,7,Vector3.BACK,true)

# Spiral clusters, either a cropped cap or the seller's loose ringlets.
static func curls(a,h:Color,loose:bool)->void:
	var count:=10 if loose else 9
	for i in count:
		var theta:=TAU*i/count
		var forward:=Vector3(sin(theta),0,-cos(theta))
		var tangent:=Vector3(cos(theta),0,sin(theta))
		var front:=smoothstep(.0,.88,forward.z)
		var mid:=lerpf(194. if loose else 267.,276.,front)
		var radius:=lerpf(151. if loose else 115.,94.,front)
		var size:=1.-front*.35
		var path:=[]
		for j in 9:
			var t:=j*.125
			var phi:=t*7.26+.73
			var v:=forward*(radius+27.*sin(PI*t))+tangent*size*34.*cos(phi)
			var radius_scale:=smoothstep(-.01,.22,t)*(1.-smoothstep(.76,1.,t))
			path.append(Vector4(v.x,mid+(36.*sin(phi)+18.*sin(2.4*i))*size,v.z,
				size*(39.-t*18.)*radius_scale))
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
			var v:=outward*145.
			var d:=Vector3(cos(phi),0,sin(phi))*32.
			lock(a,h,[Vector4(v.x*.79,199,v.z*.79,29),Vector4(v.x+d.x,142,v.z+d.z,48),
				Vector4(v.x-d.x,93,v.z-d.z,43),Vector4(v.x,47,v.z,36),
				Vector4(v.x+d.x,64,v.z+d.z,16),Vector4(v.x,83,v.z,2)],10,.99,7,outward)

static func tied(a,h:Color,pony:bool,rider:bool)->void:
	var length:=1. if pony else .48
	var side:=-1.
	for j in 6:
		var theta:=TAU*j/6.
		var x:=cos(theta)
		var z:=sin(theta)
		var path:=[]
		for row in [[231,-117,21,34,32],[245,-149,69,55,42],[219,-185,103,54,46],
				[167,-192,112,53,43],[112,-175,101,44,37],[59,-175,127,33,26],[46,-194,136,18,9],[68,-201,134,7,1]]:
			var y:float=228.+(row[0]-228.)*length+10.*x
			var dx:float=row[2]*((1.24 if rider else 1.15) if pony else (.82 if rider else .47))
			if not pony:
				if row[0]<168:y+=35.
				if not rider:y-=44.
			elif rider:y-=24.*(1.-smoothstep(66.,209.,row[0]))
			path.append(Vector4((dx+x*row[3])*side,y,row[1]+z*row[3],row[4]))
		lock(a,h.lightened(.016+.016*z),path,12,.91,7,Vector3(x*side,0,z))
	if pony:
		var dye:=Color("#699b81") if rider else Color("#ffb638")
		lock(a,dye,[Vector4(side*33,259,-143,32),Vector4(side*36,245,-150,58),Vector4(side*35,224,-155,36)],6,1.,9,Vector3.BACK,true)

# Soft curls over the ear on short cuts. A swept-back forelock leaves
# the brows open beneath visors, caps and felt hats.
static func brush(a,h:Color,d:float,full:bool)->void:
	for side in [-1,1]:
		var s:float=side
		lock(a,h,[Vector4(72*s,267,42,19),Vector4(111*s,221,69,32),Vector4(122*s,174,55,16),
			Vector4(106*s,140,61,6),Vector4(111*s,135,58,1)],10,.8,7)
		lock(a,h,[Vector4(114*s,249,51,14),Vector4(128*s,222,31,32),
			Vector4(142*s,184,-8,24),Vector4(138*s,153,-11,19),Vector4(118*s,168,-34,1)],10,.82,7)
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

static func sweep(a,h:Color,sign_side:float)->void:
	for side in [-1.,1.]:
		var s:float=side
		var length:=1. if side==sign_side else .74
		for j in 3:
			var rise:=j*21.
			var drift:=(1.-length)*89.
			lock(a,h.lightened(.022*j),[Vector4(23.*sign_side,260.+rise*.35,80,11),
				Vector4(32*s,248.+rise,134.-rise*.25,39.-2.*j),
				Vector4((83.-rise*.31)*s,238.+rise-drift*.53,130.-rise*.32,26.+3.*j),
				Vector4(123*s,208.+rise*.78-drift*.39,96.-rise*.35,21.+3.*j),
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
		var rr:=r*lerpf(1.,.51,t)
		var p:=at+Vector3(s*rr*cos(phi),rr*sin(phi),.54*r*sin(PI*t)+t*r*.87)
		var width:=w*clampf(1.16*(1.-t*t),.04,1.)
		path.append(Vector4(p.x,p.y,p.z,width))
	lock(a,h,path,steps,.89,6,Vector3.BACK)

static func temple(a,h:Color,s:float,height:float,length:float,reach:float)->void:
	lock(a,h.lightened(.041),[
		Vector4(69*s,height+20,77,1),Vector4(104*s,height+3,105,14),
		Vector4(112*s,height-length*.28,94,12),Vector4(103*s,height-length*.56,92,7),
		Vector4(reach*s,height-length*.81,72,5),Vector4((reach-8.)*s,height-length,79,1)],12,.67,6)

# Thread a smaller lock between each pair of large waves. The lower
# curls are near the neck, leaving the space behind the earlobe open.
static func bustle(a,h:Color,s:float,lat:float,mass:float,low:float)->void:
	var p:=Vector3(s*lat,low,26)
	coil(a,h.lightened(.04),p,s,mass,13.,-.38,1.08)
	coil(a,h.lightened(.018),p+Vector3(s*9,34.,-37.),s,mass*.91,15.,.41,-1.05)
	lock(a,h.lightened(.043),[
		Vector4(129*s,214,21,5),Vector4(156*s,190,42,18),
		Vector4(158*s,153,43,17),Vector4((lat+7.)*s,low+19,40,15),
		Vector4((lat-8.)*s,low+4,54,9),Vector4((lat-17.)*s,low+13,57,1)],13,.74,6)

# A narrow hair ribbon tied at the crown rather than a second headband.
static func ribbon(a,h:Color,s:float)->void:
	for side in [-1,1]:
		var d:float=side
		lock(a,h,[Vector4(100*s,235,-142,8),Vector4((125.+d*12.)*s,249,-158,21),
			Vector4((153.+d*17.)*s,236,-154,19),Vector4(111*s,222,-148,5)],8,.72,6,Vector3.BACK,true)
		lock(a,h,[Vector4(115*s,225,-156,7),Vector4((149.+8.*d)*s,185,-181,14),
			Vector4((158.+d*21.)*s,144,-196,17),Vector4((171.+19.*d)*s,119.-d*12.,-212,12)],8,.35,5,Vector3.BACK,true)

# Individual edges and shapes are part of the hairstyle, even when
# viewed from the back during play. Coordinates in millimetres.
static func finish_style(a,h:Color,kind:String)->void:
	match kind:
		"seller":
			for side in [-1,1]:
				var s:float=side
				for j in 4:
					var v:=Vector3(s*(158.+5.*sin(j*3.1+s)),89.+j*41.+9.*s,10.+11.*sin(.9+j*2.7))
					coil(a,h.lightened(.028+.017*(j%2)),v,s,24.-1.*j,18.,j*.37,.91 if j%2 else -1.,10)
				coil(a,h.lightened(.027),Vector3(s*95.,243.+s*15.,93.),s,24.,16.,1.4,-1.05,10)
		"gardener":
			for j in 7:
				var u:=(j-3.)*.39
				var x:=sin(u)*145.
				var y:=222.+cos(u)*53.+21.*sin(j*4.3)
				var z:=cos(u)*118.
				coil(a,h.lightened(.023+.027*(j%2)),Vector3(x,y,z),1.,21.+(j%3)*3.,17.,j*.7,(-1. if j%2 else 1.),12)
			for side in [-1,1]:
				var s:float=side
				coil(a,h,Vector3(s*145,193,52),s,17.,12.,.51,-1.)
				coil(a,h.lightened(.019),Vector3(s*140,156,-18),s,22.,15.,-1.)
			lock(a,h,[Vector4(58,270,119,20),Vector4(51,305,118,36),Vector4(-26,329,88,36),Vector4(-71,313,126,22),Vector4(-69,271,148,1)],15,.85)
		"mill","tiara","beret","jam":
			var low:float={"mill":70.,"tiara":95.,"beret":99.,"jam":121.}[kind]
			for side in [-1,1]:
				var s:float=side
				bustle(a,h,s,151. if kind=="mill" else 144.,22. if kind=="beret" else 26.,low+s*8.)
				if kind!="jam":temple(a,h,s,232.-s*11.,97. if kind=="mill" else 82.,119.)
			if kind=="tiara":
				for j in 3:
					coil(a,h.lightened(.054),Vector3(-137.+18.*j,206.+24.*j,54.+19.*j),-1.,19.,11.,j*1.6)
			elif kind=="jam":
				coil(a,h.lightened(.027),Vector3(-73,239,125),-1.,24.,16.,.8,-1.)
				coil(a,h,Vector3(32,262,103),1.,24.,18.,.53)
			elif kind=="beret":
				coil(a,h,Vector3(-108,213,94),-1.,19.,11.,.23,-1.)
				coil(a,h.lightened(.061),Vector3(-48,238,140),-1.,22.,14.,.52,-1.)
			else:
				lock(a,h,[Vector4(88,258,64,16),Vector4(35,279,128,26),Vector4(-21,258,152,19),
					Vector4(-107,233,118,14),Vector4(-111,180,88,3)],18,.72,6)
		"driver","scholar","collector":
			for side in [-1,1]:
				var s:float=side
				var dye:=h.lightened(.23 if kind=="scholar" else .067)
				lock(a,dye,[
					Vector4(64*s,245,65,6),Vector4(110*s,213,91,16),
					Vector4(115*s,180,74,15),Vector4(147*s,159,53,13),
					Vector4(160*s,168,42,6),Vector4(151*s,188,47,1)],13,.91,6)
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
				coil(a,h.lightened(.048),Vector3(-113.-j*16.,120.+j*31.,-77.+j*21.),-1.,18.,12.,j*.4)
			for j in 5:
				var u:=j*TAU/5.
				a.shape("petal",Vector3(-.155+.017*cos(u),.155+.017*sin(u),-.028),Vector3(.026,.023,.025),Color("#c46fb2"))
			a.shape("petal",Vector3(-.166,.158,-.013),Vector3(.017,.017,.018),CREAM)
			temple(a,h,-1.,231.,97.,118.)
		"ribbon":
			ribbon(a,Color("#6876ac"),-1.)
			coil(a,h.lightened(.04),Vector3(-145.,241.,-139.),-1.,39.,23.,.28)
			coil(a,h.lightened(.05),Vector3(-167.,208.,-97.),-1.,24.,12.,-.43)
			coil(a,h.lightened(.06),Vector3(123.,211.,78.),1.,21.,10.,.15,-1.)
			temple(a,h,-1.,228.,84.,139.)
		"rain":
			ribbon(a,Color("#c7382b"),-1.)
			temple(a,h,-1.,218.,121.,134.)
			temple(a,h,1.,228.,116.,111.)
			lock(a,h.lightened(.055),[Vector4(-97,217,-113,23),Vector4(-144,210,-162,39),Vector4(-187,161,-149,32),
				Vector4(-169,104,-133,33),Vector4(-152,82,-142,23),Vector4(-183,59,-162,14),Vector4(-206,77,-189,1)],16)
		"rider":
			for j in 4:
				var x:float=-132.-17.*j
				lock(a,h.lightened(.034*(j%3)),[
					Vector4(-89,238,-127,10),Vector4(x*.98,220,-154.+j*6,39),
					Vector4(x,174,-179.+j*16,33),Vector4(x+17.,140.,-125.+j*19,28),
					Vector4(x-19.,91.,-139.+j*18,23),Vector4(x-23.,45.-j*7.,-153.+j*22,19),
					Vector4(x+7.,28.-j*7.,-127.+j*18,15),Vector4(x+19.,52.-j*7.,-108.+j*16,1)],16,.91,6)
			temple(a,h,-1.,235.,124.,136.)
			coil(a,h.lightened(.064),Vector3(135.,202.,74.),1.,19.,11.,.02,-1.)
		"gatherer","child":
			for side in [-1,1]:
				var s:float=side
				temple(a,h,s,222.+s*10.,119. if kind=="gatherer" else 94.,123.)
				coil(a,h.lightened(.044),Vector3(130*s,129,-4),s,22.,13.,1.,-.91,10)
				lock(a,h.lightened(.061),[Vector4(49*s,237,132,11),Vector4(92*s,224,121,15),
					Vector4(132*s,199,89,13),Vector4(139*s,151,66,8),Vector4(123*s,158,66,1)],11,.62,6)

static func build(a,role:String,variant:int,hair:Color)->void:
	var kind:=role
	if role=="customer":
		kind=["post","chef","tiara","beret","gardener","rain","scholar","child","ribbon","sailor","rider","collector"][variant]
	var short:=kind in ["porter","driver","kettle","post","chef","gardener","scholar","sailor","collector"]
	var high:=kind=="mill"
	var sign_side:=-1. if kind in ["jam","chef","collector","tiara","rider","child","post","kettle"] else 1.
	shell(a,hair,short)
	if short and kind!="gardener":
		brush(a,hair,sign_side,kind=="scholar")
		if kind in ["sailor","kettle","post","chef","driver","collector"]:
			# The older men wear a swept silver wave over the ear. Tuck
			# the dark curls further back under the workmen's caps.
			for side in [-1,1]:
				var s:float=side
				var reach:=14. if kind in ["driver","collector"] else -12.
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
		sweep(a,hair,sign_side)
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
		"scholar","driver":bob(a,hair,61.)
		"collector":bob(a,hair,72.)
		"rain","rider","perfume","ribbon":
			tied(a,hair,kind in ["rain","rider"],kind in ["rider","ribbon"])
		_:
			for side in [-1.,1.]:
				var s:float=side
				lock(a,hair,[Vector4(89*s,236,-56,19),Vector4(117*s,168,-63,31),Vector4(130*s,129,-58,27),
					Vector4(112*s,87,-45,15),Vector4(95*s,91,-24,1)],10,.94,7,Vector3(s,0,0))
	finish_style(a,hair,kind)
