extends "res://tests/startup.gd"
## Measure joints after the skeleton's non-uniform costume scale. Comparing
## just local animation angles would miss the widest and shortest figures.
const Visual=preload("res://scripts/character_visual.gd")
const Rig=preload("res://scripts/cast_rig.gd")
const STEPS:=120
var counts:=[0,0]
var max_thigh:=[.0,.0]
var min_thigh:=[INF,INF]
var max_knee:=[.0,.0]
var bob_peak:=.0
var jolt_peak:=.0

func sample(person:Visual,worker:bool,kind:StringName)->void:
	var sk:Skeleton3D=person.head_socket.get_parent()
	var player:=person.animator
	var which:=int(worker)
	player.play(kind,.0)
	player.pause()
	var group:="%s %d "%[person.role,person.variant]
	var heights:=PackedFloat32Array()
	var root_hip:=sk.find_bone("hips")
	var belt_top:=-INF
	var belt_bottom:=INF
	for side in [".l",".r"]:
		var femur:=sk.find_bone("upperleg"+side)
		var shin:=sk.find_bone("lowerleg"+side)
		var foot:=sk.find_bone("foot"+side)
		var front:=-INF
		var behind:=INF
		var bent:=.0
		var high:=-INF
		var low:=INF
		for i in STEPS:
			player.seek(float(i)*player.current_animation_length/STEPS,true)
			var hip:=sk.global_transform*sk.get_bone_global_pose(femur).origin
			var knee:=sk.global_transform*sk.get_bone_global_pose(shin).origin
			var heel:=sk.global_transform*sk.get_bone_global_pose(foot).origin
			var angle:=rad_to_deg(atan2(knee.z-hip.z,hip.y-knee.y))
			var bend:=rad_to_deg((knee-hip).angle_to(heel-knee))
			front=maxf(front,angle)
			behind=minf(behind,angle)
			bent=maxf(bent,bend)
			high=maxf(high,heel.y)
			low=minf(low,heel.y)
			if side==".l":
				var y:float=(sk.global_transform*sk.get_bone_global_pose(root_hip).origin).y
				heights.append(y)
				belt_top=maxf(belt_top,y)
				belt_bottom=minf(belt_bottom,y)
		min_thigh[which]=minf(min_thigh[which],front)
		max_thigh[which]=maxf(max_thigh[which],front)
		max_knee[which]=maxf(max_knee[which],bent)
		counts[which]+=1
		check(front>17. and front<(37. if worker else 35.),group+"forward thigh "+side+" "+str(front))
		check(behind< -7. and behind> -30.,group+"rear extension "+side)
		check(bent>43. and bent<(99. if worker else 85.),group+"knee bend "+side+" "+str(bent))
		check(high-low>.055 and high-low<(.19 if worker else .16),group+"heel recovery "+side)
	var jolt:=.0
	for i in STEPS:
		jolt=maxf(jolt,absf(heights[i-1]+heights[(i+1)%STEPS]-2.*heights[i]))
	jolt_peak=maxf(jolt_peak,jolt)
	bob_peak=maxf(bob_peak,belt_top-belt_bottom)
	check(jolt<.001 and belt_top-belt_bottom<.04,group+"pelvis motion over the full loop")

func run()->void:
	for i in 20:
		var actor:=Visual.new()
		root.add_child(actor)
		var staff:=i>=12
		actor.dress(Rig.ROLES[i-12] if staff else "customer",i)
		sample(actor,staff,&"Running_A" if staff else &"market/Walk")
		if not staff:sample(actor,false,&"market/Carry")
		actor.free()
	for k in 2:
		print("%s, %d leg cycles, forward %.2f..%.2f deg, knee flexion up to %.2f deg"%["staff" if k else "guests",counts[k],min_thigh[k],max_thigh[k],max_knee[k]])
	print("Belt excursion %.5f, peak second difference %.5f"%[bob_peak,jolt_peak])
	if failures==0:print("PASS: %d motion checks for 20 people including 12 purchases"%checks)
	quit(1 if failures>0 else 0)
