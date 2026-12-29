extends SceneTree
var failed:=false

func check(ok:bool,reason:String)->void:
	if not ok:
		failed=true
		push_error(reason)

func _initialize()->void:
	call_deferred("run")

func run()->void:
	var path:="user://polish-check-%d.cfg"%OS.get_process_id()
	var g=load("res://scenes/garden.tscn").instantiate()
	g.trade_save_path=path
	root.add_child(g)
	g.set_physics_process(false)
	var m=g.market
	var c=m.campaign
	var ui=m.region_menu
	g.controls.toggle.pressed.emit()
	check("уровня 2" in g.controls.gather.text,"Closed hire gives unlocking level")
	c.level=4
	ui.show_page("Кампания")
	check(ui.body.get_children().any(func(b):return b is Button and b.visible and "Показать на карте" in b.text),"Late level shows a pinned objective")
	for page in ["Производство","Поставки","Лавки","Запасы","Экспедиции","Настройки","Новый сезон","Достижения 🏆","Сводка дня"]:
		ui.show_page(page)
		ui.refresh()
	ui.show_page("Настройки")
	var clock:float=c.day
	g._physics_process(.3)
	check(c.day==clock,"Settings freezes farm clock")
	ui.show_page("Заказы 📜")
	c.deals[0]={"need":{0:2},"initial":{0:7},"gold":100,"gems":2}
	c.active=0
	c.remaining=.2
	m.goods[0]=9
	c.tick(.3)
	ui.refresh()
	check(c.active==-1 and c.refunds.get(0)==4 and m.goods[0]==10 and "осталось" not in ui.status.text,"Expired order refunded exactly up to capacity")
	m.hire("gatherer")
	m.pads.store.remaining=47
	c.sector=2
	m.loaded[0]=2
	m.save_game()
	g.free()
	var cfg:=ConfigFile.new()
	cfg.load(path)
	cfg.set_value("farm","last_seen",int(Time.get_unix_time_from_system())-15000)
	cfg.save(path)
	g=load("res://scenes/garden.tscn").instantiate()
	g.trade_save_path=path
	root.add_child(g)
	g.set_physics_process(false)
	m=g.market
	check(m.offline_credit==480 and m.region_menu.page=="С возвращением","Four-hour offline cap and welcome")
	check(m.loaded[0]==2 and m.pads.store.remaining==47,"Freight and building deposit survived relaunch")
	m.goods[0]-=4
	m.campaign.return_goods()
	check(m.goods[0]==10 and m.campaign.refunds.is_empty(),"Overflow survives relaunch and drains once")
	var wallet:int=m.money
	m.claim_offline()
	m.claim_offline()
	check(m.money==wallet+480,"Offline award credited once")
	cfg.load(path)
	check(cfg.get_value("farm","offline_credit")==0,"Claim persisted")
	# travel() commits the shared passport and both slots before deferred scene reload.
	m.campaign.profile.mastered[0]=true
	m.campaign.profile.gems=40
	var scene_path:="user://travel-check-%d.tscn"%OS.get_process_id()
	var seed_node:=Node.new()
	var scene:=PackedScene.new()
	scene.pack(seed_node)
	seed_node.free()
	ResourceSaver.save(scene,scene_path)
	var placeholder:Node=load(scene_path).instantiate()
	root.add_child(placeholder)
	current_scene=placeholder
	m.travel(2)
	await process_frame
	await process_frame
	check(current_scene!=null and current_scene!=placeholder,"Region transition reloads the scene")
	cfg.load(path)
	check(cfg.get_value("atlas","region")==2 and cfg.get_value("atlas","profile").gems==10,"Region charge and destination committed together")
	var home:Dictionary=cfg.get_value("atlas","slots")[0]
	check(home.loaded[0]==2 and home.deposits.store==47,"Origin slot kept in-progress cargo and upgrade")
	g.free()
	DirAccess.remove_absolute(path)
	DirAccess.remove_absolute(scene_path)
	if not failed:print("PASS: locked hires, late campaign, modal pause, contract escrow, restore and offline claim")
	quit(1 if failed else 0)
