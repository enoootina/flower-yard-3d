extends Node3D
## Only the current outlying district is materialised. The farm simulation is
## optional while away, as it is in the garden. Production in the valley
## continues in active game time, one shared ledger for all three farms.
const ORIGIN:=Vector3(187.,0,-161.)
const START:=Vector3(0,0,8.5)
const ZONES:=["Речная слобода","Пастбища","Мастерские","Фруктовая долина","Озёрный край","Торговый городок"]
const PAGES:=["Смена на ферме","Знакомства","Долина","Хозяйство","Ателье","Встречи","Планировка","Фотокамера","Копии","Восстановление","Поручения","Местный рынок","Бригады","Перестановка","Окрестности","Гараж","Маршрут","Свои лавки","Аукцион","Караван","Прокат"]
const Folio=preload("res://scripts/folio.gd")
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
var follow_resident:=-1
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
# Carved map of the local area on the west side of the reserved entrance.
# A small separate base lets the buildings and editable plots stay movable.
func entrance_model()->void:
	var at:=Vector3(-1.06,0,9.43)
	var wood:=Art.new()
	var glaze:Color=[Art.MINT,Art.RUBY,Art.BEAM,Art.MINT,Art.RUBY,Art.BEAM][zone]
	wood.soft(Vector3.UP*.086,1.,.172,.84,.068,Art.BEAM)
	wood.soft(Vector3.UP*.434,.781,.61,.639,.069,glaze)
	for y in [.18,.665]:
		wood.soft(Vector3.UP*y,.833,.068,.675,.028,Art.SAFFRON)
	wood.soft(Vector3.UP*.791,1.103,.128,.85,.047,Art.BEAM)
	wood.soft(Vector3.UP*.869,1.065,.047,.821,.021,Art.SAFFRON)
	wood.rosette(zone%3,Vector3(0,.419,.336),.48)
	var base:=Art.instance(landscape,wood.finish(),at)
	base.rotation.y=.27
	Folio.place(base,24,zone,1.27,Vector3.UP*.891)
	Art.wall(landscape,at,.91,.72)

func build()->void:
	entrance_model()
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
	follow_resident=-1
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
func find_resident(id:int)->void:
	if zone!=0 or id<0 or id>=village.people.size():return
	aim(village.people[id].node.position)
	follow_resident=id
	e.say("Найдите жителя по стрелке   ·   "+village.NAMES[id],3.4)

func aim(at:Vector3)->void:
	follow_resident=-1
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
	if not g or editor.active:return
	if g.controls.modal_open():
		# A player can feed, care for and collect from the same pen without
		# closing its page. Keep all other valley activities paused.
		if ui.modal.visible and ui.page=="Хозяйство":ranch.passive(dt)
		return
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
	if zone==0 and follow_resident>=0 and follow_resident<village.people.size():
		target=village.people[follow_resident].node.position
		rings.position=target
	if target.is_finite() and p.distance_to(target)<1.32:
		target=Vector3.INF
		follow_resident=-1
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

const TRIPS:=["Рыбалка и встречи с жителями","Кормите животных и продавайте молоко","Пеките хлеб и готовьте сыр","Собирайте фрукты для сока и продажи","Ловите рыбу и ищите клад на лодке","Продайте фрукты или купите машину"]
func travel_menu()->void:
	if zone<0:
		ui.primary17("На рыбалку   ·   Речная слобода",fishing_spot)
		ui.tip17("На выбор   ·   6 бесплатных поездок","Хотите заработать? Забросьте удочку у реки. Когда поплавок нырнёт, подсеките и продайте рыбу на рынке за 15 монет.","valley")
	elif zone==0:
		if data.fish>0 or data.forage>0:
			var price:="15 монет за рыбу" if data.fish>0 else "6 монет за ягоды"
			ui.primary17("К рынку   ·   "+price,aim.bind(village.door(4)))
			option("Показать место для рыбалки",fishing_spot)
		else:ui.primary17("Показать место для рыбалки",fishing_spot)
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
	for i in ZONES.size():
		if zone==i or (i==0 and zone<0):continue
		var b:=option(ZONES[i]+"\n"+TRIPS[i],start.bind(i))
		b.icon=ui.Guide.pictogram(ui,["home","flower","gear","red","valley","shop"][i])
		b.add_theme_constant_override("icon_max_width",55)
		b.add_theme_constant_override("h_separation",12)
	if zone<3:option("Окрестности   ·   Запасы фруктов, рыбы и сока",ui.show_page.bind("Окрестности"))
	if zone>=0:
		if zone<3:option("Планировка   ·   Дома, дорожки и ограды",ui.show_page.bind("Планировка"))
		if outlands.d.vehicle>=0:option("На машине   ·   Выбрать маршрут",ui.show_page.bind("Маршрут"))
	option("Работа фермы в отъезде   ·   "+("Включена" if shift.state.active else "Выключена"),ui.show_page.bind("Смена на ферме"))
	option("Сделать фото без интерфейса",ui.show_page.bind("Фотокамера"))

# A daily task is also its own directions button. Claiming is a separate
# explicit gesture even if a new day starts while the page is open.
func task_route(key:String)->void:
	match key:
		"fish":fishing_spot()
		"friend":
			if zone!=0:start(0)
			if zone!=0:return
			var who:=-1
			var distance:=INF
			for i in village.people.size():
				if str(village.town.errands[i])==data.tasks.day:continue
				var next:float=local().distance_squared_to(village.people[i].node.position)
				if next<distance:
					who=i
					distance=next
			if who>=0:find_resident(who)
		"ranch":
			for i in ranch.data.timers.size():
				if i!=ranch.FODDER and ranch.data.timers[i]==0.:
					ranch.guide(i)
					return
			ranch.guide(ranch.FODDER if ranch.stock(ranch.FODDER)<=0 else 0)

func places_link()->void:
	if ui.trail.is_empty() or ui.trail.back().name!="Долина":option("Все места долины",ui.show_page.bind("Долина"))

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
			ui.tip17("До полуночи   ·   +45 монет и 1 кристалл за задание","Выберите задание, чтобы увидеть путь. Когда закончите, нажмите на него ещё раз и заберите награду.","check")
			var labels:={"fish":"Поймать рыбу","friend":"Поговорить с жителями","ranch":"Собрать продукцию"}
			for k in labels:
				var done:bool=data.tasks.taken.has(k)
				var ready:bool=data.tasks[k]>=goal(k)
				var where:String={"fish":"К месту рыбалки","friend":"Найти жителя в слободе","ranch":"К животным или готовым товарам"}[k]
				var detail:String="Получено" if done else ("Забрать награду" if ready else where+"   ›")
				var b:=option(labels[k]+"   %d/%d\n"%[mini(goal(k),data.tasks[k]),goal(k)]+detail,reward.bind(k) if ready else task_route.bind(k),not done)
				if ready and not done:ui.Paper.primary(b)
			places_link()
		"Хозяйство":
			ranch.menu()
			places_link()
		"Смена на ферме":shift.menu()
		"Знакомства","Встречи","Местный рынок":village.menu(page)
		"Окрестности","Гараж","Маршрут","Свои лавки","Аукцион","Караван","Прокат":outlands.menu(page)
		"Планировка":editor.menu()
		_:kit.menu(page)
