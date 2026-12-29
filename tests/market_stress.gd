extends SceneTree

var failed:=false

func check(ok:bool,message:String)->void:
	if not ok:
		failed=true
		push_error(message)

func _initialize()->void:call_deferred("run")

func run()->void:
	seed(3333)
	var g=load("res://scenes/garden.tscn").instantiate()
	g.persist_trade=false
	root.add_child(g)
	g.set_physics_process(false)
	var m=g.market
	for _t in 4:await physics_frame
	var c=m.campaign
	for sector in 5:
		c.sector=sector
		c.level=sector+2
		m.apply_sector()
		m.refresh_pads()
		for event in 4:
			c.rare_clocks[1]=0.
			m.world_tick(.1)
			var n=m.rare_nodes[1]
			check(is_instance_valid(n),"Flower unreachable in sector %d"%sector)
			if not n:continue
			g.player.position=n.get_meta("origin")
			var gems:=int(c.profile.gems)
			m.world_tick(1.)
			g.player.position=m.DOCK
			m.world_tick(.2)
			check(c.rare_hold==0.,"Leaving cancels hold")
			g.player.position=n.get_meta("origin")
			m.world_tick(.55)
			check(c.profile.gems==gems,"Interrupted holds never carry over")
			m.world_tick(.96)
			m.world_tick(.3)
			check(c.profile.gems==gems+1 and c.rare_hold==0. and m.rare_nodes[1]==null,"One crystal for uninterrupted hold")
			check(c.rare_clocks[1]>=119.6 and c.rare_clocks[1]<=180.,"Cooldown armed")
	c.level=6
	c.fountain=3
	c.structures={"hive":true,"kettle":true,"perfume":true}
	m.refresh_facilities()
	m.apply_sector()
	for k in m.shops.size():
		m.shops[k].width=3
		if not m.shops[k].open:
			m.shops[k].open=true
			m.open_booth(k)
		else:m.mark_queue(k)
	m.spawn_clock=1000.
	for paid in [false,true]:
		for i in 144:check(m.client_spawn(true),"All 144 slots accept customers")
		if paid:
			for k in m.shops.size():
				m.shops[k].seller=true
				m.hire("seller",k)
				c.shelves[k]=true
		var before:=int(c.missed)
		var gems:=int(c.profile.gems)
		for v in m.visitors:
			v.vip=true
			v.patience=25. if paid else 1.
			v.order=1
		for i in 1500:
			m.routes.index_actors(m.workers,m.visitors)
			if paid and i%10==0:
				for k in m.shops.size():
					m.shops[k].stock=15
					m.update_stock(k)
			m.clients(.05)
			if not paid and i==25:
				for shop in m.shops:
					for lane in shop.lanes:check(lane.is_empty(),"VIP releases slot")
				check(c.missed==before+144,"Count missed once")
			if i%10==0:await physics_frame
			if m.visitors.is_empty():break
		check(m.visitors.is_empty(),"All VIPs leave the garden")
		check(c.missed==before+(0 if paid else 144),"No double counting of missed customers")
		check(c.profile.gems==gems+(144 if paid else 0),"Only completed purchases grant one crystal each")
		if not m.visitors.is_empty():break
	print("FAILED" if failed else "PASS: 20 crystal spawns in 5 sectors, 144 VIP expirations, 144 VIP sales, 24 lanes cleared")
	quit(1 if failed else 0)
