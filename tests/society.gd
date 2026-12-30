extends SceneTree
# Run with Godot --headless --script res://tests/society.gd
var file:="user://society-%d-%d.cfg"%[OS.get_process_id(),Time.get_ticks_usec()]
var g
var m
var c
var ui
var v
var s
var r
var n
var j
var checks:=0
var failures:=0
func _initialize()->void:call_deferred("run")
func check(ok:bool,what:String)->void:
	checks+=1
	if not ok:
		failures+=1
		push_error(what)
func make()->void:
	g=load("res://scenes/garden.tscn").instantiate()
	g.trade_save_path=file
	root.add_child(g)
	g.set_physics_process(false)
	g.set_process(false)
	g.player.set_physics_process(false)
	m=g.market
	m.audio.set_enabled(false)
	c=m.campaign
	ui=m.region_menu
	v=g.valley
	s=v.shift
	r=v.ranch
	n=r.nursery
	j=v.village
func reload()->void:
	m.save_game()
	check(not m.dirty,"save")
	m.saving=false
	g.free()
	make()
func step(t:int)->void:
	for tick in t*10:v.passive(.1)
func test_sales()->void:
	check(not s.state.active and not s.state.route,"default pause")
	var w=m.hire("seller",0)
	m.shops[0].seller=true
	m.goods[0]=6
	m.client_spawn(true)
	var guest=m.visitors[0]
	var ago:float=guest.patience
	var home:Vector3=g.player.position
	v.start(0)
	var pos:Vector3=g.player.position
	step(7)
	check(m.goods[0]==6 and not s.state.sales,"existing stock untouched")
	ui.show_page("Смена на ферме")
	s.toggle("active")
	step(7)
	check(not s.state.sales and s.state.active,"pause in menu")
	ui.close()
	var day:float=c.day
	var freight:float=m.freight_clock
	c.rush_left=42.
	c.fair_left=31.
	c.rush_sales=4
	c.fair_income=8
	step(6)
	check(s.state.sales==1 and m.goods[0]==5 and w.actions==1,"one unit sold")
	check(m.earned==s.state.coins and c.income==m.earned and m.treasury.amount==m.earned,"receipts")
	check(g.player.position==pos and guest.patience==ago and c.day==day and m.freight_clock==freight,"no timeouts")
	check(c.rush_sales==4 and c.fair_income==8 and c.rush_left==42. and c.fair_left==31.,"no rush points")
	m.goods[0]=2
	c.policies[0]=1
	var orders:=0
	for client in m.visitors:orders+=client.order
	m.shops[0].stock=orders
	step(6)
	check(m.goods[0]==2 and m.shops[0].stock==orders and s.state.sales==1,"protected orders")
	m.shops[0].stock+=1
	step(6)
	check(m.goods[0]==2 and m.shops[0].stock==orders and s.state.sales==2,"surplus shelf stock only")
	c.policies.clear()
	m.daylife.state.collect_till=true
	m.goods[0]=6
	step(10)
	check(m.money==30+s.state.coins and m.treasury.amount==0,"automatic till")
	v.leave()
	check(g.player.position==home,"return after work")
	g.estate.enter()
	step(6)
	check(s.state.sales==4 and m.goods[0]==4,"estate sales")
	g.estate.leave()
	g.voyage.enter(0)
	step(6)
	check(s.state.sales==5 and m.goods[0]==3,"voyage sales")
	g.voyage.leave()
	w.rest="sleep"
	v.start(0)
	step(6)
	check(s.state.sales==5 and m.goods[0]==3,"rest respected")
	v.leave()
	c.rush_left=0.
	c.fair_left=0.
	m.daylife.state.collect_till=false
	reload()
	check(s.state.active and s.state.sales==5 and m.goods[0]==3 and m.workers[0].rest=="sleep","persisted shift")
func test_processing()->void:
	v.start(1)
	m.goods=[4,4,6,0,0,0,0,0]
	m.florist=true
	m.jam=true
	c.hired_artisans={"mill":true,"jam":true}
	step(9)
	check(m.goods==[0,0,0,2,2,0,0,0],"distant production "+str(m.goods))
	c.structures={"hive":true,"kettle":true,"perfume":true}
	c.comb=1
	m.goods[0]=1
	step(8)
	check(m.goods==[0,0,0,1,2,0,0,1] and c.comb==1,"hive, honey and perfume "+str(m.goods))
	v.leave()
	m.florist=false
	m.jam=false
	c.hired_artisans={}
	c.structures.clear()
	c.comb=0
	m.goods.fill(0)
func plot(i:int)->void:
	r.guide(i)
	g.player.position=v.ORIGIN+v.target
	v.tick(.17)
	check(r.nearest(v.local())==i,"reached plot "+str(i))
