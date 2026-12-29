extends SceneTree
var failed:=false
func check(ok:bool,message:String)->void:
	if not ok:
		failed=true
		push_error(message)
func _initialize()->void:call_deferred("run")
func run()->void:
	var g=load("res://scenes/garden.tscn").instantiate()
	g.persist_trade=false
	root.add_child(g)
	g.set_physics_process(false)
	var m=g.market
	var c=m.campaign
	for frame in 3:await physics_frame
	c.level=3
	c.sector=3
	m.money=20000
	m.florist=true
	m.jam=true
	m.refresh_facilities()
	m.shops[0].stock=12
	m.update_stock(0)
	var display=m.stocks[0]
	check(display.get_child_count()==12 and display.get_child(0).basis.y.z<0,"Fresh cut ends point away from the seller")
	var purchased=display.get_child(-1)
	m.shops[0].stock-=2
	m.client_spawn(true)
	m.update_stock(0,m.visitors.back())
	check(display.get_child_count()==10 and purchased.get_parent()==m,"Paid stems leave their real display slots")
	var porter=m.hire("porter")
	m.buy_cart()
	check(porter.cart and porter.cart_view!=null,"Purchased physical cart")
	m.shops[2].open=true
	m.set_mode(1)
	m.goods=[12,10,0,0,0,0,0,0]
	m.freight_goal=[8,8,0,0,0,0,0,0]
	porter.position=m.DOCK
	m.crew.tick(porter,.016)
	check(porter.bag.size()==16 and porter.bag.count(0)==8 and porter.bag.count(1)==8,"Mixed load fulfils one manifest")
	var before:int=g.bushes.size()
	m.buy_lot("poppies")
	m.buy_lot("ramp")
	check(g.bushes.size()==before+6 and m.loading_point().distance_to(m.DOCK)<m.FREIGHT.distance_to(m.DOCK),"Both optional plots work")
	m.jam_input=3
	m.life.helping="jam"
	check(is_equal_approx(m.artisan_rate("jam"),1.75),"Held help affects this workshop")
	m.life.tick(5.1)
	check(m.life.helping=="","Help ends after five seconds")
	c.family_clock=.1
	m.life.tick(.3)
	check(m.life.family_view!=null and c.family_need.size()==2,"Family has mixed request")
	var wallet:int=m.treasury.amount
	g.player.position=m.life.FAMILY_AT
	for k in c.family_need.keys():
		for unit in c.family_need[k]:g.player.collect(k,g.player.position)
	for i in 5:m.life.deliver_family()
	check(c.family_need.is_empty() and m.treasury.amount>wallet,"Single mixed order paid")
	c.shortage={0:4};c.missed=2;c.day=239.9
	c.tick(.2)
	check(c.yesterday.contains("Пионы") and c.yesterday.contains("2") and c.missed==0,"Daily summary rolls over")
	print("PASS: real shelf sales, cart, plots, family, help and report" if not failed else "FAILED")
	quit(1 if failed else 0)
