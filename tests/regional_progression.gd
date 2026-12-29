extends SceneTree
# Campaign integration checks. Inject earnings, resources and retail events, then
# exercise real pad payment, contracts, ship/freight, level gates and disk saves.
var failed:=false
var region:=0
var path:=""
var garden
var m
var c

func check(ok:bool,what:String)->void:
	if not ok:
		failed=true
		push_error("Region %d · %s"%[region,what])

func _initialize()->void:call_deferred("run")

func start()->void:
	if is_instance_valid(garden):garden.free()
	garden=load("res://scenes/garden.tscn").instantiate()
	garden.trade_save_path=path
	root.add_child(garden)
	garden.set_physics_process(false)
	m=garden.market
	c=m.campaign
	check(c.region==region and m.TYPES==c.GOODS[region],"Correct regional save and goods")

func purchase(id:String)->void:
	check(m.pads.has(id),"Missing pad "+id)
	if not m.pads.has(id):return
	var pad=m.pads[id]
	var before:int=m.money
	var cost:int=pad.remaining
	garden.player.position=m.DOCK
	pad.tick(.05,garden.player,m)
	garden.player.position=pad.position
	pad.tick(3.,garden.player,m)
	check(m.money==before-cost,"Wrong amount for "+id)

func royal_contract()->void:
	c.royal_priority=true
	c.deals[0]={"need":{5:3},"initial":{5:3},"gold":100,"gems":2}
	c.transact(0)
	m.goods[3]=3
	m.goods[5]=3
	m.goods[7]=1
	m.world_tick(3.1)
	check(m.goods[3]==3 and m.goods[5]==3 and not c.perfume_reserved,"Royal stock protected from perfume")
	var ui=m.region_menu
	ui.show_page("Заказы 📜")
	ui.refresh()
	var current=ui.body.get_children().filter(func(b):return b is Button and "Активный" in b.text)
	check(current.size()==1 and current.front().disabled and "Ждём товар" in current.front().text,"Royal stock cannot be offered in contract UI")
	c.transact(0)
	check(m.goods[5]==3 and c.deals[0].need[5]==3,"Contract cannot consume royal stock")
	m.goods[5]+=1
	ui.refresh()
	check(current.size()==1 and not current.front().disabled and "%s × 1"%m.TYPES[5] in current.front().text,"Only unreserved excess appears in contract UI")
	c.transact(0)
	check(m.goods[5]==3 and c.deals[0].need[5]==2,"Contract consumes excess only")
	ui.close()
	c.submit_royal()
	check(c.royal==[0,0,1],"Partial royal order")
	start()
	check(c.royal==[0,0,1] and c.royal_priority and c.deals[0].need[5]==2 and c.active==0,"Royal order and contract restored")
	m.goods[7]=1
	c.submit_royal()
	check(c.royal==[0,0,0],"Royal order complete")
	for i in 3:
		var need:Array=c.festival_need().duplicate()
		for j in 3:m.goods[c.ROYAL_SKUS[j]]=need[j]
		var before:int=m.earned
		c.ship_festival()
		check(m.earned>before and c.festival_orders==i+1,"Festival shipment counts once")
		var paid:int=m.earned
		c.ship_festival()
		check(m.earned==paid and c.festival_orders==i+1,"No duplicate payment")
	start()
	check(c.festival_orders==3 and c.festival_need()==c.FESTIVAL_BATCHES[0],"Festival rotation persisted")

func run()->void:
	for region_index in 3:
		region=region_index
		path="user://progress-%d-%d.cfg"%[OS.get_process_id(),region]
		var cfg:=ConfigFile.new()
		cfg.set_value("atlas","region",region)
		cfg.set_value("atlas","profile",{"unlocked":[true,true,true]})
		check(cfg.save(path)==OK,"Created fixture")
		start()
		m.money=500000
		for i in 7:
			check(c.level==i and not c.free and c.collected.all(func(n):return n==0),"Fresh level %d"%(i+1))
			match i:
				0:purchase("open1")
				1:
					purchase("open2")
					purchase("mill")
					purchase("open3")
					m.hire("gatherer")
					c.retail(3,3)
				2:
					purchase("jam")
					purchase("open4")
					m.truck_pause=0.
					m.loaded=m.freight_goal.duplicate()
					m.industry(.05)
					check(c.shipments==1,"First delivery")
				3:
					purchase("hive")
					purchase("kettle")
					purchase("open5")
					c.retail(5,3)
				4:
					purchase("open6")
					purchase("perfume")
					purchase("open7")
					m.hire("porter")
					c.retail(7,5)
				5:
					c.begin_rush()
					for j in 12:c.retail(j%2,1)
					check(not c.rush_won,"Two shops cannot win")
					c.tick(91.)
					c.begin_rush()
					for j in 12:c.retail(j%3,1)
					check(c.rush_won,"Rush retry")
				6:
					for n in 3:purchase("fountain")
					royal_contract()
			if i<4:
				m.refresh_pads()
				purchase("gate")
				check(c.sector==i+1,"Expansion %d"%(i+1))
			for k in c.collected.size():c.record_collection(k,c.COLLECTION_TARGETS[i][k])
			c.on_revenue(c.challenge(c.GOALS[i])-m.earned-1)
			check(c.percent()<100,"One coin short")
			c.on_revenue(1)
			check(c.percent()==100,"Complete level %d"%(i+1))
			var gems:int=c.profile.gems
			c.advance()
			start()
			check(c.profile.gems==gems+5 and m.earned==0 and c.stage_history.size()==i+1,"Restored completion %d"%(i+1))
			print("Region ",region," · ",i+1,"/7 · ",c.NAMES[i])
		check(c.free and c.profile.mastered[region] and c.festival_orders==3,"Mastery and post-game")
		garden.free()
		DirAccess.remove_absolute(path)
	print("FAILED" if failed else "PASS: all 21 regional stages, reservations, festival and disk saves")
	quit(1 if failed else 0)
