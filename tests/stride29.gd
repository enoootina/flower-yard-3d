extends "res://tests/startup.gd"
## At constant forward speed compare the same point of the supporting shoe
## in consecutive frames. A heel-to-toe roll should not be counted as slip.
const Visual=preload("res://scripts/character_visual.gd")
const Rig=preload("res://scripts/cast_rig.gd")
const SAMPLES:=120
var total:=.0
var peak:=.0
var contacts:=0
var left_floor:=PackedFloat32Array()
var max_gap:=.0
var samples:=0

func sample(actor:Visual,speed:float,side:String)->void:
	var sk:Skeleton3D=actor.suit.get_parent()
	var foot:=sk.find_bone("foot"+side)
	var hand:=sk.find_bone("hand"+side)
	var arrays:=actor.suit.mesh.surface_get_arrays(0)
	var pts:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
	var ids:PackedInt32Array=arrays[Mesh.ARRAY_BONES]
	var weights:PackedFloat32Array=arrays[Mesh.ARRAY_WEIGHTS]
	var sole:=PackedVector3Array()
	for i in pts.size():
		if pts[i].y>=.075:continue
		for k in range(i*4,i*4+4):
			if ids[k]==foot and weights[k]>.999:sole.append(pts[i])
	actor.locomotion(speed/3.)
	var player:=actor.animator
	var name:=player.current_animation
	var label:="%s %d %s %s "%[actor.role,actor.variant,name,side]
	var anim:=player.get_animation(name)
	var dz:=speed*anim.length/player.speed_scale/SAMPLES
	player.play(name,0.)
	player.pause()
	var prev:=Transform3D.IDENTITY
	var last_y:=INF
	var v:=Vector3.ZERO
	var slip:=.0
	var count:=0
	var weight_shift:=.0
	var forward:=.0
	var backward:=.0
	if side==".l":left_floor.resize(SAMPLES+1)
	var min_y:=INF
	for i in SAMPLES+1:
		player.seek(anim.length*i/SAMPLES,true)
		sk.force_update_all_bone_transforms()
		var transform:=sk.global_transform*sk.get_bone_global_pose(foot)*actor.suit.skin.get_bind_pose(foot)
		var y:=INF
		var point:=Vector3.ZERO
		for p in sole:
			var h:float=(transform*p).y
			if h<y:
				y=h
				point=p
		if side==".l":
			left_floor[i]=y
		else:
			var gap:=minf(left_floor[i],y)
			max_gap=maxf(max_gap,gap)
			samples+=1
			check(gap<.006,label+"both shoes off ground at "+str(i))
		min_y=minf(min_y,y)
		if y<.013 and last_y<.013:
			slip+=absf((transform*v-prev*v).z+dz)
			count+=1
		last_y=y
		prev=transform
		v=point
		if i==0:forward=sk.get_bone_global_pose(hand).origin.z
		if i==SAMPLES/2:backward=sk.get_bone_global_pose(hand).origin.z
		if i==SAMPLES/4:weight_shift=sk.get_bone_global_pose(sk.find_bone("hips")).origin.x
		if i==3*SAMPLES/4:weight_shift-=sk.get_bone_global_pose(sk.find_bone("hips")).origin.x
	check(count>=SAMPLES/2 and min_y>=-.0001,label+"ground contact")
	check(slip<.015,label+"slip per cycle "+str(slip))
	check(weight_shift>.03,label+"weight follows support foot")
	if not actor.has_package or side==".l":
		check((backward-forward)*(1. if side==".l" else -1.)>.12,label+"arm opposes leg")
	else:
		check(absf(backward-forward)<.09,label+"steady parcel")
	total+=slip
	contacts+=1
	peak=maxf(peak,slip)

# A celebration can be triggered while a worker is still on the way.
# Sample the modifier directly to inspect the transient skeleton pose.
func action_step(actor:Visual,action:StringName)->void:
	var sk:Skeleton3D=actor.suit.get_parent()
	var legs=sk.get_node("ActionStride")
	var player:=actor.animator
	actor.locomotion(.8)
	player.seek(.28,true)
	actor.action(action)
	var start:float=legs.phase
	var wrist:=sk.find_bone("hand.r")
	var head:=sk.find_bone("head")
	var thigh:=sk.find_bone("upperleg.l")
	var natural:=true
	var stride:=.0
	var first:=Quaternion.IDENTITY
	for i in 12:
		actor.position.z+=.04
		player.advance(1./60.)
		var grip:=sk.get_bone_pose(wrist)
		var gaze:=sk.get_bone_pose(head)
		legs._process_modification()
		natural=natural and grip==sk.get_bone_pose(wrist) and gaze==sk.get_bone_pose(head)
		var q:=sk.get_bone_pose_rotation(thigh)
		if i==0:first=q
		stride=maxf(stride,q.angle_to(first))
	check(is_equal_approx(start,.28) and stride>.21,"continued steps during "+action)
	check(natural and player.current_animation==action,"keep arm and head gestures during "+action)
	var finish:float=legs.phase
	player.advance(player.current_animation_length)
	check(not actor.acting and is_equal_approx(player.current_animation_position,finish),"resume gait after "+action)

func run()->void:
	for i in 20:
		var actor:=Visual.new()
		root.add_child(actor)
		var worker:=i>=12
		actor.dress(Rig.ROLES[i-12] if worker else "customer",i)
		var speed:=2.2 if worker else 2.6
		for side in [".l",".r"]:sample(actor,speed,side)
		if not worker:
			actor.locomotion(speed/3.)
			actor.animator.seek(.341,true)
			actor.has_package=true
			actor.locomotion(speed/3.)
			check(is_equal_approx(actor.animator.current_animation_position,.341),"keep phase on pickup")
		for side in [".l",".r"]:sample(actor,speed*1.27,side)
		action_step(actor,&"Cheer" if worker else &"Interact")
		actor.free()
	print("Support samples ",samples,", maximum gap ",max_gap)
	print("NPC support slip over %d cycles, mean %.5f, max %.5f"%[contacts,total/contacts,peak])
	if failures==0:print("PASS: %d checks, 12 guests and 8 workers"%checks)
	quit(1 if failures>0 else 0)
