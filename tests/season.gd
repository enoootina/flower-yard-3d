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
	for i in 3:await physics_frame
	c.sector=4
	c.level=5
	m.florist=true
	m.jam=true
	c.structures={"hive":true,"kettle":true,"perfume":true}
	m.apply_sector()
	m.refresh_facilities()
	c.meadow=true
	check(g.bushes.filter(func(b):return m.protected_patch(b)).size()==6,"Six protected bushes for bees")
	m.goods[3]=3
	c.reserve=true
	check(c.available(3)==1 and c.available(3,true)==3,"Reserved production feeds only workshops")
	c.active=0
	c.deals[0].need={3:2}
	c.reserve_order=true
	check(c.available(3)==0 and c.available(3,true)==1,"Contract stock survives production")
	c.active=-1
	m.money=1000
	m.widen_display(0)
	var balance:int=m.money
	m.widen_display(0)
	check(m.display_capacity(0)==15 and m.money==balance,"Single purchase increases shelf independently")
	c.begin_rush()
	c.tick(91.)
	check(not c.rush_won and c.rush_left==0.,"Failed rush can be retried")
	c.begin_rush()
	for n in 12:c.retail(n%3,1)
	check(c.rush_won and c.rush_shops.size()==3,"Three distinct lanes of business")
	c.free=true
	c.fair_clock=1.
	c.tick(2.)
	check(c.fair_left==90.,"Free play opens exhibition")
	var gems:int=c.profile.gems
	c.on_revenue(c.challenge(550))
	c.on_revenue(c.challenge(550))
	check(c.fair_wins==1 and c.profile.gems==gems+3,"Exhibition pays once")
	c.region=1
	c.shipments=1
	m.choose_freight(true)
	check(m.freight_goal==[0,0,0,8,6,0,0,0],"Tropical premium manifest")
	m.loaded[3]=1
	m.choose_freight(false)
	check(m.freight_goal[3]==8,"No switching cargo in transit")
	c.prestige=1
	c.legacy_choice=2
	c.replace_offer(3)
	check(c.deals.size()==4 and c.deals[3].gold>0,"Legacy contract offers products")
	var snap:Dictionary=c.snapshot().duplicate(true)
	c.meadow=false
	c.shelves={}
	c.restore(snap)
	check(c.meadow and m.display_capacity(0)==15 and c.fair_wins==1,"Regional policies and events restored")
	for title in ["Кампания","Управление","Запасы","Заказы 📜","Экспедиции"]:
		m.region_menu.show_page(title)
		m.region_menu.refresh()
	print("PASS: new campaign logistics, events, reserves, legacy and menus" if not failed else "FAILED")
	quit(1 if failed else 0)
