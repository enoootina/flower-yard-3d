extends RefCounted
## Poses for the turntable. The simulation owns the very same suits, heads,
## hands and skeletons. Only the turntable pins the hands to the display props.
const Figure=preload("res://scripts/cast_rig.gd")
# Look direction (yaw, downward pitch, roll), turn at hips, spine lean.
# Gallery order is independent of the legacy save slots.
const LOOK:=[
 [23,6,-13,26,-9], [19,-9,9,23,5], [19,-3,14,24,1], [27,-9,7,24,5],
 [24,14,-10,28,-5], [21,-2,9,28,-4], [23,-7,11,18,4], [29,-5,9,27,-4],
 [19,-4,11,14,4], [23,-5,8,22,-7], [23,-5,9,25,-4], [25,-10,13,16,5],
 [22,-7,9,17,-6], [28,-4,11,24,-8], [20,1,-7,24,4], [22,-11,7,27,-10],
 [22,-2,10,26,-3], [26,-11,11,25,5], [23,-5,8,19,-4], [20,-10,12,25,3],
 [26,8,-17,-24,-8], [18,-1,-1,18,-2], [26,1,7,29,-5]]
# Ankle locations, in metres in the portrait plane. Each step has its own
# depth, heel elevation and toe rotation about the ankle.
const STEP:=[
 [-.203,.163,.044,.116,-.127,.0,7,43],[-.32,.08,.0,.217,-.112,.0,4,58],
 [-.194,.089,.0,.081,-.099,.0,0,35],[-.205,.11,.0,.183,-.098,.0,0,49],
 [-.148,.091,.0,.13,-.101,.0,12,42],[-.171,.091,.0,.141,-.102,.0,16,36],
 [-.238,.131,.0,.163,-.106,.0,6,47],[-.111,.087,.0,.085,-.119,.0,28,44],
 [-.138,.064,.0,.124,-.064,.0,4,23],[-.211,.107,.0,.148,-.092,.0,3,50],
 [-.103,.056,.0,.12,-.097,.0,21,32],[-.197,.057,.0,.168,-.064,.0,1,39],
 [-.278,.148,.0,.091,-.021,.0,4,31],[-.224,.117,.0,.089,-.045,.0,6,37],
 [-.213,.101,.0,.193,-.127,.0,7,44],[-.213,.162,.0,.127,-.154,.0,5,39],
 [-.156,.098,.0,.087,-.122,.0,21,34],[-.203,.091,.0,.222,-.11,.0,4,48],
 [-.195,.089,.0,.129,-.058,.0,9,37],[-.137,.083,.0,.135,-.107,.0,7,38],
 [-.174,.332,.044,.139,-.223,.0,-16,48],[-.138,.061,.0,.12,-.061,.0,3,25],
 [-.129,-.228,.078,.099,.075,.0,37,44]]
# Grip origins in the model's rest frame. The left/right pads on a two-hand
# prop move with its rotation, including the roll of the beekeeper's frame.
const PROPS:=[
 [-.315,1.18,.181,0,12,8],[.101,.893,.311,-3,23,-1],[.296,1.065,.205,1,23,0],[.454,1.171,.158,11,13,6],
 [.274,1.018,.243,-19,19,-6],[.281,1.053,.221,-1,12,-2],[.205,1.053,.255,-6,21,16],[.355,1.361,.115,5,10,2],
 [-.259,.949,.236,0,13,-4],[.089,.912,.211,-11,11,8],[0,0,0,0,0,0],[.493,1.17,.155,-2,10,0],
 [-.138,.983,.217,1,10,2],[-.102,1.143,.174,9,2,4],[.133,1.059,.234,-7,-19,-4],[.106,1.023,.211,-1,12,8],
 [.265,.803,.096,0,21,2],[-.407,.778,.244,0,24,0],[.283,.916,.118,2,10,-10],[-.207,.838,.183,0,0,0],
 [0,0,0,0,0,0],[.133,1.116,.214,-6,26,2],[0,0,0,0,0,0]]
