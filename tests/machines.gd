extends SceneTree
# Isolated functional tests. Real paid buttons, steerable vehicles, transfer
# invariants and side trips. This fixture never touches the current farm.
var failures:=0
var checks:=0
var file:="user://machine_test_%d.cfg"%OS.get_process_id()
var g
var m
var c
var p
var tech
var ui
func check(ok:bool,what:String)->void:
	checks+=1
	if not ok:
		failures+=1
		push_error(what)
func _initialize()->void:call_deferred("run")
func start()->void:
	g=load("res://scenes/garden.tscn").instantiate()
	g.trade_save_path=file
	root.add_child(g)
	g.set_physics_process(false)
	g.set_process(false)
	p=g.player
	p.set_physics_process(false)
	m=g.market
	c=m.campaign
	m.audio.set_enabled(false)
	ui=m.region_menu
	tech=g.machines
func reopen()->void:
	m.save_game()
	m.saving=false
	g.free()
	start()
func purchase(id:String)->void:
	var price:int=tech.cost(id)
	var wallet:int=m.money
	check(price>0 and tech.buy(id) and wallet-m.money==price,"purchase and debit "+id)
	if id!="freight":check(not tech.buy(id) and wallet-m.money==price,"duplicate blocked "+id)
func setup_farm(region:int)->void:
	var cfg:=ConfigFile.new()
	cfg.set_value("atlas","region",region)
	cfg.set_value("farm","layout_version",2)
	cfg.set_value("farm","money",60000)
	cfg.set_value("farm","storage",2)
	cfg.set_value("farm","florist",true)
	cfg.set_value("farm","jam",true)
	cfg.set_value("farm","shops",[[true,1,false,0],[true,1,false,0],[true,1,false,0],[true,1,false,0],[true,1,false,0],[true,1,false,0],[true,1,false,0],[true,1,false,0]])
	cfg.set_value("farm","campaign",{"level":5,"sector":4,"structures":{"hive":true,"kettle":true,"perfume":true}})
	check(cfg.save(file)==OK,"fixture")
	start()
