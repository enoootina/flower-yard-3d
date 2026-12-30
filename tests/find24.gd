extends "res://tests/menu17.gd"
## Follow links with actual screen touches. Search is a view operation, not
## permission to spend, dispatch a driver or transport the player.
var finder
var path:="user://discover24-%d-%d.cfg"%[OS.get_process_id(),Time.get_ticks_usec()]

func spawn(late:=false)->void:
	var cfg:=ConfigFile.new()
	cfg.set_value("farm","layout_version",2)
	if late:
		var shops:=[]
		for i in 8:shops.append([true,1,false,0])
		var stage:={"level":6,"sector":4,"day":71.,"free":true,"structures":{"hive":true,"kettle":true,"perfume":true}}
		var data:={"campaign":stage,"avenues_version":1,"shops":shops,"money":10430,"earned":3000,"florist":true,"jam":true,"coffee":true}
		for key in data:cfg.set_value("farm",key,data[key])
		cfg.set_value("atlas","profile",{"sound_on":false,"gems":100,"steps17":true,"detail":2})
	check(cfg.save(path)==OK,"fixture")
	g=load("res://scenes/garden.tscn").instantiate()
	g.trade_save_path=path
	g.set_physics_process(false)
	root.add_child(g)
	g.set_physics_process(false)
	g.player.set_physics_process(false)
	m=g.market
	m.audio.set_enabled(false)
	ui=m.region_menu
	finder=ui.finder
	c=m.campaign
	ui.close()
	await settle()

func cleanup()->void:
	m.saving=false
	g.free()
	DirAccess.remove_absolute(path)
	await settle()

func type_query(text:String)->void:
	if not finder.query.has_focus():
		var at:Vector2=root.get_final_transform()*finder.query.get_global_rect().get_center()
		for down in [true,false]:
			var e:=InputEventScreenTouch.new()
			e.position=at
			e.pressed=down
			Input.parse_input_event(e)
			Input.flush_buffered_events()
			await process_frame
		await settle()
	check(finder.query.has_focus(),"Keyboard focus "+text)
	finder.query.clear()
	for ch in text:
		var key:=InputEventKey.new()
		key.unicode=ch.unicode_at(0)
		key.pressed=true
		Input.parse_input_event(key)
		Input.flush_buffered_events()
	await settle()
	check(finder.query.text==text,"Search text "+text)

func menu_routes()->void:
	var balance:int=m.money
	var spot:Vector3=g.player.position
	await tap(ui.nav.get_child(0))
	layout()
	check(ui.page=="Меню" and link(ui.body,"Прилавки") and not link(ui.body,"Автопарк") and not link(ui.body,"Доставка"),"First-level focus")
	await go("Награды")
	var gift:=named("Забрать подарок")
	await tap(gift)
	check(m.money==balance+15 and ui.page=="Награды" and named("Подарок сегодня").disabled,"Single tap gift")
	await tap(ui.back_button)
	await tap(ui.find_button)
	check(ui.page==finder.PAGE and not finder.query.has_focus(),"No keyboard covering the fresh catalog")
	for pair in [["мёд","Производство"],["Где взять мёд?","Производство"],["АмБаР","Запасы"],["нанять грузчика","Команда"],["купить трактор","Техника"],["рыбалка","Долина"],["повысить выручку","Постройки"],["конвейер","Производство"],["автополив","site9"],["сохранить","Копии"],["Как заработать","Прилавки"]]:
		await type_query(pair[0])
		check(link(ui.body,pair[1])!=null,"Match "+str(pair))
		check(ui.scroll.scroll_vertical==0,"Reset stale offset")
		layout()
	await type_query("автополив")
	await visible_tap(link(ui.body,"site9"))
	check(ui.page=="Предприятие" and "Откроется на уровне 9" in words(ui.body) and not g.expansion.world.active,"Locked site preview only")
	await tap(ui.back_button)
	check(ui.page==finder.PAGE and finder.query.text=="автополив","Search restored after preview")
	await type_query("рррzzz")
	check("Ничего" in words(ui.body),"No result")
	await visible_tap(named("Показать все занятия"))
	check(finder.filters.visible and finder.query.text.is_empty(),"Clear and recover")
	check(m.money==balance+15 and spot==g.player.position and not g.expansion.nav.target.is_finite(),"No action from typing")
	await type_query("мед")
	await visible_tap(link(ui.body,"Производство"))
	check(ui.page=="Производство" and not finder.query.has_focus(),"Open without keyboard")
	await tap(ui.back_button)
	check(ui.page==finder.PAGE and finder.query.text=="мед" and link(ui.body,"Производство"),"Back restores filter")
	await tap(ui.back_button)
	check(ui.page=="Меню","Back to home")
	await go("Прилавки")
	m.treasury.set_amount(17)
	ui.refresh()
	check("17 монет" in words(ui.body),"Cash hint")
	await tap(ui.body.get_node("Till"))
	check(not ui.modal.visible and g.expansion.nav.target==m.TREASURY,"Direct walk to till")
	g.expansion.nav.stop()
	await tap(g.book.launch)
	g.book._process(.4)
	await settle()
	await tap(link(g.book.tray,finder.PAGE))
	check(ui.page==finder.PAGE and ui.trail.is_empty() and not g.book.open,"Catalog from drawer")
	await tap(ui.return_button)

func browse()->void:
	for size in [Vector2i(390,850),Vector2i(608,648),Vector2i(898,392)]:
		root.size=size
		c.profile.ui15=2
		g.expansion.nav.configure()
		await settle()
		ui.home()
		await settle()
		layout()
		await tap(ui.find_button)
		for n in finder.TOPICS.size():
			await tap(finder.filters.get_child(n))
			check(finder.group==n and ui.trail.size()==1,"Filters are not submenus")
			read_card(finder.filters)
			layout()
			for row in finder.INDEX[n]:
				var b:=link(ui.body,row[0])
				check(b and row[1] in words(b) and row[2] in words(b),"Intent "+str(row))
		ui.close()
	ui.home()
	await settle()
	await tap(ui.find_button)
	var money:int=m.money
	var seen:={}
	for n in finder.INDEX.size():
		await tap(finder.filters.get_child(n))
		for row in finder.INDEX[n]:
			var id:String=row[0]
			if seen.has(id) or id in ["Мебель","Питомцы","Стены и пол"]:continue
			seen[id]=true
			var b:=link(ui.body,id)
			if not b:check(false,"Lost index "+id);return
			ui.scroll.ensure_control_visible(b)
			await settle()
			var y:int=ui.scroll.scroll_vertical
			await tap(b)
			check(ui.page==id and ui.modal.visible and ui.body.get_child_count()>0,"Open "+id+" got "+ui.page)
			check(root.get_visible_rect().encloses(ui.modal.get_global_rect()) and ui.body.size.x<=ui.scroll.size.x+1,"Inside viewport "+id)
			check(m.money==money,"No purchase on opening "+id)
			await tap(ui.back_button)
			check(ui.page==finder.PAGE and finder.group==n and abs(ui.scroll.scroll_vertical-y)<=1,"Back to same position "+id)
			if ui.page!=finder.PAGE:return
	print("Unique non-travel page taps ",seen.size())

func run()->void:
	root.size=Vector2i(390,850)
	await spawn()
	await menu_routes()
	await cleanup()
	await spawn(true)
	await browse()
	await cleanup()
	print("Find24 checks ",checks," taps ",taps," failures ",bad)
	if not bad:print("PASS: screen discovery, keyboard, search and direct menu links")
	quit(1 if bad else 0)
