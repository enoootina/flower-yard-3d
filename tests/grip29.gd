extends SceneTree
# Inspect final skinned vertices from skeleton_updated, before Godot restores
# the unmodified locomotion pose at the end of the skeleton pass.
const Worker=preload("res://scripts/market_actor.gd")
const Visual=preload("res://scripts/character_visual.gd")
const Cart=preload("res://scripts/handcart.gd")
const Contact=preload("res://scripts/work_contact.gd")
var failures:=0
var checks:=0

func _initialize()->void:call_deferred("run")
func check(valid:bool,message:String)->void:
	checks+=1
	if not valid:
		failures+=1
		push_error(message)

func handles(actor,reference:Node3D,count:int)->void:
	var sk:Skeleton3D=actor.suit.get_parent()
	var skin:Skin=actor.suit.skin
	var arrays:Array=actor.suit.mesh.surface_get_arrays(0)
	var vertices:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
	var ids:PackedInt32Array=arrays[Mesh.ARRAY_BONES]
	var weights:PackedFloat32Array=arrays[Mesh.ARRAY_WEIGHTS]
	var local:=reference.global_transform.affine_inverse()*sk.global_transform
	for side in [-1,1]:
		var joint:=sk.find_bone("hand.l" if side==1 else "hand.r")
		var index:=0
		while index<vertices.size() and ids[index*4]!=joint:index+=1
		check(index+5*count<=vertices.size(),"all five digits are present")
		if index+5*count>vertices.size():continue
		var bar:Vector3=(Cart.GRIP+Cart.PALM)*Vector3(side,1,1)
		for n in 5:
			var gap:=INF
			var low:=INF
			var high:=-INF
			for i in range(index+n*count,index+(n+1)*count):
				var point:=Vector3.ZERO
				for channel in 4:
					var k:=i*4+channel
					if not weights[k]:continue
					var bind:=ids[k]
					point+=weights[k]*(local*sk.get_bone_global_pose(skin.get_bind_bone(bind))*skin.get_bind_pose(bind)*vertices[i])
				point-=bar
				gap=minf(gap,Vector2(point.x,point.y).length()-Cart.HANDLE_RADIUS)
				low=minf(low,point.x*side)
				high=maxf(high,point.x*side)
			check(gap>-.0002 and gap<.002,"finger %d on handle %d, clearance %f"%[n,side,gap])
			if n==4:check(low<-.029 and high>.015,"opposed thumb")
			else:check(high-low>.026,"finger curls around grip")

func run()->void:
	var scene:=Node3D.new()
	root.add_child(scene)
	var player:=preload("res://scripts/farmer.gd").new()
	scene.add_child(player)
	player.set_physics_process(false)
	player.grip_cart(true)
	player.body.rotation.x=.098
	for o in 4:
		player.body.change_outfit(o)
		player.look.rotation.y=.77*o
		await process_frame
		await player.body.suit.get_parent().skeleton_updated
		handles(player.body,player.look,63)
	var hands=player.body.suit.get_parent().get_node("CartHands")
	player.grip_cart(false)
	check(player.body.suit.mesh==hands.relaxed,"let go after changing clothes")
	for role in ["gatherer","porter","seller"]:
		var worker:=Worker.new()
		scene.add_child(worker)
		worker.setup(role,Vector3.ZERO)
		worker.set_process(false)
		var sk:Skeleton3D=worker.skin.suit.get_parent()
		if role=="porter":
			worker.fit_cart()
			worker.skin.rotation.x=.084
			await process_frame
			await sk.skeleton_updated
			handles(worker.skin,worker,72)
		for lunch in [false,true]:
			worker.coffee_pose(.5,lunch)
			await process_frame
			await sk.skeleton_updated
			var head:=sk.global_transform*sk.get_bone_global_pose(sk.find_bone("head"))
			var lips:=head*worker.skin.face.transform*Contact.LIP
			var rim:=worker.coffee_cup.global_transform*(Contact.BITE if lunch else Contact.RIM)
			check(lips.distance_to(rim)<.002,"rim reaches lips of "+role)
			worker.end_break()
		if role=="porter":
			await process_frame
			await sk.skeleton_updated
			handles(worker.skin,worker,72)
		worker.queue_free()
	for region in 3:
		scene.set_meta("yard_region",region)
		for role in ["mill","jam","kettle","perfume"]:
			var v:=Visual.new()
			scene.add_child(v)
			v.dress(role)
			var m:=preload("res://scripts/produce.gd").place(v,{"mill":3,"jam":4,"kettle":5,"perfume":7}[role])
			m.position=Vector3(.012,1.,.341)
			m.scale=Vector3.ONE*.64
			Contact.work(v,m)
			var sk:Skeleton3D=v.suit.get_parent()
			var last:={}
			for tick in 3:
				m.position.y+=.043
				m.rotation+=Vector3(.04,.12,.02)
				await process_frame
				await sk.skeleton_updated
				for joint in ["hand.r","hand.l"]:
					var point:=m.to_local(sk.global_transform*sk.get_bone_global_pose(sk.find_bone(joint)).origin)
					if tick:check(point.distance_to(last[joint])<.001,"contact follows "+role)
					last[joint]=point
			v.queue_free()
	scene.queue_free()
	await process_frame
	print("Grip tests ",checks," failures ",failures)
	if failures==0:print("PASS: ",checks," grips, handles, cup and workpieces")
	quit(1 if failures else 0)
