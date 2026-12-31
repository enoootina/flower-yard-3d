extends RefCounted
## Gardener's head in the new skeleton's local space. The neutral eye line
## passes through y=.15, the underside of the chin through y=.005. The face
## and hat are each a single surface attached to the same head joint.

const SKIN:=Color("#ffb386")
const HAIR:=Color("#49251b")
const LASH:=Color("#371b19")
# Height, half breadth, foremost and rearmost points on the cranium.
const PROFILE:=[
	[.005,.002,.091,.087],[.008,.021,.101,.063],[.014,.036,.109,.032],
	[.022,.051,.114,.003],[.031,.066,.116,-.021],[.042,.079,.119,-.052],
	[.055,.091,.123,-.078],[.069,.102,.127,-.099],[.084,.111,.130,-.113],
	[.094,.115,.132,-.120],[.102,.117,.133,-.124],[.110,.119,.133,-.128],
	[.119,.120,.133,-.131],[.129,.121,.133,-.134],[.139,.122,.133,-.136],
	[.150,.124,.134,-.139],[.163,.126,.136,-.142],[.177,.128,.139,-.143],
	[.192,.130,.142,-.142],[.21,.131,.143,-.138],[.23,.131,.139,-.132],
	[.25,.126,.130,-.126],[.27,.116,.115,-.116],[.29,.097,.097,-.097],
	[.31,.062,.060,-.062],[.321,.002,.002,-.002]]

static func join(a,first:int,n:int)->void:
	for k in n:
		var j:=first+k
		var m:=first+(k+1)%n
		a.indices.append_array(PackedInt32Array([j,m,j+n,m,m+n,j+n]))

# Re-evaluate the normals after sculpting the facial features and brim.
static func polish(a,base:int,rows:int,n:int)->void:
	for r in rows:
		var start:=base+r*n
		for i in n:
			var width:Vector3=a.verts[start+(i+1)%n]-a.verts[start+(i+n-1)%n]
			var along:Vector3=a.verts[start+i+(n if r+1<rows else 0)]-a.verts[start+i-(n if r else 0)]
			var normal:=along.cross(width)
			if normal.length_squared()>1.e-16:a.normals[start+i]=normal.normalized()

static func feature(x:float,y:float)->float:
	var bridge:=Vector2(x/.018,(y-.124)/.033)
	var nose:=Vector2(x/.019,(y-.103)/.015)
	var orbit:=Vector2((absf(x)-.057)/.039,(y-.153)/.032)
	var iris:=Vector2((absf(x)-.057)/.024,(y-.149)/.021)
	var lip:=Vector2(x/.048,(y-.062)/.017)
	var cheek:=Vector2((absf(x)-.070)/.041,(y-.102)/.029)
	return (.011*exp(-bridge.length_squared())+.023*exp(-nose.length_squared())
			-.011*exp(-orbit.length_squared())+.008*exp(-iris.length_squared())
			+.013*exp(-lip.length_squared())+.012*exp(-cheek.length_squared()))

static func surface(x:float,y:float)->float:
	for i in range(1,PROFILE.size()):
		var h=PROFILE[i]
		if y>h[0]:continue
		var l=PROFILE[i-1]
		var u:=inverse_lerp(l[0],h[0],y)
		var w:=lerpf(l[1],h[1],u)
		var f:=lerpf(l[2],h[2],u)
		var b:=lerpf(l[3],h[3],u)
		return .5*(f+b+(f-b)*sqrt(maxf(.001,1.-x*x/(w*w))))+feature(x,y)
	return 0.

static func expression_line(a,at:Vector2,half:float,bend:float,r:float,hue:Color,slope:float)->void:
	var first:int=a.verts.size()
	for i in 11:
		var t:float=(i-5)/5.
		var x:=at.x+t*half
		var y:=at.y+bend*(1.-t*t)+t*slope
		for k in 6:
			var f:=TAU*k/6.
			var dy:=sin(f)*r*sqrt(1.02-t*t)
			var dz:=cos(f)*r*.69
			a.verts.append(Vector3(x,y+dy,surface(x,y+dy)+.003+dz))
			a.colors.append(hue)
			a.normals.append(Vector3(x*3.,sin(f)*.48,.78+.22*cos(f)).normalized())
			a.paint(a.verts.size()-1,Vector2.ZERO,0.,.61)
		if i:join(a,first+(i-1)*6,6)

