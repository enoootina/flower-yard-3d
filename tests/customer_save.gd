extends SceneTree
var failed:=false
func check(ok:bool,message:String)->void:
	if not ok:
		failed=true
		push_error(message)
func _initialize()->void:call_deferred("run")
func run()->void:
	seed(54321)
	var save_path="user://vip-migration-%d.cfg"%Time.get_ticks_usec()
	var g=load("res://scenes/garden.tscn").instantiate()
	g.persist_trade=false
	root.add_child(g)
	g.set_physics_process(false)
	var m=g.market
	for _t in 4:await physics_frame
	var c=m.campaign
	c.level=4
	c.sector=4
	m.apply_sector()
	m.spawn_clock=1000.
	for i in 4:
		m.client_spawn(true)
		var v=m.visitors.back()
		v.vip=true
		v.patience=[20.,.25,8.,9.][i]
		v.order=1
	g.player.position=m.desk(0)
	m.shops[0].stock=1
	m.update_stock(0)
	c.rare_clocks[1]=0.
	m.world_tick(.1)
	g.player.position=m.rare_nodes[1].get_meta("origin")
	m.world_tick(1.)
	g.player.position=m.desk(0)
	for t in 9:
		m.routes.index_actors(m.workers,m.visitors)
		m.clients(.05)
	m.save_path=save_path
	m.saving=true
	m.save_game()
	m.saving=false
	check(m.visitors[0].purchased and m.visitors[0].leaving,"Paid front visitor")
	check(m.visitors[1].leaving and not m.visitors[1].purchased,"Rear timeout")
	var before=m.treasury.amount
	var gems=c.profile.gems
	var missed=c.missed
	check(missed==1 and gems==1,"Count vip sale and timeout")
	g.free()
	for _t in 4:await physics_frame
	var restored=load("res://scenes/garden.tscn").instantiate()
	restored.trade_save_path=save_path
	root.add_child(restored)
	restored.set_physics_process(false)
	for _t in 4:await physics_frame
	var r=restored.market
	check(r.visitors.size()==4 and r.shops[0].lanes[0].size()==3,"Queue restored with exit separated")
	check(r.visitors[0].purchased and r.visitors[0].parcel!=null,"Parcel restored")
	check(r.visitors[1].leaving and not r.visitors[1].purchased,"Timeout restored")
	check(is_equal_approx(r.visitors[2].patience,7.55),"Rear patience preserved")
	r.world_tick(.1)
	check(r.rare_nodes[1]!=null and r.campaign.rare_hold==0.,"Flower respawns without hold")
	for i in 900:
		r.routes.index_actors(r.workers,r.visitors)
		r.clients(.05)
		if i%10==0:await physics_frame
		if r.visitors.is_empty():break
	check(r.visitors.is_empty(),"Restored guests depart")
	check(r.campaign.missed==missed+2 and r.campaign.profile.gems==gems and r.treasury.amount==before,"No repeated sales, gems or timeouts")
	r.saving=false
	DirAccess.remove_absolute(save_path)
	print("FAILED" if failed else "PASS: save while handing the parcel to a VIP, rear expiration and two waiting guests")
	quit(1 if failed else 0)
