extends SceneTree
# Evaluate the final skinned vertices after all animation modifiers at 60 Hz.
const Actor=preload("res://scripts/market_actor.gd")
func _initialize()->void:
	call_deferred("run")

func run()->void:
	var area:=Node3D.new()
	root.add_child(area)
	var worker:=Actor.new()
	area.add_child(worker)
	worker.setup("porter",Vector3.ZERO)
	worker.set_process(false)
	var sk:Skeleton3D=worker.skin.suit.get_parent()
	var data:Array=worker.skin.suit.mesh.surface_get_arrays(0)
	var vertices:PackedVector3Array=data[Mesh.ARRAY_VERTEX]
	var ids:PackedInt32Array=data[Mesh.ARRAY_BONES]
	var weights:PackedFloat32Array=data[Mesh.ARRAY_WEIGHTS]
	var arms:=PackedInt32Array()
	for i in vertices.size():
		var bone:=sk.get_bone_name(worker.skin.suit.skin.get_bind_bone(ids[i*4]))
		if bone.get_slice(".",0) in ["hand","lowerarm","upperarm","wrist"]:arms.append(i)
	var strikes:=0
	var seam:=.0
	var drop:=INF
	for tick in 90:
		if tick==1:
			worker.coffee_pose(.5)
			await process_frame
			await sk.skeleton_updated
			worker.end_break()
		if tick==2:worker.skin.locomotion(.9)
		await process_frame
		await sk.skeleton_updated
		var binds:Skin=worker.skin.suit.skin
		var local:=worker.tray.global_transform.affine_inverse()*sk.global_transform
		var pose:Array[Transform3D]=[]
		for i in binds.get_bind_count():
			pose.append(local*sk.get_bone_global_pose(binds.get_bind_bone(i))*binds.get_bind_pose(i))
		for suffix in [".r",".l"]:
			var top:=sk.find_bone("upperarm"+suffix)
			var fore:=sk.find_bone("lowerarm"+suffix)
			var shoulder:Vector3=local*sk.get_bone_global_pose(top).origin
			var elbow:Vector3=local*sk.get_bone_global_pose(fore).origin
			seam=maxf(seam,(pose[top]*sk.get_bone_global_rest(fore).origin).distance_to(elbow))
			drop=minf(drop,shoulder.y-elbow.y)
		for index in arms:
			var p:=Vector3.ZERO
			for i in range(index*4,index*4+4):
				if weights[i]>.0:p+=weights[i]*(pose[ids[i]]*vertices[index])
			p=p.abs()
			var wall:=p.x>.4585 and p.x<.5275 and p.y<.5125 and p.y>.04 and p.z<.296
			var post:=p.x>.394 and p.x<.53 and p.y<.5535 and p.y>.021 and p.z>.286 and p.z<.358
			if wall or post:strikes+=1
	print("Arm samples ",arms.size()," per frame, seam ",seam,", elbow drop ",drop,", wall collisions ",strikes)
	await process_frame
	area.free()
	var ok:=arms.size()>500 and strikes==0 and seam<.002 and drop>.115
	if ok:print("PASS: 90 crate poses after skeletal modifiers")
	quit(0 if ok else 1)
