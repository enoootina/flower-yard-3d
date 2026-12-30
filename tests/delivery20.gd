extends "res://tests/guided19.gd"

func advance_time(seconds:float)->void:
	for tick in roundi(seconds*10):
		x.works.tick(.1)
		f.tick(.1)
	ui.refresh()
	await settle()

func fresh()->void:
	await prepare()
	g.set_process(false)
	ui.show_page("Автопарк")
	await settle()

func reset_farm()->void:
	ui.close()
	g.free()
	await process_frame

func reroute()->void:
	await fresh()
	var t:Dictionary=f.d.fleet[2]
	f.assign(2,8,true,0,true)
	await advance_time(.5)
	check(t.on and t.sale and t.phase==f.DEPOT,"Sale awaiting seedlings")
	await visible_tap(ui.body.get_node_or_null("Truck2"))
	await visible_tap(named("Изменить маршрут"))
	await visible_tap(named("Изменить маршрут"))
	await visible_tap(named("Возить сырьё"))
	await visible_tap(named("Получатель"))
	await visible_tap(named("Автополив"))
	await visible_tap(named("Проверить маршрут"))
	await visible_tap(named("Открыть теплицу"))
	await visible_tap(named("Посеять цветы"))
	await advance_time(10.)
	await visible_tap(named("Забрать"))
	await advance_time(9.)
	check(x.works.stock(8)==4 and t.earned==0 and not t.on,"Old wholesale route never took the four seedlings")
	await tap(ui.back_button)
	check(ui.page=="Автомаршруты" and f.destination==9 and f.selected==2 and not f.sale,"Restored draft")
	check("12 шт." in words(ui.body),"Four batches in preview")
	await visible_tap(named("Запустить маршрут"))
	await advance_time(.3)
	check(t.load==4 and t.phase==f.ROAD,"One approved withdrawal")
	ui.show_page("Районы")
	await settle()
	check("Ася везёт 4 саженца" in words(ui.body) and not "Вырастите" in words(ui.body),"No duplicate supply")
	await visible_tap(ui.body.get_node_or_null("DistrictNext"))
	check(ui.page=="Автопарк" and f.truck19==2,"See the assigned driver")
	x.open_site(9)
	await settle()
	check("Ася везёт" in words(ui.body) and named("Купить сырьё")==null,"No redundant purchase in workshop")
	await advance_time(19.)
	check(x.data.made.has(9) and x.works.stock(9)==3 and x.data.water,"First three tapes enable watering")
	await advance_time(36.)
	check(x.works.stock(9)==12 and t.trips==1 and m.money==161300 and t.earned==0,"All four batches, no extra sale or purchase")
	await reset_farm()

func reserve()->void:
	await fresh()
	var t:Dictionary=f.d.fleet[0]
	x.data.stock[8]=1
	x.works.start(8,false)
	await advance_time(10.)
	f.edit(0,9)
	f.reserve=1
	f.looping=false
	await advance_time(.5)
	check(named("Забрать")!=null,"Ready stock takes priority over reserve")
	await visible_tap(named("Забрать"))
	check(x.works.stock(8)==5 and f.reserve==1 and not t.on,"Keep reserve without dispatching")
	await visible_tap(named("Отправить один раз"))
	await advance_time(.4)
	check(t.load==4 and x.works.stock(8)==1,"Reserve respected")
	await reset_farm()

func blocked()->void:
	await fresh()
	x.data.stock[8]=5
	x.works.start(9,false)
	await advance_time(12.)
	f.assign(2,9,false,0,false)
	await advance_time(8.)
	check(f.d.fleet[2].phase==f.ARRIVED and x.data.orders.size()==1,"Waiting for a busy workshop")
	await visible_tap(ui.body.get_node_or_null("Truck2"))
	check("Заберите партию" in words(ui.body) and not "бригаду" in words(ui.body),"Show the right reason")
	await visible_tap(named("К готовой партии"))
	check(x.choice==9 and ui.page=="Предприятие","Go directly to blocking order")
	await visible_tap(named("Забрать"))
	await advance_time(.4)
	check(x.works.stock(9)==3 and f.d.fleet[2].phase==f.JOB,"Driver continues after pickup")
	await reset_farm()

func queue()->void:
	await fresh()
	for i in 3:f.assign(i,9,false,0,true)
	await advance_time(.2)
	check("Ждут груз 3" in words(ui.body),"Waiting drivers not shown as moving")
	x.data.stock[8]=28
	await advance_time(.3)
	check("В очереди" in words(ui.body.get_node("Truck2")) and "очередь" in f.status(2),"Garage matches driver detail")
	await reset_farm()

func lesson()->void:
	await fresh()
	x.exit_world()
	ui.close()
	c.free=false
	c.level=2
	c.shipments=0
	m.shops[2].open=true
	m.truck_pause=0.
	m.freight_goal=[6,4,0,0,0,0,0,0]
	m.freight_clock=39.7
	var p=g.player
	var plan=g.first17.plan
	p.position=m.DOCK
	for j in 6:
		p.collect(0,p.position)
		plan.freight()
		check(plan.kind==("load" if j==5 else "gather"),"Stack first load "+str(j+1))
	m.loaded=[1,4,0,0,0,0,0,0]
	ui.show_page("Первые шаги")
	await settle()
	for j in 800:m.industry(.1)
	check(m.loaded[0]==1 and m.loaded[1]==4 and is_equal_approx(m.freight_clock,39.7),"Reading preserves first load")
	ui.close()
	m.industry(.5)
	check(is_equal_approx(m.freight_clock,39.2),"Clock resumes outside the lesson")
	await reset_farm()

func run()->void:
	root.size=Vector2i(658,1536)
	await reroute()
	await reserve()
	await blocked()
	await queue()
	await lesson()
	spot.free()
	print("Delivery20 checks ",checks," taps ",taps," errors ",bad)
	if bad==0:print("PASS: driver editing, shipments, production waits, reserve, shared lane and first-load tutorial")
	quit(1 if bad else 0)
