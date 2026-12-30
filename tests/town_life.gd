extends SceneTree
# Exercise ambient poses and pooled accessories without writing a save.
var failures:=0
var checks:=0
func check(ok:bool,what:String)->void:
	checks+=1
	if not ok:
		failures+=1
		push_error(what)
func _initialize()->void:call_deferred("run")
func run()->void:
	var g=load("res://scenes/garden.tscn").instantiate()
	g.persist_trade=false
	root.add_child(g)
	g.set_physics_process(false)
	g.set_process(false)
	g.player.set_physics_process(false)
	var town=g.town_life
	town.set_process(false)
	var m=g.market
	var c=m.campaign
	m.audio.set_enabled(false)
	g.focus=town.BENCH+Vector3.UP*.85
	g.position_camera()
	town.refresh(.1)
	check(town.park.visible and town.sitting and town.seated>.95,"visitor sitting on bench")
	var rig:Skeleton3D=town.sitting.head_socket.get_parent()
	check(rig.get_bone_global_pose(rig.find_bone("upperleg.r")).basis.y.z>.92,"knee pose")
	var kids:Vector3=town.children[0].position
	var wings:Vector3=town.butterfly.position
	for n in 202:
		town.refresh(.04)
		var pos:Vector3=town.children[0].position
		check(absf(pos.x)<.52 and absf(pos.z)<1.17,"stay within the lawn")
	check(town.seated<.05 and town.sitting.position.z>1.,"stands and walks over")
	check(town.children[0].position!=kids and town.butterfly.position!=wings,"chasing")
	for n in 183:town.refresh(.04)
	check(town.seated>.95,"sits back down")
	check(not town.portraits.visible,"no fountain")
	g.focus=g.fountain_view.position+Vector3.UP
	g.position_camera()
	c.fountain=3
	c.level=6
	c.sector=4
	m.apply_sector()
	town.refresh(.04)
	check(town.portraits.visible and is_instance_valid(town.photographer),"park photo")
	for n in 210:town.refresh(.04)
	check(town.shutter_count>0,"camera shutter")
	var old:float=town.elapsed
	c.profile.calm=true
	town.refresh(.1)
	check(town.elapsed==old and not town.flash.visible,"reduced motion")
	c.profile.calm=false
	c.weather="Дождь"
	g.focus=m.stall(0)+Vector3.BACK*2.9
	g.position_camera()
	for i in 4:m.client_spawn(true)
	var customers:int=m.visitors.size()
	var budget:int=m.money
	await process_frame
	town.refresh(.45)
	check(town.umbrellas_open>0 and town.umbrellas_open<=customers,"real customers with rain canopies")
	if town.umbrellas_open:
		var cover:Dictionary=town.umbrellas[0]
		check(cover.owner in m.visitors and cover.shade.global_position.y>1.71 and cover.shaft.scale.y>.6,"canopy position")
		check(cover.socket.global_position.is_equal_approx(cover.handle.global_position),"real wrist")
		var n:int=town.umbrellas.size()
		c.weather="Ясно"
		town.refresh(.1)
		check(town.umbrellas_open==0 and not cover.holder.visible,"umbrella closes")
		c.weather="Дождь"
		town.refresh(.1)
		check(town.umbrellas.size()==n,"same mesh pool")
		check(m.money==budget and m.visitors.size()==customers,"ambient scenes are independent")
		var actor=cover.owner
		m.visitors.erase(actor)
		m.shops[actor.shop_id].lanes[actor.lane].erase(actor)
		actor.free()
		town.refresh(.03)
		check(not cover.holder.visible,"departure frees cover")
	g.estate.enter()
	town.refresh(.12)
	check(not town.visible,"hide in estate")
	g.estate.leave()
	c.region=2
	town.refresh(.04)
	check(town.visible and not town.meadow.visible and town.umbrellas_open==0,"winter")
	g.free()
	print("Town life checks ",checks)
	print("FAILED" if failures else "PASS: seated visitor, children chasing a butterfly, photographs, rain and reduced motion")
	quit(1 if failures else 0)
