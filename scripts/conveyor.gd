extends "res://scripts/heirloom.gd"
## Twin roller bed. All elbows and tote paths use the same centre of
## curvature. An intermediate outlet replaces the outside half of the bend
## with a through lane, a flush brass transfer plate and a second fan.
const TRUNK:=-11.94
const R:=.987
const LANE:=.254
const TOP:=.073
const STEPS:=16
const FRAME:=Color("#14655d")
const ENAMEL:=Color("#31967f")
const EDGE:=Color("#80c6a2")
const BRASS:=Color("#e9a845")
const TIP:=Color("#ffdd85")
const PAD:=Color("#34494a")
const SLAT:=Color("#dbdac2")
const SHADE:=Color("#93a79e")
const SUPPORT:=Color("#995432")
const U:=Vector3.UP
const X:=Vector3.RIGHT
const Z:=Vector3.BACK

static func pivot(at:Vector3,side:float)->Vector3:
	# Positive side is a turn from the west towards a workshop, negative
	# is its mirror at the warehouse or the other half of a junction.
	return Vector3(at.x-side*R,at.y,TRUNK+R)

static func inward(angle:float,side:float)->Vector3:
	return Vector3(-side*sin(angle),0,cos(angle))

static func lane_path(store:Vector3,shop:Vector3,back:bool)->Dictionary:
	var offset:=-LANE if back else LANE
	var level:=U*TOP
	var radius:=R-offset
	var points:=PackedVector3Array([store+X*offset+level])
	var headings:=PackedFloat32Array([PI])
	for end in [false,true]:
		var side:=1. if end else -1.
		var centre:=pivot(shop if end else store,side)+level
		for i in STEPS+1:
			var angle:=PI*.5*(i if end else STEPS-i)/STEPS
			points.append(centre-inward(angle,side)*radius)
			headings.append(PI*.5-side*angle)
	points.append(shop-X*offset+level)
	headings.append(0.)
	if back:
		points.reverse()
		headings.reverse()
		for i in headings.size():headings[i]+=PI
	var stops:=PackedFloat32Array([0.])
	for i in range(1,points.size()):
		stops.append(stops[-1]+points[i-1].distance_to(points[i]))
	var lane:={"path":points,"yaw":headings,"stops":stops}
	# A returning tote crosses the outgoing straight at its own junction.
	# Compute its crossing on the same sampled curve used for rendering.
	if back:
		for i in range(1,STEPS+2):
			if points[i].z>TRUNK+LANE:continue
			var u:=inverse_lerp(points[i-1].z,points[i].z,TRUNK+LANE)
			lane.cross_x=lerpf(points[i-1].x,points[i].x,u)
			lane.cross_at=lerpf(stops[i-1],stops[i],u)
			break
	else:
		lane.start_x=points[STEPS+1].x
		lane.end_x=points[STEPS+2].x
		lane.start_at=stops[STEPS+1]
	return lane

# Sweep a section between two neighbouring radial lines. The same profile
# makes straight slats and tapered ones, with no overlapping box ends.
func strip(a:Vector3,b:Vector3,n:Vector3,v:Vector3,w:float,y:float,e:float,h:float,col:Color)->void:
	var p:=a+n*w+U*y
	var q:=b+v*w+U*y
	var r:=b+v*e+U*h
	var s:=a+n*e+U*h
	if (b-a).cross(n).y<0.:quad(p,q,r,s,col)
	else:quad(s,r,q,p,col)

func half_bed(a:Vector3,b:Vector3,n:Vector3,v:Vector3)->void:
	strip(a,b,n,v,0.,.008,.492,.008,PAD)
	strip(a,b,n,v,.48,.008,.48,.088,FRAME)
	strip(a,b,n,v,.48,.088,.50,.108,EDGE)
	strip(a,b,n,v,.50,.108,.54,.108,ENAMEL)
	strip(a,b,n,v,.54,.108,.562,.082,FRAME)
	strip(a,b,n,v,.562,.082,.562,.04,BRASS)
	strip(a,b,n,v,.562,.04,.562,-.106,FRAME)
	strip(a,b,n,v,.562,-.106,.526,-.145,PAD)
	strip(a,b,n,v,.526,-.145,0.,-.145,PAD)
	strip(a,b,n,v,0.,.054,.024,.054,TIP)
	strip(a,b,n,v,.024,.054,.03,.008,BRASS)

func roller(a:Vector3,b:Vector3,n:Vector3,v:Vector3,i:int)->void:
	var tone:=SLAT.lightened(.064*(i%3))
	# Three facets catch the light along each roller. Gaps follow the
	# tangent so the return side opens out like a fan on tight bends.
	var p:=a.lerp(b,.085)
	var q:=a.lerp(b,.23)
	var r:=a.lerp(b,.77)
	var s:=a.lerp(b,.915)
	var l:=n.lerp(v,.085)
	var f:=n.lerp(v,.23)
	var g:=n.lerp(v,.77)
	var j:=n.lerp(v,.915)
	strip(p-U*.027,q,l,f,.037,.035,.474,.035,SHADE)
	strip(q,r,f,g,.037,.035,.474,.035,tone)
	strip(r,s-U*.027,g,j,.037,.035,.474,.035,Color("#afbbac"))

