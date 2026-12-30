extends RefCounted
const Paper=preload("res://scripts/paper17.gd")

const PREMIUM:=25
const TERM:=30
var g
var m
var staff:Dictionary
var selected:=0
var staff_clock:=0.
var shift_clock:=0.
var street
var district
var trails

func setup(game)->void:
	g=game
	m=g.market
	var data:Dictionary=g.edition.data
	if not data.get("staff") is Dictionary:data.staff={}
	staff=data.staff
	staff.merge({"manager":-1,"tips":{}})
	if not staff.tips is Dictionary:staff.tips={}
	if not staff.manager is int or staff.manager<0 or staff.manager>=m.workers.size():staff.manager=-1
	selected=maxi(0,staff.manager)
	refresh_staff()

func tick(dt:float)->void:
	staff_clock-=dt
	if staff_clock<=0.:
		refresh_staff()
		staff_clock=.36
	var w=g.expansion.world
	var farm:bool=not w.active and not g.estate.inside
	var city:bool=w.active and not w.riding and is_instance_valid(w.tile)
	if farm and staff.manager>=0:
		shift_clock+=dt
		if shift_clock>=18.:
			shift_clock=0.
			if not m.coffee and supervisor_on_duty():
				for actor in m.workers:
					if actor.rest=="sleep":
						m.crew.wake(actor)
						refresh_staff()
						break
	var c=m.campaign
	var detail:int=g.living15.quality
	var calm:bool=c.profile.calm
	var south:bool=farm and (g.focus.z+g.book.drag_draw.z>23.-g.camera.size*1.12 or g.overview)
	if south:
		if not street:
			street=preload("res://scripts/town16_stops.gd").new()
			g.add_child(street)
			street.build()
		street.show()
		street.update(dt,m,c.evening() or c.weather=="Дождь",calm)
	elif street:street.hide()
	if city:
		if not is_instance_valid(district) or district.get_parent()!=w.tile:
			district=preload("res://scripts/town16_places.gd").new()
			w.tile.add_child(district)
			district.build(g,w)
		district.update(dt,g,w,detail,calm)
	var snow:bool=c.region==2 or c.weather=="Снег" or (g.climate.index()==3 and c.weather!="Дождь")
	var stamping:bool=snow and (farm or city) and g.machines.active!="tractor" and g.player.is_visible_in_tree()
	if stamping and not trails:
		trails=preload("res://scripts/town16_snow.gd").new()
		g.add_child(trails)
		trails.build()
	if trails:trails.update(dt,g.player.position,w.zone if city else -1,stamping,detail)

func supervisor_on_duty()->bool:
	return staff.manager>=0 and staff.manager<m.workers.size() and m.workers[staff.manager].rest==""

func remaining(w)->int:
	return maxi(0,int(staff.tips.get(w.get_meta("cargo_id"),0))-int(w.get_meta("xp")))

func fatigue(w)->int:
	return clampi(roundi(100.*w.actions/m.crew.limit(w)),0,100)

func mood(w)->int:
	var energy:int=90-roundi(.6*fatigue(w))
	if w.rest=="coffee":energy+=10
	if remaining(w)>0:energy+=25
	if supervisor_on_duty():energy+=10
	return mini(100,energy)

func refresh_staff()->void:
	var led:=supervisor_on_duty()
	for i in m.workers.size():
		var w=m.workers[i]
		var left:=remaining(w)
		var tipped:=left>0
		var energy:=mood(w)
		var rate:float=1.+(.08 if led else 0.)+(.1 if tipped else 0.)
		if energy<50:rate-=.04
		w.set_meta("team_rate",rate)
		w.skin.staff_style(i,w.get_meta("grade",0),staff.manager==i)
		if not w.drinking and not w.chatting:
			w.skin.expression("sad" if energy<50 or w.rest=="sleep" else ("joy" if left>=TERM-1 else "smile"))

func appoint(ui,index:int)->void:
	if index<0 or index>=m.workers.size():return
	staff.manager=-1 if staff.manager==index else index
	shift_clock=0.
	refresh_staff()
	m.save_game()
	ui.rebuild()

func award(ui,w)->void:
	if not m.workers.has(w) or remaining(w)>0 or m.money<PREMIUM:return
	staff.tips[w.get_meta("cargo_id")]=int(w.get_meta("xp"))+TERM
	m.change_money(-PREMIUM)
	m.audio.cue("coin")
	refresh_staff()
	m.save_game()
	ui.rebuild()

func select_worker(ui,index:int)->void:
	if index<0 or index>=m.workers.size() or selected==index:return
	selected=index
	ui.rebuild()
	# Stay by the selected worker even in a full late-game roster.
	var card:Control=ui.body.get_node_or_null("WorkerSummary")
	if card:scroll_to(ui,card)

func scroll_to(ui,card:Control)->void:
	await g.get_tree().process_frame
	if is_instance_valid(card) and card.is_visible_in_tree() and card.get_parent()==ui.body:
		ui.scroll.scroll_vertical=maxi(0,roundi(card.position.y)-90)

