extends SceneTree
# Regression checks for reserves, expedition cargo, price migration and rewards.
var failed:=false
var save_path:="user://courtyard-rewards-%d.cfg"%OS.get_process_id()
var g
var m
var c
var d

func check(ok:bool,msg:String)->void:
	if ok:return
	failed=true
	push_error(msg)

func _initialize()->void:call_deferred("run")

func start(restore:=false)->void:
	if is_instance_valid(g):
		m.saving=false
		g.free()
	g=load("res://scenes/garden.tscn").instantiate()
	g.trade_save_path=save_path
	g.persist_trade=restore
	root.add_child(g)
	g.set_physics_process(false)
	m=g.market
	m.audio.set_enabled(false)
	c=m.campaign
	d=m.daylife
	m.spawn_clock=1000.

func persist()->void:
	m.save_path=save_path
	m.saving=true
	m.save_game()
	m.saving=false
	check(not m.dirty,"Atomic save")

func open_shop(k:int)->void:
	if m.shops[k].open:return
	m.shops[k].open=true
	m.open_booth(k)

func freight_and_cart()->void:
	start()
	c.level=2
	c.region=1
	c.sector=2
	open_shop(2)
	for jam in [false,true]:
		m.jam=jam
		m.truck_pause=0.
		m.freight_clock=.1
		m.loaded[0]=1 if jam else 0
		m.industry(.2)
		check(c.shipments==0 and m.freight_goal==[6,4,0,0,0,0,0,0],"Island starter survives timeout")
	m.truck_pause=0.
	m.loaded=m.freight_goal.duplicate()
	m.industry(.1)
	check(c.shipments==1 and m.freight_goal[3]==8,"Unlock normal island routes on success")
	m.choose_freight(false)
	m.goods[0]=16
	m.storage_tier=1
	g.player.position=m.DOCK
	for _i in 3:d.load_cart()
	m.choose_freight(true)
	check(not m.can_choose_freight() and d.state.cart.size()==12 and m.freight_goal[0]==18,"Loaded cart locks route")
	m.goods[0]=19
	d.towing=true
	d.return_cart()
	check(not d.towing and m.goods[0]==20 and d.state.cart.size()==11,"Only return what fits")
	m.goods[0]=0
	d.return_cart()
	m.choose_freight(true)
	check(d.state.cart.is_empty() and m.goods[0]==11 and m.freight_goal[3]==8,"Recover cargo and change route")

func staff_and_stock()->void:
	start()
	c.sector=4
	c.level=6
	c.structures={"perfume":true}
	m.mode=2
	open_shop(3)
	m.goods[3]=5
	var w=m.hire("porter")
	w.position=m.DOCK
	g.player.position=m.desk(3)
	for _i in 120:
		m.transfer()
		m.crew.tick(w,.2)
	check(m.goods[3]==5 and w.actions==0 and w.bag.is_empty() and m.shops[3].stock==0,"No reserve loop or automatic shelf leak")
	m.goods[3]=6
	m.transfer()
	check(m.goods[3]==5 and m.shops[3].stock==1,"Sell only genuine excess")
	c.reserve=true
	check(m.retail_stock(3)==0 and c.available(3,true)==2,"No duplicated production reserve")
	var speedy:float=m.crew.walk_rate(w)
	m.crew.rotate_skill(w)
	check(m.crew.walk_rate(w)<speedy and m.crew.delay(w,1.)==.75,"Skill affects movement and cooldown")
	m.crew.rotate_skill(w)
	w.actions=54
	m.crew.record(w)
	check(w.rest=="","Stamina allows extra work")
	var note:String=m.crew.worker_info(w)
	persist()
	start(true)
	check(note==m.crew.worker_info(m.workers[0]),"Name and skill restored")

func bottles()->void:
	start()
	c.sector=4
	c.level=6
	c.structures={"perfume":true}
	c.royal=[0,0,1]
	m.goods[3]=1
	m.goods[6]=1
	d.state.spicy=true
	m.world_tick(4.6)
	c.submit_royal()
	check(m.goods[7]==0 and d.state.special_jars==0,"Royal order consumes its own premium")
	d.state.spicy=false
	m.goods[3]=1
	m.goods[5]=1
	m.world_tick(3.1)
	check(m.goods[7]==1 and d.premium(7,1)==0,"No premium on subsequent standard perfume")
	open_shop(7)
	g.player.position=m.desk(7)
	m.transfer()
	d.state.spicy=true
	m.goods[7]=1
	d.finished(7)
	check(d.premium(7,1,"sell")==0 and d.state.special_jars==1,"Ordinary shelf cannot spend warehouse premium")
	c.deals[0]={"need":{7:1,0:1},"initial":{7:1,0:1},"gold":100,"gems":2}
	c.transact(0)
	c.transact(0)
	check(d.state.jars.get("contract",0)==1,"Escrow holds premium")
	c.expire_offer()
	check(m.goods[7]==1 and d.state.jars.get("store",0)==1,"Expired deal returns its premium")
	c.shipments=1
	open_shop(2)
	g.player.position=m.DOCK
	m.choose_freight(true)
	d.load_cart()
	check(d.state.jars.get("cart",0)==1,"Cart carries premium")
	d.unload_cart()
	m.freight_clock=.1
	m.industry(.2)
	check(d.state.special_jars==0,"Unpaid freight cannot retain a premium")
	m.goods[7]=1
	d.finished(7)
	var w=m.hire("porter")
	w.position=m.DOCK
	w.job={"verb":"take","k":7,"units":1,"at":m.DOCK,"dest":"sell"}
	m.crew.tick(w,.1)
	persist()
	start(true)
	w=m.workers[0]
	w.position=m.desk(7)
	w.job=m.crew.job("sell",7,m.desk(7))
	m.crew.tick(w,.1)
	check(d.premium(7,1,"sell")==40 and d.premium(7,1,"sell")==0,"Porter preserves one premium across reload")

