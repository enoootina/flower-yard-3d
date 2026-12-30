extends SceneTree
# Accelerate clocks, never write completion flags or production inventories.
# Non-production guild objectives are injected via the normal event counters.
var file:="user://chapter16_%d_%d.cfg"%[OS.get_process_id(),Time.get_ticks_usec()]
var checks:=0
var bad:=0
var g
var x
var m
var c
var ui
var story
var works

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
	story=g.edition.story
	works=x.works
	ui=m.region_menu
	m.audio.set_enabled(false)
	ui.close()

func discard()->void:
	m.saving=false
	g.free()

func reopen(write:=true)->void:
	if write:
		m.save_game()
		check(not m.dirty,"save")
	discard()
	open()

func page(title:String,needle:String)->void:
	ui.show_page(title)
	for update in ui.task_readouts:update.call()
	var found:=false
	for widget in ui.body.get_children():
		if (widget is Label or widget is Button) and needle in widget.text:found=true
	check(ui.page==title and found,"page %s · %s"%[title,needle])

func opening()->void:
	check(story.chapter()==0 and c.guild.number()==1,"new farm")
	page("История",story.TITLES[5])
	page("Афиша",story.FEST[0])
	story.accept(0)
	check(story.d.active<0,"opening event lock")
	story.open(5)
	page("Заказ главы",story.CLIENTS[5])
	ui.close()
	# Prepared farm at the start of the first chapter finale.
	m.money=600000
	c.level=4
	c.sector=4
	for shop in m.shops:shop.open=true
	m.hire("gatherer")
	m.hire("porter")
	m.florist=true
	m.jam=true
	c.structures={"hive":true,"kettle":true,"perfume":true}
	c.fountain=3
	c.retail(7,5)
	for k in [3,5,7]:m.goods[k]=3
	c.on_revenue(c.challenge(c.GOALS[4]))
	for k in c.collected.size():c.record_collection(k,c.COLLECTION_TARGETS[4][k]-int(k==7))
	story.open(0)
	page("Заказ главы",story.CLIENTS[0])
	check(not story.complete(0) and c.percent()<100,"one missing sample")
	c.advance()
	check(c.guild.number()==5,"cannot skip chapter one")
	c.record_collection(7)
	var money:int=m.money
	var stock:Array=m.goods.duplicate()
	check(story.complete(0) and c.ready_to_advance(),"first commission complete")
	ui.show_page("Кампания")
	ui.advance()
	check(m.money==money+500 and m.goods==stock and c.guild.number()==6,"samples credited without taking stock")
	reopen(false)
	check(m.money==money+500 and story.complete(0),"chapter one payment persisted")
	for tier in [5,6]:
		for k in c.collected.size():c.record_collection(k,c.COLLECTION_TARGETS[tier][k])
		if tier==5:
			c.begin_rush()
			for i in 12:c.retail(i%3,1)
		else:c.submit_royal()
		c.on_revenue(c.challenge(c.GOALS[tier]))
		check(c.ready_to_advance(),"farm milestone "+str(tier+1))
		c.advance()
	check(c.free and c.guild.number()==8,"access to first enterprise")

func make_batch(n:int,interrupt:=false)->void:
	var old:int=works.stock(n)
	var before:int=m.money
	var price:int=works.input_cost(n)
	works.start(n,true,true)
	check(x.data.orders.has(n) and m.money==before-price,"input purchased once "+str(n))
	if not x.data.orders.has(n):return
	var qty:int=x.data.orders[n].amount
	works.tick(1.)
	works.collect(n,true)
	check(x.data.orders.has(n) and works.stock(n)==old,"cannot collect early "+str(n))
	if interrupt:
		var left:float=x.data.orders[n].left
		reopen()
		check(is_equal_approx(x.data.orders[n].left,left) and m.money==before-price,"production resume "+str(n))
	works.tick(40.)
	works.collect(n,true)
	works.collect(n,true)
	check(works.stock(n)==old+qty and not x.data.orders.has(n),"one batch "+str(n))