func test_courier()->void:
	ui.show_page("Смена на ферме")
	s.toggle("active")
	s.toggle("route")
	ui.close()
	m.goods[0]=6
	c.policies[0]=1
	plot(0)
	r.interact(0)
	r.interact(0)
	step(6)
	check(m.goods[0]==4 and s.bin_count(15)==2 and r.stock(15)==4,"reserve + free floor")
	step(6)
	check(s.bin_count(15)==2 and s.state.units==4 and r.stock(0)==2,"one cared batch picked")
	step(12)
	check(s.state.units==4 and r.data.timers[0]<0. and r.data.made[0]==1,"no duplicate")
	v.leave()
	c.policies.clear()
	m.goods[1]=5
	step(6)
	check(m.goods[1]==3 and s.bin_count(16)==2,"farm to valley")
	reload()
	check(s.bin_count(16)==2 and s.bin_count(15)==2 and s.state.route,"persisted ingredients")
	plot(10)
	r.interact(10)
	check(s.bin_count(16)==1 and s.bin_count(15)==0 and m.goods.slice(0,2)==[4,3],"consume transferred stock first")
	step(6)
	check(r.stock(10)==1 and s.bin_count(15)==2 and m.goods[0]==2,"tea and delivery")
	ui.show_page("Смена на ферме")
	s.return_stock()
	check(s.bin_count(15)==2,"cannot return automatically while active")
	s.toggle("route")
	m.goods[0]=9
	s.return_stock()
	check(s.bin_count(15)==1 and m.goods[0]==10,"limited return")
	m.goods[0]=7
	s.return_stock()
	check(s.bin_count(15)==0 and m.goods[0]==8 and m.goods[1]==4,"return without loss")
	ui.close()
	v.leave()
func test_friends()->void:
	v.start(0)
	ui.show_page("Встречи")
	m.goods.fill(10)
	r.data.stock.fill(10)
	v.data.fish=9
	v.data.forage=9
	c.structures.hive=true
	c.comb=10
	var gems:int=c.profile.gems
	var coins:int=m.money
	for i in 8:
		j.profile(i)
		check(ui.page=="Знакомства" and j.chat==i,"open story")
		g.player.position=v.ORIGIN+v.START
		j.gift(i,0)
		check(j.town.gifts[i]==0,"no remote gifting")
		g.player.position=v.ORIGIN+j.people[i].node.position
		j.talk(i)
		j.talk(i)
		check(j.town.hearts[i]==1 and j.town.chats[i]==1,"one chat each")
		for stage in 3:
			var id:int=j.REQUESTS[i][stage]
			var before:int=r.stock(id)
			j.gift(i,stage)
			j.gift(i,stage)
			check(r.stock(id)==before-1 and j.town.gifts[i]==stage+1,"gift charged once")
		check(j.town.hearts[i]==4 and not j.town.tokens[i],"three gifts")
	j.town.clock+=240.
	for i in 8:
		j.profile(i)
		g.player.position=v.ORIGIN+j.people[i].node.position
		j.talk(i)
		j.talk(i)
		check(j.town.hearts[i]==5 and j.town.tokens[i],"keepsake "+str(i))
	check(c.profile.gems>=gems+16 and m.money==coins+32,"permanent rewards and no coin farming")
	v.leave()
	reload()
	check(j.town.tokens.count(true)==8 and j.town.hearts.count(5)==8,"villagers persisted")
	c.structures.clear()
	c.comb=0
func test_family()->void:
	v.start(1)
	m.money=5000
	v.data.forage=5
	r.data.stock[5]=36
	ui.show_page("Хозяйство")
	r.select(3)
	n.start(0)
	check(n.data.age[0]==-1 and r.stock(5)==36,"no breeding with one adult")
	for i in 5:
		r.upgrade(i)
		n.start(i)
		n.start(i)
	check(n.data.age.count(0)==5 and r.stock(5)==26,"single fee per family")
	ui.close()
	for round_id in 4:
		for i in 5:
			plot(i)
			r.interact(i)
			r.interact(i)
		step(20)
		for i in 5:
			plot(i)
			r.interact(i)
			check(n.data.age[i]==round_id+1,"care progress")
			check(r.collect_batch(i)==0,"claim once")
		r.tick(.09,v.local())
		if round_id==1:
			check(n.babies.size()==5 and n.data.total.count(1)==5,"five newborns")
			for i in 5:check(n.babies[i].root.scale.x<.49,"young scale")
			ui.show_page("Хозяйство")
			for i in 5:
				n.treat(i)
				n.treat(i)
			check(n.data.berries.count(true)==5 and v.data.forage==0,"no duplicate berry")
			v.leave()
			reload()
			v.start(1)
			check(n.babies.size()==5 and n.data.berries.count(true)==5,"rare offspring persisted")
	check(n.data.album.count(true)==5,"rare collection")
	var cash:int=m.money
	ui.show_page("Хозяйство")
	r.select(3)
	for i in 5:
		n.send(i)
		n.send(i)
	check(n.babies.is_empty() and m.money==cash+300,"once per adult")
	v.leave()
	reload()
	check(n.data.album.count(true)==5 and n.data.age.count(-1)==5,"empty nursery, kept album")
func test_worker()->void:
	m.goods.fill(0)
	m.shops[0].stock=0
	var collector=m.hire("gatherer")
	collector.set_meta("assignment",1)
	v.start(0)
	s.state.active=true
	var pos:Vector3=g.player.position
	for i in 700:
		await physics_frame
		v.passive(.1)
	check(collector.actions>0 and collector.get_meta("xp")>0,"real gathering jobs")
	check(m.goods[0]+m.goods[1]+m.goods[2]>0 and g.player.position==pos,"worker delivered")
	v.leave()
func run()->void:
	make()
	test_sales()
	test_processing()
	test_courier()
	test_friends()
	test_family()
	await test_worker()
	m.saving=false
	g.free()
	DirAccess.remove_absolute(file)
	print("Society checks ",checks," failures ",failures)
	if failures==0:print("PASS: voluntary shifts, staff, guarded sales, courier ingredients, friendship stories, rare offspring and reload")
	quit(0 if failures==0 else 1)
