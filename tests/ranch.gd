extends SceneTree
# Real wallet, valley actions, workshop recipes, room changes and save files.
var g
var m
var c
var v
var r
var ui
var file:="user://pastures_%d.cfg"%OS.get_process_id()
var failures:=0
var checks:=0
func check(ok:bool,title:String)->void:
	checks+=1
	if not ok:
		failures+=1
		push_error(title)
func _initialize()->void:call_deferred("run")
func start()->void:
	g=load("res://scenes/garden.tscn").instantiate()
	g.trade_save_path=file
	root.add_child(g)
	g.set_physics_process(false)
	g.set_process(false)
	g.player.set_physics_process(false)
	m=g.market
	m.audio.set_enabled(false)
	c=m.campaign
	v=g.valley
	r=v.ranch
	ui=m.region_menu
func reopen()->void:
	m.save_game()
	m.saving=false
	g.free()
	start()
func approach(i:int)->void:
	r.guide(i)
	check(v.target.is_finite(),"target")
	g.player.position=v.ORIGIN+v.target
	v.tick(.17)
	check(r.nearest(v.local())==i and v.action.text!="","reach "+str(i))
func land(area:int)->void:
	v.start(area)
	check(v.zone==area and r.sites.size()==6 and r.get_child_count()==6,"six plots")
	for i in r.sites:
		var obj:Dictionary=r.sites[i]
		var slab:=Rect2(Vector2(obj.at.x,obj.at.z)-obj.size*.5,obj.size)
		check(Rect2(-15.35,-11.35,30.7,22.7).encloses(slab.grow(.9)),"edge clearance")
		check(not slab.grow(.9).has_point(Vector2(0,8.5)),"landing")
		for j in r.sites:
			if j<=i:continue
			var other:Dictionary=r.sites[j]
			check(not slab.grow(1.7).intersects(Rect2(Vector2(other.at.x,other.at.z)-other.size*.5,other.size)),"corridor")
func run()->void:
	start()
	land(1)
	check(m.money==30 and r.stock(5)==5 and r.pets.size()==5,"starter plot")
	ui.show_page("Хозяйство")
	r.upgrade(0)
	check(m.money==30 and r.data.lv[0]==1,"no debt")
	ui.close()
	approach(5)
	v.use()
	check(r.stock(5)==14 and r.data.timers[5]>0.,"hay")
	v.use()
	check(r.stock(5)==14,"no instant regrowth")
	m.money=3000
	for i in 5:
		approach(i)
		ui.show_page("Хозяйство")
		r.upgrade(i)
		r.upgrade(i)
		r.upgrade(i)
		ui.close()
		check(r.data.lv[i]==3 and r.cost(i)==-1,"max pen level")
		v.use()
		check(r.stock(5)==13-i and r.data.timers[i]>0.,"feed")
		var before:float=r.data.timers[i]
		v.use()
		check(r.data.care[i] and r.data.timers[i]<before,"care")
		v.use()
		check(r.stock(5)==13-i and r.data.timers[i]==before*.78,"no duplicate bonus")
	check(r.pets.size()==15 and m.money==1475,"paid upgrades")
	land(2)
	v.passive(20.)
	land(1)
	for i in 5:
		approach(i)
		v.use()
		check(r.stock(i)==4 and r.data.timers[i]<0.,"animal output")
	ui.show_page("Хозяйство")
	r.select(2)
	r.weave()
	r.sell(2)
	check(r.stock(2)==1 and r.stock(4)==2 and m.money==1544,"weaver and raw sale")
	ui.close()
	land(2)
	approach(9)
	v.use()
	check(r.data.timers[9]<0. and ui.modal.visible,"no free candles")
	ui.close()
	c.structures["hive"]=true
	c.comb=2
	m.goods[0]=4
	m.goods[1]=4
	m.goods[4]=2
	c.policies[4]=1
	approach(8)
	v.use()
	check(m.goods[4]==2 and ui.modal.visible,"reserved jam")
	ui.close()
	c.policies.erase(4)
	for i in range(6,11):
		approach(i)
		v.use()
		check(r.data.timers[i]>0. and r.stock(i)==0,"processing")
		v.use()
		check(r.stock(i)==0,"no early item")
	check(c.comb==1 and m.goods[4]==1 and m.goods[0]==2 and m.goods[1]==3,"spent once")
	v.passive(3.)
	reopen()
	check(c.comb==1 and r.data.timers[6]==4. and r.stock(0)==1,"save during production")
	land(2)
	v.passive(12.)
	for i in range(6,11):
		approach(i)
		v.use()
		check(r.stock(i)==1,"finished recipe")
	approach(11)
	v.use()
	check(r.stock(6)==0 and r.stock(7)==0 and r.stock(10)==0,"lunch ingredients")
	for k in 8:
		v.passive(1.)
		v.tick(1.)
	check(r.diners[0].get_meta("meal").visible and r.diners[1].get_meta("meal").visible,"dinner served")
	v.passive(5.)
	var wallet:int=m.money
	v.use()
	check(m.money==wallet+r.PRICE[11] and r.data.served==2,"bill")
	v.use()
	check(m.money==wallet+r.PRICE[11],"bill paid once")
	ui.close()
	v.data.forage=1
	v.data.fish=1
	for i in [6,10]:
		approach(i)
		v.use()
		v.passive(12.)
		v.use()
	check(v.data.forage==0 and m.goods[0]==2,"tea from berries")
	approach(11)
	v.use()
	check(r.data.catch and v.data.fish==0,"fish special")
	v.passive(12.)
	v.use()
	check(m.money==wallet+r.PRICE[11]+r.FISH_PRICE and v.data.tasks.ranch==14,"fish bill and daily tasks")
	v.data.placements["ranch_11"]=Vector3(1.,0.,2.)
	v.refresh_area()
	check(r.sites[11].at==Vector3(1.,0.,2.) and r.data.served==4,"relocation")
	for size in [Vector2i(392,898),Vector2i(880,940),Vector2i(432,768),Vector2i(768,432)]:
		root.size=size
		ui.show_page("Хозяйство")
		for tab in 3:
			r.select(tab)
			for k in 4:await process_frame
			check(ui.body.size.x<=ui.scroll.size.x+1. and ui.get_viewport_rect().encloses(ui.modal.get_global_rect()),"menu width "+str(size))
		ui.close()
	v.leave()
	check(r.sites.is_empty() and r.pets.is_empty() and r.diners.is_empty() and r.get_child_count()==0,"unloaded")
	reopen()
	check(r.data.served==4 and r.data.weaver==1 and r.data.lv==[3,3,3,3,3],"saved levels")
	m.saving=false
	g.free()
	DirAccess.remove_absolute(file)
	print("Ranch checks ",checks)
	print("FAILED" if failures else "PASS: six spacious plots per district, five animals, care, food, upgrades, six recipes, terrace, deliveries and saved progress")
	quit(1 if failures else 0)