func stage(n:int)->void:
	var i:=floori((n-1)/5.)
	check(c.guild.number()==n and story.chapter()==i and story.needs_run(n),"entry "+str(n))
	check(not x.unlocked(n+1),"later enterprise locked "+str(n))
	# Two guild seals and revenue alone no longer complete a level.
	for choice in [0,2]:c.trail_event(c.guild.entry(choice),c.guild.required(choice))
	c.on_revenue(c.guild.income())
	check(c.percent()<100 and not c.ready_to_advance() and x.title(n) in story.next_hint(),"first batch gate "+str(n))
	c.advance()
	check(c.guild.number()==n and not c.guild.finished(),"no early completion "+str(n))
	x.visit(n)
	x.open_site(n)
	check(x.world.reached()==n and n in x.data.seen,"visited "+str(n))
	ui.close()
	make_batch(n,n in [8,17,29])
	check(not story.needs_run(n) and works.stock(n)>0,"first batch "+str(n))
	if n==8:
		works.sell(n,works.stock(n)-1)
		var coins:int=m.money
		story.deliver(i,n)
		check(story.sent(i,n)==1 and works.stock(n)==0 and m.money==coins,"partial commission")
		reopen(false)
		check(story.sent(i,n)==1 and m.money==coins,"partial persisted")
		make_batch(n)
	if n%5==0:
		check(not story.complete(i) and c.percent()<100 and story.CLIENTS[i] in story.next_hint(),"chapter finale still pending "+str(n))
		c.advance()
		check(c.guild.cleared()==n-1,"no early finale "+str(n))
		story.open(i)
		page("Заказ главы",story.CLIENTS[i])
	var missing:int=story.NEED[i][n]-story.sent(i,n)
	if works.stock(n)<missing:
		var part:int=works.stock(n)
		var prev:int=story.sent(i,n)
		story.deliver(i,n)
		check(story.sent(i,n)==prev+part and not story.complete(i),"multiple deliveries "+str(n))
		reopen(false)
		for batch in 4:
			if works.stock(n)>=story.NEED[i][n]-story.sent(i,n):break
			make_batch(n)
	var before:int=m.money
	var trade:int=c.guild.current("earn")
	var pay:int=story.payout(i) if n%5==0 else 0
	var old:int=works.stock(n)
	var required:int=story.NEED[i][n]-story.sent(i,n)
	story.deliver(i,n)
	story.deliver(i,n)
	check(works.stock(n)==old-required and story.sent(i,n)==story.NEED[i][n],"deposit once "+str(n))
	check(c.guild.current("earn")==trade,"chapter prize is separate from market turnover")
	check(m.money==before+pay and story.complete(i)==(n%5==0),"payout once "+str(n))
	if n%5==0:
		reopen(false)
		story.deliver(i,n)
		check(m.money==before+pay and story.complete(i),"paid after reload "+str(n))
	check(c.percent()==100,"level ready "+str(n))
	ui.show_page("Кампания")
	check(ui.next_level_button.visible,"advance action "+str(n))
	ui.advance()
	check(c.guild.cleared()==n,"level cleared "+str(n))

