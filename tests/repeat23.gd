extends "res://tests/menus.gd"
## Buy consecutive tiers through the actual touch controls, on a temporary farm.
var last_tap:=Vector2.ZERO

func find_action(prefix:String)->Button:
	for node in ui.body.find_children("*","Button",true,false):
		if node.text.begins_with(prefix):return node
	return null

func buy(prefix:String,price:int,again:=false)->void:
	await settle()
	var b:=find_action(prefix)
	check(b!=null and not b.disabled,"Missing offer "+prefix+" on "+ui.page)
	if not b or b.disabled:return
	if not again:
		ui.scroll.ensure_control_visible(b)
		await settle()
		last_tap=b.get_global_rect().get_center()
	else:
		check(b.get_global_rect().has_point(last_tap),"Repeat tap must still hit "+prefix)
	check(ui.scroll.get_global_rect().has_point(b.get_global_rect().get_center()),"Offer moved out of view "+prefix)
	var page:String=ui.page
	var history:Array=ui.trail.duplicate(true)
	var balance:int=m.money
	await tap(b)
	check(m.money==balance-price,"Charged exactly once for "+prefix)
	check(ui.modal.visible and ui.page==page and ui.trail==history,"Keep page and history for "+prefix)
	check(ui.current_detail.text.begins_with(g.controls.short_number(m.money)),"Refresh balance for "+prefix)

func home()->void:
	var e=g.estate
	e.enter()
	ui.show_page("Усадьба")
	ui.show_page("Дом и одежда")
	for i in e.HOME_COST.size():
		await buy("Улучшить дом",e.HOME_COST[i],i>0)
		check(e.data.home==i+2 and e.terrace_time==0.,"House level and camera")
	check(not find_action("Улучшить дом"),"No charge after level five")
	await tap(ui.back_button)
	check(ui.page=="Усадьба" and e.inside,"One Back returns to the garden menu")
	var r=e.rooms
	r.enter()
	ui.show_page("Мой дом")
	ui.show_page("Стены и пол")
	for k in 2:
		await buy(r.SURFACE[k][1],r.RATE[k][1])
		await buy(r.SURFACE[k][2],r.RATE[k][2])
		await buy(r.SURFACE[k][1],0)
		check(r.state.rooms[0][["wall","floor"][k]]==1,"Reapply a purchased finish for free")
	ui.show_page("Питомцы")
	for i in 2:
		await buy(r.PETS[i],r.PET_PRICE[i])
		var owned:=find_action(r.PETS[i])
		check(owned and owned.disabled and r.state.pets[i],"Pet purchased once")
	await tap(find_action("Позвать питомцев"))
	check(not ui.modal.visible and r.cuddle>0.,"Explicit pet interaction returns to the room")
	e.leave()

func equipment()->void:
	c.level=4
	c.sector=4
	c.structures["perfume"]=true
	m.shops[2].open=true
	ui.show_page("Площадь и вокзал")
	await buy("Открыть восточную калитку",c.challenge(200))
	check(m.daylife.state.gate and not find_action("Открыть восточную калитку"),"Gate complete")
	var tech=g.machines
	ui.show_page("Техника")
	await buy(tech.title("sprinklers"),tech.cost("sprinklers"))
	for i in 3:
		await buy(tech.title("freight"),tech.cost("freight"),i>0)
		check(tech.state.freight==i+1,"Freight level")
	var last:=find_action(tech.title("freight"))
	check(last and last.disabled and "4/4" in last.text,"Freight limit")

func hiring_layout()->void:
	var row:Rect2=ui.scroll.get_global_rect().grow(1.)
	for label in ["Нанять сборщика","Нанять грузчика"]:
		var b:=find_action(label)
		check(row.encloses(b.get_global_rect()),"Hiring fits the screen "+label)
		var space:Vector2=b.size-b.get_theme_stylebox("normal").get_minimum_size()
		var font:Font=b.get_theme_font("font")
		var size:=font.get_multiline_string_size(b.text,b.alignment,space.x,b.get_theme_font_size("font_size"))
		check(size.x<=space.x+1. and size.y<=space.y+1.,"Visible hiring label "+b.text)

func team()->void:
	c.profile["ui15"]=2
	ui.show_page("Команда")
	var gatherer:="Нанять сборщика"
	var porter:="Нанять грузчика"
	check(find_action(gatherer).disabled and find_action(porter).disabled,"Hiring before level 2")
	c.level=1
	c.sector=1
	var wallet:int=m.money
	m.money=m.hire_cost(0)-1
	ui.rebuild()
	await settle()
	hiring_layout()
	check(find_action(gatherer).disabled and "Не хватает 1" in find_action(gatherer).text,"Hiring shortfall")
	m.money=wallet
	ui.refresh()
	for i in m.hire_cap(0):
		await buy(gatherer,m.hire_cost(0),i>0)
		check(m.workers.size()==i+1 and not g.controls.panel.visible,"Hire directly from the team")
	check(find_action(gatherer).disabled and not find_action(porter).disabled,"Independent hiring limits")
	root.size=Vector2i(898,392)
	ui.show_page("Сотрудники")
	await settle()
	hiring_layout()
	for i in m.hire_cap(1):
		await buy(porter,m.hire_cost(1),i>0)
		check(m.workers.back().role=="porter","Hire directly from staff")
	check(find_action(porter).disabled,"Porter limit")
	var worker=m.workers[0]
	worker.set_meta("xp",150)
	ui.refresh()
	for i in 4:
		await buy("Повысить",0,i>0)
		check(worker.get_meta("grade")==i+1,"Consecutive promotions on one staff card")
	await tap(ui.back_button)
	check(ui.page=="Команда","Return to team after recruitment and promotions")

func manor()->void:
	var e=g.expansion.economy
	c.profile.guild_best[0]=30
	e.group.visited.append(31)
	m.money=95000
	ui.show_page("Империя")
	g.expansion.open_site(31)
	for i in e.ESTATE_COST.size():
		await buy("Построить",e.ESTATE_COST[i],i>0)
		check(e.group.house==i+1 and g.expansion.choice==31,"Stay on the manor upgrade")
	check(not find_action("Построить"),"Manor limit")
	for site in [32,33]:
		e.group.visited.append(site)
		g.expansion.open_site(site)
		var title:="Купить участок" if site==32 else "Открыть магазин"
		for i in 3:
			await buy(title,e.realty_cost(0,site),i>0)
		check(not find_action(title) and g.expansion.choice==site,"Property limit "+title)
	check(not find_action("Нанять управляющего").get_global_rect().has_point(last_tap),"Last shop cannot trigger manager hire")
	await buy("Нанять управляющего",e.realty_cost(0,35))
	check(e.group.manager[0],"Manager hired")

func run()->void:
	root.size=Vector2i(392,898)
	g=load("res://scenes/garden.tscn").instantiate()
	g.persist_trade=false
	root.add_child(g)
	g.set_physics_process(false)
	g.player.set_physics_process(false)
	m=g.market
	m.audio.set_enabled(false)
	c=m.campaign
	ui=m.region_menu
	m.money=9900
	await home()
	await team()
	await equipment()
	await manor()
	check(taps==41,"All purchase and navigation scenarios ran")
	g.free()
	print(("FAIL: " if bad else "PASS: ")+"repeat purchases · %d checks, %d taps, %d failures"%[checks,taps,bad])
	quit(1 if bad else 0)