func legs(at:Vector3,n:Vector3)->void:
	var turn:=Vector3(0,atan2(-n.z,n.x),0)
	for signum in [-1,1]:
		var side:Vector3=n*signum
		var point:=at+side*.423
		shape("box",point-U*.28,Vector3(.126,.344,.132),SUPPORT,turn)
		shape("box",point-U*.417,Vector3(.218,.118,.24),FRAME,turn)
		shape("box",point-U*.344,Vector3(.156,.046,.169),BRASS,turn)
		shape("box",at+side*.55-U*.014,Vector3(.065,.211,.148),BRASS,turn)
		shape("post",at+side*.542+U*.103,Vector3(.084,.036,.084),TIP)

func run_bed(a:Vector3,b:Vector3,single:=false)->void:
	var length:=a.distance_to(b)
	if length<.0001:return
	var n:=(b-a).normalized().cross(U)
	if single:n=-n
	var count:=maxi(1,roundi(length/.22))
	var sides:=[n] if single else [n,-n]
	for v in sides:
		half_bed(a,b,v,v)
		for i in count:
			roller(a.lerp(b,float(i)/count),a.lerp(b,float(i+1)/count),v,v,i)
	if length>.48 and not single:
		var feet:=ceili(length/1.94)
		for i in feet:legs(a.lerp(b,(i+.5)/feet),n)

func elbow(at:Vector3,side:float,fork:bool)->void:
	var centre:=pivot(at,side)
	var hub:=Vector3(at.x,at.y+.008,TRUNK)
	for i in STEPS:
		var n:=inward(PI*.5*i/STEPS,side)
		var v:=inward(PI*.5*(i+1)/STEPS,side)
		var a:=centre-n*R
		var b:=centre-v*R
		half_bed(a,b,n,v)
		if fork:
			if side<0.:triangle(hub,a+U*.008,b+U*.008,FRAME)
			else:triangle(hub,b+U*.008,a+U*.008,FRAME)
		else:half_bed(a,b,-n,-v)
	# Fewer plates inside the curve keep the two pitches close.
	for signum in [1,-1]:
		if fork and signum<0:continue
		var count:=roundi((R-LANE*signum)*PI*.5/.217)
		for i in count:
			var n:=inward(PI*.5*i/count,side)
			var v:=inward(PI*.5*(i+1)/count,side)
			roller(centre-n*R,centre-v*R,signum*n,signum*v,i)
	if not fork:
		var axis:=inward(PI*.25,side)
		legs(centre-axis*R,axis)

func inlay(at:Vector3,r:float,h:float,paint:Color)->void:
	for i in 28:
		var a:=TAU*i/28.
		var b:=TAU*(i+1)/28.
		var p:=at+Vector3(cos(a)*r,0,sin(a)*r)
		var q:=at+Vector3(cos(b)*r,0,sin(b)*r)
		triangle(at,p,q,paint)
		quad(p,p-U*h,q-U*h,q,paint.darkened(.16))

func transfer(at:Vector3)->void:
	var p:=Vector3(at.x,at.y,TRUNK)
	run_bed(p-X*R,p+X*R,true)
	# Low, inlaid flower echoes the mosaic on the garden paths.
	var hub:=p+Z*.046
	inlay(hub+U*.049,.402,.052,BRASS)
	inlay(hub+U*.054,.363,.007,FRAME)
	for i in 6:
		var theta:=TAU*i/6.
		var axis:=Vector3(cos(theta),0,sin(theta))
		shape("petal",hub+axis*.202+U*.055,Vector3(.216,.026,.097),PALE,Vector3(0,-theta,0))
	shape("post",hub+U*.059,Vector3(.163,.025,.163),TIP)
	shape("post",p-U*.282,Vector3(.456,.38,.456),FRAME)
	shape("post",p-U*.403,Vector3(.59,.121,.59),BRASS)

func assemble(stops:Array[Vector3])->ArrayMesh:
	for i in stops.size():
		var at:=stops[i]
		var fork:=i>0 and i<stops.size()-1
		var start:=Vector3(at.x,at.y,TRUNK+R)
		run_bed(start,at)
		elbow(at,-1. if i==0 else 1.,fork)
		if fork:
			elbow(at,-1.,true)
			transfer(at)
		if i>0:
			var left:=Vector3(stops[i-1].x+R,at.y,TRUNK)
			run_bed(left,Vector3(at.x-R,at.y,TRUNK))
	return finish()
