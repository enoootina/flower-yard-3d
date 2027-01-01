extends RefCounted
## Fit the original civilian animations to a longer stride. Retain the
## customer hand, café seating and worker IK sockets in the same rig.
const LIFT:=.294
const FLOOR_JOINT:=.145237
const HIP:=.519251
const LEG_SCALE:=1.+LIFT/(HIP-FLOOR_JOINT)
const ROLES:=["gatherer","porter","seller","driver","mill","jam","kettle","perfume"]
# Height, shoulder width, head size. Indices follow the save format.
const TEAM:=[
	Vector3(.98,.551,1.052),Vector3(1.057,.81,1.177),Vector3(.97,.606,1.107),Vector3(1.03,.638,1.066),
	Vector3(.963,.556,1.017),Vector3(.945,.739,1.17),Vector3(1.014,.778,1.135),Vector3(.998,.545,1.019)]
const GUEST:=[
	Vector3(1.03,.603,1.021),Vector3(.99,.813,1.161),Vector3(1.02,.557,1.024),Vector3(.91,.676,1.14),
	Vector3(.971,.616,1.03),Vector3(.968,.538,1.041),Vector3(1.027,.641,1.048),Vector3(.808,.56,1.061),
	Vector3(.973,.541,1.038),Vector3(1.031,.808,1.211),Vector3(1.008,.563,1.044),Vector3(.993,.604,1.082)]
static var library:AnimationLibrary
static var fitted:={}

# Variants are save-game indices. A long wrap or coat needs less knee lift,
# and the wide court gown needs a little more room for the swinging arms.
enum Stride { OPEN, COVERED, COURT }
static func stride(role:String,variant:int)->int:
	if role=="customer":
		if variant==2:return Stride.COURT
		return Stride.COVERED if variant in [1,3,5,7,8] else Stride.OPEN
	return Stride.COVERED if role in ["gatherer","seller","mill","jam","kettle","perfume"] else Stride.OPEN

static func fitted_clips(sk:Skeleton3D,style:int)->AnimationLibrary:
	if style==Stride.OPEN:return library
	if fitted.has(style):return fitted[style]
	var clips:=AnimationLibrary.new()
	var rest:=library.get_animation(&"Idle")
	for tag in library.get_animation_list():
		var anim:=library.get_animation(tag)
		var run:=tag==&"Running_A"
		if run or style==Stride.COURT:
			anim=anim.duplicate(true) as Animation
			for i in anim.get_track_count():
				if anim.track_get_type(i)!=Animation.TYPE_ROTATION_3D:continue
				var path:=anim.track_get_path(i)
				if path.get_subname_count()!=1:continue
				var bone:=String(path.get_subname(0))
				var leg:=bone.contains("leg.") or bone.begins_with("foot.")
				var shoulder:=style==Stride.COURT and bone.begins_with("upperarm.")
				if not (run and leg or shoulder):continue
				var ref:=rest.find_track(path,Animation.TYPE_ROTATION_3D)
				if ref<0:continue
				var neutral:=rest.rotation_track_interpolate(ref,0.)
				for key in anim.track_get_key_count(i):
					var q:Quaternion=anim.track_get_key_value(i,key)
					if shoulder:
						var clearance:=.12 if run else .23
						if tag==&"Cheer":clearance=.0
						q=Quaternion(Vector3.BACK,clearance if bone.ends_with(".l") else -clearance)*q
					else:
						var ease:=.33 if style==Stride.COVERED else .42
						q=q.slerp(neutral,ease)
					anim.track_set_key_value(i,key,q.normalized())
			# Recompute the hips from the altered foot tracks before sharing.
			if run:plant(sk,anim,true)
		clips.add_animation(tag,anim)
	fitted[style]=clips
	return clips

static func build(role:String,variant:int)->Vector3:
	if role=="customer":return GUEST[variant]
	return TEAM[maxi(0,ROLES.find(role))]

static func depth(size:Vector3)->float:
	return size.y*.85+.104

static func height(y:float)->float:
	return y+clampf((y-FLOOR_JOINT)/(HIP-FLOOR_JOINT),0.,1.)*LIFT

