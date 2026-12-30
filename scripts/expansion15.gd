extends RefCounted
## New production is saved inside the current farm slot. Account-wide collections
## and the empire are part of the passport, like the garden and achievements.
var world=preload("res://scripts/district15.gd").new()
var economy=preload("res://scripts/economy15.gd").new()
var works=preload("res://scripts/works15.gd").new()
var nav=preload("res://scripts/nav15.gd").new()
var g
var c
var m
var ui
var data:Dictionary={}
var shared:Dictionary={}
var ready:=false
var age:=0.
var button_clock:=0.
var choice:=8
var group:=-1
const MONEY:=["Экономика","Цены и спрос","Оптовики","Банк","Отчёт","Империя"]
const LOCAL:=["Районы","Карта района","Предприятие","Производства","Заказы края","Селекция","Специализация","Праздник уровня","Команда","Управление игрой","Подсказки фермы"]
const TITLES:=["Теплица","Автополив","Фруктовая плантация","Соковый завод","Ранчо","Молочный завод","Пристань","Катер","Гараж","Питомник","Торговый город","Пекарня","Ресторан","Гостиница","Селекция","Логистический центр","Вокзал","Грузовой поезд","Морской порт","Международная торговля","Цветочный дворец","Аэропорт","Цветочная империя","Загородный особняк","Земельные участки","Торговая сеть","Турнир фермеров"]
const EARLY:=["Пионы","Флорист","Погрузка","Варенье","Пасека","Парфюмерия","Фестиваль"]
func setup(game)->void:
	g=game
	m=g.market
	c=m.campaign
	ui=m.region_menu
	if not c.profile.get("frontier") is Dictionary:c.profile.frontier={}
	shared=c.profile.frontier
	data.merge({"adaptive":true,"branch":-1,"orders":{},"made":{},"stock":{},"book":[],"cups":[],"breed":[],"variety":0,"seen":[],"entries":{},"hybrid":0,"helper":false,"queued":{},"milestones":{},"events":{},"batch":0})
	for k in ["orders","made","stock","entries","queued","milestones","events"]:
		if not data[k] is Dictionary:data[k]={}
	for k in ["book","cups","breed","seen"]:
		if not data[k] is Array:data[k]=[]
	works.setup(game)
	economy.setup(game)
	world.setup(game)
	nav.setup(game)
	ready=true
	nav.configure()
	away_changed()

func unlocked(n:int)->bool:
	if not ready or n<1 or n>34:return false
	if n>30:return c.guild.finished() or c.profile.guild_best.max()>=30
	return n<=c.guild.number()
func title(n:int)->String:
	if n<8:return EARLY[clampi(n-1,0,6)]
	return TITLES[clampi(n-8,0,TITLES.size()-1)]
func site_label(n:int)->String:
	return ("Ур. %d"%n if n<=30 else "После финала")+"   ·   "+title(n)
func tick(dt:float)->void:
	if not ready:return
	age+=dt
	nav.tick(dt)
	economy.tick(dt)
	works.tick(dt)
	if world.active:
		button_clock-=dt
		if button_clock<=0:
			button_clock=.13
			nav.refresh_trip()
		if age>8. and m.dirty:
			age=0.
			m.save_game()
func leave_farm_views()->void:
	if g.valley.zone>=0:g.valley.leave()
	elif g.voyage.active:g.voyage.leave()
	elif g.estate.inside:
		if g.estate.rooms.active:g.estate.rooms.leave()
		g.estate.leave()
func visit(n:int,drive:=false)->void:
	if not ready or n<8 or n>34:return
	if not unlocked(n):
		open_site(n)
		return
	if world.riding:return
	leave_farm_views()
	group=-1
	nav.stop()
	g.controls.release()
	g.book.reset_view()
	ui.close()
	choice=n
	if drive and world.active:world.ride(n)
	else:world.enter(n)
	away_changed()
func exit_world()->void:
	if world.active:
		world.leave()
		away_changed()
func away_changed()->void:
	if not ready:return
	g.controls.release()
	g.book.clear_panel()
	nav.stop()
	g.estate.refresh_bar()
	if world.active:
		for node in [g.estate.actions,g.estate.mini,m.hud.toggle,ui.nav,m.hud.zoom_button,m.daylife.context,m.life.day_button,m.life.help_button,g.guide]:
			node.hide()
		for a in g.route_marks:a.hide()
		m.hud.pad_title=""
		m.hud.depot_near=false
		m.hud.sleep_point=null
	nav.refresh_trip()
	ui.refresh()
func open_site(n:int)->void:
	if n<8 or n>34:return
	if n!=choice:ui.scroll.scroll_vertical=0
	choice=n
	if world.active and world.reached()==n and unlocked(n) and not data.seen.has(n):
		data.seen.append(n)
		m.dirty=true
	ui.show_page("Предприятие")
func home_link(host)->void:
	if not ready:return
	var n:int=c.guild.number()
	var caption:="Районы   ·   с 8 уровня"
	if n>=8:caption="Районы   ·   "+title(n)
	if c.guild.finished():caption="Районы   ·   Управление империей"
	var b=host.button(host.body,caption,ui.show_page.bind("Районы"))
	b.custom_minimum_size.y=82
	b.add_theme_color_override("font_color",Color("#ffdd90"))
