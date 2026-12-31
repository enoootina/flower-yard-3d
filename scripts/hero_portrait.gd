extends RefCounted
## Gardener's head in the new skeleton's local space. The neutral eye line
## passes through y=.15, the underside of the chin through y=.005. The face
## and hat are each a single surface attached to the same head joint.

const SKIN:=Color("#ffb386")
const HAIR:=Color("#311b17")
const LASH:=Color("#371b19")
const PITCH:=.389
const ROLL:=.111
const LEAN:=.278
# Height, half breadth, foremost and rearmost points on the cranium.
const PROFILE:=[
	[.005,.002,.088,.084],[.009,.020,.099,.063],[.015,.036,.108,.032],
	[.022,.050,.114,.003],[.031,.064,.117,-.021],[.042,.078,.120,-.052],
	[.055,.091,.123,-.078],[.069,.102,.126,-.099],[.084,.110,.130,-.113],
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
	var nose:=Vector2(x/.020,(y-.103)/.018)
	var orbit:=Vector2((absf(x)-.057)/.039,(y-.153)/.032)
	var iris:=Vector2((absf(x)-.057)/.024,(y-.149)/.021)
	var lip:=Vector2(x/.048,(y-.062)/.017)
	var cheek:=Vector2((absf(x)-.070)/.041,(y-.102)/.029)
	return (.011*exp(-bridge.length_squared())+.020*exp(-nose.length_squared())
			-.011*exp(-orbit.length_squared())+.008*exp(-iris.length_squared())
			+.009*exp(-lip.length_squared())+.012*exp(-cheek.length_squared()))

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
			var pixel:=Vector2(831.,169.)+Vector2(.989*x+.179*(z-.129),.15-y).rotated(.117)*438.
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
				var tip:=smoothstep(.082,.097,y)*(1.-smoothstep(.016,.033,ax))
				coverage*=maxf(tip,smoothstep(.94,1.23,lip.length()))
			var flush:=Vector2((ax-.087)/.046,(y-.103)/.034)
			var col:=SKIN.lerp(Color("#ec6757"),.52*front*exp(-flush.length_squared()))
			var lower:=1.-smoothstep(.008,.075,y)
			col=col.lerp(Color("#ff9d80"),lower*.44)
			col=col.darkened(.082*(1.-front)+.036*lower+.16*smoothstep(.206,.269,y))
			a.verts.append(Vector3(x,y,z))
			a.colors.append(col.lerp(HAIR.darkened(.29),smoothstep(.227,.246,y)))
			a.normals.append(Vector3(cos(angle),0,sin(angle)))
			a.paint(a.verts.size()-1,pixel,coverage,lerpf(.58,1.,front))
		if row:join(a,first+(row-1)*N,N)
	polish(a,first,PROFILE.size(),N)
	# Relax the abrupt line where the chin turns underneath, keeping
	# the cheek, nose and eyelid normals from the sculpted profile.
	for j in range(first,a.verts.size()):
		var p:Vector3=a.verts[j]
		if p.y>.112:continue
		var soft:Vector3=Vector3(p.x*.81,(p.y-.112)*.52,p.z+.022).normalized()
		var weight:float=(1.-smoothstep(.028,.110,p.y))*smoothstep(-.032,.059,p.z)
		a.normals[j]=a.normals[j].lerp(soft,.59*weight).normalized()
	for sign_side in [-1.,1.]:
		var s:float=sign_side
		ear(a,s)
		if closed:expression_line(a,Vector2(.057*s,.144),.031,.011 if mood=="joy" else -.006,.0044,LASH,.002*s)
	if sad:expression_line(a,Vector2(0,.054),.031,.013,.0047,Color("#a73b37"),0.)
	curls(a)

static func ear(a,s:float)->void:
	# A broad lower lobe flows into the cheek. The folded inner ridge
	# sits high in the shallow bowl, directly beneath the temple locks.
	const ROWS:=[[-.016,.002],[-.008,.80],[.002,1.],[.011,.98],[.016,.76],[.011,.55],[.014,.31],[.010,.001]]
	const N:=16
	var base:int=a.verts.size()
	var basis:=Basis(Vector3.UP,s*.78)
	for i in ROWS.size():
		var row=ROWS[i]
		for k in N:
			var phi:=-TAU*k/N
			var u:float=cos(phi)*row[1]
			var v:float=sin(phi)*row[1]
			var local:=Vector3(.025*u+.007*s*v,.034*v,row[0]-.002*s*u)
			if i>=5:
				local+=Vector3(-s*.002,.006,.0)
				local.x+=s*.006*maxf(0.,-s*u)*(1.-absf(sin(phi)))
				local.z+=.004*maxf(0.,-s*u)
			a.verts.append(Vector3(.111*s,.116,.039)+basis*local)
			a.normals.append(basis.z)
			var col:=Color("#e79177") if i<5 else Color("#ab503b")
			if i==6:
				col=col.lerp(Color("#e88c6a"),clampf(.55-.48*s*cos(phi)+.3*sin(phi),0.,1.))
			a.colors.append(col.darkened(.074+.13*v+.049*u*s))
			a.paint(a.verts.size()-1,Vector2.ZERO,0.,.61)
		if i:join(a,base+(i-1)*N,N)
	polish(a,base,ROWS.size(),N)
	for j in range(base+2*N,a.verts.size()):
		a.normals[j]=a.normals[j].lerp(basis.z,.26).normalized()

# Cross sections follow a smooth centreline. The fourth coordinate is
# the half width. Curl the last few sections inward instead of cutting each
# lock off at a horizontal plane.
# Stations along one chestnut lock in the original portrait, each
# carrying the midpoint and the pixel vector to its outer highlights.
const LOCK_UV:=[
	Vector4(274,110,5,7),Vector4(253,137,5,6),Vector4(247,157,6,6),
	Vector4(238,168,12,6),Vector4(235,181,11,0),Vector4(237,196,10,-3),
	Vector4(250,207,12,-7),Vector4(268,211,12,1),Vector4(264,224,4,7)]

static func wave(a,path:Array,outward:Vector3,thickness:float,shade:float,steps:=17)->void:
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
		var shift:=.114*sin(16.1*shade+outward.x*3.2)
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
			var body:=HAIR.lerp(Color("#75422e"),clampf(.09+shade+.43*x+.19*sin(7.*t),0.,1.))
			var gloss:=(.31+.21*bend)*pow(absf(sin(6.6*t+.7+x*.72)),6.)*edge
			var col:=body.lerp(Color("#e79a5e"),gloss).darkened(.06+.31*(1.-edge)+.19*end)
			a.verts.append(p)
			var shell:=Vector3(p.x,p.y-.15,p.z+.015).normalized()
			a.normals.append((n+tangent*(end-.13)+.29*shell).normalized())
			a.colors.append(col)
			var stamp:=Vector2(uv.x,uv.y)+Vector2(uv.z,uv.w)*x
			a.paint(a.verts.size()-1,stamp,.08+.27*edge,-1.19-.53*x-.067*sin(t*4.))
		if i:join(a,first+(i-1)*N,N)

static func curls(a)->void:
	var crown:int=a.verts.size()
	a.form(Vector3(0,0,-.041),[
		[-.004,.061,.071],[.016,.133,.105],[.064,.165,.135],[.108,.158,.146],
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
		var swing:=.012*sin(phase)
		var drift:=.008*cos(phase)
		var lift:=.010*sin(phase+.6)
		var path:=[]
		for row in [[.246,.122,0.,.044],[.182,.157,swing,.051],[.123,.160,.024+drift,.046],
				[.089,.181,.001,.047],[.059+lift,.184,-.031+drift,.042],
				[.023+lift,.170,-.011,.036],[.008+lift,.151,.021,.022],
				[.025+lift,.137,.046,.001]]:
			var p:Vector3=d*row[1]+tangent*row[2]
			path.append(Vector4(p.x,row[0],p.z-.020,row[3]))
		wave(a,path,d,.89,.11+.14*sin(phase),16)
	for side in [-1.,1.]:
		var s:float=side
		var raise:=.009 if s<0. else .003
		# The longest lock swings outwards below the ear. Its upturned
		# hook and the shorter overlying wisp break the lower silhouette.
		wave(a,[Vector4(.089*s,.296,.059,.032),Vector4(.144*s,.218,.048,.045),
			Vector4(.156*s,.158,.015,.037),Vector4(.186*s,.121+raise,.013,.039),
			Vector4(.199*s,.091+raise,.014,.035),Vector4(.190*s,.061+raise,.020,.031),
			Vector4(.181*s,.030+raise,.029,.022),Vector4(.199*s,.023+raise,.041,.013),
			Vector4(.217*s,.045+raise,.053,.001)],Vector3(.49*s,0.,.87),.86,.22,23)
		wave(a,[Vector4(.14*s,.225,.051,.027),Vector4(.161*s,.17,.023,.032),
			Vector4(.154*s,.126,.003,.024),Vector4(.15*s,.078,.013,.031),
			Vector4(.150*s,.050,.023,.029),Vector4(.121*s,.026,.011,.024),
			Vector4(.099*s,.033,.009,.001)],Vector3(.34*s,0.,.94),1.,.04,18)
		wave(a,[Vector4(.152*s,.193,.007,.015),Vector4(.174*s,.142,.037,.017),
			Vector4(.207*s,.111+raise,.041,.019),Vector4(.216*s,.085+raise,.050,.016),
			Vector4(.206*s,.061+raise,.054,.013),Vector4(.188*s,.043+raise,.053,.010),
			Vector4(.179*s,.020+raise,.030,.001)],Vector3(.49*s,0.,.87),.75,.39,18)
		# Follow the temple around the eye, turning the tip back into the
		# hairline above the ear. Leave space for the outermost eyelash.
		wave(a,[Vector4(.081*s,.269,.121,.026),Vector4(.125*s,.195,.092,.021),
			Vector4(.116*s,.159,.070,.013),Vector4(.111*s,.144,.062,.010),
			Vector4(.109*s,.134,.055,.006),Vector4(.115*s,.134,.042,.001)],
			Vector3(.56*s,0.,.83),.8,-.01,12)
	# The high part descends over the brow, billows above the ear and
	# tapers into an upturned wisp. The smaller ridge follows its upper edge.
	wave(a,[Vector4(.016,.296,.104,.045),Vector4(-.020,.280,.132,.039),
		Vector4(-.054,.253,.152,.029),Vector4(-.099,.225,.138,.025),
		Vector4(-.134,.222,.122,.025),Vector4(-.160,.199,.085,.023),
		Vector4(-.147,.156,.037,.005)],Vector3(0,0,1),.90,.13,24)
	wave(a,[Vector4(.013,.302,.111,.014),Vector4(-.022,.267,.155,.018),
		Vector4(-.071,.223,.165,.019),Vector4(-.116,.221,.142,.017),
		Vector4(-.154,.212,.109,.016),Vector4(-.166,.185,.084,.013),
		Vector4(-.150,.165,.063,.001)],Vector3(.0,.0,1),.78,.23,21)
	wave(a,[Vector4(.009,.293,.115,.045),Vector4(.055,.277,.140,.043),
		Vector4(.107,.231,.118,.027),Vector4(.154,.197,.089,.026),
		Vector4(.165,.173,.077,.020),Vector4(.154,.151,.058,.014),
		Vector4(.132,.156,.041,.002)],Vector3(.31,0.,.95),1.12,.08,18)
	# Compress only the roots enclosed in the hat. The brim is inclined
	# around both axes so its back edge sits lower than the temple.
	for i in range(crown,a.verts.size()):
		var p:Vector3=a.verts[i]
		# Leave the small ear in front of the side locks.
		if absf(p.x)>.124 and p.z>-.032:
			var hollow:=smoothstep(.078,.122,p.y)*(1.-smoothstep(.122,.169,p.y))
			p.z-=.027*hollow*smoothstep(-.046,.078,p.z)*smoothstep(.124,.160,absf(p.x))
			a.verts[i]=p
		# Invert the pitch/shear used to place the straw rings.
		var h:float=(p.y-PITCH*(p.z+.013)+ROLL*p.x+PITCH*LEAN*.192)/(1.+PITCH*LEAN)
		var forward:=p.z+.013+LEAN*(h-.192)
		var d:=Vector2(p.x,forward).length()
		var roof:=.226-.055*smoothstep(.148,.296,d)+.161*(1.-smoothstep(.084,.161,d))
		var limit:=roof-.042
		if h>limit:
			h=limit+.042*tanh((h-limit)/.042)
			p.z=forward-.013-LEAN*(h-.192)
			p.y=h+PITCH*forward-ROLL*p.x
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
			var p:=Vector3(x+.023*smoothstep(.226,.413,h),h+z*PITCH-ROLL*x+arch,z-.013-LEAN*(h-.192))
			var col:=Color("#cc7f37") if i%2 else Color("#f1a654")
			var pixel:=Vector2(821.+x*119.,clampf(73.-(h-.299)*202.,48.,71.))
			var tint:=.52
			if i<=4:
				col=Color("#ed9a50") if i>=3 else Color("#b16e35")
				pixel=Vector2(220.-109.*v[0]+1.5*sin(6.*theta),116.+7.*sin(theta))
			elif i<=8:
				col=Color("#ffe393") if i in [6,7] else Color("#ed983e")
				tint=.12
			if ribbon:
				col=Color("#ad251f")
				if i in [17,18,23]:col=Color("#771d1a")
				if i==20:col=Color("#c12b26")
				pixel=Vector2(821.+x*190.,91.-(h-.248)*260.)
				tint=.33
			a.verts.append(p)
			a.normals.append(Vector3(cos(theta),0,sin(theta)))
			a.colors.append(col)
			a.paint(a.verts.size()-1,pixel,tint,-2.-v[2])
		if i:join(a,first+(i-1)*N,N)
	polish(a,first,STRAW.size(),N)
	var center:=Vector3(.125,.337,.103)
	var basis:=Basis(Vector3.UP,.558)*Basis(Vector3.RIGHT,-.295)
	a.puff(center-basis.z*.012,Vector3(.058,.055,.052),Color("#a62d23"))
	# Domed petals with an upturned edge, shaded into the base of
	# the daisy. A rounded section keeps the outer rim smooth in profile.
	const SIDES:=14
	const BANDS:=9
	for i in 8:
		var theta:=TAU*i/8.+.137
		var bud:=basis*Basis(Vector3.BACK,theta)
		var origin:=center+bud.x*.033
		var start:int=a.verts.size()
		for ring in BANDS:
			var lat:=lerpf(-1.569,1.569,float(ring)/(BANDS-1))
			for k in SIDES:
				var lon:=-TAU*k/SIDES
				var normal:=Vector3(cos(lon)*cos(lat),sin(lon)*cos(lat),sin(lat))
				var r:=normal*Vector3(.025,.019,.015)
				r.z+=.003*normal.x*normal.x
				a.verts.append(origin+bud*r)
				a.normals.append(bud*(normal/Vector3(.025,.019,.015)).normalized())
				a.colors.append(Color("#bd827c").lerp(Color("#fff1ee"),clampf(.42+23.*r.z+6.6*r.x,.0,1.)))
			if ring:join(a,start+(ring-1)*SIDES,SIDES)
	a.puff(center+basis.z*.012,Vector3(.039,.039,.037),Color("#ffb322"))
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
			var y:=.160+.199*sin(arc)+.086*smoothstep(.28,.92,sin(theta))*pow(1.-t,2.)
			var p:=Vector3(cos(theta)*w,y,1.08*w*sin(theta)-.014)
			p.x+=.011*sin(arc)
			p.z+=.014*pow(t,2.)
			a.verts.append(p)
			a.normals.append(Vector3(cos(arc)*cos(theta),sin(arc),cos(arc)*sin(theta)))
			var col:=HAIR.lerp(Color("#995332"),(.23+.62*shine)*curl)
			a.colors.append(col.darkened(.21*(1.-shine)))
			a.paint(a.verts.size()-1,Vector2.ZERO,0.,-.81-.96*curl)
		if i:join(a,first+(i-1)*N,N)
	polish(a,first,STEPS,N)