static func face(a,mood:String,blink:bool)->void:
	const N:=56
	var first:int=a.verts.size()
	var closed:=blink or mood=="joy"
	var sad:=mood=="sad"
	for row in PROFILE.size():
		var band=PROFILE[row]
		var y:float=band[0]
		for k in N:
			var angle:=TAU*k/N
			var x:float=cos(angle)*band[1]
			var front:=smoothstep(.15,.55,sin(angle))
			var z:=lerpf(band[3],band[2],.5+.5*sin(angle))+front*feature(x,y)
			# The original sheet has a slight turn and tilt. Rotate the eye
			# baseline back to horizontal and keep coverage away from the hair.
			var pixel:=Vector2(831.,169.)+Vector2(x,.15-y).rotated(.117)*435.
			var ax:=absf(x)
			var edge:=.108-.031*smoothstep(.183,.25,y)-.051*(1.-smoothstep(.03,.104,y))
			var coverage:=front*(1.-smoothstep(edge-.021,edge,ax))*smoothstep(.012,.036,y)
			coverage*=1.-smoothstep(.222,.259,y)
			if x>0.:coverage*=1.-smoothstep(.073,.092,x)*smoothstep(.17,.198,y)
			if x>0.:coverage*=1.-smoothstep(.077,.095,x)*(1.-smoothstep(.138,.166,y))
			if closed:
				var lid:=Vector2((ax-.057)/.046,(y-.154)/.036)
				coverage*=smoothstep(.97,1.24,lid.length())
			if sad:
				var lip:=Vector2(x/.060,(y-.065)/.038)
				coverage*=smoothstep(.94,1.23,lip.length())
			var flush:=Vector2((ax-.087)/.046,(y-.103)/.034)
			var col:=SKIN.lerp(Color("#ec6757"),.52*front*exp(-flush.length_squared()))
			col=col.darkened(.13*(1.-front)+.15*(1.-smoothstep(.003,.051,y))+.16*smoothstep(.206,.269,y))
			a.verts.append(Vector3(x,y,z))
			a.colors.append(col.lerp(HAIR.darkened(.29),smoothstep(.242,.261,y)))
			a.normals.append(Vector3(cos(angle),0,sin(angle)))
			a.paint(a.verts.size()-1,pixel,coverage,front)
		if row:join(a,first+(row-1)*N,N)
	polish(a,first,PROFILE.size(),N)
	for sign_side in [-1.,1.]:
		var s:float=sign_side
		ear(a,s)
		if closed:expression_line(a,Vector2(.057*s,.144),.031,.011 if mood=="joy" else -.006,.0044,LASH,.002*s)
	if sad:expression_line(a,Vector2(0,.054),.031,.013,.0047,Color("#a73b37"),0.)
	curls(a)

static func ear(a,s:float)->void:
	# Gradually raised outer helix, warm hollow and a small lobe.
	const ROWS:=[[-.014,.002],[-.009,.8],[.001,1.],[.011,.96],[.017,.78],[.013,.55],[.006,.39],[.008,.02]]
	var base:int=a.verts.size()
	for i in ROWS.size():
		var row=ROWS[i]
		for k in 12:
			var phi:=-TAU*k/12.
			var local:Vector3=Vector3(.019*cos(phi),.035*sin(phi),0.)*row[1]
			local.x+=s*.18*local.y
			local.z=row[0]
			a.verts.append(Vector3(.117*s,.120,.029)+local.rotated(Vector3.UP,s*.65))
			a.normals.append(Vector3.BACK)
			var col:=Color("#ef966c") if i<5 else Color("#bc4e39")
			a.colors.append(col.lightened(.11*maxf(0.,sin(phi))))
			a.paint(a.verts.size()-1,Vector2.ZERO,0.,.38)
		if i:join(a,base+(i-1)*12,12)
	polish(a,base,ROWS.size(),12)

# Cross sections follow a smooth centreline. The fourth coordinate is
# the half width. Curl the last few sections inward instead of cutting each
# lock off at a horizontal plane.
# Stations along one chestnut lock in the original portrait, each
# carrying the midpoint and the pixel vector to its outer highlights.
const LOCK_UV:=[
	Vector4(274,110,5,7),Vector4(253,137,5,6),Vector4(247,157,6,6),
	Vector4(238,168,12,6),Vector4(235,181,11,0),Vector4(237,196,10,-3),
	Vector4(250,207,12,-7),Vector4(268,211,12,1),Vector4(264,224,4,7)]

