extends SceneTree
# Isolated slot. Exercise owner handoff at every boundary, including manual
# collection and an unrelated order created during the trip.
var file:="user://cargo16_%d_%d.cfg"%[OS.get_process_id(),Time.get_ticks_usec()]
var checks:=0
var bad:=0
var g
var x
var f
var m
var c
var ui

func _initialize()->void:call_deferred("run")

func check(ok:bool,what:String)->void:
	checks+=1
	if not ok:
		bad+=1
		push_error(what)

func open()->void:
	g=load("res://scenes/garden.tscn").instantiate()
	g.trade_save_path=file
	root.add_child(g)
	g.set_process(false)
	g.set_physics_process(false)
	g.player.set_physics_process(false)
	x=g.expansion
	m=g.market
	c=m.campaign
	f=g.edition.cargo
	ui=m.region_menu
	m.audio.set_enabled(false)
	ui.close()

func reload_game()->void:
	m.save_game()
	check(not m.dirty,"save")
	m.saving=false
	g.free()
	open()

func step(seconds:float)->void:
	for tick in roundi(seconds*10.):
		x.works.tick(.10)
		f.tick(.10)

func fixture()->void:
	m.money=50000
	f.buy()
	check(f.d.fleet.is_empty() and m.money==50000,"fleet level gate")
	c.level=6
	c.sector=4
	c.free=true
	c.guild.state.done=23
	c.guild.remember()
	m.refresh_pads()
	m.bought(m.pads.open2)
	m.apply_sector()
	for n in range(8,31):x.data.seen.append(n)
	check(x.unlocked(30),"unlock fixture")
	ui.show_page("Автопарк")
	f.buy()
	var before:int=m.money
	f.assign(0,8,false,0,true)
	check(not f.d.fleet[0].on,"need driver")
	f.hire(0)
	f.hire(0)
	check(m.money==before-f.HIRE,"hire once")
	f.edit(0,9)
	check(ui.page=="Автомаршруты","routes screen")
	f.choose(-1)
	f.choose(8)
	for update in ui.task_readouts:update.call()
	f.assign(0,8,false,2,false)
	check(ui.page=="Автопарк","confirm route")
	ui.close()

func production()->void:
	m.goods[0]=3
	step(.4)
	check(f.d.fleet[0].phase==f.DEPOT and m.goods[0]==3,"reserve before loading")
	m.goods[0]=5
	step(.4)
	check(f.d.fleet[0].phase==f.ROAD and m.goods[0]==3,"load whole batches")
	check(f.views[0].visible and f.views[0].porter.visible,"visible farm pickup")
	var time:float=f.d.fleet[0].left
	reload_game()
	check(absf(f.d.fleet[0].left-time)<.001 and m.goods[0]==3,"resume trip")
	x.visit(8)
	step(9.9)
	check(f.views[0].visible and f.views[0].porter.visible,"district unloading")
	step(1.2)
	check(m.goods[0]==3 and x.data.orders.get(8,{}).get("carrier",-1)==0,"single withdrawal")
	reload_game()
	step(10.)
	check(x.works.stock(8)==4 and x.data.orders.is_empty() and f.d.fleet[0].trips==1,"auto collect once")
	step(14.)
	check(x.works.stock(8)==4 and m.goods[0]==3 and not f.d.fleet[0].on,"one shot stops")

func manual_override()->void:
	f.assign(0,9,false,3,true)
	x.visit(8)
	step(.3)
	var start:Vector3=f.views[0].position
	step(5.)
	check(f.views[0].position.x<start.x and not f.views[0].porter.visible,"drive towards processor")
	f.watch(0)
	check(x.world.active and not x.world.riding,"watch safely")
	f.toggle(0)
	f.assign(0,10,false,0,true)
	check(f.d.fleet[0].n==9,"cannot reroute cargo in flight")
	x.works.start(9,true,true)
	step(6.6)
	check(f.d.fleet[0].phase==f.ARRIVED and not x.data.orders[9].has("carrier"),"respect manual job")
	step(11.)
	check(x.data.orders[9].left==0 and x.works.stock(9)==0,"never collect manual job")
	x.works.collect(9,true)
	step(.3)
	check(x.data.orders[9].carrier==0 and x.works.stock(8)==3,"begin after freeing order")
	x.works.tick(12.)
	x.works.collect(9,true)
	x.works.start(9,true,true)
	step(.5)
	check(not x.data.orders[9].has("carrier") and x.works.stock(9)==6,"manual pickup takes precedence")
	check(f.d.fleet[0].trips==2 and not f.d.fleet[0].on,"stop after current delivery")
	x.data.orders.clear()

