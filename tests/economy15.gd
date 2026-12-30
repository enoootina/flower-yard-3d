extends SceneTree
# Isolated full-profile test. The seed contains neither an expansion block nor
# network keys so initialisation also exercises a pre-0.15 save.
var bad:=0
var checks:=0
var taps:=0
var g
var e
var c
var m
var ui
var file:="user://economy15-%d-%d.cfg"%[OS.get_process_id(),Time.get_ticks_usec()]
func _initialize():call_deferred("run")
func check(b:bool,label:String)->void:
	checks+=1
	if not b:
		bad+=1
		if bad<15:push_error(label)
func spawn()->void:
	g=load("res://scenes/garden.tscn").instantiate()
	g.trade_save_path=file
	root.add_child(g)
	g.set_process(false)
	g.set_physics_process(false)
	g.player.set_physics_process(false)
	m=g.market
	m.audio.set_enabled(false)
	c=m.campaign
	e=g.expansion.economy
	ui=m.region_menu
	if ui.modal.visible:ui.close()
func reload_scene()->void:
	m.save_game()
	m.saving=false
	g.free()
	spawn()
func settle()->void:
	for i in 5:await process_frame
func label_button(parent:Node,caption:String)->Button:
	for b in parent.get_children():
		if b is Button and b.text.begins_with(caption):return b
		var nested:=label_button(b,caption)
		if nested:return nested
	return null
func tap(caption:String)->void:
	var b:=label_button(ui.body,caption)
	check(b!=null,"Missing "+caption+" on "+ui.page)
	if b==null:return
	ui.scroll.ensure_control_visible(b)
	await settle()
	var pt:Vector2=root.get_final_transform()*b.get_global_rect().get_center()
	taps+=1
	for pressed in [true,false]:
		var ev:=InputEventScreenTouch.new()
		ev.position=pt
		ev.pressed=pressed
		Input.parse_input_event(ev)
		Input.flush_buffered_events()
		await process_frame
	await settle()
func view(label:String)->void:
	ui.show_page(label)
	await settle()
	check(ui.page==label and ui.body.get_child_count()>0,"route "+label)
	check(root.get_visible_rect().encloses(ui.modal.get_global_rect()),"outside frame "+str(root.size))
	check(ui.body.size.x<=ui.scroll.size.x+1.,"width "+label+" "+str(ui.body.size)+" / "+str(ui.scroll.size))