static func wave(a,path:Array,outward:Vector3,thickness:float,shade:float,steps:=18)->void:
	const N:=10
	var first:int=a.verts.size()
	var curve:=PackedVector3Array()
	var widths:=PackedFloat32Array()
	for i in steps:
		var t:=float(i)*(path.size()-1)/(steps-1)
		var j:=mini(floori(t),path.size()-2)
		var p:Vector4=path[j].cubic_interpolate(path[j+1],path[maxi(j-1,0)],path[mini(j+2,path.size()-1)],t-j)
		curve.append(Vector3(p.x,p.y,p.z))
		widths.append(maxf(.0007,p.w))
	var across:=Vector3.ZERO
	var last_tangent:=Vector3.ZERO
	for i in steps:
		var t:=float(i)/(steps-1)
		var tangent:Vector3=(curve[mini(i+1,steps-1)]-curve[maxi(i-1,0)]).normalized()
		# Parallel transport keeps a single flowing ridge as the tips
		# turn in towards the nape, even when facing the shell normal.
		if i==0:across=tangent.cross(outward).normalized()
		else:across=(Quaternion(last_tangent,tangent)*across).normalized()
		last_tangent=tangent
		var forward:=across.cross(tangent).normalized()
		var shift:=.145*sin(16.1*shade+outward.x*3.2)
		var strand:=8.*(t+shift*sin(PI*t))
		var knot:=clampi(floori(strand),0,7)
		var uv:Vector4=LOCK_UV[knot].lerp(LOCK_UV[knot+1],strand-knot)
		for q in N:
			var theta:=q*TAU/N
			var x:=cos(theta)
			var z:=sin(theta)
			var end:=smoothstep(.76,1.,t)
			var bend:=maxf(.0,forward.y*.44+tangent.x*.33)
			var n:=across*x+forward*z/thickness
			var p:=curve[i]+(across*x+forward*z*thickness)*widths[i]
			var edge:=.50+.41*z+.09*x
			var body:=HAIR.lerp(Color("#804026"),clampf(.12+shade+.49*x+.19*sin(7.*t),0.,1.))
			var gloss:=(.52+.20*bend)*pow(absf(sin(6.6*t+.7+x*.72)),4.)*edge
			var col:=body.lerp(Color("#e79a5e"),gloss).darkened(.1+.25*(1.-edge)+.16*end)
			a.verts.append(p)
			a.normals.append((n+tangent*(end-.13)).normalized())
			a.colors.append(col)
			var stamp:=Vector2(uv.x,uv.y)+Vector2(uv.z,uv.w)*x
			a.paint(a.verts.size()-1,stamp,.28+.31*edge,-1.19-.53*x-.067*sin(t*4.))
		if i:join(a,first+(i-1)*N,N)