# Paired elbow landmarks. Use the point in the drawing plane and
# the depth of the held object to choose the bend, including on a salute.
const ELBOW:=[
 [-.291,1.005,.086,.297,.981,.041],[-.328,1.018,.164,.351,.979,.033],
 [-.175,.959,.22,.295,.975,.044],[-.344,1.032,.024,.313,1.009,.095],
 [-.175,1.003,.179,.251,.896,.062],[-.198,.944,.242,.337,.937,.079],
 [-.238,.96,.167,.344,.926,.032],[-.193,1.001,.133,.295,1.106,.084],
 [-.235,.976,.1,.255,.96,.029],[-.183,.97,.141,.336,1.332,.115],
 [-.143,1.008,.141,.223,1.01,.04],[-.342,1.032,.137,.327,.932,.051],
 [-.239,.984,.072,.258,1.032,-.039],[-.186,.954,.1,.28,.988,-.033],
 [-.215,1.008,.123,.241,.938,.058],[-.158,.934,.131,.205,.927,.054],
 [-.201,1.006,.032,.236,.997,.042],[-.362,1.002,.067,.337,.988,-.042],
 [-.261,1.,.04,.259,1.002,.025],[-.273,1.018,.136,.348,1.273,.083],
 [-.32,1.123,.067,.228,1.057,.128],[-.195,1.021,.11,.231,1.036,.05],
 [-.251,1.121,.021,.35,1.394,-.029]]
var sk:Skeleton3D
var actor
var base:Node3D
var rig:Transform3D
var tall:float
var hero:bool
var id:int
var item:Transform3D
var prop:Node3D
var direction:Basis
var head:Vector3

static func stage(model:Node3D,sheet:int,slot:int)->void:
	var pose:=new()
	pose.mount(model,slot+(20 if sheet==2 else (0 if sheet==3 else 8)))

func mount(model:Node3D,entry:int)->void:
	id=entry
	base=model
	actor=model.get_child(0)
	sk=actor.head_socket.get_parent()
	hero=id>=20
	actor.animator.pause()
	actor.suit.skin=actor.suit.skin.duplicate()
	base.rotation=Vector3.ZERO
	base.scale=Vector3.ONE
	sk.reset_bone_poses()
	rig=base.global_transform.affine_inverse()*sk.global_transform
	tall=1. if hero else rig.basis.y.length()/.9
	var look:Array=LOOK[id]
	# Turn the hips less than the ribcage. Keep the garment seams in contact.
	var turn:float=deg_to_rad(look[3])
	var lean:float=deg_to_rad(look[4])
	var hips:=pos("hips")
	hips.y-=.036 if not hero else .026
	if id in [0,20,22]:hips.y-=.011
	bone("hips",hips,Basis(Vector3.UP,turn*.85))
	var chest_rot:=Basis(Vector3.BACK,lean*.39)*Basis(Vector3.UP,turn)
	bone("spine",pos("spine"),chest_rot)
	bone("chest",pos("chest"),Basis(Vector3.BACK,lean)*Basis(Vector3.UP,turn))
	leg(-1)
	leg(1)
	head=rig*pos("head")
	if not hero:head.y+=Figure.neckline(actor.role,actor.variant)
	direction=Basis.from_euler(Vector3(deg_to_rad(look[1]),deg_to_rad(look[0]),deg_to_rad(look[2])))
	var socket:=rig*sk.get_bone_global_pose(sk.find_bone("head"))
	# Counteract the armature's nonuniform scale at the skull.
	var mount:=socket.affine_inverse()*Transform3D(direction,head)
	var s:=rig.basis.x.length()*1.038 if hero else Figure.build(actor.role,actor.variant).z
	actor.face.transform=mount*Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*s),Vector3.ZERO)
	if hero:
		actor.cap.transform=actor.face.transform
	else:
		var hat:=Basis(Vector3.RIGHT,-.041)*Basis.from_scale(Vector3(.323,.34,.33)*s)
		actor.cap.transform=mount*Transform3D(hat,Vector3.UP*.013)
		if actor.vip_hat:actor.vip_hat.transform=actor.cap.transform
	actor.expression("portrait")
	var p:Array=PROPS[id]
	var ratio:=clampf(tall,.867,1.035)
	ratio*=[1.11,1.1,1.04,1.085,1.17,1.06,1.11,.96,1.04,1.08,1.,.992,1.08,1.055,1.06,1.09,1.064,.89,.954,1.,1.,.962,1.][id]
	item=Transform3D(Basis.from_euler(Vector3(p[3],p[4],p[5])*PI/180.).scaled(Vector3.ONE*ratio),Vector3(p[0],p[1]*tall,p[2]))
	if id==19:item.origin.y=.838*ratio
	objects()
	hands()
	sk.force_update_all_bone_transforms()

