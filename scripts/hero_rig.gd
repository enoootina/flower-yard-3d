extends RefCounted
## A rig in the same model space as the farmer's clothes. The rest basis of
## each joint is the identity. SkeletonIK can adjust the arm chains after
## AnimationPlayer samples these clips without changing the bind transforms.
const PELVIS:=Vector3(0,.979,0)
const HIP:=Vector3(.102,.969,0)
const KNEE:=Vector3(.107,.563,.015)
const ANKLE:=Vector3(.127,.154,-.016)
const SHOULDER:=Vector3(.159,1.435,0)
const ELBOW:=Vector3(.202,1.191,-.015)
const WRIST:=Vector3(.283,.968,.024)
const CHEST:=Vector3(0,1.365,0)
const NECK:=Vector3(0,1.505,0)
const HEAD:=Vector3(0,1.560,0)
static var library:AnimationLibrary
static var market:AnimationLibrary

static func _joint(sk:Skeleton3D,tag:String,parent:int,position:Vector3)->int:
	var index:=sk.add_bone(tag)
	if parent>=0:
		sk.set_bone_parent(index,parent)
		position-=sk.get_bone_global_rest(parent).origin
	sk.set_bone_rest(index,Transform3D(Basis.IDENTITY,position))
	return index

static func make_rig()->Node3D:
	var rig:=Node3D.new()
	rig.name="Gardener"
	var sk:=Skeleton3D.new()
	sk.name="Skeleton3D"
	rig.add_child(sk)
	var hips:=_joint(sk,"hips",-1,PELVIS)
	var spine:=_joint(sk,"spine",hips,Vector3(0,1.173,0))
	var chest:=_joint(sk,"chest",spine,CHEST)
	var neck:=_joint(sk,"neck",chest,NECK)
	_joint(sk,"head",neck,HEAD)
	for suffix in [".l",".r"]:
		var mirror:=Vector3(1 if suffix==".l" else -1,1,1)
		var thigh:=_joint(sk,"upperleg"+suffix,hips,HIP*mirror)
		var shin:=_joint(sk,"lowerleg"+suffix,thigh,KNEE*mirror)
		_joint(sk,"foot"+suffix,shin,ANKLE*mirror)
		var arm:=_joint(sk,"upperarm"+suffix,chest,SHOULDER*mirror)
		var forearm:=_joint(sk,"lowerarm"+suffix,arm,ELBOW*mirror)
		_joint(sk,"hand"+suffix,forearm,WRIST*mirror)
	sk.reset_bone_poses()
	# Bake once for all game and wardrobe instances. Only the player and
	# IK targets are live. FieldStride refines these poses in the yard.
	if library==null:
		library=AnimationLibrary.new()
		market=AnimationLibrary.new()
		library.add_animation(&"Idle",_clip(sk,"Idle",3.2,32,true))
		library.add_animation(&"Running_A",_clip(sk,"Run",.46,48,true))
		library.add_animation(&"Interact",_clip(sk,"Pick",.61,24,false))
		library.add_animation(&"Cheer",_clip(sk,"Cheer",1.14,36,false))
		market.add_animation(&"Walk",_clip(sk,"Walk",.47,48,true))
	var player:=AnimationPlayer.new()
	player.name="AnimationPlayer"
	rig.add_child(player)
	player.add_animation_library(&"",library)
	player.add_animation_library(&"market",market)
	return rig

static func _clip(sk:Skeleton3D,kind:String,duration:float,samples:int,looping:bool)->Animation:
	var clip:=Animation.new()
	clip.length=duration
	clip.loop_mode=Animation.LOOP_LINEAR if looping else Animation.LOOP_NONE
	var move:=clip.add_track(Animation.TYPE_POSITION_3D)
	clip.track_set_path(move,NodePath("Skeleton3D:hips"))
	var paths:={}
	for j in sk.get_bone_count():
		var tag:=sk.get_bone_name(j)
		var index:=clip.add_track(Animation.TYPE_ROTATION_3D)
		clip.track_set_path(index,NodePath("Skeleton3D:"+tag))
		paths[tag]=index
	for i in samples+1:
		var t:=float(i)/samples
		# Explicitly duplicate the first sample on the seam.
		var phase:=0. if looping and i==samples else t
		var frame:={}
		var origin:=_pose(frame,kind,phase)
		clip.position_track_insert_key(move,t*duration,origin)
		for name in paths:
			var q:Quaternion=frame.get(name,Quaternion.IDENTITY)
			clip.rotation_track_insert_key(paths[name],t*duration,q.normalized())
	return clip

