extends SceneTree
# Evaluate the shipped rig after the motion mixer. A grounded boot alone
# cannot detect a marching knee, a late heel recovery or a same-side arm.
const Farmer=preload("res://scripts/farmer.gd")
const SAMPLES:=120
var failures:=0
var sk:Skeleton3D

func _initialize()->void:
	call_deferred("run")

func joint(bone:String)->Vector3:
	return sk.get_bone_global_pose(sk.find_bone(bone)).origin

func angle(a:String,b:String,side:String)->float:
	var limb:=joint(b+side)-joint(a+side)
	return atan2(limb.z,-limb.y)

func test_gait(player:Farmer,speed:float,outfit:int)->void:
	var body=player.body
	body.locomotion(speed/4.8)
	for i in 30:
		player.steps.advance(Vector3.BACK*speed/60.,1./60.,0.)
		body.animator.advance(1./60.)
	var peak:=-INF
	var rear:=INF
	var high:=-INF
	var recovery_z:=.0
	var ab:=.0
	var aa:=.0
	var bb:=.0
	var bounce_min:=INF
	var bounce_max:=-INF
	var least_bend:=180.
	var most_bend:=0.
	var wrist_rise:=Vector2(-INF,-INF)
	for i in SAMPLES:
		player.steps.phase=float(i)/SAMPLES
		body.animator.advance(.001)
		var left:=angle("upperleg","lowerleg",".l")
		var right:=angle("upperleg","lowerleg",".r")
		var a:=left-right
		var b:=angle("upperarm","lowerarm",".l")-angle("upperarm","lowerarm",".r")
		ab+=a*b
		aa+=a*a
		bb+=b*b
		peak=maxf(peak,rad_to_deg(maxf(left,right)))
		rear=minf(rear,rad_to_deg(minf(left,right)))
		var head:=joint("head")
		bounce_min=minf(bounce_min,head.y)
		bounce_max=maxf(bounce_max,head.y)
		for side in [".l",".r"]:
			if speed>=3.:
				var elbow:=joint("lowerarm"+side)
				var forearm:=joint("hand"+side)-elbow
				var bend:=rad_to_deg((elbow-joint("upperarm"+side)).angle_to(forearm))
				least_bend=minf(least_bend,bend)
				most_bend=maxf(most_bend,bend)
				var arm:=0 if side==".l" else 1
				wrist_rise[arm]=maxf(wrist_rise[arm],forearm.y)
			var ankle:=joint("foot"+side)
			if ankle.y>high:
				high=ankle.y
				recovery_z=ankle.z-joint("upperleg"+side).z
	var phase:=ab/sqrt(maxf(.000001,aa*bb))
	var bounce:=bounce_max-bounce_min
	var label:="outfit %d speed %.2f thigh %.2f..%.2f recovery %.3f arms %.3f head %.3f"%[outfit,speed,rear,peak,recovery_z,phase,bounce]
	if speed>=3.:
		label+=" elbow %.1f..%.1f wrist rise %s"%[least_bend,most_bend,wrist_rise]
		# Each arm must flex on the return and drive above the elbow in front.
		if least_bend<65. or most_bend>105. or minf(wrist_rise.x,wrist_rise.y)<.045:
			push_error(label)
			failures+=1
	if outfit==0:print(label)
	if peak>45. or peak<27. or recovery_z>-.13 or phase>-.74 or bounce>.081 or (speed>=3. and rear> -9.):
		push_error(label)
		failures+=1

func run()->void:
	var stage:=Node3D.new()
	root.add_child(stage)
	var player:=Farmer.new()
	stage.add_child(player)
	player.set_physics_process(false)
	sk=player.pack_rig
	for outfit in 4:
		player.body.change_outfit(outfit)
		for v in [1.536,2.4,3.0,3.744,4.8,6.,7.2,8.64,10.8,14.4,17.28]:
			test_gait(player,v,outfit)
	stage.free()
	if not failures:print("PASS: 44 cycles, 4 outfits, both thighs, heel recovery, head and arms")
	quit(1 if failures else 0)