static func fit(a)->void:
	for i in a.verts.size():
		var p:Vector3=a.verts[i]
		if p.y>FLOOR_JOINT and p.y<HIP:
			var n:Vector3=a.normals[i]
			n.y/=LEG_SCALE
			a.normals[i]=n.normalized()
		p.y=height(p.y)
		a.verts[i]=p

static func adapt(rig:Node3D,sk:Skeleton3D,role:String,variant:int)->void:
	var size:=build(role,variant)
	rig.scale=Vector3(size.y,.912*size.x,depth(size))
	var old:Array[Transform3D]=[]
	for i in sk.get_bone_count():old.append(sk.get_bone_global_rest(i))
	for i in sk.get_bone_count():
		var current:=old[i]
		current.origin.y=height(current.origin.y)
		var parent:=sk.get_bone_parent(i)
		if parent>=0:
			var base:=old[parent]
			base.origin.y=height(base.origin.y)
			current=base.affine_inverse()*current
		sk.set_bone_rest(i,current)
	sk.reset_bone_poses()
	# Work on private clips. Neither the source asset nor the player's
	# animation library should be modified as more visitors arrive.
	var player:AnimationPlayer=rig.find_children("*","AnimationPlayer",true,false)[0]
	if not library:
		library=AnimationLibrary.new()
		for tag in [&"Idle",&"Running_A",&"Cheer",&"Interact"]:
			var anim:=player.get_animation(tag).duplicate(true) as Animation
			for i in anim.get_track_count():
				if anim.track_get_type(i)!=Animation.TYPE_POSITION_3D:continue
				var path:=anim.track_get_path(i)
				if path.get_subname_count()!=1:continue
				var bone:=String(path.get_subname(0))
				if bone!="hips" and not bone.begins_with("upperleg."):continue
				var id:=sk.find_bone(bone)
				var j:=sk.get_bone_parent(id)
				var orig:=old[j].affine_inverse()*old[id]
				var delta:=sk.get_bone_rest(id).origin-orig.origin
				for key in anim.track_get_key_count(i):
					var p:Vector3=anim.track_get_key_value(i,key)
					if bone=="hips":
						p.y+=.8*(p.y-orig.origin.y)
					anim.track_set_key_value(i,key,p+delta)
			# The original idle kept both elbows at chest height for armour.
			# Drop and relax the free arm before deriving each walking clip.
			# A carried item takes over only its own supporting joints.
			if tag==&"Idle":
				for side in [".l",".r"]:
					var joint:=NodePath("Rig/Skeleton3D:upperarm"+side)
					var track:=anim.find_track(joint,Animation.TYPE_ROTATION_3D)
					if track<0:continue
					var drop:=Quaternion(Vector3.RIGHT,-.167)*Quaternion(Vector3.BACK,-.246 if side==".l" else .246)
					for key in anim.track_get_key_count(track):
						var old_q:Quaternion=anim.track_get_key_value(track,key)
						anim.track_set_key_value(track,key,(drop*old_q).normalized())
			plant(sk,anim,tag==&"Running_A")
			library.add_animation(tag,anim)
	player.remove_animation_library(&"")
	player.add_animation_library(&"",fitted_clips(sk,stride(role,variant)))

# The shirt, neck and jaw occupy different local spaces. Let the nape
# extend inside the skull and give the throat a softer recessed contour.
# The hidden upper ring closes below the hairline, also when looking down.
static func neck(a,id:String,skin:Color)->void:
	var start:int=a.verts.size()
	var broad:=id in ["porter","chef","sailor","jam","grandma","kettle"]
	var jaw:=.087 if broad else .094
	const N:=14
	a.form(Vector3.ZERO,[[1.063,.139,.128],[1.154,.127,.121],[1.214,.104,.108],[1.27,jaw,.094],[1.326,jaw*1.04,.10],[1.402,.074,.081]],skin,N)
	for i in range(start,a.verts.size()):
		var p:Vector3=a.verts[i]
		var shadow:=smoothstep(1.206,1.336,p.y)
		var front:=smoothstep(-.046,.075,p.z)
		var warmth:=.06+.21*shadow+.042*front*shadow+.25*(1.-smoothstep(1.117,1.207,p.y))
		a.colors[i]=skin.lerp(Color("#702e29"),warmth)
		a.paint(i,Vector2.ZERO,0.,.61)
		p.z-=.006*shadow
		a.verts[i]=p
	var top:int=a.verts.size()-N
	for j in range(1,N-1):
		a.indices.append_array(PackedInt32Array([top,top+j,top+j+1]))

