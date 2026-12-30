extends Node3D
## Only the current outlying district is materialised. The farm simulation is
## optional while away, as it is in the garden. Production in the valley
## continues in active game time, one shared ledger for all three farms.
const ORIGIN:=Vector3(187.,0,-161.)
const START:=Vector3(0,0,8.5)
const ZONES:=["Речная слобода","Пастбища","Мастерские","Фруктовая долина","Озёрный край","Торговый городок"]
const PAGES:=["Смена на ферме","Знакомства","Долина","Хозяйство","Ателье","Встречи","Планировка","Фотокамера","Копии","Восстановление","Поручения","Местный рынок","Бригады","Перестановка","Окрестности","Гараж","Маршрут","Свои лавки","Аукцион","Караван","Прокат"]
const Art=preload("res://scripts/riverside.gd")
var g
var e
var m
var c
var ui
var data:Dictionary
var zone:=-1
var map:=Node3D.new()
var landscape:=Node3D.new()
var village:=preload("res://scripts/village.gd").new()
var shift:=preload("res://scripts/away.gd").new()
var ranch:=preload("res://scripts/ranch.gd").new()
var outlands:=preload("res://scripts/outlands.gd").new()
var editor:=preload("res://scripts/parcel.gd").new()
var kit:=preload("res://scripts/album.gd").new()
var portable:=preload("res://scripts/portable.gd").new()
var target:=Vector3.INF
var action:Button
var last_text:=""
var rings:MeshInstance3D
var ui_clock:=0.
var day_clock:=0.
var subjects:={}
var frame_t:=0.
func setup(game)->void:
	g=game
	e=g.estate
	m=g.market
	c=m.campaign
	ui=m.region_menu
	g.add_child(self)
	data=c.profile.get("valley",{})
	c.profile.valley=data
	data.merge({"fish":0,"forage":0,"visits":[0,0,0],"tasks":{},"placements":{},"objects":{},"clothes":[-1,-1,-1,-1,-1],"owned":[],"style":false})
	map.position=ORIGIN
	add_child(map)
	map.hide()
	map.add_child(landscape)
	map.add_child(outlands)
	outlands.setup(self)
	map.add_child(ranch)
	map.add_child(village)
	ranch.setup(g)
	village.setup(self)
	shift.setup(self)
	kit.setup(self)
	portable.setup(self)
	editor.setup(self)
	action=ui.button(e.actions,"Осмотреть",use)
	e.actions.move_child(action,1)
	action.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	action.add_theme_font_size_override("font_size",25)
	action.focus_mode=Control.FOCUS_NONE
	action.hide()
	var a:=Art.new()
	for i in 12:
		var t:=TAU*i/12.
		a.shape("box",Vector3(.82*cos(t),.1,.82*sin(t)),Vector3(.145,.055,.34),Color("#ffe998"),Vector3(0,-t,0))
	rings=Art.instance(map,a.finish())
	rings.hide()
	roll()
	kit.wear()
	kit.auto_copy()
func roll()->void:
	var stamp:=Time.get_date_string_from_system()
	if data.tasks.get("day","")<stamp:
		data.tasks={"day":stamp,"fish":0,"ranch":0,"friend":0,"taken":[]}
func increase(key:String)->void:
	roll()
	data.tasks[key]=int(data.tasks.get(key,0))+1
	m.dirty=true
func reward(key:String)->void:
	roll()
	if not data.tasks.has(key) or data.tasks.taken.has(key) or data.tasks[key]<goal(key):return
	data.tasks.taken.append(key)
	m.change_money(45)
	c.change_gems(1)
	m.audio.cue("coin")
	e.save()
	ui.rebuild()
func goal(key:String)->int:return {"fish":2,"ranch":4,"friend":3}.get(key,99)
func site(id:String,at:Vector3,area:Vector2,title:String)->Vector3:
	var adjusted:Vector3=data.placements.get(id,at)
	subjects[id]={"at":adjusted,"home":at,"size":area,"title":title}
	return adjusted
