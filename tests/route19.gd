extends "res://tests/cargo16.gd"
## Level nine, three hired drivers, a full-sized truck and no seedlings.
func named(id:String)->Button:
	return ui.body.get_node_or_null(id)

func hit(first:String)->void:
	for child in ui.body.get_children():
		if child is Button and child.visible and not child.disabled and child.text.begins_with(first):
			child.pressed.emit()
			return
	check(false,"Missing action "+first+" on "+ui.page)

func route_fixture()->void:
	m.money=161300
	c.level=6
	c.sector=4
	c.free=true
	c.guild.state.done=1
	c.guild.remember()
	x.data.seen=[8,9]
	for i in 3:
		f.buy()
		f.hire(i)
		f.upgrade(i)
		f.upgrade(i)
	check(f.d.fleet.size()==3 and c.guild.number()==9,"Level 9 with three drivers")
	ui.show_page("Районы")
	x.open_site(9)
	f.edit(2,9)

func supplies()->void:
	var t:Dictionary=f.d.fleet[2]
	var before:int=m.money
	check(named("RouteAction").text=="Открыть теплицу","Direct help for missing stock")
	check(named("RouteWait").visible,"Opt in to wait for stock")
	for res in [Vector2i(390,850),Vector2i(608,648),Vector2i(658,1536)]:
		root.size=res
		for i in 6:await process_frame
		check(ui.scroll.get_global_rect().grow(1.).encloses(named("RouteAction").get_global_rect()),"Primary visible "+str(res))
		check(ui.body.size.x<=ui.scroll.size.x+1.,"No horizontal scroll "+str(res))
	hit("Открыть теплицу")
	check(ui.page=="Предприятие" and x.choice==8,"Correct supplier")
	check(m.money==before and not t.on and x.data.orders.is_empty(),"No purchase or assignment from opening help")
	m.goods[0]=2
	ui.refresh()
	hit("Посеять цветы")
	ui.back()
	check(ui.page=="Автомаршруты" and f.destination==9 and f.selected==2,"Back preserves draft")
	check("Готовится" in ui.body.find_child("RouteHint",true,false).text,"Pending batch timer")
	step(10.)
	ui.refresh()
	hit("Забрать")
	check(x.works.stock(8)==4 and not t.on,"Collect manual batch without sending truck")
	check(not named("RouteWait").visible,"No waiting option once ready")
	hit("Запустить маршрут")
	check(ui.page=="Автопарк" and t.on and t.n==9,"Route activated")
	step(1.)
	check(t.phase==f.ROAD and t.load==4,"Truck loaded only once")
	step(60.)
	check(x.works.stock(9)==12 and t.trips==1,"Delivered and processed four batches")

func options_and_wait()->void:
	f.edit(1,9)
	hit("Изменить маршрут")
	hit("Получатель")
	check(f.choosing,"Choose enterprise")
	ui.back()
	check(f.options19 and not f.choosing,"Back returns to settings")
	hit("Продавать")
	hit("Рейсы")
	hit("Оставлять")
	hit("Проверить маршрут")
	var t:Dictionary=f.d.fleet[1]
	check(f.sale and not f.looping and f.reserve==1 and not t.on,"Settings only stage a draft")
	x.data.stock[9]=1
	ui.refresh()
	check("Изменить запас" in named("RouteAction").text,"Reserve explained")
	named("RouteAction").button_down.emit()
	x.data.stock[9]=3
	ui.refresh()
	named("RouteAction").pressed.emit()
	check(not t.on and named("RouteAction").text=="Отправить один раз","Changing stock does not repurpose the tap")
	x.data.stock[9]=1
	ui.refresh()
	hit("Отправить, когда")
	step(.5)
	check(t.on and t.phase==f.DEPOT and x.works.stock(9)==1,"Wait without touching reserve")
	x.data.stock[9]=4
	step(9.)
	check(not t.on and t.trips==1 and t.earned>0 and x.works.stock(9)==1,"Sell one load and leave agreed reserve")
	f.edit(0,8)
	hit("Проверить склад")
	check(ui.page=="Запасы" and not f.d.fleet[0].on,"Raw farm stock can be checked")

func run()->void:
	open()
	route_fixture()
	await supplies()
	options_and_wait()
	m.saving=false
	g.free()
	await process_frame
	DirAccess.remove_absolute(ProjectSettings.globalize_path(file))
	print("Route19 checks ",checks," failures ",bad)
	print("PASS: missing stock, supplier and Back, pickup, dispatch, queued wholesale, stale input and reserve" if not bad else "FAILED")
	quit(1 if bad else 0)