static func neckline(role:String,v:int)->float:
	if role=="customer":
		return [.008,-.012,.006,-.012,.006,.003,.008,.003,.006,-.009,.005,-.007][v]
	return [.009,.001,.001,-.004,.008,-.007,-.004,.004][maxi(0,ROLES.find(role))]

static func mount(node:Node3D,role:String,variant:int,hat:bool,angle:float)->void:
	var size:=build(role,variant)
	var actual:=Vector3(size.y,.912*size.x,depth(size))
	var scale3:=Vector3.ONE*size.z/actual
	var local:=Basis(Vector3.RIGHT,-angle)
	var offset:=Vector3(0,.002+neckline(role,variant),.003)
	if hat:
		offset.y+=.012
		local=local*Basis.from_scale(Vector3(.323,.34,.33))
	# Rotate in head space before compensating for the build of the
	# wearer. Round hats and faces should not stretch on tall people.
	node.transform=Transform3D(Basis.from_scale(scale3)*local,scale3*offset)

# Retiming the hip alone is insufficient when the old knees bend.
# Bake ground contact into each shared clip once, using the heel, ball and
# toe of the new shoe. Only a run has a flight phase.
static func plant(sk:Skeleton3D,clip:Animation,run:=false)->void:
	var path:=NodePath("Rig/Skeleton3D:hips")
	var track:=clip.find_track(path,Animation.TYPE_POSITION_3D)
	if track<0:return
	var chains:=[]
	for side in [".l",".r"]:
		var chain:=[]
		for part in ["root","hips","upperleg"+side,"lowerleg"+side,"foot"+side]:
			var id:=sk.find_bone(part)
			var node:=NodePath("Rig/Skeleton3D:"+part)
			chain.append([sk.get_bone_rest(id),clip.find_track(node,Animation.TYPE_POSITION_3D),clip.find_track(node,Animation.TYPE_ROTATION_3D)])
		var inv:=sk.get_bone_global_rest(sk.find_bone("foot"+side)).affine_inverse()
		var s:=1. if side==".l" else -1.
		var samples:=PackedVector3Array()
		for j in 12:
			var t:=TAU*j/12.
			var p:=Vector3(.124*cos(t),.005,.067+.191*sin(t))
			p.y+=.018*smoothstep(.159,.272,p.z)
			samples.append(inv*(Vector3(.161*s,.0,-.012)+p.rotated(Vector3.UP,.18*s)))
		chains.append([chain,samples])
	var keys:=maxi(20,ceili(clip.length*55.))
	var poses:=PackedVector3Array()
	for k in keys+1:
		var t:=clip.length*k/keys
		var clearance:=INF
		for pair in chains:
			var foot:=Transform3D.IDENTITY
			for info in pair[0]:
				var local:Transform3D=info[0]
				if info[1]>=0:local.origin=clip.position_track_interpolate(info[1],t)
				if info[2]>=0:local.basis=Basis(clip.rotation_track_interpolate(info[2],t))
				foot=foot*local
			for pt in pair[1]:
				var point:Vector3=foot*pt
				clearance=minf(clearance,point.y)
		var hip:=clip.position_track_interpolate(track,t)
		var flight:=.55*maxf(0.,clearance-.042) if run else 0.
		hip.y+=.006+flight-clearance
		poses.append(hip)
	while clip.track_get_key_count(track)>0:clip.track_remove_key(track,clip.track_get_key_count(track)-1)
	for k in keys+1:
		clip.position_track_insert_key(track,clip.length*k/keys,poses[k])