# Solve the bent knee in the plane between hip, ankle and kneecap pole.
# Bone lengths are constant, including the small offsets of the ankle
# behind the knee and the outward offset of the lower leg.
static func _leg(frame:Dictionary,side:float,hips:Vector3,pelvis:Quaternion,ankle:Vector3,angle:float,flight:=false)->void:
	var tag:=".l" if side>0. else ".r"
	var mirror:=Vector3(side,1,1)
	var hip:=hips+pelvis*((HIP-PELVIS)*mirror)
	var down:=hip.direction_to(ankle)
	var thigh:=(KNEE-HIP)*mirror
	var shin:=(ANKLE-KNEE)*mirror
	var distance:=ankle.distance_to(hip)
	var limit:=thigh.length()+shin.length()-.0002
	# In flight, let the knee approach extension progressively. This
	# avoids a snap as the ankle moves ahead just before heel strike.
	if flight and distance>limit-.03:
		distance=limit-.03*exp(-(distance-limit+.03)/.03)
	distance=clampf(distance,.05,limit)
	var along:=(thigh.length_squared()-shin.length_squared()+distance*distance)/(2.*distance)
	var pole:=Vector3(side*.072,0,1).slide(down).normalized()
	var knee:=down*along+pole*sqrt(maxf(.0,thigh.length_squared()-along*along))
	var forward:=Quaternion(thigh.normalized(),knee.normalized())
	var back:=Quaternion(shin.normalized(),(down*distance-knee).normalized())
	frame["upperleg"+tag]=pelvis.inverse()*forward
	frame["lowerleg"+tag]=forward.inverse()*back
	frame["foot"+tag]=back.inverse()*Quaternion(Vector3.RIGHT,angle)

# z travels linearly relative to the hip during stance. Roll about the heel
# on landing and the ball of the foot before toe-off. A Hermite return
# keeps the boot travelling backwards through both contact transitions.
static func _stride(frame:Dictionary,side:float,hips:Vector3,pelvis:Quaternion,phase:float,running:bool,distance:=.0,amount:=-1.)->void:
	var travel:=distance if distance>.0 else (2.36 if running else 1.40)
	var r:=clampf(amount if amount>=.0 else (1. if running else .0),.0,1.)
	var contact:=lerpf(minf(.535,.72/travel),minf(.35,.68/travel),r)
	var plant:=travel*contact
	var t:=clampf((phase-contact)/(1.-contact),0.,1.)
	var z:=plant*.5-travel*phase
	if t>0.:
		# The support point continues backward until the rolling sole clears
		# the path. Compress the return at high speed while the foot is up.
		var a:=lerpf(.104,.061,r)
		var b:=lerpf(.105,.026,r)
		var swing:=clampf((t-a)/(1.-a-b),0.,1.)
		var arc:=maxf(.0,travel-2.55)*1.6
		var bias:=swing*(1.-swing)*(1.-2.*swing)
		var lift_curve:=smoothstep(.0,1.,swing)+arc*bias*swing*(1.-swing)/(1.+arc*swing*(1.-swing))
		z+=travel*lift_curve
	var heel:=lerpf(-.185,-.115,r)*(1.-smoothstep(.0,.09,phase)+smoothstep(.75,1.,phase))
	var lift:=smoothstep(contact*.62,contact+.17,phase)*(1.-smoothstep(contact+.17,.93,phase))
	var pitch:=heel+lift*lerpf(.65,1.025,r)
	var pivot:=.171 if pitch>0. else -.072
	var height:=ANKLE.y*cos(pitch)+pivot*sin(pitch)
	z+=pivot*(1.-cos(pitch))+ANKLE.y*sin(pitch)
	var air:=sin(PI*t)
	height+=air*air*lerpf(.074,.154,r)
	z-=r*.072*smoothstep(.74,.87,phase)*(1.-smoothstep(.87,1.,phase))
	var ankle:=Vector3(side*(.099+.018*air),height,z)
	_leg(frame,side,hips,pelvis,ankle,pitch,running and phase>contact)