func run()->void:
	var cfg:=ConfigFile.new()
	cfg.set_value("farm","money",300000)
	cfg.set_value("farm","layout_version",2)
	cfg.set_value("farm","avenues_version",1)
	cfg.set_value("farm","receipt_version",1)
	cfg.set_value("atlas","profile",{"gems":42,"unlocked":[true,true,true]})
	check(cfg.save(file)==OK,"fixture")
	spawn()
	check(m.money==300000 and e.ready and e.data.record.inflow==0,"wallet imported")
	check(e.price(0,20)==20 and e.wait_scale(0)==1.,"tutorial unchanged")
	e.change_policy(0,3)
	e.move_bank(100)
	e.start_contract(0,1)
	e.start_contest()
	e.buy(0,32)
	check(e.bank.fund==0 and e.data.contract.is_empty() and not e.running() and e.group.land[0]==0,"gates")
	c.level=2
	for shop in m.shops:shop.open=true
	e.change_policy(0,0)
	var fast:int=e.demand(0)
	check(e.price(0,20)==16,"discount")
	e.change_policy(0,3)
	check(e.price(0,20)==28 and e.demand(0)<fast,"price and demand")
	fast=e.demand(0)
	c.day=61.
	check(fast!=e.demand(0),"intraday demand changed")
	var mood:int=e.rating(0)
	e.sale(0,28)
	check(e.rating(0)>mood,"sale rating")
	e.miss(0)
	check(e.rating(0)<mood,"miss rating")
	check(e.choose([Vector2i(1,0),Vector2i(2,1)],Vector2i(0,0)).x!=0,"eligible lanes only")
	var before:int=m.money
	e.move_bank(5000)
	e.move_bank(200000)
	e.move_bank(-5001)
	check(e.bank.fund==5000 and m.money==before-5000,"deposit bounds")
	for i in 60:e.tick(1.)
	reload_scene()
	for i in 60:e.tick(1.)
	e.move_bank(-5000)
	e.close_day(1)
	m.daylife.state.days=1
	check(m.money==before and e.bank.fund==50 and e.bank.earned==50 and e.data.reports[0].inflow==0 and e.data.reports[0].expense==0,"120 s deposit, principal excluded from profit")
	e.close_day(1)
	check(e.bank.fund==50,"interest credited once")
	check(e.policy(0)==3,"price restored")
	e.start_contract(0,1)
	m.goods[0]=8
	c.policies[0]=1
	e.send(0,1)
	check(m.goods[0]==8 and e.data.contract.done==0,"protected input")
	c.policies.clear()
	m.goods[0]=10
	var worth:int=e.quote(0,1)
	var gems:int=c.profile.gems
	var earned:int=m.earned
	e.send(0,1)
	e.send(0,1)
	check(m.goods[0]==3 and m.money==before+worth and e.data.contract.done==1,"one shipment")
	reload_scene()
	m.goods[0]=10
	e.tick(44.)
	e.send(0,1)
	check(m.goods[0]==10,"cooldown persists")
	e.tick(1.)
	e.send(0,1)
	m.goods[0]=10
	e.tick(45.)
	e.send(0,1)
	e.send(0,1)
	check(e.data.contract.is_empty() and c.profile.gems==gems+1 and m.earned==earned+worth*4 and m.money==before+worth*4,"three shipments and completion premium")
	m.goods[7]=5
	m.daylife.state.jars={"store":3}
	m.daylife.state.special_jars=3
	before=m.money
	e.send(7,0)
	e.send(7,0)
	check(m.money==before+e.quote(7,0)+120 and m.goods[7]==2 and m.daylife.state.special_jars==0,"premium counted once")
	e.tick(26.)
	e.start_contract(3,2)
	e.cancel()
	check(e.data.contract.is_empty(),"cancel without loss")
	c.level=6
	c.free=true
	c.profile.mastered[0]=true
	m.hire("porter")
	check(e.salary_pct()>0,"salary active")
	before=m.money
	e.sale(0,10000)
	var base:int=e.salary_pct()
	var accrued:int=e.data.record.bills
	e.toggle_payroll()
	e.sale(0,10000)
	check(e.salary_pct()==0 and e.data.record.bills==accrued,"city payroll keeps prior accruals")
	e.toggle_bonus()
	check(e.salary_pct()==6,"city covers base, farm covers bonus")
	e.toggle_bonus()
	e.toggle_payroll()
	check(e.salary_pct()==base,"restore farm payroll")
	e.toggle_bonus()
	e.sale(0,10000)
	e.close_day(2)
	m.daylife.state.days=2
	check(e.data.reports[0].salary==(base*2+6)*100 and before-m.money==e.data.reports[0].salary,"prospective bonuses")
	m.change_money(400-m.money)
	e.sale(0,5000)
	e.close_day(3)
	m.daylife.state.days=3
	check(m.money==400 and e.data.reports[0].aid>0,"cash protection")
	m.change_money(450000)
	c.profile.guild_best[0]=30
	check(e.unlocked(),"postgame")
	e.buy(1,33)
	check(e.group.stores[1]==0,"land required")
	for i in 3:
		for n in 3:
			e.buy(i,32)
			e.buy(i,33)
		before=m.money
		e.buy(i,32)
		e.buy(i,33)
		check(m.money==before and e.group.land[i]==3 and e.group.stores[i]==3,"land and store cap "+str(i))
	e.tick(60.)
	check(e.group.cash[0]>0 and e.group.cash[1]==0,"unmanaged parked regions paused")
	e.buy(1,35)
	e.buy(2,35)
	var income:int=e.dividend(1)
	e.tick(61.)
	check(e.group.cash[1]==income and e.group.cash[2]>0,"remote income")
	for i in 5:e.buy(0,31)
	before=m.money
	e.buy(0,31)
	check(m.money==before and e.group.house==5 and e.dividend(1)>income,"manor and cap")
	reload_scene()
	before=m.money
	e.collect(1)
	e.collect(1)
	check(m.money==before+income and e.group.cash[1]==0,"network persistence, no duplicate")
	for i in 18:e.tick(60.)
	check(e.group.cash[2]==e.capacity(2),"safe capacity")
	var ledger={"inflow":12,"dividend":0}
	var parked:={"money":750,"expansion15":{"economy":{"record":ledger}},"goods":[2,0,1,1,0,0,0,0]}
	c.slots[1]=parked
	before=m.money
	var waiting:int=e.group.cash[1]
	e.automatic(1)
	check(e.group.cash[1]==0 and e.balance(1)==750+waiting and m.money==before,"manager remote remit")
	e.tick(60.)
	reload_scene()
	check(e.balance(1)==750+waiting+e.dividend(1) and e.group.cash[1]==0 and m.money==before,"automatic local revenue persists")
	check(c.slots[1].expansion15.economy.record.dividend==waiting+e.dividend(1) and c.slots[1].goods==[2,0,1,1,0,0,0,0],"parked farm ledger and stock")
	e.automatic(1)
	e.start_contest()
	for i in 175:e.sale(i%8,15)
	e.tick(48.)
	reload_scene()
	check(e.running() and e.group.contest.agents[2].points>0 and e.group.contest.score>=175,"contest saved")
	e.tick(72.)
	check(not e.running() and e.group.contest.rank==1 and e.group.won==1,"won cup")
	gems=c.profile.gems
	before=m.money
	e.claim_contest()
	e.claim_contest()
	check(c.profile.gems==gems+8 and m.money==before+1800,"one prize")
	e.start_contest()
	e.tick(120.)
	e.claim_contest()
	check(e.group.contest.paid and m.money==before+1800,"zero score")
	e.start_contest()
	for size in [Vector2i(432,768),Vector2i(390,850),Vector2i(608,648),Vector2i(898,392)]:
		root.size=size
		await settle()
		for name in e.open_pages:await view(name)
		for id in range(31,35):
			g.expansion.choice=id
			await view("Предприятие")
		ui.close()
	root.size=Vector2i(432,768)
	await view("Экономика")
	await tap("Цены и спрос")
	await tap("База")
	check(e.policy(0)==1,"touch policy")
	await view("Банк")
	var principal:int=e.bank.fund
	await tap("+1000")
	check(e.bank.fund==principal+1000,"touch deposit")
	await tap("−1000")
	check(e.bank.fund==principal,"touch withdrawal")
	await view("Оптовики")
	await tap("Семейный отель")
	check(not e.data.contract.is_empty(),"touch sign")
	await tap("Отменить")
	check(e.data.contract.is_empty(),"touch cancel")
	ui.close()
	m.saving=false
	g.free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(file))
	print("Economy checks ",checks," taps ",taps," failures ",bad)
	if bad==0:print("PASS: dynamic shops, protected wholesale, payroll, bank, daily reports, regional shops, managers, manor, competitive cup, touch and persistence")
	quit(1 if bad else 0)
