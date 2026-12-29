extends SceneTree
var failed := false
func check(ok: bool, why: String) -> void:
	if not ok:
		push_error(why)
		failed = true

func _initialize() -> void:
	call_deferred("test")

func test() -> void:
	var game = load("res://scenes/garden.tscn").instantiate()
	game.persist_trade=false
	root.add_child(game)
	game.market.audio.set_enabled(false)
	await process_frame
	var visuals = game.find_children("*","AnimationPlayer",true,false)
	check(not visuals.is_empty(),"Animated KayKit farmer")
	for animation_player in visuals:
		for clip in ["Idle","Running_A","Interact","Cheer"]:
			check(animation_player.has_animation(clip),"Animation "+clip)
	check(game.find_children("*","BoneAttachment3D",true,false).filter(func(n): return n.bone_name=="head" and n.get_child_count()>0 and n.get_child(0) is MeshInstance3D).size()>=1,"Straw hat on head bone")
	var library=load("res://scripts/model_library.gd")
	for key in ["fountain","stall_base","warehouse","fence","gate","bush_base","canopy_oak","canopy_birch","tree_oak","tree_fir"]:
		check(library.imported(key)!=null,"Bundled scenery: "+key)
	var instanced_meadow:=0
	for group in game.find_children("*","MultiMeshInstance3D",true,false):
		instanced_meadow+=group.multimesh.instance_count
	check(instanced_meadow>1800,"Dense instanced landscape")
	check(game.get_world_3d().environment.fog_enabled,"Horizon fog")
	var imported_sample=PackedScene.new()
	var offset_model=Node3D.new()
	var part=MeshInstance3D.new()
	part.mesh=BoxMesh.new()
	part.position=Vector3(10,4,-3)
	offset_model.add_child(part)
	part.owner=offset_model
	imported_sample.pack(offset_model)
	offset_model.free()
	var original=library.scenes.get("well")
	library.scenes["well"]=imported_sample
	var sample=library.place(game,"well")
	var box_list: Array[AABB]=[]
	library.inspect(sample,Transform3D.IDENTITY,box_list)
	check(box_list.size()==1 and absf(box_list[0].position.y)<.001 and absf(box_list[0].get_center().x)<.001 and is_equal_approx(box_list[0].size.z,1.7),"Replacement model fits and sits on ground")
	sample.queue_free()
	library.scenes["well"]=original
	check(game.bushes.filter(func(b):return b.visible).size()==12,"Two starting crops")
	var bush=game.bushes[0]
	game.player.position=bush.position
	bush.advance(0.01,game.player)
	check(game.player.bundles.size()==1 and bush.age==0,"Proximity harvest")
	game.player.position=Vector3(0,0,6)
	bush.advance(3.5,game.player)
	check(bush.buds.visible and not bush.flowers.visible,"Bud")
	bush.advance(5.5,game.player)
	check(bush.flowers.visible,"Nine-second maturity")
	for i in 16:
		game.player.collect((17-i)%3,Vector3.ZERO)
	check(game.player.bundles.size()==15,"Capacity")
	game.player._physics_process(.5)
	var left:Node3D=game.player.bundles.front()
	var right:Node3D=game.player.bundles.back()
	check(absf(left.position.x-right.position.x)>.50,"Different flower stacks have separate silhouettes")
	game.refresh_guide()
	check(game.guide.visible,"Full basket shows a delivery destination")
	check(right.position.y-left.position.y>.22,"A full basket rises visibly in layers")
	var previous=-1
	for item in game.player.bundles:
		check(item.position.y-left.position.y<.48 and item.basis.y.dot(Vector3.UP)>.94,"Cut stems stand upright within the rim")
		check(item.get_meta("kind")>=previous,"Sorted rack")
		previous=item.get_meta("kind")
	var e=InputEventScreenTouch.new()
	e.index=1
	e.pressed=true
	e.position=Vector2(200,350)
	game.controls._input(e)
	var drag=InputEventScreenDrag.new()
	drag.index=1
	drag.position=Vector2(254,350)
	game.controls._input(drag)
	check(is_equal_approx(game.controls.stick_value().x,.5),"Half-speed stick")
	var old:Vector3=game.player.position
	for i in 12:
		await physics_frame
	check(old.distance_to(game.player.position)>.25,"Walk")
	check(game.player.deflection.dot(game.player.velocity)<0,"Stack inertia")
	e.pressed=false
	game.controls._input(e)
	for i in 2:
		await physics_frame
	check(game.player.velocity.is_zero_approx(),"Stop on release")
	print("PASS: stages, harvest, stack, touch and movement" if not failed else "FAILED")
	quit(1 if failed else 0)
