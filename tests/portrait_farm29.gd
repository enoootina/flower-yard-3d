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
	await shoot("back29",spot,spot+Vector3.UP*.925,3.54,57.,.0,-.161)
	farmer.look.rotation.y=.18
	await shoot("dock29",spot,spot+Vector3.UP*.9,6.45,179.,.0,-.365)
	for n in 15:
		check(farmer.bundles.size()==15-n,"cargo count")
		for i in farmer.bundles.size():
			var item=farmer.bundles[i]
			check(item.get_meta("peony_slot")==i and item.global_transform.is_finite(),"stem "+str(i))
		check(farmer.unload(0,spot+Vector3.FORWARD),"unload")
		farmer._physics_process(.55)
	check(farmer.bundles.is_empty(),"empty after sale")
	await cleanup()
	if bad==0:print("PASS: live farm and all 15 cut peonies")
	quit(1 if bad else 0)