func start(zone_id:int)->void:
	if zone_id<0 or zone_id>=ZONES.size() or e.chosen>=0 or (e.inside and zone<0):return
	ui.close()
	g.controls.release()
	g.book.reset_view()
	if zone<0:
		g.machines.dismount()
		e.return_at=g.player.position
		e.inside=true
		m.daylife.watch=null
		m.daylife.towing=false
		if m.daylife.departure_time>0:m.daylife.clear_departure()
	else:despawn()
	zone=zone_id
	data.visits[zone]+=1
	g.player.position=ORIGIN+START
	g.player.motion_input=Vector2.ZERO
	g.player.velocity=Vector3.ZERO
	g.controls.sleep_point=null
	g.controls.pad_title=""
	g.controls.depot_near=false
	for arrow in g.route_marks:arrow.hide()
	map.show()
	build()
	e.refresh_bar()
	g.focus=g.player.position+Vector3(0,.69,-1.34)
	g.camera.size=19.
	g.position_camera()
	e.say(ZONES[zone]+"  ·  "+["Ловите рыбу у реки","Подойдите к загону","Подойдите к мастерской","Соберите фрукты","Прогуляйтесь к пирсу","Откройте торговлю"][zone],3.)
	update_ui()
	e.save()
func build()->void:
	var kind:int=c.region
	if "climate" in g:kind=g.climate.index()
	if zone>=3:
		outlands.build(kind)
		return
	Art.ground(landscape,zone,kind)
	if zone==0:village.build()
	else:ranch.build(zone)
	editor.populate()
func clear_static()->void:
	if zone==0:village.clear_map()
	elif zone in [1,2]:ranch.clear_map()
	outlands.clear_map()
	subjects.clear()
	for child in landscape.get_children():
		landscape.remove_child(child)
		child.queue_free()
func refresh_area()->void:
	clear_static()
	build()
	update_ui()
func despawn()->void:
	editor.stop()
	target=Vector3.INF
	g.guide.hide()
	rings.hide()
	clear_static()
	map.hide()
	zone=-1
func leave()->void:
	if zone<0:return
	despawn()
	g.controls.release()
	g.book.reset_view()
	g.player.position=e.return_at
	g.player.velocity=Vector3.ZERO
	g.player.motion_input=Vector2.ZERO
	e.inside=false
	e.note_left=0.
	ui.close()
	g.focus=g.player.position+Vector3(0,.7,-1.15)
	g.camera.size=24. if c.profile.wide_view else 18.
	g.position_camera()
	e.refresh_bar()
	ui.refresh()
	e.save()
func local()->Vector3:return g.player.position-ORIGIN
func aim(at:Vector3)->void:
	ui.close()
	g.book.reset_view()
	target=at
	rings.position=target
	e.note_left=0
func use()->void:
	if zone<0:return
	if editor.active:
		editor.commit()
		return
	if outlands.riding:return
	if zone>=3:outlands.use(local())
	elif zone==0:village.use(local())
	else:ranch.use(local())
	update_ui()
func bar()->void:
	if not action:return
	action.visible=zone>=0
	if zone<0:return
	e.mini.hide()
	e.rooms.doorway.hide()
	e.actions.offset_left=-476.
	e.actions.offset_right=476.
	e.hub.text="Готово" if editor.active else "Места"
	e.back.text="Отмена" if editor.active else "На ферму"
	e.hub.icon=null if editor.active else g.book.icon("route")
func update_ui()->void:
	if zone<0:return
	var p:=local()
	last_text=editor.message() if editor.active else (outlands.prompt(p) if outlands.riding or zone>=3 else (village.prompt(p) if zone==0 else ranch.prompt(p)))
	action.text=last_text if last_text!="" else ("Осмотреть" if zone==0 else "Хозяйство")
	action.disabled=outlands.riding or (editor.active and not editor.valid)
	ui.refresh()
