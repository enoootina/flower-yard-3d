extends SceneTree
var failed:=false
func check(ok:bool,what:String)->void:
	if not ok:
		failed=true
		push_error(what)
func _initialize()->void:call_deferred("run")
func run()->void:
	var g=load("res://scenes/garden.tscn").instantiate()
	g.persist_trade=false
	root.add_child(g)
	g.set_physics_process(false)
	var m=g.market
	m.audio.set_enabled(false)
	for _t in 4:await physics_frame
	check(not m.pads.has("open2") and not m.pads.has("mill"),"Future sectors start closed")
	m.campaign.starting_difficulty=0 # Exercise the economy of an existing farm.
	m.campaign.sector=4
	m.campaign.level=2
	m.apply_sector()
	m.refresh_pads()
	for platform in m.pads.values():
		check(not platform.object_label.text.is_empty() and not platform.object_label.text.is_valid_int(),"Every platform names its purchase")
	g.controls.toggle_zoom()
	g.controls.toggle_zoom()
	g._process(2.)
	check(g.overview and g.camera.size>24.,"Late sector overview")
	g.controls.toggle_zoom()
	var expensive=preload("res://scripts/purchase_pad.gd").new()
	expensive.setup("test",Vector3.ZERO,"Тест",30000)
	expensive.price=30000
	expensive.remaining=30000
	g.player.position=expensive.position
	m.money=30000
	for frame in 178:
		expensive.tick(1./60.,g.player,m)
		if expensive.remaining==0:break
	check(m.money==0 and expensive.remaining==0,"Even a 30000 coin upgrade completes within three seconds including dwell")
	expensive.free()
	m.money=30
	m.refresh_pads()
	var pad=m.pads.open1
	g.player.position=pad.position
	g.player.motion_input=Vector2.RIGHT
	pad.tick(1,g.player,m)
	check(m.money==30,"No charge on pass-through")
	g.player.motion_input=Vector2.ZERO
	pad.tick(.40,g.player,m)
	check(m.money==30,"Grace interval")
	check(pad.meter.visible and pad.caption.text=="25","Visible activation and price")
	pad.tick(.06,g.player,m)
	check(m.money<30 and pad.remaining>0,"Gradual payment")
	pad.tick(.50,g.player,m)
	check(m.money==5 and m.shops[1].open,"Open violets exactly once")
	g.player.position=m.DOCK
	m.refresh_status()
	check(g.controls.depot_near and m.depot_sign.text=="Центральный склад","Stock details are contextual")
	g.player.collect(0,g.player.position)
	m.transfer()
	check(m.goods[0]==1 and g.player.bundles.is_empty(),"Unload at central barn")
	g.player.position=m.desk(0)
	m.transfer()
	check(m.goods[0]==0 and m.shops[0].stock==1,"Staffed stall pulls from warehouse")
	m.shops[0].stock=8
	var c=m.Actor.new()
	m.add_child(c)
	c.setup("customer",m.ENTRY)
	c.shop_id=0
	c.order=2
	c.vip=true
	c.patience=25.
	check(c.skin.vip_hat!=null and c.skin.vip_hat.visible,"VIP gold boater attached to head")
	m.visitors.append(c)
	m.shops[0].lanes[0].append(c)
	m.spawn_clock=1000
	var purchase_seen:=false
	for i in 1200:
		m.clients(.033)
		if is_instance_valid(c) and c.leaving and c.purchased:purchase_seen=true
		if i%6==0:await physics_frame
		if m.visitors.is_empty():break
	check(purchase_seen,"Paying customer carries a parcel on the way out")
	check(m.visitors.is_empty() and m.shops[0].stock==6,"Customer navigates, purchases and exits")
	check(m.treasury.amount==30 and m.campaign.profile.gems==1,"VIP pays triple and awards one crystal once")
	m.pickup()
	check(m.money==5 and m.treasury.amount==30,"Seller cannot collect at booth")
	g.player.position=m.TREASURY
	m.pickup()
	m.pickup()
	check(m.money==35 and m.treasury.amount==0,"Exact single treasury withdrawal")
	check(m.pads.open2.position.z==m.stall(0).z and m.pads.seller0.position.x==m.stall(0).x and m.pads.seller0.position.z<m.stall(0).z,"Construction rows clear paving")
	for bush in g.bushes:
		check(absf(bush.position.x-m.STORE_PAD.x)>1.65 or absf(bush.position.z-m.STORE_PAD.z)>1.22,"Barn upgrade clear of blooms")
	var legacy:=ConfigFile.new()
	legacy.set_value("farm","cash",[{"at":m.stall(1),"value":30},{"at":m.FREIGHT,"value":220}])
	check(m.saved_treasury(legacy)==250,"Legacy tills and truck merge")
	legacy.set_value("farm","treasury",0)
	check(m.saved_treasury(legacy)==0,"Withdrawn money stays withdrawn after migration")
	var w=m.hire("gatherer")
	m.goods=[7,0,4,0,0,0,0,0]
	var selected=m.crew.gather(w)
	check(selected.get("k")==1,"Deficit-first gathering")
	w.job=selected
	w.position=selected.at
	m.crew.tick(w,.033)
	check(w.bag.size()==2 and w.pack.get_child_count()==2,"One ripe bush gives two visible bundles")
	for i in 1500:
		m.crew.tick(w,.033)
		if i%6==0:await physics_frame
		if m.goods[1]>0:break
	check(m.goods.reduce(func(a,b):return a+b,0)==19 and w.bag.is_empty(),"First trip deposits eight flowers together")
	m.goods=[10,10,10,0,0,0,0,0]
	w.bag=[0,0,0,0,0,0,0,0]
	check(m.crew.gather(w).get("verb")=="sell","Full barn sends gatherer to display")
	m.goods[1]=0
	w.bag=[0]
	w.job=m.crew.job("store",0,m.DOCK)
	w.cooldown=0
	w.position=m.desk(0)
	var stock_before:int=m.shops[0].stock
	m.crew.tick(w,.033)
	check(w.bag.is_empty() and m.shops[0].stock==stock_before+1 and m.goods[0]==10,"One full bin reroutes even an in-flight barn delivery")
	w.actions=54
	m.crew.record(w)
	check(w.rest=="sleep","Action 55 triggers sleep")
	g.player.position=w.position
	m.crew.rest_tick(w,.016)
	check(w.rest=="" and w.actions==0,"Manual wake")
	var b=g.bushes[0]
	b.cut()
	b.water()
	g.player.position=Vector3.ZERO
	b.advance(2,g.player)
	check(is_equal_approx(b.age,3),"Water speeds regrowth")
	b.infest()
	g.player.position=b.position
	var before:int=m.money
	b.advance(.49,g.player)
	check(b.infested,"Pest requires sustained proximity")
	b.advance(.02,g.player)
	check(not b.infested and m.money==before+10,"Pest cleared and paid once")
	m.florist=true
	m.refresh_pads()
	m.bought(m.pads.open2)
	var p=m.hire("porter")
	p.bag=[0]
	m.set_mode(1)
	check(m.crew.porter(p).get("verb")=="truck","Freight priority")
	m.set_mode(2)
	check(m.crew.porter(p).get("verb")=="mill","Workshop priority")
	m.inputs=[2,2]
	m.industry(2.1)
	check(m.output==1 and m.inputs==[0,0],"Florist recipe")
	m.jam=true
	m.jam_input=3
	m.industry(2.51)
	check(m.jam_output==1 and m.jam_input==0,"Jam recipe")
	m.bought(m.pads.seller0)
	m.bought(m.pads.lane0)
	m.bought(m.pads.lane0)
	check(m.shops[0].width==3 and m.available_seller(0)!=null,"Three lanes and a working vendor")
	g.player.position=Vector3.ZERO
	m.goods[0]=4
	m.shops[0].stock=0
	m.transfer()
	check(m.shops[0].stock==1 and m.goods[0]==3,"Vendor works without farmer")
	m.bought(m.pads.store)
	check(m.LIMIT[m.storage_tier]==20 and m.room_art.get_child_count()>0,"Barn expansion")
	m.stride=2
	w.actions=54
	m.crew.record(w)
	check(w.rest=="","Stride raises fatigue threshold")
	w.actions=84
	m.crew.record(w)
	m.coffee=true
	w.position=m.CAFE
	m.crew.rest_tick(w,1.)
	check(w.rest=="" and w.actions==0,"Coffee restores endurance")
	m.save_path="user://trade-test-%d.cfg"%Time.get_ticks_usec()
	m.saving=true
	var initial_bushes:int=g.bushes.size()
	m.money=5000
	for tier in 5:m.buy_planting()
	check(g.planted_rows==5 and g.bushes.size()==initial_bushes+15,"Five rows planted")
	for bush in g.bushes:check(m.clear_for_bush(bush.position),"Workshop clearance")
	m.truck_pause=0.
	m.loaded=m.freight_goal.duplicate()
	m.industry(.01)
	m.industry(.01)
	check(m.campaign.profile.gems==3,"Completed freight adds two crystals once")
	g.player.position=m.TREASURY
	m.pickup()
	m.drop_cash(m.stall(1),15)
	m.pads.seller1.remaining=41
	p.bag=[3,3]
	m.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	root.remove_child(g)
	var old_save:=ConfigFile.new()
	check(old_save.load(m.save_path)==OK,"Saved farm readable")
	old_save.erase_section_key("farm","layout_version")
	old_save.set_value("farm","player",Vector3(-7.50,0,-1.34))
	var old_staff:Array=old_save.get_value("farm","crew")
	for member in old_staff:member.at=Vector3(-5.65,0,-4.51)
	old_save.set_value("farm","crew",old_staff)
	check(old_save.save(m.save_path)==OK,"Version 0.5.7 fixture")
	var restored=load("res://scenes/garden.tscn").instantiate()
	restored.trade_save_path=m.save_path
	root.add_child(restored)
	restored.set_physics_process(false)
	var r=restored.market
	r.audio.set_enabled(false)
	check(restored.player.position.is_equal_approx(r.TREASURY),"Old player position maps to expanded treasury")
	check(r.workers.all(func(worker):return worker.position.is_equal_approx(r.DOCK)),"Crew positions migrated")
	r.save_game()
	old_save.load(r.save_path)
	check(old_save.get_value("farm","layout_version")==2 and old_save.get_value("farm","player").is_equal_approx(r.TREASURY),"Migration is written once")
	check(restored.planted_rows==5 and restored.bushes.size()==g.bushes.size(),"Rows restored once")
	check(r.money==m.money and r.goods==m.goods and r.mode==2 and r.storage_tier==1,"Economic state survives restart")
	check(r.pads.seller1.remaining==41 and r.treasury.amount==15 and m.treasury.amount==15,"Partial payment and uncollected proceeds survive restart")
	check(r.workers.any(func(worker):return worker.role=="porter" and worker.bag==[3,3]),"Carried cargo survives restart")
	for shop in r.shops:shop.open=true
	r.money=5010
	r.buy_dog()
	check(r.dog_owned and r.money==10,"Estate dog purchased once")
	r.game.player.position=Vector3.ZERO
	r.dog.position=r.TREASURY
	r.pickup()
	check(r.treasury.amount==0 and r.money==25,"Dog banks pooled revenue")
	r.florist=true
	r.campaign.structures.merge({"kettle":true,"perfume":true},true)
	r.refresh_facilities()
	r.apply_sector()
	r.refresh_pads()
	check(r.artisans.is_empty() and r.artisan_rate("mill")==1.,"Building workshops does not hire staff")
	r.money=5000
	for station in r.ARTISAN_WAGES:
		var hiring_pad=r.pads["hire_"+station]
		var balance:int=r.money
		r.game.player.motion_input=Vector2.ZERO
		r.game.player.position=hiring_pad.position
		for frame in 180:
			if not r.pads.has("hire_"+station):break
			hiring_pad.tick(1./60.,r.game.player,r)
		check(r.money==balance-hiring_pad.price and r.artisans.has(station),"Hiring charges exact price once")
	check(r.artisans.size()==4 and r.campaign.snapshot().hired_artisans.size()==4,"Paid staff saved with region")
	r.goods[2]=3
	r.jam_time=-1.
	r.jam_input=0
	r.jam_output=0
	var jars:int=r.goods[4]
	var counted:int=r.campaign.collected[4]
	r.industry(1.25)
	check(r.jam_output==1 and r.goods[2]==0 and r.campaign.collected[4]==counted+1,"Cook makes one jar from three poppies in 1.25 seconds")
	r.industry(0.)
	check(r.goods[4]==jars+1 and r.campaign.collected[4]==counted+1,"Storing jam does not duplicate progress")
	r.goods=[6,4,0,0,0,0,0,0]
	r.inputs=[0,0]
	r.output=0
	r.crafting=-1.
	r.campaign.recipe=0
	r.campaign.comb=2
	r.campaign.industry_clocks=[0.,0.,0.]
	r.campaign.profile.talents[3]=0
	r.industry(1.)
	r.industry(0.)
	r.world_tick(1.25)
	check(r.campaign.perfume_reserved and r.goods[3]==0 and r.goods[5]==0,"Perfumer reserves the florist's bouquet and fresh honey without a delivery")
	check(r.campaign.snapshot().perfume_reserved,"In-progress ingredients survive a save")
	r.world_tick(.25)
	check(r.goods[7]==1 and not r.campaign.perfume_reserved,"First perfume bottled after 1.5 seconds of work")
	r.saving=false
	m.saving=false
	DirAccess.remove_absolute(m.save_path)
	g.free()
	print("PASS: live market, paths, logistics, rest and garden" if not failed else "FAILED")
	quit(1 if failed else 0)
