extends "res://tests/menus.gd"
## Walk the optional paths using real viewport touches. Purchases, harvests
## and transfers must remain explicit when an earlier submenu is skipped.

func find_action(label:String)->Button:
	for b in ui.body.find_children("*","Button",true,false):
		if b.text.begins_with(label):return b
	return null

func press(label:String)->void:
	await settle()
	var b:=find_action(label)
	check(b!=null and not b.disabled,ui.page+" missing "+label)
	if not b or b.disabled:return
	ui.scroll.ensure_control_visible(b)
	await settle()
	layout()
	check(ui.scroll.get_global_rect().grow(1.).encloses(b.get_global_rect()),"Off screen "+label)
	await tap(b)

func garden()->void:
	var e=g.estate
	ui.show_page("Усадьба")
	await press("Войти в сад")
	check(e.inside and e.walk_goal==e.GROVES[0],"First step identifies a flower")
	for i in 2:
		g.player.position=e.ORIGIN+e.GROVES[i]
		e.handle_input(0.)
	e.open_hub()
	var gems:int=c.profile.gems
	await press("Посадить")
	check(ui.page=="Усадьба" and not e.data.beds[0].is_empty(),"Plant from garden hub")
	check(find_action("Ещё").disabled,"No early harvest")
	e.timers(20.)
	ui.refresh()
	await press("Собрать")
	check(ui.page=="Усадьба" and e.data.stock[3]==1 and c.profile.gems==gems+3,"Harvest without a detour")
	await press("Войти в дом")
	check(e.rooms.active and not ui.modal.visible,"Enter home directly")
	e.open_hub()
	await press("Переставить")
	check(ui.page=="Расстановка" and ui.trail.size()==1,"Directly manage placed items")
	var before:int=m.money
	for page in ["Питомцы","Мебель","Стены и пол","Витрина наград","Комнаты"]:
		await press(e.rooms.ROOMS_BAR[page])
		check(ui.page==page and ui.trail.size()==1 and m.money==before,"Change room tab without purchasing")
	await tap(ui.back_button)
	check(ui.page=="Мой дом","One Back from room tabs")
	e.leave()
	e.pages.in_house("Питомцы")
	await settle()
	check(ui.page=="Питомцы" and e.rooms.active and m.money==before,"Search shortcut enters exact page for free")
	e.leave()

func travel()->void:
	var v=g.valley
	var o=v.outlands
	ui.show_page("Долина")
	await press("Фруктовая долина")
	check(v.zone==3 and not ui.modal.visible,"Visit without opening outskirts")
	ui.show_page("Долина")
	await press("Торговый городок")
	check(v.zone==5,"Direct second trip")
	g.player.position=v.ORIGIN+o.points.caravan
	o.d.stock[0]=6
	v.use()
	var before:int=m.money
	for i in 2:
		await press("Фрукты")
		check(ui.page=="Караван" and o.fruits()==3*(1-i) and m.money==before+33*(i+1),"Trade again without reopening")
	await press("К яблоням")
	check(v.zone==3 and o.prompt(v.target)=="Яблоки","Find raw materials after trading")
	v.leave()
	before=m.money
	ui.show_page("Гараж")
	await press("Поехать бесплатно")
	check(v.zone==5 and v.target==o.points.garage and m.money==before,"Garage guidance without buying")
	g.player.position=v.ORIGIN+o.points.shop
	v.use()
	o.d.stock[1]=5
	ui.rebuild()
	await settle()
	layout()
	v.leave()

func errands()->void:
	var v=g.valley
	ui.show_page("Поручения")
	await press("Поговорить")
	check(v.zone==0 and v.follow_resident>=0 and v.target.is_finite(),"Point directly to a resident")
	v.tick(.15)
	ui.show_page("Встречи")
	await press("Просьбы")
	check(ui.page=="Знакомства" and v.village.chat==0,"Open the specific resident in one tap")
	await tap(ui.back_button)
	check(ui.page=="Встречи","Back to village")
	ui.show_page("Поручения")
	await press("Собрать продукцию")
	check(v.zone==1 and v.target.is_finite(),"Guide to a working ranch plot")
	g.player.position=v.ORIGIN+v.target
	ui.show_page("Хозяйство")
	await press("Коровы")
	check(ui.page=="Хозяйство" and v.ranch.data.timers[0]>0,"Keep pen open after feeding")
	await press("Коровы")
	check(v.ranch.data.care[0] and ui.page=="Хозяйство","Pet immediately")
	check(find_action("Коровы").disabled,"No early milk collection")
	v.passive(60.)
	ui.refresh()
	await press("Коровы")
	check(ui.page=="Хозяйство" and v.ranch.stock(0)==2,"Collect bonus milk in place")
	v.leave()
	ui.show_page("Поручения")
	await press("Поймать")
	check(v.zone==0 and v.village.prompt(v.target)=="Забросить","Direct fishing route")
	v.data.tasks.fish=2
	ui.show_page("Поручения")
	var before:int=m.money
	await press("Поймать")
	check(m.money==before+45 and find_action("Поймать").disabled and ui.page=="Поручения","Collect only once")
	v.leave()

func journey()->void:
	ui.show_page("Путешествия")
	await press("Прованс")
	check(g.voyage.active,"Trip open")
	g.estate.open_hub()
	await press("К цели")
	check(g.voyage.destination.is_finite() and not ui.modal.visible,"Trip objective before details")
	g.voyage.leave()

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
	await settle()
	await garden()
	root.size=Vector2i(608,648)
	await settle()
	await travel()
	root.size=Vector2i(898,392)
	await settle()
	await errands()
	await journey()
	g.free()
	await settle()
	print("Explore24 checks ",checks," taps ",taps," failures ",bad)
	if bad==0:print("PASS: direct garden, home tabs, travel, trading and guided daily tasks")
	quit(1 if bad else 0)
