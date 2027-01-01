extends SceneTree
# Run in the real garden so collisions and the action mixer are both active.
var failed:=false

func check(ok:bool,reason:String)->void:
	if not ok:
		push_error(reason)
		failed=true

func _initialize()->void:
	call_deferred("run")

func run()->void:
	var g=load("res://scenes/garden.tscn").instantiate()
	g.persist_trade=false
	root.add_child(g)
	g.market.audio.set_enabled(false)
	g.market.region_menu.close()
	await process_frame
	g.set_process(false)
	g.set_physics_process(false)
	var p=g.player
	var sk:Skeleton3D=p.pack_rig
	var r:=sk.find_bone("foot.r")
	var l:=sk.find_bone("foot.l")
	p.position=Vector3(-8.6,0,18.05)
	p.look.rotation.y=PI/2.
	p.camera_yaw=0.
	p.motion_input=Vector2.RIGHT
	for i in 30:await physics_frame
	check(absf(p.velocity.x-4.8)<.03,"run at base speed")
	for action in ["Interact","Cheer"]:
		if action=="Cheer":
			while p.bundles.size()<14:p.collect(0,p.position+Vector3(.34,.7,.42))
			for i in 45:await physics_frame
		check(p.collect(0,p.position+Vector3(.88,.8,.53)),"pick")
		var low:=INF
		var high:=-INF
		var samples:=0
		for i in 18:
			await physics_frame
			var spread:=sk.get_bone_global_pose(r).origin.z-sk.get_bone_global_pose(l).origin.z
			low=minf(low,spread)
			high=maxf(high,spread)
			if p.body.acting:samples+=1
		print(action," ankle separation min/max ",[low,high]," acting frames ",samples," position ",p.position)
		check(samples>=12 and high-low>.42,"active legs during "+action)
	p.motion_input=Vector2.LEFT
	await physics_frame
	check(p.velocity.x>.0,"braking before changing direction")
	for i in 32:await physics_frame
	check(p.velocity.x< -4.65,"accelerated in new direction")
	p.position=Vector3(-12.24,0,16.9)
	for i in 80:await physics_frame
	print("fence ",p.position," motion ",p.get_position_delta()," walk weight ",p.steps.moving)
	check(p.steps.moving<.005 and not p.body.moving,"still at fence under full input")
	p.motion_input=Vector2.ZERO
	await physics_frame
	g.free()
	if not failed:print("PASS: live movement, harvest, full basket, reversal and collision")
	quit(1 if failed else 0)