func heading()->String:
	if outlands.riding:return outlands.heading()
	if editor.active:return editor.hint
	if e.note_left>0:return e.notice
	if target.is_finite():return "%s   ·   До цели %d м"%[ZONES[zone],ceili(target.distance_to(local()))]
	if zone>=3:return outlands.heading()
	return ZONES[zone]+"  ·  "+(village.time_label() if zone==0 else "Подойдите ближе для действия")
func passive(dt:float)->void:
	portable.poll()
	if not g or g.controls.modal_open() or editor.active:return
	ranch.passive(dt)
	shift.tick(dt)
	outlands.passive(dt)
	day_clock+=dt
	if day_clock>3.:
		day_clock=0.
		roll()
		kit.check_day()
		if (not e.inside or shift.state.active) and m.daylife.state.get("collect_till",false) and m.treasury.amount>0:
			var due:int=m.treasury.amount
			m.treasury.set_amount(0)
			m.change_money(due)
			m.audio.cue("coin")
			m.dirty=true
func tick(dt:float)->void:
	if outlands.riding:
		outlands.motor(dt)
		return
	var p:=local()
	p.x=clampf(p.x,-18.35,18.35) if zone==0 else clampf(p.x,-15.35,15.35)
	p.z=clampf(p.z,-13.35,13.35) if zone==0 else clampf(p.z,-11.35,11.35)
	if zone==0:p=village.project(p)
	if zone>=3:p=outlands.project(local())
	g.player.position=ORIGIN+p
	if editor.active or g.controls.modal_open():
		g.player.motion_input=Vector2.ZERO
		return
	e.note_left=maxf(0.,e.note_left-dt)
	if zone==4 and outlands.afloat and outlands.d.get("boat",false):g.player.motion_input*=1.32
	if zone>=3:outlands.tick(dt,p)
	elif zone==0:village.tick(dt,p)
	else:ranch.tick(dt,p)
	if target.is_finite() and p.distance_to(target)<1.32:target=Vector3.INF
	ui_clock-=dt
	if ui_clock<=0:
		ui_clock=.14
		update_ui()
func animate(dt:float)->void:
	frame_t+=dt
	var focus:Vector3=g.player.position+Vector3(0,.76,-1.22)
	var zoom:=22.8 if c.profile.wide_view else 17.45
	if editor.active:
		focus=ORIGIN+editor.centre
		zoom=editor.zoom
	if g.has_meta("filming"):
		focus=g.get_meta("shot_focus",focus)
		zoom=g.get_meta("shot_size",zoom)
	g.camera.size=lerpf(g.camera.size,zoom,1.-exp(-10.*dt))
	g.focus=g.focus.lerp(focus,1.-exp(-8.*dt))
	g.position_camera()
	if outlands.riding or zone>=3:outlands.animate(dt)
	elif zone==0:village.animate(dt)
	g.guide.visible=target.is_finite() and not ui.modal.visible and not editor.active and not g.has_meta("filming") and not kit.photo
	rings.visible=g.guide.visible
	if g.guide.visible:
		e.point_guide(ORIGIN+target)
		rings.rotation.y=frame_t*.6
func option(title:String,cb:Callable,active:=true)->Button:
	var b:Button=ui.button(ui.body,title,cb)
	b.disabled=not active
	return b
func fishing_spot()->void:
	if zone!=0:start(0)
	if zone==0:
		# The whole arrival circle must fit inside the cast zone.
		aim(Vector3(Art.BANK,0,Art.CROSS[1]))
		e.say("У реки нажмите «Забросить», при клёве — «Подсечь»",4.4)

