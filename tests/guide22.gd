extends "res://tests/chapter16.gd"
# Exercise the read-only guide, including stale touch and save transitions.
func clear_scene()->void:
	discard()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(file))

func basket()->void:
	open()
	m.goods[1]=10
	for i in 15:g.player.collect(1,m.DOCK)
	c.profile.stats[0]=g.estate.data.begin[0]+20
	reopen()
	var plan=g.first17.plan
	plan.update()
	check(plan.page=="Календарь","Full basket suggests available daily prize")
	g.first17.go()
	g.estate.claim_daily(0)
	ui.close()
	plan.update()
	check(plan.pad=="open1" and m.money==60,"Affordable stall replaces blocked order")
	m.money=0
	g.first17.go()
	check(ui.page=="Запасы" and plan.exchange_kind()==1,"No prize left, show exchange")
	var action=ui.body.get_children().filter(func(node):return node is Button and node.text.begins_with("Обменять"))
	check(action.size()==1,"Visible exchange")
	if action.size():action[0].pressed.emit()
	check(g.player.count_kind(0)==2 and g.player.count_kind(1)==13 and m.money==0,"Even trade only")
	reopen(false)
	g.first17.plan.update()
	check(g.first17.plan.here==m.desk(0) and g.player.count_kind(0)==2,"First sale available after reload")
	# A previous sale can still leave the wallet short of the second stall.
	c.sold[0]=2
	m.money=42
	for i in 2:
		g.player.unload(0,g.player.position)
		g.player.collect(1,g.player.position)
	g.first17.plan.update()
	check(g.first17.plan.kind=="exchange","Repeat exchange after first sale")
	clear_scene()
	open()
	g.player.position=m.DOCK
	m.goods[1]=10
	for i in 5:g.player.collect(1,m.DOCK)
	for i in 10:m.daylife.withdraw(1)
	g.first17.plan.update()
	check(g.first17.plan.kind=="return","Manual withdrawal lock detected")
	g.first17.go()
	m.transfer()
	check(m.goods[1]==1 and not m.daylife.depot_lock,"Return without leaving dock")
	clear_scene()

func trade()->void:
	open()
	c.level=2
	c.sector=2
	m.apply_sector()
	m.refresh_pads()
	for key in ["open1","open2","mill","open3"]:m.bought(m.pads[key])
	m.storage_tier=1
	m.goods[0]=16
	x.economy.start_contract(0,2)
	x.economy.send(0,2)
	var money:int=m.money
	x.economy.cancel()
	reopen()
	x.economy.start_contract(0,2)
	x.economy.send(0,2)
	check(m.goods[0]==8 and m.money==money,"Cancel does not skip buyer's waiting period")
	x.economy.tick(45.)
	x.economy.send(0,2)
	check(m.goods[0]==0 and m.money>money,"Buyer is ready after 45 seconds")
	for i in 4:
		m.goods[0]=8
		x.economy.tick(45.)
		x.economy.send(0,2)
	check(x.economy.data.contract.is_empty(),"Contract completed")
	reopen()
	m.goods[0]=8
	x.economy.start_contract(0,2)
	x.economy.send(0,2)
	check(m.goods[0]==8,"Completed buyer waits before a new contract")
	x.economy.tick(45.)
	x.economy.send(0,2)
	check(m.goods[0]==0,"New contract ships after cooldown")
	m.goods[0]=2
	c.policies[0]=1
	var worker=m.hire("porter")
	worker.position=m.DOCK
	m.crew.tick(worker,1./60)
	check(worker.bag.size()==2,"Pickup for production")
	reopen()
	worker=m.workers[-1]
	check(m.crew.porter(worker).get("verb")=="mill","Reserved delivery stays assigned on reload")
	m.inputs[0]=2
	check(m.crew.porter(worker).get("verb")=="store","Overflow returns to store")
	clear_scene()

func district()->void:
	open()
	opening()
	x.visit(8)
	x.open_site(8)
	works.start(8,true,true)
	works.tick(10.)
	ui.show_page("Кампания")
	for update in ui.task_readouts:update.call()
	var button=ui.body.get_node("DistrictAction")
	button.button_down.emit()
	works.collect(8,true)
	button.pressed.emit()
	check(ui.page=="Кампания" and g.valley.zone<0,"Stale tap cannot change the destination")
	ui.close()
	x.exit_world()
	for key in ["fruit","cabin"]:
		c.guild.go(key)
		var o=g.valley.outlands
		var point:Vector3=g.valley.target
		var id:String=o.nearby(point)
		g.player.position=g.valley.ORIGIN+point
		if key=="fruit":o.pick(id.trim_prefix("tree").to_int())
		else:
			g.valley.data.fish=2
			o.rent(id.trim_prefix("cabin").to_int())
		c.guild.go(key)
		check(g.valley.target!=point,"Prefer another available target for "+key)
		var waits:Array=o.d.trees if key=="fruit" else o.d.rent
		waits.fill(12.)
		waits[1]=3.
		c.guild.go(key)
		var soon:String="tree1" if key=="fruit" else "cabin1"
		check(g.valley.target==o.points[soon] and "3 с" in g.valley.e.notice,"Shortest wait shown for "+key)
	g.valley.leave()
	m.goods[3]=0
	c.active=1
	c.deals[1].need={3:12,0:7}
	c.reserve_order=true
	g.fair.reserve(0,true)
	m.goods[3]=10
	g.fair.pack()
	check(c.contract_stock(3)==10 and c.free_for_fair(3)==0 and c.available(3,true)==0,"Timed order receives reserved stock first")
	check(c.stock_note(3)=="Заказ 10 · Праздник 0","Stock screen explains the order priority")
	c.transact(1)
	check(m.goods[3]==0 and c.deals[1].need[3]==2,"Full store allows partial order")
	clear_scene()

func run()->void:
	basket()
	trade()
	district()
	await process_frame
	print("Guide22 checks ",checks," failures ",bad)
	print("FAILED" if bad else "PASS: basket recovery, one-tap return, reservations, stale goal and contract timer")
	quit(1 if bad else 0)