func objects()->void:
	const Props=preload("res://scripts/cast_props.gd")
	if id==20:
		var petal:=preload("res://scripts/procedural_meshes.gd").new()
		petal.shape("round",Vector3(-.365,1.475,.147),Vector3(.073,.027,.039),Color("#ffb0bc"),Vector3(.71,.12,.438))
		petal.shape("round",Vector3(-.369,1.469,.153),Vector3(.062,.014,.026),Color("#f68c9d"),Vector3(.39,.17,.48))
		var fall:=MeshInstance3D.new()
		fall.mesh=petal.finish()
		base.add_child(fall)
	if hero and id!=21:return
	prop=Props.make(6 if id==21 else id)
	base.add_child(prop)
	prop.transform=item
	if id==0:
		var secateurs:=Props.extra(0)
		base.add_child(secateurs)
		secateurs.position=Vector3(.345,1.151*tall,.155)

func pos(n:String)->Vector3:
	return sk.get_bone_global_pose(sk.find_bone(n)).origin
func rest(n:String)->Vector3:
	return sk.get_bone_global_rest(sk.find_bone(n)).origin
func bone(n:String,p:Vector3,rotation:Basis)->void:
	var i:=sk.find_bone(n)
	var pose:=Transform3D(rotation*sk.get_bone_global_rest(i).basis,p)
	var parent:=sk.get_bone_parent(i)
	if parent>=0:pose=sk.get_bone_global_pose(parent).affine_inverse()*pose
	sk.set_bone_pose_position(i,pose.origin)
	sk.set_bone_pose_rotation(i,pose.basis.orthonormalized().get_rotation_quaternion())

func solve(first:String,second:String,tip:String,goal:Vector3,pole:Vector3,ext:float)->Basis:
	var origin:=pos(first)
	var ray:=goal-origin
	var a:=rest(second)-rest(first)
	var b:=rest(tip)-rest(second)
	var d:=clampf(ray.length(),absf(a.length()-b.length())+.005,a.length()+b.length()-.001)
	var axis:=ray.normalized()
	var t:=(a.length_squared()-b.length_squared()+d*d)/(2.*d)
	var hinge:=origin+axis*t+pole.slide(axis).normalized()*sqrt(maxf(.0,a.length_squared()-t*t))
	var error:=(ray-axis*d).limit_length(ext)
	hinge+=error*.46
	var end:=origin+axis*d+error
	bone(first,origin,Basis(Quaternion(a.normalized(),(hinge-origin).normalized())))
	var rotation:=Basis(Quaternion(b.normalized(),(end-hinge).normalized()))
	bone(second,hinge,rotation)
	bone(tip,end,rotation)
	return rotation

func leg(side:int)->void:
	var f:=".l" if side==1 else ".r"
	var row:Array=STEP[id]
	var k:=3 if side==1 else 0
	var ankle:="foot"+f
	var target:=Vector3(row[k],(rig*rest(ankle)).y+.004+row[k+2],row[k+1])
	var aim:=Vector3(side*.14,.0,1.)
	var pitch:=.0
	if side==-1 and id in [0,20]:pitch=-.32
	if side==-1 and id==22:pitch=.69
	if id==0 and side==-1:aim=Vector3(.27,.0,.93)
	var twist:=deg_to_rad(row[7 if side==1 else 6])
	var yaw:=Basis(Vector3.UP,twist)
	var point:=rig.affine_inverse()*target
	if hero:
		var knee:=Vector3(.098*side,.49,.033)
		match id:
			20:knee=Vector3(-.018,.541,.249) if side==-1 else Vector3(-.01,.44,-.056)
			21:knee=Vector3(.104*side,.508,.038)
			22:knee=Vector3(.0,.474,.021) if side==-1 else Vector3(.163,.505,.127)
		var upper:="upperleg"+f
		var shin:="lowerleg"+f
		var bend:=rig.affine_inverse()*knee
		segment(upper,shin,pos(upper),bend)
		segment(shin,ankle,bend,point)
	else:solve("upperleg"+f,"lowerleg"+f,ankle,point,yaw*aim,.022)
	bone(ankle,point,yaw*Basis(Vector3.RIGHT,pitch))