func travel_menu()->void:
	if zone<0:
		ui.primary17("На рыбалку   ·   Речная слобода",fishing_spot)
		ui.tip17("Долина   ·   6 мест для поездок","Здесь можно подзаработать. Начните у реки и продайте рыбу на местном рынке за 15 монет. Переходы между местами бесплатны.","valley")
	elif zone==0:
		ui.primary17("Показать место для рыбалки",fishing_spot)
		if data.fish>0:option("К рынку   ·   15 монет за рыбу",aim.bind(village.door(4)))
		option("Найти жителей и лавки",ui.show_page.bind("Встречи"))
	elif zone<3:
		ui.primary17("Загоны и корм" if zone==1 else "Мастерские и рецепты",ranch_page.bind(zone-1))
		option("Продать продукцию",ranch_page.bind(2))
	else:
		ui.primary17(ZONES[zone]+"   ·   Карта и запасы",ui.show_page.bind("Окрестности"))
	if zone>=0:option("Вернуться на ферму",leave)
	roll()
	var available:=0
	for key in ["fish","friend","ranch"]:
		if key not in data.tasks.taken and data.tasks[key]>=goal(key):available+=1
	var suffix:="Забрать награду" if available>0 else "Выполнено %d/3"%data.tasks.taken.size()
	option("Поручения на сегодня   ·   "+suffix,ui.show_page.bind("Поручения"))
	if zone>=0:ui.info("Поехать бесплатно",29)
	for i in 3:
		if zone==i or (i==0 and zone<0):continue
		var desc:String=["Рыбалка и встречи с жителями","Кормите животных и продавайте молоко","Готовьте из продуктов с пастбищ"][i]
		var b:=option(ZONES[i]+"\n"+desc,start.bind(i))
		g.book.skin(b,["home","flower","gear"][i],50)
	if zone<3:option("Окрестности   ·   Фрукты, озеро и городок",ui.show_page.bind("Окрестности"))
	if zone>=0:
		if zone<3:option("Планировка   ·   Дома, дорожки и ограды",ui.show_page.bind("Планировка"))
		if outlands.d.vehicle>=0:option("На машине   ·   Выбрать маршрут",ui.show_page.bind("Маршрут"))
	ui.info("Пока вы в отъезде",29)
	option(shift.title(),ui.show_page.bind("Смена на ферме"))
	if zone<0:
		option("Поменять лавки на ферме местами",ui.show_page.bind("Перестановка"))
		option("Бригады   ·   Настроить работу и сбор денег",ui.show_page.bind("Бригады"))
		option("Копии сохранений",ui.show_page.bind("Копии"))
	option("Сделать фото без интерфейса",ui.show_page.bind("Фотокамера"))

func ranch_page(tab:int)->void:
	ranch.tab=tab
	ui.show_page("Хозяйство")

func menu(page:String)->void:
	if outlands.riding:
		ui.info(outlands.heading(),30)
		option("Выйти на ферму",leave)
		return
	match page:
		"Долина":travel_menu()
		"Поручения":
			roll()
			ui.tip17("Поручения до полуночи","За каждое выполненное поручение заберите здесь 45 монет и 1 кристалл. Нажмите на задание, когда оно будет готово.","check")
			var labels:={"fish":"Поймать рыбу","friend":"Поговорить с жителями","ranch":"Собрать продукцию"}
			for k in labels:
				var done:bool=data.tasks.taken.has(k)
				var ready:bool=data.tasks[k]>=goal(k)
				var where:String={"fish":"В Речной слободе или у озера","friend":"В Речной слободе","ranch":"На пастбищах или в мастерских"}[k]
				var detail:String="Получено" if done else ("Забрать награду" if ready else where)
				option(labels[k]+"   %d/%d\n"%[mini(goal(k),data.tasks[k]),goal(k)]+detail,reward.bind(k),not done and ready)
			if data.tasks.fish<goal("fish"):option("К месту рыбалки",fishing_spot)
			option("Все места долины",ui.show_page.bind("Долина"))
		"Хозяйство":
			ranch.menu()
			option("Все места долины",ui.show_page.bind("Долина"))
		"Смена на ферме":shift.menu()
		"Знакомства","Встречи","Местный рынок":village.menu(page)
		"Окрестности","Гараж","Маршрут","Свои лавки","Аукцион","Караван","Прокат":outlands.menu(page)
		"Планировка":editor.menu()
		_:kit.menu(page)