func wholesale()->void:
	f.buy()
	f.hire(1)
	f.upgrade(1)
	f.upgrade(1)
	var before:int=m.money
	f.upgrade(1)
	check(f.capacity(f.d.fleet[1])==9 and m.money==before,"capacity cap")
	f.assign(1,9,true,2,true)
	step(.5)
	check(x.works.stock(9)==2 and f.d.fleet[1].load==4,"sale reserve")
	reload_game()
	before=m.money
	var rate:int=x.works.rate(9)
	step(17.)
	check(m.money==before+4*rate and f.d.fleet[1].trips==1 and f.d.fleet[1].earned==4*rate,"payout exactly once")
	x.data.stock[9]+=3
	step(.3)
	check(x.works.stock(9)==2 and f.d.fleet[1].load==3,"recurring shipment")
	f.toggle(1)
	step(8.)
	check(m.money==before+7*rate and not f.d.fleet[1].on,"second sale")
	f.buy()
	f.hire(2)
	f.buy()
	check(f.d.fleet.size()==3,"bounded fleet")
	f.assign(2,30,false,4,true)
	step(.4)
	check(f.d.fleet[2].phase==f.DEPOT and f.status(2).contains(x.works.label(28)),"wait on final recipe")

func competition()->void:
	x.data.stock[8]=10
	x.works.start(9,true,true)
	f.assign(0,9,false,2,false)
	f.assign(1,8,true,2,false)
	step(.3)
	check(f.d.fleet[0].phase==f.ROAD and f.d.fleet[1].phase==f.DEPOT,"shared loading bay")
	check(x.works.stock(8)==7,"no double withdrawal from shared supplier")
	step(11.)
	check(f.d.fleet[0].phase==f.ARRIVED and f.d.fleet[1].load==5,"next truck respects reserve")
	f.return_load(0)
	f.return_load(0)
	check(x.works.stock(8)==5 and f.d.fleet[0].phase==f.DEPOT and not f.d.fleet[0].on,"return blocked shipment exactly once")
	x.works.collect(9,true)
	step(8.)
	x.data.stock[8]=2
	x.data.stock[9]=0
	x.data.stock[10]=0
	f.assign(0,9,false,0,false)
	f.assign(1,10,false,0,false)
	step(78.)
	check(x.works.stock(8)==0 and x.works.stock(9)==3 and x.works.stock(10)==18,"chained production and multiple batches")
	check(not f.d.fleet[0].on and not f.d.fleet[1].on and x.data.orders.is_empty(),"idle after chain")

func car()->void:
	check(f.box_value()==10,"starter payout")
	f.personal(1)
	f.tune()
	var money:int=m.money
	f.personal(1)
	check(m.money==money and f.box_value()==18,"select owned car")
	reload_game()
	check(f.box_value()==18,"persistent tuning")
	ui.show_page("Личный транспорт")
	x.visit(8)
	x.visit(10,true)
	check(x.world.riding and x.world.car.get_child(0).mesh==f.Fleet.part("haul",4),"personal vehicle skin")
	x.world.boxes=2
	money=m.money
	x.world.finish_ride(true)
	check(m.money==money+36,"personal bonus")
	x.exit_world()

func cart()->void:
	m.campaign.sector=4
	m.shops[2].open=true
	m.truck_pause=0.
	m.loaded.fill(0)
	m.freight_goal=[1,4,0,0,0,0,0,0]
	m.goods=[4,6,0,0,0,0,0,0]
	var day=m.daylife
	day.ensure_cart()
	g.player.position=m.DOCK
	day.towing=true
	day.state.cart=[0,0,0]
	day.load_cart(true)
	check(day.state.cart==[0,1,1,1,1] and m.goods[0]==6 and m.goods[1]==2,"sort surplus and pick full crate")
	check(day.cart_action().contains(day.cart_target()) and day.cart_match()==5,"destination and capacity")
	m.freight_goal.fill(0)
	m.goods[1]=m.LIMIT[m.storage_tier]
	day.load_cart(true)
	check(day.state.cart==[1,1,1,1] and day.cart_target()=="Склад" and day.towing,"full warehouse blocks return")
	ui.show_page("Моя тележка")
	for update in ui.task_readouts:update.call()
	f.toggle_cart()
	check(not f.d.smart,"sorting toggle")
	ui.close()

func run()->void:
	open()
	fixture()
	production()
	manual_override()
	wholesale()
	competition()
	car()
	cart()
	m.saving=false
	g.free()
	await process_frame
	DirAccess.remove_absolute(ProjectSettings.globalize_path(file))
	print("Cargo16 checks ",checks," failures ",bad)
	print("PASS: automatic supply, wholesale, rerouting, saves, truck visuals, personal upgrades and smart cart" if not bad else "FAILED")
	quit(1 if bad else 0)