func current_site(host)->void:
	if not ready:return
	var n:int=c.guild.number()
	host.button(host.body,"Открыто   ·   "+title(n)+"   ›",open_site.bind(n))
	if n%5==0:host.button(host.body,works.event_name(n)+"   ·   Кубок",ui.show_page.bind("Праздник уровня"))
	if n<30:host.info("Далее   ·   "+title(n+1),23)
	else:host.info("За финал откроются поместье, торговая сеть и турнир.",23)
func handles(page:String)->bool:
	return page in LOCAL or page in MONEY
func menu(host,page:String)->void:
	if not ready:return
	if page in MONEY:
		economy.panel(host,page)
		return
	match page:
		"Районы":directory()
		"Карта района":nav.local_map()
		"Предприятие":site()
		"Команда":nav.staff()
		"Управление игрой":nav.settings()
		"Подсказки фермы":nav.alerts()
		_:works.page(page)
func directory()->void:
	if world.active:
		ui.button(ui.body,"На ферму   ·   "+c.REGIONS[c.region],back_home)
	elif c.guild.number()<8:ui.info("После фестиваля на 7-м уровне откроется теплица. Каждый новый уровень добавляет предприятие. Прежние районы долины по-прежнему доступны.",25)
	var lv:int=c.guild.number()
	if lv>=8:
		ui.button(ui.body,"Уровень %d   ·   %s   ›"%[lv,title(lv)],open_site.bind(lv))
		ui.button(ui.body,"Мои производства   ·   "+str(data.orders.size())+" в работе",ui.show_page.bind("Производства"))
		ui.button(ui.body,"Заказы края   ·   Сдать продукцию",ui.show_page.bind("Заказы края"))
		ui.button(ui.body,"Специализация   ·   "+works.branch_text(),ui.show_page.bind("Специализация"))
	if unlocked(31):ui.button(ui.body,"Империя   ·   Бизнес и турнир",ui.show_page.bind("Империя"))
	if lv>=5:ui.button(ui.body,"События   ·   %d из 6 кубков"%data.cups.size(),ui.show_page.bind("Праздник уровня"))
	ui.button(ui.body,"Экономика   ·   Цены, опт, банк",ui.show_page.bind("Экономика"))
	var cur:=group
	if cur==-1:cur=world.zone if world.active else world.region(maxi(8,lv))
	for i in world.ZONES.size():
		var count:=0
		var members:=[]
		for n in range(8,35):
			if world.region(n)!=i:continue
			members.append(n)
			if unlocked(n):count+=1
		ui.button(ui.body,("−  " if cur==i else "+  ")+world.ZONES[i]+"     %d/%d"%[count,members.size()],fold.bind(i,cur))
		if cur!=i:continue
		for n in members:
			var txt:=site_label(n)
			if not unlocked(n):txt+="    ·    Позже"
			elif data.orders.has(n):txt+="    ·    Заказ"
			else:txt+="    ›"
			ui.button(ui.body,txt,open_site.bind(n))
	ui.button(ui.body,"Путь фермы   ·   Все открытия",ui.show_page.bind("Путь фермы"))
func fold(i:int,cur:int)->void:
	group=-2 if cur==i else i
	ui.rebuild()
func back_home()->void:
	ui.close()
	exit_world()
func site()->void:
	var n:=choice
	var z:int=world.region(n)
	ui.status.text=title(n)
	ui.info(world.ZONES[z]+"    ·    "+("Уровень %d"%n if n<=30 else "После 30 уровня"),26)
	if n<=30:ui.info(works.note(n),24)
	if not unlocked(n):
		ui.info("Завершите все 30 уровней хотя бы в одном регионе." if n>30 else "Откроется на уровне %d. Сейчас вы на уровне %d."%[n,c.guild.number()],28)
		ui.button(ui.body,"Моя цель",ui.show_page.bind("Кампания"))
		return
	var here:bool=world.active and world.zone==z
	if here and world.reached()!=n:ui.button(ui.body,"Дойти до входа",world.aim.bind(n))
	if not here or not world.active:
		ui.button(ui.body,"Отправиться   ·   "+world.ZONES[z],visit.bind(n))
		if world.active:
			ui.button(ui.body,"Ехать по трассе   ·   Собрать груз",visit.bind(n,true))
			ui.info("Ведите пальцем влево и вправо. За каждый ящик — от 10 монет. При пропуске поездки бонус сгорает.",23)
	if not data.seen.has(n) and n not in shared.get("network",{}).get("visited",[]):
		ui.info("У входа нажмите золотую кнопку с названием предприятия. Затем оно станет доступно с любой точки карты.",24)
		return
	if n>=31:
		economy.empire(ui,n)
		g.edition.buildings.site_link(ui,n)
		return
	works.site(n)
	g.edition.buildings.site_link(ui,n)
	g.edition.cargo.site_link(ui,n)
	if here:ui.button(ui.body,"Ехать по трассе   ·   Другие районы",ui.show_page.bind("Районы"))
	ui.button(ui.body,"Все производства",ui.show_page.bind("Производства"))
func retail(k:int,base:int)->int:
	if not ready:return base
	var bonus:=0.
	if data.branch==0 and k<=2:bonus=.18
	if data.branch==1 and k>=3:bonus=.14
	if data.branch==2:bonus=.06
	if data.made.has(18):bonus+=.04
	if data.made.has(30):bonus+=.08
	return roundi(base*(1.+bonus))
