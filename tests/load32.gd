extends "res://tests/views26.gd"

const Worker=preload("res://scripts/market_actor.gd")
const HERE:=Vector3(-8.66,.0,18.05)

func check_lining(w:Worker)->void:
	var woven:=w.role=="gatherer"
	for crop in 8:
		w.bag.fill(crop)
		m.crew.show_pack(w)
		var count:=0
		var highest:=.0
		for flower:MeshInstance3D in w.pack.get_children():
			var points:PackedVector3Array=flower.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
			for v in points:
				var p:=flower.transform*v
				highest=maxf(p.y,highest)
				if woven:
					if p.y>.605:continue
					var t:=clampf((p.y-.105)/.427,0.,1.)
					var x:=p.x/lerpf(.381,.503,t)
					var z:=p.z/lerpf(.201,.29,t)
					if x*x*x*x+z*z*z*z>1.:count+=1
				elif p.y<.51 and (absf(p.x)>.457 or absf(p.z)>.267):count+=1
		check(count==0,"%s crop %d wall intersections %d"%[w.role,crop,count])
		check(highest>(.59 if woven else .51),"visible payload "+str(crop))

func run()->void:
	await setup_view()
	var worker:=Worker.new()
	m.add_child(worker)
	worker.setup("gatherer",HERE)
	worker.bag=[0,1,1,2,2,0,1,0]
	check_lining(worker)
	var bones:Skeleton3D=worker.skin.head_socket.get_parent()
	var chest:=bones.find_bone("chest")
	var width:float=worker.tray.mesh.get_aabb().size.x*worker.tray.scale.x
	check(width>.535 and width<.684,"basket width matches shoulders")
	var anchor:=Vector3.ZERO
	var motion:=.0
	for i in 114:
		if i<74:
			m.routes.index_actors([worker],[])
			worker.walk(Vector3(-2.,0,18.05),1./60.,worker.staff_speed())
		elif i==74:
			worker.skin.locomotion(.0)
			worker.harvest_pose()
		await process_frame
		var rack:=worker.tray.global_transform
		var centre:Vector3=(bones.global_transform*bones.get_bone_global_pose(chest)).affine_inverse()*rack.origin
		if i==0:anchor=centre
		motion=maxf(motion,absf(rack.basis.z.y))
		check(centre.distance_to(anchor)<.00025,"attached to torso")
		check(absf(rack.basis.x.dot(rack.basis.z))<.00005 and absf(rack.basis.x.length()-.505)<.00005,"rigid wicker")
		check(worker.pack.global_transform.is_equal_approx(rack) and worker.pack.get_child_count()==8,"all eight crops follow")
	check(motion>.07,"basket follows bend")
	print("Width ",width," movement ",motion)
	m.routes.index_actors([],[])
	worker.free()
	var carrier:=Worker.new()
	m.add_child(carrier)
	carrier.setup("porter",HERE)
	carrier.bag=[0,0,1,1,2,2,0,0]
	check_lining(carrier)
	carrier.bag=[0,1,1,0]
	m.crew.show_pack(carrier)
	carrier.coffee_pose(.5)
	check(not carrier.tray.visible and not carrier.pack.is_visible_in_tree(),"coffee hides load")
	carrier.end_break()
	check(carrier.tray.visible and carrier.pack.is_visible_in_tree() and carrier.pack.get_child_count()==4,"load after coffee")
	carrier.free()
	await cleanup()
	if bad==0:print("PASS: ",checks," pack and load checks")
	quit(1 if bad else 0)
