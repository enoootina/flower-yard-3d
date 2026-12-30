extends "res://tests/guided19.gd"

func nested(name:String)->Button:
	return ui.body.find_child(name,true,false) as Button

func peer(dest:String)->void:
	var depth:int=ui.trail.size()
	await visible_tap(link(ui.body,dest))
	check(ui.page==dest and ui.trail.size()==depth,"flat trade navigation "+dest)
	layout()

func trade()->void:
	ui.show_page("Районы")
	await settle()
	await visible_tap(link(ui.body,"Экономика"))
	var before:int=m.money
	for task in ["Цены и спрос","Банк","Оптовики","Отчёт","Экономика","Банк"]:
		await peer(task)
	check(m.money==before and x.economy.bank.fund==0,"No trade from browsing")
	await tap(ui.back_button)
	check(ui.page=="Районы" and x.world.active,"Back to district in a single tap")

func dispatch()->void:
	var before:int=m.money
	await visible_tap(link(ui.body,"Автопарк"))
	check(ui.page=="Автопарк","Direct fleet")
	await visible_tap(nested("TruckAction2"))
	check(ui.page=="Автомаршруты" and f.selected==2 and f.destination==9,"Direct route")
	await visible_tap(nested("RouteMode"))
	check(f.sale,"Draft sale")
	await visible_tap(nested("RouteRepeat"))
	check(not f.looping,"Draft once")
	await visible_tap(nested("RouteDestination"))
	await visible_tap(named("Теплица"))
	check(not f.choosing and not f.options19 and f.destination==8,"Select destination in the preview")
	check(not f.d.fleet[2].on and m.money==before and x.data.orders.is_empty(),"No dispatch until explicit approval")
	await tap(ui.back_button)
	check(ui.page=="Автопарк","Back to fleet")
	f.d.fleet[1].hired=false
	ui.rebuild()
	await settle()
	await visible_tap(nested("TruckAction1"))
	check(ui.page=="Автопарк" and f.d.fleet[1].hired and m.money==before-f.HIRE,"Hire from fleet and stay there")
	await tap(ui.back_button)
	check(ui.page=="Районы","Back to districts")

func batches()->void:
	await visible_tap(named("Все районы"))
	await visible_tap(nested("DistrictSite8"))
	check(ui.page=="Предприятие" and x.choice==8,"Site without zone submenu")
	await visible_tap(named("Посеять цветы"))
	await visible_tap(named("Все производства"))
	check(ui.page=="Производства" and not nested("CollectReady").visible,"Do not collect before completion")
	x.works.tick(10.)
	ui.refresh()
	await settle()
	var amount:int=x.works.stock(8)
	var before:int=m.money
	await visible_tap(nested("CollectReady"))
	check(ui.page=="Производства" and x.data.orders.is_empty() and x.works.stock(8)==amount+4 and m.money==before,"Collect without leaving overview")
	await visible_tap(named("Теплица"))
	var quote:int=x.works.rate(8)
	await visible_tap(nested("SellSpare"))
	check(m.money==before+quote and ui.page=="Предприятие" and x.works.stock(8)==amount+3,"Sell one surplus in place")
	check(nested("SellSpare").disabled,"Protect chapter requirements on quick sale")
	x.data.orders[9]={"amount":3,"left":0.,"carrier":1,"variant":0}
	ui.show_page("Производства")
	await settle()
	check(not nested("CollectReady").visible and x.works.ready_jobs().is_empty(),"Carrier retains its delivery")
	c.guild.state.done=3
	c.guild.remember()
	x.data.seen.append(10)
	var previous:int=x.works.stock(10)
	x.data.orders[8]={"amount":4,"left":0.,"variant":0}
	x.data.orders[10]={"amount":6,"left":0.,"variant":0}
	ui.rebuild()
	await settle()
	await visible_tap(nested("CollectReady"))
	check(x.data.orders.keys()==[9] and x.works.stock(8)==amount+7 and x.works.stock(10)==previous+6,"Group pickup skips truck cargo")
	x.data.orders.clear()

func portfolio()->void:
	c.guild.state.done=23
	c.guild.remember()
	ui.show_page("Компания")
	await settle()
	layout()
	await visible_tap(link(ui.body,"Поглощения"))
	check(ui.page=="Поглощения","Company actions")
	await tap(ui.back_button)
	await visible_tap(link(ui.body,"Бессрочные заказы"))
	check(ui.page=="Бессрочные заказы","Export shortcut")
	layout()
	for page in ["История","Афиша","Праздник уровня","Заказы края","Селекция","Специализация","Поглощения","Загородный сад","Гербарий","Мой бренд"]:
		ui.show_page(page)
		await settle()
		layout()
		check(ui.page==page and ui.body.get_child_count()>0,"Reachable "+page)

func run()->void:
	root.size=Vector2i(390,850)
	await prepare()
	g.set_process(false)
	c.profile.ui15=2
	x.nav.configure()
	await settle()
	await trade()
	await dispatch()
	await batches()
	root.size=Vector2i(608,648)
	await settle()
	await portfolio()
	ui.close()
	if film:spot.get_parent().free()
	else:spot.free()
	g.free()
	await settle()
	print("Business24 checks ",checks," taps ",taps," errors ",bad)
	if bad==0:print("PASS: direct district actions, route preview, order pickup, trade tabs and company")
	quit(1 if bad else 0)
