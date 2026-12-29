extends SceneTree
var failed:=false
func check(ok:bool,msg:String)->void:
	if not ok:
		failed=true
		push_error(msg)
func _initialize():call_deferred("run")
func run():
	var g=load("res://scenes/garden.tscn").instantiate()
	g.persist_trade=false
	root.add_child(g)
	g.set_physics_process(false)
	var m=g.market
	m.audio.set_enabled(false)
	var d=m.daylife
	var c=m.campaign
	c.sector=4
	c.level=6
	c.fountain=3
	c.structures={"perfume":true,"kettle":true,"hive":true}
	m.refresh_pads()
	m.bought(m.pads.open2)
	m.jam=true
	m.florist=true
	m.apply_sector()
	d.tick(.20)
	g.player.position=m.DOCK
	m.goods[0]=8
	d.load_cart()
	check(d.state.cart.size()==4 and m.goods[0]==4,"One crate conserves stock")
	d.unload_cart()
	check(d.state.cart.is_empty() and m.loaded[0]==4,"Freight unload")
	check(d.withdraw(0),"Local withdrawal")
	m.transfer()
	check(g.player.count_kind(0)==1,"No automatic redeposit")
	var w=m.hire("porter")
	d.send_porter("mill")
	check(d.dispatch.has(w),"One-run dispatch")
	w.position=m.DOCK
	d.courier(w,.2)
	w.position=m.MILL
	d.courier(w,.2)
	check(m.inputs[0]==2 and w.bag.is_empty() and not d.dispatch.has(w),"Courier delivers exact missing batch")
	d.state.spicy=true
	m.goods[3]=3
	m.goods[6]=1
	m.world_tick(.1)
	check(c.royal_priority and not c.perfume_reserved and m.goods[3]==3 and m.goods[6]==1,"Default royal reserve protects the last three bouquets")
	m.goods[3]+=1
	m.world_tick(3.1)
	check(c.perfume_reserved and m.goods[3]==3 and m.goods[6]==0 and m.goods[7]==0,"Spicy perfume takes longer and uses only the surplus")
	m.world_tick(1.5)
	check(m.goods[7]==1 and d.state.trophies.has(7) and d.premium(7,1)==40,"Finish, keepsake and premium")
	var ui=m.region_menu
	d.state.plant=-1
	d.sow(1,ui)
	check(d.custom_patch.kind==1,"Selectable planting")
	d.custom_patch.age=5.
	d.sow(2,ui)
	d.custom_patch.cut()
	d.tick(.2)
	check(d.custom_patch.kind==2,"Replant after harvest")
	var old:int=m.money
	m.money=5000
	d.open_gate(ui)
	check(d.state.gate and m.money<5000 and not d.gatewall,"Passage open")
	c.free=true
	c.fair_wins=1
	d.decorate(2,ui)
	check(d.plaza!=null,"Exhibition furniture")
	c.profile.mastered[2]=true
	m.goods[3]=6
	d.deliver_train(ui)
	check(c.profile.train==[6,0,0] and m.goods[3]==0,"Shared regional shipment")
	m.saving=true
	m.save_path="user://day-life-test-%s.cfg"%OS.get_process_id()
	m.save_game()
	var cfg:=ConfigFile.new()
	check(cfg.load(m.save_path)==OK and cfg.get_value("farm","yard_day").gate and cfg.get_value("atlas","profile").train==[6,0,0],"Region and profile persisted")
	m.saving=false
	DirAccess.remove_absolute(m.save_path)
	print("PASS: farm-day decisions, recipes, navigation and expedition save" if not failed else "FAILED")
	quit(1 if failed else 0)
