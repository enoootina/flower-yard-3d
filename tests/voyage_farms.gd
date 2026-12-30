extends SceneTree
# Load an earlier passport, verify new work cycles, repeated orders, upgrade
# prices, and a suspended milk shipment. See routes.gd for the on-foot campaign.
var g
var m
var v
var checks:=0
var failed:=false
var savepath:String
func _initialize()->void:
	call_deferred("test")
func check(ok:bool,what:String)->void:
	checks+=1
	if ok:return
	failed=true
	push_error(what)
func load_farm()->void:
	g=load("res://scenes/garden.tscn").instantiate()
	g.trade_save_path=savepath
	root.add_child(g)
	m=g.market
	v=g.voyage
	m.audio.set_enabled(false)
	g.set_physics_process(false)
	g.player.set_physics_process(false)
	g.set_process(false)
func remove_farm()->void:
	m.saving=false
	g.free()
func test()->void:
	savepath="user://cabins-%d.cfg"%Time.get_ticks_usec()
	var cfg:=ConfigFile.new()
	var old:=[]
	for i in 5:
		old.append({"stock":[1,2,3],"herbarium":[4,5,6],"stage":3,"made":4+i,"boxes":0,"sent":4+i,"visits":4,"water":0,"light":0,"cool":[]})
	cfg.set_value("atlas","profile",{"routes":old})
	cfg.set_value("farm","money",0)
	cfg.set_value("farm","layout_version",2)
	check(cfg.save(savepath)==OK,"fixture")
	load_farm()
	check(v.progress()==15 and v.states.size()==5,"existing passport")
	check(v.LIMITS.x*v.LIMITS.y>7.98*8.13*1.8,"expanded area")
	v.enter(0)
	check(not v.upgrade_ready(),"insufficient balance")
	v.leave()
	m.change_money(5000)
	var total:int=m.money
	for i in 5:
		v.enter(i)
		var s:Dictionary=v.state
		check(s.tier==0 and s.sent==v.QUOTAS[i] and s.herbarium==[4,5,6] and s.stock==[1,2,3],"profile defaults")
		for b in v.plots:
			check(absf(b.pos.x)<8.1 and absf(b.pos.z)<6.31 and absf(b.pos.x)>1.74 and absf(b.pos.z)>1.32,"clear aisles "+str(b.pos))
		match i:
			0:
				v.interact(v.PRESS)
				check(s.power==0,"press without grapes")
				v.interact(v.VINES)
				check(s.material==1,"grape harvest")
				v.interact(v.PRESS)
				check(s.material==0 and s.power==2,"oil from grapes")
			1:
				v.interact(v.SLUICE)
				check(s.power==2 and v.dock()==v.PORT,"opened lock and dock")
			2:
				v.interact(v.GRASS)
				v.interact(v.PASTURE)
				check(s.material==0 and s.travel>3 and s.power==0,"milk in transit")
				v.tick(.5)
				var carry:float=s.travel
				v.leave()
				remove_farm()
				load_farm()
				v.enter(2)
				s=v.state
				check(is_equal_approx(carry,s.travel) and s.power==0,"resumed lift")
				v.tick(3.)
				check(s.power==2 and s.travel==0,"one shipment delivered")
				v.interact(v.WELL)
				check(s.water==2,"tea water")
			3:
				v.interact(v.CANALS[0])
				check(s.irrigation==[0,0],"drought")
				v.interact(v.WELL)
				v.interact(v.CANALS[0])
				check(s.irrigation==[6,0] and s.water==1,"separate canals")
				v.interact(v.CANALS[1])
				check(s.irrigation==[6,6] and s.water==0 and v.dock()==v.CARAVAN,"caravan and southern canal")
			4:
				v.interact(v.LAMP)
				check(s.light==0 and not v.open_bed({"kind":2}),"dormant night flower")
				v.interact(v.GLOW[0])
				check(s.material==1 and s.swarm==1,"swarm moves")
				v.interact(v.LAMP)
				check(s.material==0 and s.light==1 and v.open_bed({"kind":2}),"night flower opens")
		for _a in 3:await process_frame
		var ui=m.region_menu
		ui.show_page("Путешествия")
		for _a in 4:await process_frame
		check(ui.body.size.x<=ui.scroll.size.x+1.,"panel overflow")
		for n in 3:
			var price:int=v.price()
			v.upgrade()
			total-=v.UPGRADE[n]
			check(s.tier==n+1 and m.money==total and v.price()>price,"tier "+str(n))
		v.upgrade()
		check(m.money==total and not v.upgrade_ready(),"max tier")
		ui.close()
		s.boxes=3
		for n in 3:v.interact(v.dock())
		total+=v.price()*3+v.bonus()
		check(s.contracts==1 and s.boxes==0 and m.money==total and s.sent==v.QUOTAS[i]+3,"contract")
		v.interact(v.dock())
		check(m.money==total,"no repeat award")
		var regular:Array=v.recipe()
		var base:int=v.price()
		ui.show_page("Путешествия")
		v.special_order()
		check(s.special and v.product()==v.SELECT[i] and v.price()>base,"special price")
		for kind in 3:check(v.recipe()[kind]>regular[kind] and v.recipe()[kind]<=12,"special materials")
		s.stock=v.recipe()
		v.interact(v.WORK)
		check(s.boxes==1 and s.stock==[0,0,0],"special batch")
		v.special_order()
		check(s.special,"block switching before dispatch")
		v.interact(v.dock())
		total+=v.price()
		check(s.premium_sales==1 and m.money==total,"special order")
		ui.close()
		if i==3:
			var route=v.landscape
			var start:Vector3=route.circuit(0.)
			for k in 111:
				var point:Vector3=route.circuit(route.LAP*(k+1)/111.)
				check(start.distance_to(point)<.49 and point.x>v.LIMITS.x,"continuous caravan outside walking area")
				start=point
		for calm in [false,true]:
			m.campaign.profile.calm=calm
			for n in 30:
				v.tick(.11)
				v.animate(.11)
			for actor in v.tile.get_children():
				if actor is MeshInstance3D:check(actor.transform.is_finite(),"finite local prop")
		v.leave()
		check(v.tile==null and not v.active and v.landscape.water.is_empty(),"released local props")
	remove_farm()
	load_farm()
	check(m.money==total and v.progress()==15,"full reload")
	for row in v.states:check(row.tier==3 and row.trips>0 and row.contracts==1 and row.special and row.premium_sales==1,"persisted trade")
	remove_farm()
	DirAccess.remove_absolute(savepath)
	print("Voyage checks ",checks)
	print("FAILED" if failed else "PASS: world layouts, earlier passport, vineyard, lock, milk lift, irrigation, fireflies, upgrades and repeat orders")
	quit(1 if failed else 0)