func choose_skill(index:int,ui,w)->void:
	if not m.workers.has(w):return
	var target:int=index+(1 if w.role=="seller" else 0)
	if target<0 or target>=m.crew.SKILLS.size() or target==w.get_meta("skill"):return
	w.set_meta("skill",target)
	m.dirty=true
	m.save_game()
	ui.rebuild()

func total_jobs(w)->int:
	# A curious worker earns a sixth XP point on every fifth completed task.
	var xp:int=w.get_meta("xp",0)
	return xp-floori(xp/6.) if w.get_meta("personality",0)==2 else xp

func status(w)->String:
	var job:String={"pick":"Собирает урожай","store":"Несёт товар на склад","sell":"Идёт к лавке","truck":"Несёт груз на рейс","load_cart":"Грузит тележку","mill":"Идёт в мастерскую","take":"Забирает товар","output":"Получает продукцию"}.get(w.job.get("verb",""),"На смене")
	if m.daylife.dispatch.has(w):job="Выполняет поручение"
	if w.rest=="coffee":job="На перерыве за кофе"
	if w.rest=="sleep":job="Спит"
	var bonus:=roundi(100.*(float(w.get_meta("team_rate",1.))-1.))
	return "%s   ·   Настроение %d%%   ·   Темп %+d%%\nДо отдыха %d дел   ·   Всего выполнено %d"%[job,mood(w),bonus,maxi(0,m.crew.limit(w)-w.actions),total_jobs(w)]

func panel(ui,_page:String)->void:
	var nav=g.expansion.nav
	nav.team_bar()
	nav.recruitment()
	if m.workers.is_empty():
		ui.tip17("Как поручить работу","Сборщик несёт цветы на склад. Грузчик развозит товар со склада. Продавца нанимают у лавки.","crew")
		if m.campaign.level==0:ui.primary17("К цели уровня   ›",ui.show_page.bind("Кампания"))
		return
	selected=clampi(selected,0,m.workers.size()-1)
	var w=m.workers[selected]
	var jobs:=GridContainer.new()
	jobs.name="Roster"
	jobs.columns=3 if m.workers.size()>2 else m.workers.size()
	jobs.add_theme_constant_override("h_separation",9)
	jobs.add_theme_constant_override("v_separation",9)
	ui.body.add_child(jobs)
	for i in m.workers.size():
		var worker=m.workers[i]
		var label:String=worker.get_meta("worker_name")
		var role:String=m.crew.ROLES.get(worker.role,"Мастер")
		if worker.role=="seller":role=m.TYPES[worker.shop_id]
		if i==staff.manager:label+=" ★"
		var btn:Button=ui.button(jobs,label+"\n"+role,select_worker.bind(ui,i))
		btn.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		btn.focus_mode=Control.FOCUS_NONE
		btn.custom_minimum_size.y=101
		if i==selected:btn.mouse_filter=Control.MOUSE_FILTER_IGNORE
		Paper.skin(btn,Color("#daeed8") if i==selected else Paper.PALE,Paper.LEAF if i==selected else Paper.LINE,Paper.INK,18,4,7)
		Paper.weight(btn,27 if m.campaign.profile.get("ui15",1)==2 else 24,i==selected)
	var summary:Label=ui.info(m.crew.worker_info(w).get_slice("\n",0),30)
	summary.name="WorkerSummary"
	var health:Label=ui.info("",25)
	var rest:Button=ui.button(ui.body,"",nav.wake.bind(w))
	ui.task_readouts.append(func():
		if not is_instance_valid(w):return
		health.text=status(w)
		rest.visible=w.rest=="sleep"
		rest.text="Разбудить" if rest.visible else "")
	m.crew.career(w,ui)
	ui.info("Навык   ·   Можно менять бесплатно",25)
	var skills:=["Быстрый шаг\n+15%","Паузы короче\nна 25%","До отдыха\n+15 дел"]
	if w.role=="seller":skills.pop_front()
	nav.choose(skills,int(w.get_meta("skill"))-(1 if w.role=="seller" else 0),choose_skill.bind(ui,w),"WorkerSkill")
	var supervisor:String="Снять с должности управляющего" if staff.manager==selected else "Назначить управляющим"
	if staff.manager>=0 and staff.manager!=selected:supervisor+=" вместо "+str(m.workers[staff.manager].get_meta("worker_name"))
	ui.button(ui.body,supervisor+"\n+8% всей бригаде, пока управляющий работает",appoint.bind(ui,selected))
	var b:Button=ui.button(ui.body,"Премия",award.bind(ui,w))
	ui.task_readouts.append(func():
		if not is_instance_valid(w):return
		var left:=remaining(w)
		b.disabled=left>0 or m.money<PREMIUM
		var label:="Премия действует ещё %d опыта"%left if left>0 else "Выдать премию за %d монет"%PREMIUM
		b.text=label+"\n+10%% к темпу и +25 к настроению на %d опыта"%TERM)
	ui.button(ui.body,"Показать на ферме",func():
		if is_instance_valid(w):nav.go(w.position))
	ui.button(ui.body,"Зарплаты и бюджет   ›",ui.show_page.bind("Отчёт"))
