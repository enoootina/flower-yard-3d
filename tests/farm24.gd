extends "res://tests/menu17.gd"
## Walk the worker tabs, machine list and promotional board through real taps.
## Only the isolated farm budget, harvest and unlocked level are set directly.

func tap_named(prefix:String)->void:
	var b:Button
	for child in ui.body.find_children("*","Button",true,false):
		if child.text.begins_with(prefix):
			b=child
			break
	check(b!=null,"missing "+prefix)
	if b:await visible_tap(b)

func tab(id:String)->void:
	var tabs:=ui.body.get_node("TeamTabs") as HBoxContainer
	var history:Array=ui.trail.duplicate()
	for btn in tabs.get_children():
		if btn.get_meta("team_page")==id:
			await visible_tap(btn)
			check(ui.page==id and ui.trail==history,"sibling tab "+id)
			layout()
			return
	check(false,"missing tab "+id)

func team()->void:
	ui.show_page("Запасы")
	ui.show_page("Команда")
	await settle()
	layout()
	await tap_named("Нанять сборщика")
	var gatherer=m.workers[0]
	await tap_named("Нанять грузчика")
	var porter=m.workers[1]
	var wallet:int=m.money
	check(ui.page=="Команда" and m.workers.size()==2,"hire both in place")
	await visible_tap(ui.body.get_node("WorkerSkill").get_child(2))
	check(gatherer.get_meta("skill")==2,"direct skill")
	await visible_tap(ui.body.get_node("Roster").get_child(1))
	await tap_named("Назначить управляющим")
	check(g.edition.town.staff.manager==1,"assign manager on one page")
	await tab("Бригады")
	await visible_tap(ui.body.get_node("Area_worker1").get_child(3))
	check(porter.get_meta("assignment")==3,"choose any area")
	await tab("Смена на ферме")
	await tap_named("Работа в отъезде")
	check(g.valley.shift.state.active,"away switch")
	await tab("Люди и доставка")
	await visible_tap(ui.body.get_node("Priority").get_child(2))
	check(m.mode==2,"workshop priority")
	m.goods[0]=4
	ui.refresh()
	await settle()
	await visible_tap(ui.body.get_node("Dispatch_mill"))
	check(ui.page=="Люди и доставка" and m.daylife.dispatch.has(porter),"one run, panel remains open")
	check(ui.body.get_node("Dispatch_mill").disabled,"prevent repeated dispatch")
	await tab("Команда")
	check(m.money==wallet,"all toggles and selections free")
	await tap(ui.back_button)
	check(ui.page=="Запасы","one Back for all staff tabs")
	ui.close()

func crew_panel()->void:
	var h=g.controls
	await tap(h.toggle)
	check(h.panel.is_visible_in_tree() and root.get_visible_rect().encloses(h.panel.get_global_rect()),"crew panel on screen")
	var first=m.workers[0]
	first.rest="sleep"
	h.update_menu()
	await settle()
	var scroll:ScrollContainer=h.gather.get_parent().get_parent()
	scroll.ensure_control_visible(h.wake_button)
	await settle()
	await tap(h.wake_button)
	check(first.rest=="" and h.panel.visible,"wake in place")
	scroll.ensure_control_visible(h.priority)
	await settle()
	await tap(h.priority.get_child(1))
	check(m.mode==1 and h.panel.visible,"priority on crew panel")
	for btn in h.panel.find_children("*","Button",true,false):
		if btn.get_meta("team_page","")=="Бригады":
			scroll.ensure_control_visible(btn)
			await settle()
			await tap(btn)
			break
	check(ui.page=="Бригады" and not h.panel.visible,"shortcut from crew panel")
	ui.close()

func harvest()->void:
	var d=m.daylife
	d.context.text="Витрина дня"
	g.player.position=d.board.position
	d.interact()
	await settle()
	check(ui.page=="Сад и торговля","open directly from board")
	await visible_tap(ui.body.find_child("Advertise1",true,false))
	check(d.state.feature==1 and ui.page=="Сад и торговля","one daily advertisement")
	check(not ui.body.find_child("Advertise1",true,false),"no second ad today")
	await visible_tap(ui.body.get_node("PlantChoice").get_child(2))
	check(d.state.plant==2 and ui.page=="Сад и торговля","plant without closing")
	d.custom_patch.age=5.
	await visible_tap(ui.body.get_node("PlantChoice").get_child(1))
	check(d.state.get("next_plant",-1)==1 and d.state.plant==2,"preserve the current crop")
	await visible_tap(ui.body.get_node("PlantChoice").get_child(2))
	check(not d.state.has("next_plant") and d.custom_patch.age==5.,"cancel queue without cutting")
	layout()
	ui.close()

func automation()->void:
	ui.show_page("Производство")
	await settle()
	var price:int=g.machines.cost("mill")
	var wallet:int=m.money
	var b:=ui.body.get_node_or_null("Machine_mill") as Button
	check(b!=null,"line beside the recipe")
	if b:await visible_tap(b)
	check(g.machines.enabled("mill") and m.money==wallet-price and ui.page=="Производство","buy from recipe in place")
	ui.show_page("Техника")
	await settle()
	layout()
	await visible_tap(ui.body.get_node("Machine_mill"))
	check(not g.machines.enabled("mill") and m.money==wallet-price,"same owned conveyor on both pages")
	ui.close()

func input_options()->void:
	ui.show_page("Управление игрой")
	await settle()
	await visible_tap(ui.body.get_node("StickSize").get_child(3))
	check(c.profile.stick15==3 and ui.page=="Управление игрой","direct joystick size")
	await visible_tap(ui.body.get_node("DisplaySize").get_child(0))
	check(c.profile.ui15==0 and ui.page=="Управление игрой","direct menu size")
	await visible_tap(ui.body.get_node("DisplaySize").get_child(2))
	check(c.profile.ui15==2,"return to large labels")
	ui.close()

func run()->void:
	root.size=Vector2i(390,850)
	g=load("res://scenes/garden.tscn").instantiate()
	g.persist_trade=false
	root.add_child(g)
	g.set_physics_process(false)
	g.player.set_physics_process(false)
	m=g.market
	m.audio.set_enabled(false)
	ui=m.region_menu
	c=m.campaign
	c.profile.ui15=2
	c.level=4
	c.sector=4
	m.money=8500
	m.refresh_pads()
	m.bought(m.pads.open1)
	m.bought(m.pads.open2)
	m.florist=true
	m.apply_sector()
	m.daylife.tick(.2)
	await settle()
	await team()
	await crew_panel()
	await harvest()
	await automation()
	await input_options()
	for i in 6:m.hire("porter")
	for i in 4:m.hire("gatherer")
	for i in 3:m.hire("seller",i)
	for dim in [Vector2i(390,850),Vector2i(608,648),Vector2i(898,392)]:
		root.size=dim
		g.expansion.nav.configure()
		for page in ["Команда","Сад и торговля","Смена на ферме","Бригады","Люди и доставка","Площадь и вокзал","Техника","Управление игрой"]:
			ui.show_page(page)
			await settle()
			layout()
			ui.close()
	g.free()
	print(("FAIL: " if bad else "PASS: ")+"farm24 · %d checks, %d taps, %d failures"%[checks,taps,bad])
	quit(1 if bad else 0)