func agenda()->void:
	x.exit_world()
	ui.close()
	story.tick(80.)
	check(story.d.show==0,"first invitation")
	for i in 6:
		page("Афиша",story.FEST[i])
		story.accept(i)
		story.accept((i+1)%6)
		check(story.d.active==i,"one event "+str(i))
		page("Афиша",story.FEST[i])
		ui.close()
		match i:
			0:
				m.goods[3]=5
				story.wedding()
				story.end_event()
				check(story.d.saved_bouquets==5 and story.d.active==-1 and m.goods[3]==0,"partial wedding cannot be lost")
				reopen()
				story.accept(0)
				check(story.d.count==5 and story.d.active==0,"resume wedding")
				for j in 10:
					m.goods[3]=10
					story.wedding()
				check(story.d.count==100 and m.goods[3]==5,"wedding exact limit")
			1:
				story.sale(0,1,false)
				check(not story.d.won,"ordinary customer")
				story.sale(0,1,true)
			2:
				story.sale(0,36)
				story.sale(1,12)
				check(story.d.count==24 and not story.d.won,"distinct flower colors")
				story.sale(2,12)
			3:
				check(is_equal_approx(story.bonus(5),1.25) and is_equal_approx(story.bonus(0),1.),"honey premium")
				story.sale(5,15)
				story.sale(6,10)
				check(is_equal_approx(story.bonus(5),1.),"premium ends before claiming")
			4:
				check(is_equal_approx(story.traffic(),1.3),"tourism bonus")
				for guest in 45:story.sale(2,4)
				check(story.d.count==45 and is_equal_approx(story.traffic(),1.),"guest count")
			5:
				ui.show_page("Афиша")
				story.tick(25.)
				story.sale(7,1)
				check(story.d.left==120. and story.d.count==0,"competition pauses in menu")
				ui.close()
				story.tick(121.)
				check(story.d.defeat and not story.d.won,"lost competition")
				story.end_event()
				story.accept(5)
				story.tick(15.)
				for j in 20:story.sale(7,1)
				check(story.d.count==40 and not story.d.won,"double points")
				story.tick(106.)
		check(story.d.won,"event won "+str(i))
		page("Афиша","Забрать")
		if i==5:reopen()
		var money:int=m.money
		var gems:int=c.profile.gems
		story.end_event()
		story.end_event()
		check(m.money==money+story.pay(i) and c.profile.gems==gems+5+i,"event award once "+str(i))
		story.accept(i)
		check(story.d.active==-1 and i in story.d.played,"no immediate replay "+str(i))
		ui.close()
	reopen()
	check(story.d.played.size()==6 and c.guild.finished(),"all events and final persisted")
	story.tick(181.)
	check(story.d.show==1,"rotation after completion")

func legacy()->void:
	discard()
	var cfg:=ConfigFile.new()
	cfg.set_value("farm","campaign",{"free":true,"level":6,"sector":4,"guild_save":{"done":11}})
	cfg.set_value("farm","money",65000)
	cfg.set_value("farm","layout_version",2)
	cfg.set_value("farm","avenues_version",1)
	check(cfg.save(file)==OK,"legacy save")
	open()
	check(c.guild.number()==19 and story.d.through==18,"legacy boundary")
	for i in 3:check(story.complete(i),"old chapters credited "+str(i))
	check(not story.needs_run(18) and story.needs_run(19),"preserve earned stages")
	var coins:int=m.money
	for k in [16,17,18]:
		check(story.sent(3,k)==story.NEED[3][k],"legacy partial credit")
		story.deliver(3,k)
	check(m.money==coins and story.sent(3,19)==0,"no legacy duplicate reward")
	stage(19)
	stage(20)
	reopen()
	check(c.guild.number()==21 and story.d.through==18 and story.complete(3),"legacy continuation")

func run()->void:
	open()
	opening()
	for n in range(8,31):
		stage(n)
		if n%5==0:await process_frame
	check(c.guild.finished() and c.guild.state.history.size()==23,"all enterprises complete")
	for i in 6:
		check(story.complete(i),"completed order "+str(i))
		story.open(i)
		page("Заказ главы","Заказ выполнен")
	agenda()
	legacy()
	discard()
	await process_frame
	DirAccess.remove_absolute(ProjectSettings.globalize_path(file))
	print("Chapter16 checks ",checks," failures ",bad)
	print("PASS: six chapter finales, all 23 enterprises, six events, saves and legacy continuation" if not bad else "FAILED")
	quit(1 if bad else 0)
