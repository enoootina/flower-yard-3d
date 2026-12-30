extends SceneTree
# Cold-load a legacy farm in each region. Placeable decorations and opening
# tiers never consume a saved shop lane or one of its existing display pieces.
var errors:=0
var checks:=0
func check(ok:bool,msg:String)->void:
	checks+=1
	if not ok:
		push_error(msg)
		errors+=1

func _initialize()->void:call_deferred("run")

func farm(path:String):
	var g=load("res://scenes/garden.tscn").instantiate()
	g.trade_save_path=path
	root.add_child(g)
	g.set_physics_process(false)
	g.set_process(false)
	g.player.set_physics_process(false)
	g.market.audio.set_enabled(false)
	return g

func run()->void:
	var path:="user://store_test_%d-%d.cfg"%[OS.get_process_id(),Time.get_ticks_usec()]
	var fresh=farm(path)
	var initial=fresh.market
	var growth=initial.growth
	check(growth.level("open0")==1 and growth.level("open2")==0,"locked and available")
	check(not growth.buy("open1") and not growth.buy("bogus"),"no phantom purchases")
	initial.money=growth.cost("open0")-1
	var before:int=initial.money
	check(not growth.buy("open0") and initial.money==before,"no overdraft")
	initial.money=800
	var active=initial.pads.open1
	fresh.player.position=active.position
	for n in 110:
		if initial.shops[1].open:break
		active.tick(1./60.,fresh.player,initial)
	check(initial.shops[1].open and growth.sites.has("open1"),"real pad launches construction")
	check(initial.shop_views[1].scale.y<.1,"new counter rising")
	growth.tick(.88)
	var project:Dictionary=growth.sites.open1
	check(project.cart.visible and project.worker.cap.visible and project.boards.size()==3,"crew arrived with boards")
	var cargo:Vector3=project.boards[0].position
	growth.tick(.5)
	check(project.frame.visible and project.boards[0].position.y>cargo.y+.3,"lift to scaffold")
	var original:int=initial.money
	check(not growth.buy("open1") and initial.money==original,"double tap rejected")
	growth.tick(3.)
	check(growth.sites.is_empty() and is_equal_approx(initial.shop_views[1].scale.y,.85),"reopened till")
	var tray:Mesh=initial.shop_views[0].get_child(0).mesh
	var menu=initial.region_menu
	menu.show_page("Постройки")
	var offer:=menu.body.find_child("Upgrade_open0",true,false) as Button
	check(offer!=null and "Прилавок" in offer.text and not offer.disabled,"built shop offer")
	if offer:offer.pressed.emit()
	check(menu.modal.visible and growth.preview==null and offer.disabled,"stay in menu during construction")
	check(growth.level("open0")==2,"menu charge upgrades one rank")
	check(initial.shop_views[0].get_child(0).mesh!=tray,"awning over upgraded tray")
	var visit:=menu.body.find_child("Show_open0",true,false) as Button
	if visit:visit.pressed.emit()
	check(not menu.modal.visible and is_instance_valid(growth.preview),"visit remote build on demand")
	fresh.player.motion_input=Vector2.ONE
	growth.tick(.1)
	check(growth.preview==null and not growth.sites.is_empty(),"return to player")
	check(growth.receipt(0,5)==5 and growth.receipt(0,5)==5,"keep fractional receipts")
	initial.save_game()
	fresh.free()
	await process_frame
	fresh=farm(path)
	growth=fresh.market.growth
	check(growth.sites.is_empty() and growth.level("open0")==2,"mid-build reload")
	check(growth.receipt(0,5)==5 and growth.receipt(0,5)==6,"fractional bonus restored")
	var cached:Dictionary={}
	for region in 3:
		fresh.market.saving=false
		fresh.free()
		var cfg:=ConfigFile.new()
		cfg.set_value("atlas","region",region)
		cfg.set_value("farm","layout_version",2)
		for flag in ["florist","jam","coffee"]:cfg.set_value("farm",flag,true)
		cfg.set_value("farm","storage",5)
		cfg.set_value("farm","campaign",{"sector":4,"level":6,"structures":{"hive":true,"kettle":true,"perfume":true},"shelves":{1:true}})
		var shops:Array=[]
		for k in 8:shops.append([true,3,false,14 if k==1 else 4])
		cfg.set_value("farm","shops",shops)
		cfg.set_value("farm","money",100000)
		cfg.set_value("farm","guests",[])
		check(cfg.save(path)==OK,"fixture")
		fresh=farm(path)
		var m=fresh.market
		growth=m.growth
		m.campaign.profile.calm=true
		var budget:int=m.money
		for id in growth.SITES:
			check(growth.level(id)==1 and growth.bonus(id)==1.,"old farm starts at base rate")
			for rank in range(2,6):
				budget-=growth.cost(id)
				check(growth.buy(id),"buy "+str(id))
				check(m.money==budget and growth.level(id)==rank,"purchase reconciles")
				var shell=growth.view[id]
				check(shell.mesh.get_surface_count()==1 and not cached.has(shell.mesh),"distinct single surface")
				check(shell.get_aabb().size.is_finite() and shell.get_aabb().size.y>.19,"visible shell")
				cached[shell.mesh]=true
			check(growth.cost(id)==0 and not growth.buy(id) and is_equal_approx(growth.bonus(id),1.2),"maximum")
		check(m.money==budget and growth.sites.is_empty(),"calm builds complete instantly")
		check(m.shops[1].width==3 and m.shops[1].stock==14 and m.display_capacity(1)==15,"old shelf and three lanes")
		check(is_equal_approx(m.artisan_rate("mill"),1.2) and is_equal_approx(m.artisan_rate("kettle","hive"),1.2),"production bonus")
		check(growth.receipt(3,100)==120,"sales bonus")
		m.inputs=[2,2]
		m.industry(1.69)
		check(m.output==1,"upgraded florist completes first batch")
		m.save_game()
		fresh.free()
		await process_frame
		fresh=farm(path)
		m=fresh.market
		check(m.money==budget and m.storage_tier==5,"payments and warehouse persist")
		for id in m.growth.SITES:
			check(m.growth.level(id)==5 and cached.has(m.growth.view[id].mesh),"reload, cached models")
	fresh.free()
	DirAccess.remove_absolute(path)
	await process_frame
	print("Growth checks ",checks,", unique extensions ",cached.size())
	print("FAILED" if errors else "PASS: five tiers at 14 sites in each region, material delivery, prices, bonuses, calm mode and reload")
	quit(1 if errors else 0)