func run()->void:
	start()
	check(not tech.buy("bad") and not tech.buy("sprinklers") and not tech.drive("tractor"),"locked features")
	check(tech.active=="" and tech.state.load.is_empty() and m.money==30,"opening balance")
	ui.show_page("Техника")
	check(ui.body.get_child_count()>6,"equipment menu")
	var offer:Button
	for b in ui.body.get_children():
		if b is Button and "Газонокосилка" in b.text:offer=b
	check(offer!=null and offer.disabled,"locked offer")
	c.level=1
	m.money=tech.cost("mower")-1
	check(not tech.buy("mower") and m.money==tech.cost("mower")-1,"no debt")
	m.money=tech.cost("mower")
	ui.rebuild()
	for b in ui.body.get_children():
		if b is Button and "Газонокосилка" in b.text:
			check(not b.disabled,"affordable")
			b.pressed.emit()
			break
	check(m.money==0 and tech.active=="mower" and not ui.modal.visible,"paid mower")
	p.position=g.bushes[1].position-Vector3.BACK*1.72
	p.look.rotation.y=0.
	g.bushes[0].infest()
	var protected=g.bushes[2]
	protected.set_meta("nectar",true)
	c.meadow=true
	tech.tick(.1)
	check(p.bundles.size()>0 and g.bushes[1].age==0 and c.profile.stats[0]==p.bundles.size(),"extended cutting reach")
	check(g.bushes[0].infested and protected.age==protected.REGROW,"protected plants")
	while p.bundles.size()<p.CAPACITY:p.collect(0,p.position)
	protected.set_meta("nectar",false)
	tech.tick(.1)
	check(protected.age==protected.REGROW,"no lost flowers on full basket")
	g.estate.enter()
	check(tech.active=="" and p.driving=="" and not tech.drive("mower"),"return tool for garden")
	g.estate.leave()
	m.saving=false
	g.free()
	for region in 3:
		setup_farm(region)
		check(tech.state.purchases.is_empty() and c.region==region,"fresh district")
		for id in ["tractor","sprinklers","jam","mill","kettle","perfume"]:purchase(id)
		for i in 3:purchase("freight")
		check(not tech.buy("freight") and tech.state.freight==3 and tech.cargo_rack.get_child_count()==2,"freight limit and model")
		check(tech.freight_value(100)==160 and tech.extra_time()==15.,"upgrade bonuses")
		check(tech.drive("tractor") and tech.wheels.size()==6 and tech.crates.size()==8,"tractor ready")
		check(tech.rail.mesh.get_surface_count()==1 and tech.occupies(tech.branch("mill")),"shared conveyor")
		var pos:Vector3=g.bushes[0].position
		p.position=pos
		tech.move_vehicle(.016)
		ui.show_page("Техника")
		tech.tick(.1)
		check(tech.state.load.is_empty(),"no accidental harvesting behind the equipment menu")
		ui.close()
		tech.tick(.1)
		var total:int=tech.state.load.size()
		check(total>=2 and c.profile.stats[0]==total and p.bundles.is_empty(),"load directly into trailer")
		tech.tick(3.)
		check(tech.crates[0].visible and tech.sprayers.size()>0 and g.bushes[0].watered,"cargo and irrigation")
		var saved:Dictionary=tech.state.duplicate(true)
		reopen()
		check(tech.active=="tractor" and tech.state==saved and tech.crates[0].visible,"reload equipment and cargo")
		p.position=m.DOCK
		for i in 8:tech.transfer()
		check(m.goods.reduce(func(a,b):return a+b,0)==total and tech.state.load.is_empty(),"deposit once")
		m.goods=[4,4,3,0,0,0,0,0]
		c.active=0
		c.reserve_order=true
		c.deals[0].need={0:4,2:2}
		m.industry(.1)
		check(m.goods[0]==4 and m.goods[2]==3 and m.inputs==[0,0] and m.jam_input==0 and tech.packages.is_empty(),"conveyors respect contract commitments")
		c.active=-1
		c.reserve_order=false
		m.industry(.1)
		check(m.goods[0]==2 and m.goods[1]==2 and m.goods[2]==0 and m.crafting>0 and m.jam_time>0,"input transported without artisans")
		check(tech.packages.size()==3 and tech.packages[0].node.visible,"outbound boxes")
		tech.animate_belts(.5)
		check(tech.packages[0].node.position!=tech.packages[0].route[0],"conveyor motion")
		m.industry(3.)
		m.industry(.1)
		check(m.goods[3]==1 and m.goods[4]==1 and tech.packages.any(func(box):return box.back),"products returned to store")
		reopen()
		check(m.goods[3]==1 and m.goods[4]==1 and tech.packages.is_empty(),"no replayed in-flight deliveries")
		c.comb=1
		m.goods[0]=1
		c.recipe=0
		m.world_tick(2.15)
		check(m.goods[0]==0 and c.comb==0 and tech.packages.any(func(box):return box.id=="kettle"),"honey conveyor")
		m.world_tick(2.8)
		check(m.goods[7]==1 and tech.packages.any(func(box):return box.id=="perfume" and box.back),"perfume conveyor")
		tech.animate_belts(5.)
		check(tech.packages.is_empty(),"belt clears timed arrivals")
		check(tech.toggle("mill") and not tech.enabled("mill") and tech.rate("mill")==1.,"switch off")
		m.goods=[15,15,0,0,0,0,0,0]
		m.freight_goal=[6,4,0,0,0,0,0,0]
		m.loaded=[0,0,0,0,0,0,0,0]
		m.truck_pause=0.
		m.freight_clock=45.
		p.position=m.DOCK
		check(tech.pack_order() and tech.state.load.size()==10 and not tech.pack_order(),"pack exact order")
		tech.transfer()
		check(tech.state.load.size()==10 and not m.can_choose_freight(),"shipping guard")
		p.position=m.loading_point()
		for i in 3:tech.transfer()
		check(m.loaded==m.freight_goal and tech.state.load.is_empty() and not tech.state.shipping,"load truck or launch")
		var earned:int=m.earned
		var amount:int=floori(160.*(1.+(c.starting_difficulty+c.prestige)*.25)*[1.,2.5,4.][region]*(1.25 if c.evening() else 1.)+c.remainder)
		m.industry(.1)
		check(c.shipments==1 and m.earned-earned==amount,"upgraded shipment paid")
		m.industry(m.truck_pause+.1)
		check(m.freight_clock==75.,"timer extends")
		m.freight_goal=[0,0,0,2,0,0,0,3]
		m.goods[3]=3
		m.goods[7]=3
		m.daylife.state.jars={"store":2}
		m.daylife.state.special_jars=2
		p.position=m.DOCK
		check(tech.pack_order() and m.daylife.state.jars.get("tractor",0)==2,"spiced load")
		reopen()
		check(tech.state.load.count(7)==3 and m.daylife.state.jars.get("tractor",0)==2,"spiced cargo persisted")
		p.position=m.DOCK
		check(tech.empty_trailer() and m.daylife.state.jars.get("store",0)==2 and not tech.state.shipping,"return spiced cargo intact")
		var stock:int=m.shops[0].stock
		tech.state.load=[0,3]
		tech.state.shipping=true
		tech.refresh_load()
		m.loaded=m.freight_goal.duplicate()
		p.position=m.stall(0)+Vector3.BACK*1.12
		tech.transfer()
		check(not tech.state.shipping and tech.state.load.size()==2,"release spare crops if a porter finished the manifest")
		tech.transfer()
		check(m.shops[0].stock==stock+1 and tech.state.load==[3],"restock from the second side of a counter")
		p.position=m.workshop_location("perfume")
		stock=m.goods[3]
		tech.transfer()
		check(m.goods[3]==stock+1 and tech.state.load.is_empty(),"deliver a workshop ingredient directly")
		check(tech.toggle("sprinklers"),"toggle sprinkler")
		g.bushes[0].cut()
		c.profile.calm=true
		tech.tick(4.)
		check(not g.bushes[0].watered,"sprinkler off")
		tech.drive("")
		p.position=Vector3(-6,0,2.4)
		var origin:Vector3=p.position
		tech.drive("tractor")
		p.motion_input=Vector2.RIGHT
		p.set_physics_process(true)
		for tick in 9:await physics_frame
		check(p.position.distance_to(origin)>.32 and tech.trailer.position.is_finite(),"steering and hitch")
		p.set_physics_process(false)
		tech.drive("")
		check(p.body.position==Vector3.ZERO and p.driving=="" and tech.hands.is_empty(),"dismount")
		m.saving=false
		g.free()
	DirAccess.remove_absolute(file)
	print("Machines checks ",checks)
	print("FAILED" if failures else "PASS: mower, trailer and delivery, sprinklers, automated conveyors, improved freight, upgrades and reload in all regions")
	quit(1 if failures else 0)