func grip(side:int,p:Vector3,pole:Vector3,palm:=Vector3.ZERO,turn:=.0)->void:
	var f:=".l" if side==1 else ".r"
	var lower:="lowerarm"+f
	var tip:="hand"+f
	var goal:=rig.affine_inverse()*p
	var start:=pos("upperarm"+f)
	var finger:=palm if palm.length_squared()>.01 else p-rig*start
	var toward:=(rig.basis.inverse()*finger).normalized()
	var offset:=.074 if hero else .043
	var direction_in_bind:=Vector3(.32*side,-.947,.0) if hero else Vector3.RIGHT*side
	var k:=0 if side==-1 else 3
	var marks:Array=ELBOW[id]
	var hinge:=rig.affine_inverse()*Vector3(marks[k],marks[k+1]*tall,marks[k+2])
	# Set the bend in 3D. A forearm can move toward the lens even
	# when the wrist and elbow align in the illustration.
	var arm:="upperarm"+f
	var end:=goal-toward*offset
	if side==1 and id in [9,19]:end.x+=.039
	var size:=.238 if not hero else .225
	var reach:=rig.basis*(hinge-start)
	var elbow:=start+rig.basis.inverse()*(reach.normalized()*clampf(reach.length(),size*.75,size*1.27))
	hinge=hinge.lerp(elbow,.79)
	var mid:=start.lerp(end,.46)
	var delta:=hinge-mid
	if delta.length_squared()<.003:hinge+=pole*.04
	if not hero:
		var shoulder:=Vector3(.042 if id in [1,5,6,11,17] else .011,0.,0.)
		start+=shoulder*side
	var rot:=segment(arm,lower,start,hinge)
	rot=segment(lower,tip,hinge,end)
	if not hero:bone("wrist"+f,hinge.lerp(end,.779),rot)
	bone(tip,end,rot)
	var q:=Basis(Quaternion(direction_in_bind.normalized(),toward))
	# Use the nearest wrist roll instead of a half turn across the cuff.
	var wrist:=Basis(toward,turn)*q
	if hero:
		var knuckle:=wrist*Vector3.BACK
		var forward:=(rot*Vector3.BACK).slide(toward).normalized()
		if forward.length_squared()>.01:
			var twist:=knuckle.slide(toward).normalized().signed_angle_to(forward,toward)
			wrist=Basis(toward,twist*(.38 if id==20 and side==-1 else .81))*wrist
	bone(tip,pos(tip),wrist)

func segment(n:String,child:String,origin:Vector3,target:Vector3)->Basis:
	var span:=rest(child)-rest(n)
	var axis:=span.normalized()
	var length:=clampf((target-origin).length()/span.length(),.55,1.58)
	var rotation:=Basis(Quaternion(axis,(target-origin).normalized()))
	bone(n,origin,rotation)
	# Scale along the seam, not across the sleeve. The pose has its
	# own inverse binds, leaving all shared locomotion clips untouched.
	var stretch:=Basis.IDENTITY
	for i in 3:stretch[i]+=axis*axis[i]*(length-1.)
	var pivot:=rest(n)
	var j:=sk.find_bone(n)
	var skin:Skin=actor.suit.skin
	skin.set_bind_pose(j,skin.get_bind_pose(j)*Transform3D(stretch,pivot-stretch*pivot))
	return rotation

