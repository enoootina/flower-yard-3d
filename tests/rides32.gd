extends SceneTree
# Confirm visibility both immediately after the transition and after physics.
var g
var p
var failures:=0
var checks:=0
func _initialize():call_deferred("go")
func check(ok:bool,what:String)->void:
	checks+=1
	if not ok:
		failures+=1
		push_error(what)
func exposed(label:String,shown:bool)->void:
	var items:=0
	for item in p.bundles:
		if item.is_visible_in_tree():items+=1
	if shown:
		for item in p.bundles:
			check(item.global_position.distance_to(p.basket.global_position)<1.1,label+" detached load")
	var stamps:=0
	for stamp in p.tracks:
		if stamp.is_visible_in_tree():stamps+=1
	print(label," visible cargo ",items," shoeprints ",stamps," shadow ",p.footprint.is_visible_in_tree()," y ",p.footprint.global_position.y)
	check(p.look.is_visible_in_tree()==shown and p.bundles.size()==3 and p.count_kind(0)==1 and p.count_kind(1)==1 and p.count_kind(2)==1,label+" actor and inventory")
	check(items==(3 if shown else 0),label+" cargo")
	check(p.footprint.is_visible_in_tree()==(shown and p.driving!="tractor"),label+" contact")
	if not shown:check(stamps==0 and not p.glints.is_visible_in_tree(),label+" effects")
func tick(n:int)->void:
	for i in n:
		p._physics_process(1./60.)
		await process_frame
func go():
	g=load("res://scenes/garden.tscn").instantiate()
	g.persist_trade=false
	root.add_child(g)
	g.set_process(false)
	g.set_physics_process(false)
	p=g.player
	p.set_physics_process(false)
	g.market.audio.set_enabled(false)
	g.market.region_menu.close()
	g.market.campaign.level=6
	g.market.campaign.sector=4
	g.market.campaign.free=true
	g.market.campaign.guild.state.done=23
	g.market.campaign.guild.remember()
	for k in 3:p.collect(k,p.position+Vector3.RIGHT)
	await tick(30)
	exposed("foot",true)
	p.hide()
	exposed("hidden parent",false)
	p.show()
	await tick(1)
	exposed("parent restored",true)
	g.machines.activate("tractor")
	await tick(3)
	exposed("tractor",true)
	g.machines.dismount()
	await tick(5)
	var v=g.valley
	var o=v.outlands
	v.start(4)
	p.position=v.ORIGIN+o.points["pier"]
	v.tick(.016)
	v.animate(.016)
	p.tracks[0].set_meta("life",1.)
	p.tracks[0].show()
	p.harvested.emit(0)
	o.board()
	check(o.afloat,"Pier")
	exposed("boat",false)
	p.motion_input=Vector2.RIGHT
	await tick(29)
	p.motion_input=Vector2.ZERO
	exposed("afloat",false)
	o.moor()
	await tick(1)
	exposed("moored",true)
	v.start(5)
	o.d.vehicle=0
	o.go(3)
	check(o.riding,"Outlands vehicle")
	exposed("car",false)
	await tick(4)
	v.leave()
	await tick(1)
	exposed("home",true)
	var x=g.expansion
	x.visit(8)
	for n in [15,25,29,8]:
		x.visit(n,true)
		check(x.world.riding,"Drive "+str(n))
		exposed("drive "+str(n),false)
		await tick(2)
		x.world.use()
		await tick(1)
		exposed("stop "+str(n),true)
	x.exit_world()
	await tick(2)
	exposed("back",true)
	g.free()
	if failures==0:print("PASS: ",checks," inventory and visibility checks")
	quit(1 if failures>0 else 0)
