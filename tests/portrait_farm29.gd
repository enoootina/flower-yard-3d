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
	var centre:Vector3=Vector3(-6.12,0,18.06)
	var guests:=[]
	for i in 12:
		var visitor:=preload("res://scripts/market_actor.gd").new()
		m.add_child(visitor)
		guests.append(visitor)
		var row:=floori(i/4.)
		var offset:=Vector3(((i%4)-1.5)*1.49+.18*(1-row),.0,(row-1)*2.10+.074*sin(i*2.7))
		var place:=centre+offset.rotated(Vector3.UP,.091)
		check(place.z>15.46 and place.z<20.64,"forecourt clear of beds and rails")
		visitor.setup("customer",place,[3,0,2,1,4,10,6,7,8,5,9,11][i])
		visitor.rotation.y=.023+.074*(i%4)
		visitor.skin.locomotion(.83)
		visitor.skin.animator.advance(.2)
		visitor.skin.animator.seek(.04+.025*(i%7),true)
		visitor.skin.animator.pause()
		visitor.skin.distance_detail(true)
		visitor.reset_physics_interpolation()
	await shoot("visitors29",centre+Vector3(3.4,0,-1.7),centre+Vector3.UP*.82,14.4,61.,0.,-.398)
	# Isolate two of those walkers away from the trees overhanging the
	# fence. The market camera, skin and held frame stay in use.
	for i in guests.size():
		if i not in [9,10]:guests[i].hide()
	var near:=Vector3(-7.3,0,18.43)
	for i in [9,10]:
		var place:Vector3=near+Vector3((i-9.5)*1.44,.0,.0).rotated(Vector3.UP,1.57)
		guests[i].position=place
		guests[i].rotation.y=1.61
		guests[i].reset_physics_interpolation()
	await shoot("market29",centre+Vector3(3.4,0,-1.7),near+Vector3.UP*.94,5.51,61.,0.,1.23)
	for person in guests:person.free()
	await cleanup()
	if bad==0:print("PASS: live farm and all 15 cut peonies")
	quit(1 if bad else 0)