func events()->void:
	for seconds in [42.,60.,82.]:
		start()
		c.level=5
		c.begin_rush()
		c.tick(seconds)
		for i in 20:c.retail(i%3,1)
		check(c.rush_bonus==(3 if seconds==42. else (2 if seconds==60. else 1)) and c.profile.gems==c.rush_bonus,"Timed rush reward once")
	c.free=true
	for n in 3:
		c.fair_clock=1.
		c.tick(2.)
		check(c.exhibition(n) and not c.event_line().is_empty(),"Rotating fairs with announcements")
		var before:int=c.profile.gems
		for j in 2:c.on_revenue(c.challenge(550))
		check(c.profile.gems==before+(6 if n==2 else 3),"Fair day prize paid only once")
	start()
	c.level=2
	c.sector=2
	c.visitor_clock=0.
	open_shop(3)
	m.client_spawn()
	var v=m.visitors[0]
	check(v.has_meta("special_guest") and v.order==2 and v.shop_id==3 and "Ботаник" in c.event_line(),"First special order")
	v.entry_step=2
	v.position=m.queue_spot(v,0)
	m.shops[3].stock=2
	g.player.position=m.desk(3)
	persist()
	start(true)
	check(m.visitors[0].has_meta("special_guest"),"Special guest restored")
	for i in 12:m.clients(.05)
	check(c.visitor_sales==1 and c.profile.gems==2 and m.earned==350,"Two bouquets at four times the day price")
	c.profile.mastered=[true,true,true]
	c.profile["train"]=[0,6,6]
	m.goods[3]=6
	d.deliver_train(m.region_menu)
	check(c.profile.gems==17 and c.profile.train_rewarded,"Train arrival prize")
	check(is_instance_valid(d.station) and d.departure_time==6. and d.delegates.get_child_count()==3,"Commemorative sign and three regional teams")
	for r in 3:
		check(d.delegates.get_child(r).get_meta("yard_region")==r and d.train.get_child(r).get_child_count()==6,"Regional models and full wagon")
	d.departure_tick(1.6)
	check(d.train.position==d.ENGINE and d.delegates.get_child(0).get_child(0).acting,"Workers cheer before the train moves")
	d.departure_tick(2.)
	check(d.train.position.x<d.ENGINE.x,"Train departs")
	# Reload midway. The reward and station persist, the animation does not.
	persist()
	start(true)
	check(not d.reward_train() and c.profile.gems==17,"No duplicate train prize after reload")
	m.region_menu.show_page("Площадь и вокзал")
	check(m.region_menu.body.get_children().any(func(node):return node is Label and "Поезд отправлен" in node.text),"Station retains the result")
	check(d.station!=null and d.train==null and d.departure_time==0.,"Reload skips the departure")
	var replay=m.region_menu.body.get_children().filter(func(node):return node is Button and "Посмотреть отправку" in node.text)
	check(replay.size()==1,"Station offers a replay")
	if not replay.is_empty():replay[0].pressed.emit()
	check(d.departure_time==6. and c.profile.gems==17,"Replay pays no reward")
	d.departure_tick(6.1)
	check(d.train==null and d.delegates==null and d.station!=null,"Station remains after the farewell")
	c.profile.calm=true
	d.replay_train(m.region_menu)
	d.tick(.2)
	check(d.departure_time==0. and d.train==null and c.profile.gems==17,"Calm mode skips motion and camera")
	c.profile.erase("train_rewarded")
	c.profile.train=[0,6,6]
	m.goods[3]=6
	d.deliver_train(m.region_menu)
	check(d.departure_time==0. and c.profile.gems==32 and d.station!=null,"Calm departure keeps the prize and plaque")

func migration()->void:
	start()
	for p in 6:
		c.prestige=p
		check(c.challenge(200)==400*(p+1) and c.next_challenge(200)==400*(p+2),"Linear prestige prices")
	var cfg:=ConfigFile.new()
	cfg.set_value("farm","campaign",{"starting_difficulty":1,"prestige":3})
	cfg.set_value("farm","deposits",{"open1":350})
	cfg.set_value("atlas","profile",{"train":[6,6,6],"mastered":[true,true,true],"gems":5})
	cfg.set_value("farm","yard_day",{"special_jars":5})
	cfg.save(save_path)
	start(true)
	check(c.profile.gems==20 and d.state.special_jars==0 and m.pads.open1.remaining==150,"Legacy train, phantom perfume and partial building")
	start(true)
	check(c.profile.gems==20 and m.pads.open1.remaining==150,"Idempotent migration")

func run()->void:
	freight_and_cart()
	staff_and_stock()
	bottles()
	events()
	migration()
	m.saving=false
	g.free()
	DirAccess.remove_absolute(save_path)
	print("FAILED" if failed else "PASS: starter boat, cargo, staff, supply, perfumes, rewards, guests, prestige and migration")
	quit(1 if failed else 0)
