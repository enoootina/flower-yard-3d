extends SceneTree
var failed:=false
func check(ok:bool,msg:String)->void:
	if not ok:
		push_error(msg)
		failed=true
func _initialize():call_deferred("run")
func run():
	var g=load("res://scenes/garden.tscn").instantiate()
	g.persist_trade=false
	root.add_child(g)
	g.set_physics_process(false)
	var m=g.market
	var c=m.campaign
	for i in 4:await physics_frame
	check(m.treasury.coin.top_radius<.054 and m.treasury.slot(39).y<.54,"Small treasury stacks")
	m.bought(m.pads.open1)
	m.change_money(200)
	m.world_tick(.01)
	check(m.pads.has("gate") and c.percent()<100,"Sector needs physical expansion")
	m.bought(m.pads.gate)
	check(c.sector==1 and m.pads.has("mill") and c.percent()==100,"First border opens eastern garden")
	c.advance()
	check(c.level==1 and c.profile.gems==5 and m.earned==0,"Level reward and income reset")
	m.region_menu.buy(0)
	check(c.profile.gems==3 and c.profile.talents[0]==1,"Permanent talent purchase")
	c.transact(0)
	for k in c.deals[0].need:m.goods[k]=c.deals[0].need[k]
	c.transact(0)
	check(c.active==-1 and c.profile.gems==5,"Stock consumed and contract paid once")
	c.day=149.99
	m.world_tick(.1)
	check(c.evening() and c.sale(20)==25,"Evening bonus")
	c.weather="Дождь"
	c.duration=60.
	check(c.growth()==2. and c.traffic()<c.RATE[1]*1.5,"Rain alters growth and footfall")
	m.shops[0].width=3
	for i in 40:
		m.client_spawn()
		for v in m.visitors:v.position=Vector3(0,0,9.7)
	for shop in m.shops:
		for lane in shop.lanes:check(lane.size()<=3,"All queues capped at three")
	var v=m.visitors[0]
	check(is_equal_approx(m.queue_spot(v,1).z-m.queue_spot(v,0).z,1.3),"Fixed queue spacing")
	for i in 8:m.shops[i].open=true
	m.hire("gatherer")
	m.hire("porter")
	m.florist=true
	m.jam=true
	c.sector=4
	c.structures={"hive":true,"kettle":true,"perfume":true}
	c.fountain=3
	for i in range(1,7):
		m.earned=c.challenge(c.GOALS[i])
		check(c.percent()==100,"Campaign stage %d completable"%i)
		c.advance()
	check(c.free and c.profile.mastered[0],"Festival grants expedition permit")
	var snap:Dictionary=c.snapshot().duplicate(true)
	c.sector=0
	c.restore(snap)
	check(c.sector==4 and c.free,"Regional campaign restore")
	print("PASS: territory, seven levels, talent, contract, weather, slots and expedition permit" if not failed else "FAILED")
	quit(1 if failed else 0)
