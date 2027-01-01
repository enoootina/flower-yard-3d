extends RefCounted
## Gardener's head in the new skeleton's local space. The neutral eye line
## passes through y=.15, the underside of the chin through y=.005. The face
## and hat are each a single surface attached to the same head joint.

const Mouth=preload("res://scripts/hero_mouth.gd")
const SKIN:=Color("#ffb386")
const HAIR:=Color("#311b17")
const LASH:=Color("#371b19")
const PITCH:=.389
const ROLL:=.111
const LEAN:=.278
# Height, half breadth, foremost and rearmost points on the cranium.
const PROFILE:=[
	[.005,.002,.088,.084],[.009,.020,.101,.069],[.015,.034,.110,.047],
	[.022,.048,.115,.021],[.031,.061,.120,-.004],[.042,.073,.1245,-.031],
	[.055,.088,.127,-.057],[.069,.099,.128,-.081],[.084,.108,.130,-.102],
	[.094,.113,.132,-.114],[.102,.117,.133,-.123],[.110,.119,.133,-.128],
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
	var bridge:=Vector2(x/.019,(y-.124)/.033)
	var nose:=Vector2(x/.0215,(y-.103)/.0215)
	var orbit:=Vector2((absf(x)-.057)/.039,(y-.153)/.032)
	var iris:=Vector2((absf(x)-.057)/.024,(y-.149)/.021)
	var muzzle:=Vector2(x/.042,(y-.054)/.027)
	var cheek:=Vector2((absf(x)-.070)/.044,(y-.102)/.034)
	var wing:=Vector2((absf(x)-.014)/.009,(y-.096)/.007)
	var furrow:=Vector2((absf(x)-.012)/.007,(y-.093)/.004)
	var dimple:=Vector2((absf(x)-.045)/.011,(y-.077)/.012)
	return (.011*exp(-bridge.length_squared())+.0168*exp(-nose.length_squared())
			-.011*exp(-orbit.length_squared())+.008*exp(-iris.length_squared())
			+.0035*exp(-muzzle.length_squared())+.0152*exp(-cheek.length_squared())
			+.0028*exp(-wing.length_squared())-.0024*exp(-furrow.length_squared())
			-.0022*exp(-dimple.length_squared()))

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

# Surface of the globe between the inner and outer canthus. The eye
# follows the cheek and the eyelid. Only the iris shifts with the gaze.
# The polar rings form a smooth lens with a rolled upper lid and a fine
# lower waterline. The dome disappears completely beneath a closed lid.
static func cornea(a,eyes:Vector4,gaze:Vector2,male:bool)->void:
	const N:=20
	const RADII:=[.34,.66,.9,1.,1.014]
	var w:=.0318*eyes.x
	var height:=.0269*eyes.y
	var iris:=minf(.0245*eyes.y,.0236*eyes.x)
	for side in [-1.,1.]:
		var start:int=a.verts.size()
		var look:=Vector2(gaze.x*.00081-.00215*side,.00082*gaze.y+.0031*eyes.y)
		for j in 1+RADII.size():
			var r:float=.0 if j==0 else RADII[j-1]
			var count:=1 if j==0 else N
			for i in count:
				var t:=TAU*i/N
				var u:=r*cos(t)
				var v:=r*sin(t)
				var dx:=u*w
				var rise:float=eyes.z*.001*u*side
				# The lower lid is lifted by the cheek, with a shallower
				# contour near the inner corner and a longer outer tail.
				var dy:=v*height*(1.08 if v>.0 else (.68 if male else .80))
				dy*=1.-.106*u*u
				dy+=rise+.0018*u*u
				var x:float=.056*side+dx
				var y:=.148+dy
				var z:=surface(x,y)+.0037+(.006+.0025*eyes.y)*(1.-r*r)
				z+=.00095*v*smoothstep(.71,.96,r)
				if r>1.:
					# Close the edge into the socket. In profile the lip of
					# the lid meets the cheek instead of ending in midair.
					y+=.00135*maxf(.0,v)
					z-=.0058
				var normal:=Vector3(.32*side+.69*u,.66*v,.98).normalized()
				var coord:=(Vector2(dx,dy)-look)/iris
				coord.y*=.956
				a.verts.append(Vector3(x,y,z))
				a.colors.append(Color("#3a1c17") if coord.length()<1. or r>.97 else Color("#ffefd9"))
				a.normals.append(normal)
				var pixel:=(Vector2(.5,.5)+coord*.25)*Vector2(1536.,1024.)
				a.paint(a.verts.size()-1,pixel,0.,3.+r)
				if j==1:
					var v0:=start+1+i
					var v1:=start+1+(i+1)%N
					a.indices.append_array(PackedInt32Array([start,v1,v0]))
			if j>=2:join(a,start+1+(j-2)*N,N)

static func face(a,mood:String,blink:bool,with_bob:=true,open_eyes:=false)->void:
	# Keep all 28 front segments around the eyes. Fewer samples on the
	# hidden back of the skull leave room for the mouth in one draw.
	const N:=37
	const FRONT:=28
	const LO:=3
	const HI:=8
	const LEFT:=8
	const RIGHT:=20
	const CORNER:=7
	var closed:=blink or (mood=="joy" and not open_eyes)
	var smile:=.0 if mood=="sad" else (1. if mood=="joy" else .47)
	var lattice:=PackedVector3Array()
	var ids:=PackedInt32Array()
	var rim:=PackedInt32Array()
	for row in PROFILE.size():
		var band=PROFILE[row]
		var y:float=band[0]
		for k in N:
			var angle:=PI*k/FRONT if k<=FRONT else PI+PI*(k-FRONT)/(N-FRONT)
			var x:float=cos(angle)*band[1]
			var front:=smoothstep(.15,.55,sin(angle))
			var z:=lerpf(band[3],band[2],.5+.5*sin(angle))
			# Curve the jaw inward below the lobe. Keep the painted
			# expression and the eyelash anchors on the original surface.
			var jaw:=smoothstep(.015,.055,y)*(1.-smoothstep(.082,.124,y))
			x*=1.-.104*jaw*(1.-smoothstep(.013,.071,z))
			z+=front*feature(x,y)
			# Raise the cheeks slightly with the corners of the smile.
			var lift:=Vector2((absf(x)-.061)/.031,(y-.100)/.025)
			var cheek:=front*smile*exp(-lift.length_squared())
			z+=.0036*cheek
			var pos:=Vector3(x,y+.0052*cheek,z)
			lattice.append(pos)
			if row>LO and row<HI and k>LEFT and k<RIGHT:
				ids.append(-1)
				continue
			ids.append(a.verts.size())
			# The original sheet has a slight turn and tilt. Rotate the eye
			# baseline back to horizontal and keep coverage away from the hair.
			var pixel:=Vector2(831.,169.)+Vector2(.989*x+.179*(z-.129),.15-y).rotated(.117)*438.
			var ax:=absf(x)
			var edge:=.108-.031*smoothstep(.183,.25,y)-.051*(1.-smoothstep(.03,.104,y))
			var coverage:=front*(1.-smoothstep(edge-.021,edge,ax))*smoothstep(.012,.036,y)
			coverage*=1.-smoothstep(.222,.259,y)
			if x>0.:coverage*=1.-smoothstep(.073,.092,x)*smoothstep(.17,.198,y)
			if x>0.:coverage*=1.-smoothstep(.077,.095,x)*(1.-smoothstep(.138,.166,y))
			# The underlying complexion stays intact when the eye closes.
			var lid:=Vector2((ax-.056)/.047,(y-.151)/.033)
			coverage*=smoothstep(.94,1.24,lid.length())
			# Discard every atlas sample of the original painted mouth.
			# Keep the nose and cheek colour outside the lip contour.
			if y<=.084:coverage*=smoothstep(.050,.069,ax)
			var flush:=Vector2((ax-.087)/.046,(y-.103)/.034)
			var col:=SKIN.lerp(Color("#f06958"),.61*front*exp(-flush.length_squared()))
			# Grazing views reveal the round cheek under the temple.
			# Keep the atlas away from the back corner of the eye.
			coverage*=1.-.30*front*exp(-flush.length_squared())
			var lower:=1.-smoothstep(.008,.075,y)
			col=col.lerp(Color("#ff9d80"),lower*.44)
			col=col.lerp(Color("#c75541"),front*.22*exp(-Vector2((ax-.048)/.009,(y-.076)/.012).length_squared()))
			# Rose-brown crease above the lid, plus a tint where the wing
			# of the nose meets the cheek and a small lifted bridge glint.
			var orbit:=Vector2((ax-.057)/.034,(y-.149)/.034)
			var shadow:=exp(-pow((orbit.length()-.932)/.33,2.))*smoothstep(-.18,.59,orbit.y)
			col=col.lerp(Color("#963d2a"),front*.51*shadow)
			var dimple:=exp(-Vector2((ax-.015)/.0064,(y-.094)/.0048).length_squared())
			var tip:=exp(-Vector2((x+.005)/.012,(y-.111)/.009).length_squared())
			col=col.lerp(Color("#84261f"),front*.48*dimple).lerp(Color("#ffe7c0"),.4*front*tip)
			# Match the warm half-tone of the surrounding cheek where
			# the cheek paint fades out above the chin.
			var chin:=front*(1.-smoothstep(.046,.077,ax))*smoothstep(.009,.027,y)*(1.-smoothstep(.062,.102,y))
			col=col.lerp(Color("#e79b7d"),chin*.84)
			col=col.darkened(.082*(1.-front)+.036*lower+.16*smoothstep(.206,.269,y))
			var recess:=Vector2((z-.024)/.046,(y-.105)/.053)
			col=col.darkened(.17*exp(-recess.length_squared()))
			# A curved hairline meets the swept lock above the ear. Skin
			# should never peek through the parting under the brim.
			var temple:=smoothstep(.074,.118,ax)*(1.-smoothstep(.073,.128,z))
			var line:=.232-.070*temple
			var scalp:=smoothstep(line-.010,line+.008,y)
			a.verts.append(pos)
			a.colors.append(col.lerp(HAIR,scalp))
			a.normals.append(Vector3(cos(angle),0,sin(angle)))
			a.paint(a.verts.size()-1,pixel,coverage*(1.-scalp),lerpf(.58,1.,front))
	# Stitch the regular strips except for the mouth opening. Use the
	# uncut lattice to keep the boundary normals continuous with the skin.
	for row in PROFILE.size():
		for k in N:
			var idx:=row*N+k
			var at:=ids[idx]
			if at<0:continue
			var nxt:=row*N+(k+1)%N
			if row<PROFILE.size()-1 and not (row>=LO and row<HI and k>=LEFT and k<RIGHT):
				a.indices.append_array(PackedInt32Array([at,ids[nxt],ids[idx+N],ids[nxt],ids[nxt+N],ids[idx+N]]))
			var across:=lattice[nxt]-lattice[row*N+(k+N-1)%N]
			var along:=lattice[idx+(N if row+1<PROFILE.size() else 0)]-lattice[idx-(N if row else 0)]
			var p:=lattice[idx]
			var soft:=Vector3(p.x*.81,(p.y-.112)*.52,p.z+.022).normalized()
			var weight:float=(1.-smoothstep(.028,.110,p.y))*smoothstep(-.032,.059,p.z)
			a.normals[at]=along.cross(across).normalized().lerp(soft,.59*weight).normalized()
	# Seal both tiny end rings of the skull. Reuse the boundary
	# vertices and their normals so the chin is smooth from below.
	var crown:=(PROFILE.size()-1)*N
	for k in range(1,N-1):
		a.indices.append_array(PackedInt32Array([ids[0],ids[k+1],ids[k],ids[crown],ids[crown+k],ids[crown+k+1]]))
	# Counterclockwise from the right corner, through the upper lip first.
	for r in range(CORNER,HI):rim.append(ids[r*N+LEFT])
	for c in range(LEFT,RIGHT):rim.append(ids[HI*N+c])
	for r in range(HI,LO,-1):rim.append(ids[r*N+RIGHT])
	for c in range(RIGHT,LEFT,-1):rim.append(ids[LO*N+c])
	for r in range(LO,CORNER):rim.append(ids[r*N+LEFT])
	Mouth.sculpt(a,rim,RIGHT-LEFT+2*(HI-CORNER),mood,surface)
	for sign_side in [-1.,1.]:
		var s:float=sign_side
		ear(a,s)
		if closed:expression_line(a,Vector2(.057*s,.144),.031,.011 if mood=="joy" else -.006,.0044,LASH,.002*s)
	if with_bob:
		if not closed:
			cornea(a,Vector4(1.,1.,2.,.0),Vector2(.9,-.47) if open_eyes else Vector2(.0,1.95),false)
		curls(a)

static func ear(a,s:float)->void:
	# A broad lower lobe flows into the cheek. The folded inner ridge
	# sits high in the shallow bowl, directly beneath the temple locks.
	const ROWS:=[[-.016,.002],[-.008,.80],[.002,1.],[.011,.98],[.016,.76],[.011,.55],[.014,.31],[.010,.001]]
	const N:=13
	var base:int=a.verts.size()
	var basis:=Basis(Vector3.UP,s*.88)
	for i in ROWS.size():
		var row=ROWS[i]
		for k in N:
			var phi:=-TAU*k/N
			var u:float=cos(phi)*row[1]
			var v:float=sin(phi)*row[1]
			var local:=Vector3(.0235*u*(1.+.11*v)+.006*s*v,.033*v,row[0]-.002*s*u)
			if i>=5:
				local+=Vector3(-s*.002,.006,.0)
				local.x+=s*.006*maxf(0.,-s*u)*(1.-absf(sin(phi)))
				local.z+=.004*maxf(0.,-s*u)
			a.verts.append(Vector3(.108*s,.116,.044)+basis*local)
			a.normals.append(basis.z)
			var col:=Color("#ed987b") if i<5 else Color("#ae513d")
			if i==6:
				col=col.lerp(Color("#e88c6a"),clampf(.55-.48*s*cos(phi)+.3*sin(phi),0.,1.))
			a.colors.append(col.darkened(.056+.093*v+.049*u*s))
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
			var ridge:=cos(3.*theta+1.15*sin(PI*t))
			var curl:=smoothstep(.02,.23,t)*(1.-.53*end)
			var loft:=curl*(.062*z+.049*sin(6.6*t+.5*x))
			var p:=curve[i]+(across*(x+loft)+forward*z*thickness)*widths[i]*(1.+.056*ridge)
			# Taper the roots into the hairline, including in the low side views.
			if i==0:p=curve[i].lerp(p,.39)
			var edge:=.50+.41*z+.09*x
			var body:=HAIR.lerp(Color("#83442b"),clampf(.18+shade+.29*x+.16*sin(7.*t)+.11*ridge,0.,1.))
			var gloss:=(.42+.18*bend)*pow(absf(sin(6.2*t+.7+x*.55)),4.)*edge
			gloss+=.07*curl*pow(maxf(.0,sin(theta+.23)),4.)
			var col:=body.lerp(Color("#f4ac73"),gloss).darkened(.044+.29*(1.-edge)+.08*end)
			a.verts.append(p)
			var shell:=Vector3(p.x,p.y-.15,p.z+.015).normalized()
			a.normals.append((n+tangent*(end-.13)+.48*shell).normalized())
			a.colors.append(col)
			var stamp:=Vector2(uv.x,uv.y)+Vector2(uv.z,uv.w)*x
			a.paint(a.verts.size()-1,stamp,.08+.27*edge,-1.19-.53*x-.067*sin(t*4.))
		if i:join(a,first+(i-1)*N,N)

static func curls(a)->void:
	var crown:int=a.verts.size()
	const LINING_STEPS:=16
	# Round occiput with a short, tapered nape. The lining is recessed
	# within the curls, far enough forward to meet the neck in profile.
	a.form(Vector3(0,0,-.025),[
		[-.007,.036,.038],[.008,.080,.067],[.033,.112,.095],[.068,.130,.115],
		[.106,.135,.124],[.148,.139,.135],[.189,.148,.150],[.225,.148,.152],
		[.262,.139,.159],[.293,.110,.133],[.315,.083,.101],[.330,.051,.059],
		[.336,.031,.034],[.338,.00006,.00006]],HAIR.darkened(.21),LINING_STEPS)
	for i in range(crown,a.verts.size()):
		var p:Vector3=a.verts[i]
		var front:=smoothstep(-.044,.092,p.z)
		p.z-=.051*(1.-smoothstep(.102,.181,p.y))*front
		var u:=smoothstep(.199,.327,p.y)
		var part:=front*(1.-smoothstep(.032,.086,absf(p.x)))
		p.z+=.022*u-.018*part*(1.-smoothstep(.225,.285,p.y))
		a.verts[i]=p
		var stripe:=sin(27.*p.x+12.*p.z+1.6*u)
		a.colors[i]=HAIR.lerp(Color("#73422c"),.21+.19*stripe).darkened(.14-.11*stripe)
		a.paint(i,Vector2(238.+p.x*52.+stripe*4.,196.-u*28.),.39*u,-1.15+.48*sin(p.x*46.+p.z*14.))
	polish(a,crown,14,LINING_STEPS)
	# The rear locks overlap diagonally and turn in towards the nape.
	# Stagger the bends so the ends do not read as a horizontal shelf.
	for i in 8:
		var angle:float=lerpf(-1.44,1.44,float(i)/7.)
		var d:=Vector3(sin(angle),0.,-cos(angle))
		var tangent:=Vector3(cos(angle),0.,sin(angle))
		var phase:=i*1.72
		var swing:=.027*sin(phase)
		var drift:=.012*cos(phase)
		var lift:=.009*sin(phase+.6)+.010*absf(d.x)
		var path:=[]
		for row in [[.250,.113,.15*swing,.038],[.187,.139,.014+drift,.045],
				[.133,.138,.005+swing,.042],[.090,.148,-.016+drift,.042],
				[.052+lift,.146,-.006+drift,.038],[.022+lift,.126,.032+swing,.032],
				[.009+lift,.104,.032,.024],[.021+lift,.088,.010,.008],
				[.036+lift,.090,-.004,.001]]:
			var p:Vector3=d*row[1]+tangent*row[2]
			path.append(Vector4(p.x,row[0],p.z-.013,row[3]))
		wave(a,path,d,.84,.14+.14*sin(phase),14)
	for side in [-1.,1.]:
		var s:float=side
		var raise:=.007 if s<0. else .0
		# The outer curl sits behind the pinna. The fullest part of the
		# wave sits below ear level, then rolls in towards the neckline.
		wave(a,[Vector4(.086*s,.276,.038,.033),Vector4(.127*s,.211,.030,.040),
			Vector4(.140*s,.167,.006,.034),Vector4(.142*s,.131,-.016,.031),
			Vector4(.168*s,.096+raise,-.014,.033),Vector4(.162*s,.072+raise,.002,.033),
			Vector4(.148*s,.046+raise,.018,.030),Vector4(.132*s,.024+raise,.021,.023),
			Vector4(.145*s,.013+raise,.014,.014),Vector4(.161*s,.027+raise,.007,.001)],
			Vector3(.60*s,0.,.80),.83,.23,22)
		# Tuck one lock behind the ear, bringing the lower arc forward
		# under the lobe to cover the transition from jaw to neck.
		wave(a,[Vector4(.118*s,.222,.063,.030),Vector4(.132*s,.171,.025,.025),
			Vector4(.126*s,.130,.000,.023),Vector4(.124*s,.100,.009,.023),
			Vector4(.120*s,.078,.032,.022),Vector4(.106*s,.059,.042,.024),
			Vector4(.092*s,.032,.027,.024),Vector4(.075*s,.021,.004,.016),
			Vector4(.062*s,.030,-.001,.001)],Vector3(.34*s,0.,.94),1.,.08,19)
		# A slim wisp catches the light on the outside of the wave.
		wave(a,[Vector4(.109*s,.254,.050,.014),Vector4(.147*s,.166,.020,.017),
			Vector4(.157*s,.129,.005,.015),Vector4(.181*s,.104+raise,.011,.016),
			Vector4(.189*s,.088+raise,.022,.015),Vector4(.177*s,.060+raise,.034,.013),
			Vector4(.165*s,.049+raise,.037,.011),Vector4(.166*s,.031+raise,.029,.007),
			Vector4(.181*s,.036+raise,.023,.001)],Vector3(.53*s,0.,.85),.75,.39,19)
		# Follow the temple around the eye, turning the tip back into the
		# hairline above the ear. Leave space for the outermost eyelash.
		wave(a,[Vector4(.081*s,.269,.121,.026),Vector4(.128*s,.200,.092,.021),
			Vector4(.116*s,.163,.068,.015),Vector4(.112*s,.146,.068,.009),
			Vector4(.108*s,.133,.068,.005),Vector4(.104*s,.129,.072,.001)],
			Vector3(.56*s,0.,.83),.8,-.01,12)
		# A broken S-shaped curl peeks forward below the ear and catches
		# the edge light before turning back into the larger wave.
		var a_y:=.004 if s<0. else -.003
		wave(a,[Vector4(.146*s,.139,.014,.006),Vector4(.154*s,.11,.029,.009),
			Vector4(.139*s,.075+a_y,.050,.013),Vector4(.122*s,.059+a_y,.054,.013),
			Vector4(.120*s,.036+a_y,.053,.012),Vector4(.141*s,.018+a_y,.043,.009),
			Vector4(.153*s,.024+a_y,.039,.006),Vector4(.153*s,.031+a_y,.04,.0007)],
			Vector3(.47*s,.1,.87),.72,.34,15)
	# Bridge the high side of the part to the temple. This lock lies
	# under the fringe and keeps the lining hidden during a head turn.
	wave(a,[Vector4(-.036,.304,.094,.021),Vector4(-.075,.271,.126,.032),
		Vector4(-.111,.247,.100,.035),Vector4(-.139,.220,.073,.032),
		Vector4(-.144,.195,.041,.023),Vector4(-.129,.161,.025,.002)],
		Vector3(-.69,.06,.72),.87,.14,14)
	# The high part descends over the brow, billows above the ear and
	# tapers into an upturned wisp. The smaller ridge follows its upper edge.
	wave(a,[Vector4(.020,.291,.090,.042),Vector4(-.020,.276,.116,.039),
		Vector4(-.058,.252,.136,.030),Vector4(-.104,.226,.126,.024),
		Vector4(-.133,.214,.110,.024),Vector4(-.149,.192,.086,.022),
		Vector4(-.147,.156,.037,.005)],Vector3(0,0,1),.90,.13,24)
	wave(a,[Vector4(.013,.288,.114,.014),Vector4(-.025,.255,.154,.018),
		Vector4(-.066,.242,.162,.018),Vector4(-.119,.223,.140,.016),
		Vector4(-.147,.215,.111,.014),Vector4(-.154,.185,.089,.010),
		Vector4(-.140,.166,.081,.001)],Vector3(.0,.0,1),.78,.23,21)
	wave(a,[Vector4(.009,.298,.092,.046),Vector4(.055,.265,.126,.036),
		Vector4(.102,.240,.119,.025),Vector4(.137,.202,.096,.022),
		Vector4(.143,.174,.079,.019),Vector4(.138,.157,.067,.012),
		Vector4(.130,.158,.037,.001)],Vector3(.31,0.,.95),1.12,.08,18)
	# Compress only the roots enclosed in the hat. The brim is inclined
	# around both axes so its back edge sits lower than the temple.
	for i in range(crown,a.verts.size()):
		var p:Vector3=a.verts[i]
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