static func _pose(frame:Dictionary,kind:String,t:float,distance:=.0)->Vector3:
	var hips:=PELVIS
	var stride:=kind=="Walk" or kind=="Run"
	var run:=kind=="Run"
	var pick:=kind=="Pick"
	var cheer:=kind=="Cheer"
	var breath:=sin(TAU*(t-.0625)) if kind=="Idle" else .0
	var reach:=smoothstep(.0,.45,t)*(1.-smoothstep(.52,1.,t)) if pick else .0
	var joy:=smoothstep(.08,.38,t)*(1.-smoothstep(.64,1.,t)) if cheer else .0
	var crouch:=sin(PI*clampf(t/.34,.0,1.)) if cheer else .0
	var plant:=cos(TAU*t) if stride else .0
	var sway:=sin(TAU*t) if stride else .0
	var lean:=(.15 if run else .046) if stride else .0
	var sink:=.053*reach+.063*crouch*crouch
	hips.x=(.014 if run else .021)*sway
	hips.y-=sink
	if stride:
		var bounce:=cos(2.*TAU*(t-(.12 if run else .0)))
		hips.y=(.896-.047*bounce) if run else (.934-.032*bounce)
	var pelvis:=Quaternion.from_euler(Vector3(.0,-.106*plant,-.029*sway))
	frame.hips=pelvis
	frame.spine=Quaternion.from_euler(Vector3(.48*lean+.09*reach-.046*joy,.103*plant,.036*sway))
	frame.chest=Quaternion.from_euler(Vector3(.52*lean+.089*reach-.017*breath,.115*plant+.063*reach,.012*sway-.027*joy))
	frame.neck=Quaternion.from_euler(Vector3(-.48*lean+.027*reach,-.055*plant,.011*breath))
	# Keep the torso square to the camera. The gentle resting tilt follows
	# the gaze and the whole headpiece, including hats from other outfits.
	var idle:=kind=="Idle"
	var glance:=(.194+.036*breath) if idle else -.029*plant
	var tilt:=(-.094+.008*breath) if idle else .047*joy
	frame.head=Quaternion.from_euler(Vector3(-.013-.46*lean+.083*reach-.066*joy-.026*breath,glance,tilt))
	for s in [1.,-1.]:
		var side:=float(s)
		var tag:=".l" if side>0. else ".r"
		if stride:
			_stride(frame,side,hips,pelvis,fposmod(t+(.0 if side>0. else .5),1.),run,distance)
		elif sink>.0001:
			_leg(frame,side,hips,pelvis,ANKLE*Vector3(side,1,1),.0)
		var swing:=side*(.95*plant+.24*sway)
		var arm:=.021*breath-reach*(.25 if side>0. else .58)-.23*joy
		var elbow:=-.025*breath-reach*.45
		var spread:=.021*breath+1.79*joy+.085*reach
		var fold:=.22*reach+.11*joy
		if stride:
			# The elbows open around the sides of the wicker basket on
			# the backswing. Fold the forearm in to clear its lower rim.
			var back:=smoothstep(-.4,.9,swing)
			arm+=(-.117+.274*swing) if run else (-.082+.239*swing)
			elbow-=.796-.092*swing if run else .242-.146*swing
			spread+=.035+(.194 if run else .14)*back
			fold+=.34*back
		frame["upperarm"+tag]=Quaternion.from_euler(Vector3(arm,0,side*spread))
		frame["lowerarm"+tag]=Quaternion.from_euler(Vector3(elbow,.135*side*reach,-side*fold))
		frame["hand"+tag]=Quaternion.from_euler(Vector3(-.072*reach,.063*side*joy,side*(.036*breath+.17*joy)))
	return hips