static func curls(a)->void:
	var crown:int=a.verts.size()
	a.form(Vector3(0,0,-.041),[
		[-.009,.061,.071],[.008,.139,.111],[.064,.165,.135],[.108,.158,.146],
		[.154,.151,.149],[.205,.164,.157],[.236,.151,.171],[.255,.139,.166],
		[.278,.121,.149],[.301,.102,.127],[.318,.081,.099],[.329,.058,.067],
		[.336,.031,.034],[.338,.00006,.00006]],HAIR.darkened(.21),24)
	for i in range(crown,a.verts.size()):
		var p:Vector3=a.verts[i]
		p.z-=.067*(1.-smoothstep(.09,.17,p.y))*smoothstep(-.068,.022,p.z)
		var u:=smoothstep(.225,.335,p.y)
		p.z+=.028*u
		a.verts[i]=p
		var stripe:=sin(27.*p.x+12.*p.z+1.6*u)
		a.colors[i]=HAIR.darkened(.24-.17*stripe)
		a.paint(i,Vector2(238.+p.x*52.+stripe*4.,196.-u*28.),.39*u,-1.15+.48*sin(p.x*46.+p.z*14.))
	# Fan the locks around the occiput. Different curl phases break up
	# parallel ridges at the neckline and behind the ears.
	for i in 9:
		var angle:float=lerpf(-1.59,1.59,float(i)/8.)
		var d:=Vector3(sin(angle),0.,-cos(angle))
		var tangent:=Vector3(cos(angle),0.,sin(angle))
		var phase:=i*1.67
		var swing:=.011*sin(phase)
		var drift:=.008*cos(phase)
		var lift:=.010*sin(phase+.6)
		var path:=[]
		for row in [[.246,.121,0.,.041],[.182,.158,swing,.052],[.131,.155,.022+drift,.049],
				[.082,.175,-.003,.045],[.047+lift,.171,-.024+drift,.046],
				[.019+lift,.166,-.017,.041],[.008+lift,.142,.006,.029],
				[.014+lift,.116,.039,.001]]:
			var p:Vector3=d*row[1]+tangent*row[2]
			path.append(Vector4(p.x,row[0],p.z-.020,row[3]))
		wave(a,path,d,.92,.17+.14*sin(phase))
	for side in [-1.,1.]:
		var s:float=side
		var raise:=.013 if s<0. else .0
		wave(a,[Vector4(.089*s,.296,.059,.032),Vector4(.146*s,.218,.048,.045),
			Vector4(.151*s,.158,.018,.036),Vector4(.182*s,.108+raise,.025,.040),
			Vector4(.196*s,.069+raise,.035,.038),Vector4(.171*s,.026+raise,.048,.029),
			Vector4(.126*s,.027+raise,.044,.001)],
			Vector3(.49*s,0.,.87),1.01,.22,21)
		# A smaller curl sits beside the cheek and tapers back behind the jaw.
		wave(a,[Vector4(.14*s,.225,.051,.022),Vector4(.168*s,.17,.036,.027),
			Vector4(.160*s,.124,.026,.023),Vector4(.173*s,.086,.057,.024),
			Vector4(.158*s,.049,.051,.030),Vector4(.118*s,.030,.023,.023),
			Vector4(.115*s,.008,.0,.001)],Vector3(.34*s,0.,.94),1.,.04,20)
		wave(a,[Vector4(.148*s,.181,.009,.010),Vector4(.162*s,.129,.054,.014),
			Vector4(.188*s,.101+raise,.065,.016),Vector4(.195*s,.069+raise,.072,.013),
			Vector4(.178*s,.047+raise,.071,.011),Vector4(.161*s,.027+raise,.055,.007),
			Vector4(.166*s,.015+raise,.042,.001)],Vector3(.49*s,0.,.87),.75,.39,15)
		# Sideburns disappear just above the earlobes.
		wave(a,[Vector4(.081*s,.269,.121,.026),Vector4(.124*s,.2,.102,.018),
			Vector4(.117*s,.156,.079,.011),Vector4(.107*s,.136,.069,.001)],
			Vector3(.56*s,0.,.83),.8,-.01,11)
	# Off-centre part over the left temple and swept fringe to the right.
	wave(a,[Vector4(.044,.276,.106,.027),Vector4(.008,.283,.138,.051),
		Vector4(-.067,.257,.142,.028),Vector4(-.133,.231,.110,.038),
		Vector4(-.175,.179,.062,.025),Vector4(-.164,.151,.048,.002)],
		Vector3(0,0,1),.76,.25,20)
	wave(a,[Vector4(.042,.291,.134,.010),Vector4(-.004,.268,.171,.021),
		Vector4(-.065,.243,.160,.016),Vector4(-.117,.229,.141,.019),
		Vector4(-.151,.201,.105,.001)],Vector3(.0,.0,1),.91,.16,17)
	wave(a,[Vector4(.013,.287,.120,.034),Vector4(.064,.279,.139,.034),
		Vector4(.115,.238,.119,.024),Vector4(.162,.188,.083,.025),
		Vector4(.173,.15,.058,.015),Vector4(.156,.141,.032,.001)],
		Vector3(.31,0.,.95),1.12,.08,18)
	# Compress only the roots enclosed in the hat. The brim is inclined
	# around both axes so its back edge sits lower than the temple.
	for i in range(crown,a.verts.size()):
		var p:Vector3=a.verts[i]
		var h:float=(p.y-.36*(p.z+.013)+.109*p.x+.01921536)/1.10008
		var forward:=p.z+.013+.278*(h-.192)
		var d:=Vector2(p.x,forward).length()
		var roof:=.218-.051*smoothstep(.142,.296,d)+.161*(1.-smoothstep(.081,.161,d))
		var limit:=roof-.042
		if h>limit:
			h=limit+.042*tanh((h-limit)/.042)
			p.z=forward-.013-.278*(h-.192)
			p.y=h+.36*forward-.109*p.x
			a.verts[i]=p

# Crown, grosgrain ribbon, everted brim, and the rolled binding. The last
# column encodes distance across the weave in the existing fabric shader.
const STRAW:=[
	[.006,.222,.0],[.159,.230,.515],[.224,.213,.695],
	[.294,.188,.853],[.307,.188,.88],[.313,.192,.898],[.314,.198,.913],
	[.311,.204,.925],[.303,.206,.938],[.297,.202,.948],
	[.287,.208,.971],[.276,.213,1.008],[.263,.221,1.048],[.247,.228,1.09],
	[.227,.235,1.14],[.203,.239,1.202],[.176,.246,1.26],
	[.173,.248,1.263],[.172,.250,1.272],[.170,.254,1.279],
	[.169,.267,1.31],[.167,.281,1.35],[.162,.296,1.4],[.16,.299,1.414],
	[.157,.299,1.42],[.153,.317,1.452],[.145,.338,1.506],
	[.137,.355,1.558],[.123,.373,1.61],[.105,.39,1.676],[.082,.404,1.76],
	[.056,.415,1.844],[.035,.421,1.94],[.009,.425,2.035],[.001,.425,2.067]]
