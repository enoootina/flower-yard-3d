extends "res://tests/views26.gd"
## Capture a regular farm, then inspect the same wearable and all fifteen
## slots in the scene. The gallery arrangement is never loaded here.
func run()->void:
	DirAccess.make_dir_recursive_absolute("res://build")
	seed(4567)
	await spawn(false)
	await settle()
	check(g.player.body.role=="farmer" and not g.has_meta("filming"),"live player")
	await capture_play("start29")
	await cleanup()
	await setup_view()
	var farmer=g.player
	for i in range(farmer.bundles.size(),15):
		check(farmer.collect(0,farmer.position+Vector3.UP),"peony "+str(i))
	check(not farmer.collect(0,farmer.position+Vector3.UP),"slot limit")
	# Finish the full-basket cheer before photographing the resting face.
	for i in 40:
		farmer._physics_process(1./30.)
		farmer.body.animator.advance(1./30.)
	check(farmer.body.mood=="smile","neutral face returns after the cheer")
	farmer.body.animator.play("Idle",.0)
	farmer.body.animator.seek(.2,true)
	farmer.body.animator.pause()
	var spot:Vector3=farmer.position
	farmer.look.rotation.y=.27
	await shoot("backpack29",spot,spot+Vector3.UP*.94,3.54,57.,.0,-.161)
	farmer.look.rotation.y=2.84
	await shoot("back-alt",spot,spot+Vector3.UP*.925,3.54,57.,.0,-.161)
	farmer.look.rotation.y=.18
	await shoot("dock-alt",spot,spot+Vector3.UP*.9,6.45,179.,.0,-.365)
	for n in 15:
		check(farmer.bundles.size()==15-n,"cargo count")
		for i in farmer.bundles.size():
			var item=farmer.bundles[i]
			check(item.get_meta("peony_slot")==i and item.global_transform.is_finite(),"stem "+str(i))
		check(farmer.unload(0,spot+Vector3.FORWARD),"unload")
		farmer._physics_process(.55)
	check(farmer.bundles.is_empty(),"empty after sale")
	# Twelve live MarketActors on the paved forecourt by the market gate.
	# Hold one sample of each walk to compare both camera scales.
	var centre:Vector3=Vector3(-5.18,0,18.86)
	var guests:=[]
	for i in 12:
		var visitor:=preload("res://scripts/market_actor.gd").new()
		m.add_child(visitor)
		guests.append(visitor)
		var row:=floori(i/4.)
		var offset:=Vector3(((i%4)-1.5)*1.46+.23*(1-row),.0,(row-1)*2.22+.104*sin(i*2.7))
		var place:=centre+offset.rotated(Vector3.UP,.489)
		visitor.setup("customer",place,[3,0,2,1,4,5,6,7,8,9,10,11][i])
		visitor.rotation.y=.27+.12*(i%4)
		visitor.skin.locomotion(.83)
		visitor.skin.animator.advance(.2)
		visitor.skin.animator.seek(.04+.025*(i%7),true)
		visitor.skin.animator.pause()
		visitor.skin.distance_detail(true)
		visitor.reset_physics_interpolation()
	await shoot("visitors29",centre+Vector3(3.4,0,-1.7),centre+Vector3.UP*.82,14.7,61.,0.)
	var near:Vector3=guests[9].position.lerp(guests[10].position,.50)
	await shoot("market29",centre+Vector3(3.4,0,-1.7),near+Vector3.UP*.93,5.46,61.,0.,.148)
	for person in guests:person.free()
	await cleanup()
	if bad==0:print("PASS: live farm and all 15 cut peonies")
	quit(1 if bad else 0)