func hands()->void:
	var r:=Vector3(-1.19,-1.23,-.45)
	var l:=Vector3(1.19,-1.23,-.45)
	var up:=Vector3(.0,1.,.1)
	var right:=Vector3(.9,.2,.4)
	var left:=Vector3(-.9,.2,.4)
	var h:=item.origin
	var reach:=Vector3(1.,tall,1.)
	match id:
		0:
			grip(-1,h,r,Vector3(.15,.83,-.22),-1.42)
			grip(1,Vector3(.345,1.151,.155)*reach,l,up,1.12)
		1:
			grip(-1,item*Vector3(-.29,-.06,.105),r,Vector3(.61,-.3,1.),-.91)
			grip(1,item*Vector3(.29,-.06,.105),l,Vector3(-.6,.1,1.),.86)
		2:
			grip(-1,item*Vector3(-.085,-.055,.084),Vector3(-.55,-1.,-.1),right,-1.23)
			grip(1,item*Vector3(.091,-.05,.053),l,up,.4)
		3:
			grip(-1,Vector3(-.135,.865,.127)*reach,r,Vector3(.4,.13,1.),-.73)
			grip(1,h,l,up,.39)
		4:
			grip(-1,item*Vector3(-.106,.084,.085),Vector3(-1.,-1.,-.2),right,-.94)
			grip(1,item*Vector3(.035,-.086,.034),l,left,.63)
		5:
			grip(-1,item*Vector3(-.105,-.027,.073),r,Vector3(1.,.27,.1),-.66)
			grip(1,item*Vector3(.105,-.039,.064),l,left,1.14)
		6,21:
			grip(-1,item*Vector3(-.179,-.015,.026),r,right,-.81)
			grip(1,item*Vector3(.179,.015,.026),l,left,.91)
		7:
			grip(-1,Vector3(.106,1.079,.243)*reach,r,Vector3(.41,.9,-.22),-.94)
			grip(1,h,Vector3(.81,-.77,.04),up,.53)
		8:
			grip(-1,h,r,Vector3(.75,.2,.8),-1.23)
			grip(1,Vector3(.194,1.113,.124)*reach,l,Vector3(-.21,.9,-.2),.84)
		9,19:
			grip(-1,h,r,right if id==9 else Vector3(.26,-.53,.81),-.82)
			grip(1,head+direction*Vector3(.134,.238,.166),Vector3(1.1,-.68,.22),Vector3(-.52,.62,-.54),1.1)
		10:
			grip(-1,Vector3(.088,.88,.205)*reach,r,Vector3(.57,-.77,.2),-.78)
			grip(1,Vector3(.052,.873,.239)*reach,l,Vector3(-.53,-.68,.17),1.05)
		11:
			grip(-1,Vector3(-.214,.894,.249)*reach,r,Vector3(-.19,-.46,.92),-.81)
			grip(1,h,Vector3(1.,-1.,-.47),Vector3(.93,.05,.22),-1.28)
		12:
			grip(-1,h,r,right,-.79)
			grip(1,Vector3(.182,.82,.127)*reach,l,Vector3(-.2,-1.,-.62))
		13:
			grip(-1,h,r,Vector3(.15,1.,.0),-.34)
			grip(1,Vector3(.435,1.245,.113)*reach,l,Vector3(.94,.5,.1),-1.3)
		14:
			grip(-1,item*Vector3(-.112,-.046,.026),r,Vector3(.59,.87,.0),-.95)
			grip(1,item*Vector3(.112,-.046,.026),l,Vector3(-.6,.77,.1),1.13)
		15:
			grip(-1,item*Vector3(-.048,0,.026),r,right,-.82)
			grip(1,item*Vector3(.048,0,.026),l,left,1.05)
		16:
			grip(-1,Vector3(-.277,.792,.084)*reach,r,Vector3(-.3,-1.,.25),-.5)
			grip(1,h,l,Vector3(-.16,-.71,.7),.94)
		17:
			grip(-1,h,r,Vector3(.22,-.86,.19),-1.62)
			grip(1,Vector3(.323,.829,.164)*reach,l,Vector3(-.36,-.81,.14),.41)
		18:
			grip(-1,Vector3(-.161,.823,.151)*reach,r,Vector3(.38,-.88,-.08),-.7)
			grip(1,h,l,Vector3(-.23,-.76,.11),.88)
		20:
			grip(-1,Vector3(-.424,1.352,.176),Vector3(-.8,-1.,-.18),Vector3(-.93,.19,.18),-.31)
			grip(1,Vector3(.149,1.268,.189),l,Vector3(-.26,.97,-.23),.51)
		22:
			grip(-1,Vector3(-.115,1.017,.125),r,Vector3(.51,-.89,-.42),-.55)
			grip(1,head+direction*Vector3(.202,.208,.112),Vector3(1.,-.61,.18),Vector3(-.9,.33,-.43),-.95)