static func hat(a)->void:
	const N:=64
	var first:int=a.verts.size()
	for i in STRAW.size():
		var v=STRAW[i]
		var ribbon:=i>=17 and i<=23
		for k in N:
			var theta:=TAU*k/N
			var x:float=v[0]*cos(theta)
			var z:float=v[0]*sin(theta)
			var h:float=v[1]
			var edge:=smoothstep(.15,.314,v[0])
			var arch:=.009*edge*sin(2.*theta+.52)
			var p:=Vector3(x,h+z*.36-.109*x+arch,z-.013-.278*(h-.192))
			var col:=Color("#e99540") if i%2 else Color("#ffbe64")
			var pixel:=Vector2(821.+x*119.,clampf(73.-(h-.299)*202.,48.,71.))
			var tint:=.52
			if i<=4:
				col=Color("#b86023") if i>=3 else Color("#834219")
				pixel=Vector2(220.-109.*v[0]+1.5*sin(6.*theta),116.+7.*sin(theta))
				tint=.43
			elif i<=8:
				col=Color("#ffe393") if i in [6,7] else Color("#ed983e")
				tint=.12
			if ribbon:
				col=Color("#dc3f2a")
				if i in [17,18,23]:col=Color("#932526")
				if i==20:col=Color("#ec5338")
				pixel=Vector2(821.+x*190.,91.-(h-.248)*260.)
			a.verts.append(p)
			a.normals.append(Vector3(cos(theta),0,sin(theta)))
			a.colors.append(col)
			a.paint(a.verts.size()-1,pixel,tint,-2.-v[2])
		if i:join(a,first+(i-1)*N,N)
	polish(a,first,STRAW.size(),N)
	var center:=Vector3(.138,.318,.071)
	var basis:=Basis(Vector3.UP,.769)*Basis(Vector3.RIGHT,-.251)
	a.puff(center-basis.z*.012,Vector3(.058,.055,.052),Color("#a62d23"))
	for i in 8:
		var theta:=TAU*i/8.+.137
		var bud:=basis*Basis(Vector3.BACK,theta)
		var origin:=center+bud.x*.034
		var start:int=a.verts.size()
		a.puff(origin,Vector3(.052,.037,.027),Color("#fff6e8"))
		for j in range(start,a.verts.size()):
			var r:Vector3=a.verts[j]-origin
			r.z+=.003*pow(r.x/.024,2.)
			a.verts[j]=origin+bud*r
			a.normals[j]=bud*a.normals[j]
			a.colors[j]=Color("#dd8c75").lerp(Color("#fffaf2"),clampf(.55+22.*r.z+6.6*r.x,.0,1.))
	a.puff(center+basis.z*.012,Vector3(.045,.044,.043),Color("#ffb322"))
	a.shape("petal",center+basis.z*.029+basis.y*.009-basis.x*.006,Vector3(.012,.012,.008),Color("#fff07b"))

# Only the braids hairstyle shows the roots normally hidden in the hat.
# Keep these in the accessory batch so other outfits pay no extra cost.
static func braid_crown(a)->void:
	const N:=96
	const STEPS:=22
	var first:int=a.verts.size()
	for i in STEPS:
		var t:=float(i)/(STEPS-1)
		var arc:=1.57*t
		for j in N:
			var theta:=TAU*j/N
			var flow:=theta+.28*sin(3.1*t+.6)+.056*sin(3.*theta)
			var curl:=.5+.5*cos(flow*13.)
			var shine:=.5+.5*sin(7.*t+.4*cos(theta*4.))
			var w:=(.175+.011*curl)*cos(arc)
			var y:=.172+.187*sin(arc)+.105*smoothstep(.22,.85,sin(theta))*pow(1.-t,2.)
			var p:=Vector3(cos(theta)*w,y,1.08*w*sin(theta)-.014)
			p.x+=.028*sin(arc)
			p.z+=.014*pow(t,2.)
			a.verts.append(p)
			a.normals.append(Vector3(cos(arc)*cos(theta),sin(arc),cos(arc)*sin(theta)))
			var col:=HAIR.lerp(Color("#995332"),(.23+.62*shine)*curl)
			a.colors.append(col.darkened(.21*(1.-shine)))
			a.paint(a.verts.size()-1,Vector2.ZERO,0.,-.81-.96*curl)
		if i:join(a,first+(i-1)*N,N)
	polish(a,first,STEPS,N)
