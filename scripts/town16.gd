extends RefCounted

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
	selected=index
	ui.rebuild()
	ui.scroll.scroll_vertical=0

func total_jobs(w)->int:
	# A curious worker earns a sixth XP point on every fifth completed task.
	var xp:int=w.get_meta("xp",0)
	return xp-floori(xp/6.) if w.get_meta("personality",0)==2 else xp

func status(w)->String:
	var energy:=mood(w)
	var attitude:="Отличное настроение" if energy>=80 else ("Хорошее настроение" if energy>=50 else "Пора отдохнуть")
	if w.rest!="":attitude="На перерыве" if w.rest=="coffee" else "Спит"
	var bonus:=roundi(100.*(float(w.get_meta("team_rate",1.))-1.))
	return "%s · %d%%\nУсталость %d%% · темп %+d%%\nДел после отдыха %d/%d · за всё время %d"%[attitude,energy,fatigue(w),bonus,w.actions,m.crew.limit(w),total_jobs(w)]

func panel(ui,_page:String)->void:
	ui.button(ui.body,"Нанять сотрудников  ›",g.expansion.nav.hire)
	if m.workers.is_empty():
		ui.info("Здесь появятся сотрудники фермы. Нанимайте сборщиков и грузчиков, а продавцов приглашайте в открытые киоски.",24)
		return
	selected=clampi(selected,0,m.workers.size()-1)
	var w=m.workers[selected]
	var title:String="Управляющий · "+str(m.workers[staff.manager].get_meta("worker_name")) if staff.manager>=0 and staff.manager<m.workers.size() else "Управляющий не назначен"
	ui.info(title,26)
	if m.workers.size()>1:
		var switcher:=HBoxContainer.new()
		ui.body.add_child(switcher)
		var count:int=m.workers.size()
		for direction in [-1,1]:
			var index:=posmod(selected+direction,count)
			var label:String="‹  Назад" if direction<0 else "Далее  ›"
			var arrow:Button=ui.button(switcher,label,select_worker.bind(ui,index))
			arrow.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	ui.info("%d/%d   ·   "%[selected+1,m.workers.size()]+m.crew.worker_info(w),26)
	var health:Label=ui.info(status(w),23)
	if w.rest=="sleep":ui.button(ui.body,"Разбудить",g.expansion.nav.wake.bind(w))
	ui.button(ui.body,"Снять с должности управляющего" if staff.manager==selected else "Назначить управляющим",appoint.bind(ui,selected))
	ui.info("Управляющий работает вместе со всеми и ускоряет команду на 8%. Без кофемашины он будит по одному коллеге каждые 18 с.",22)
	var b:Button=ui.button(ui.body,"Премия",award.bind(ui,w))
	ui.task_readouts.append(func():
		if not is_instance_valid(w):return
		health.text=status(w)
		var left:=remaining(w)
		b.disabled=left>0 or m.money<PREMIUM
		b.text="Премия · ещё %d опыта"%left if left>0 else "Выдать премию за %d монет"%PREMIUM)
	ui.info("Премия даёт +25 к настроению и +10%% к темпу на следующие %d опыта. При настроении ниже 50%% темп падает на 4%%."%TERM,22)
	m.crew.career(w,ui)
	ui.button(ui.body,"Сменить навык",g.expansion.nav.change_skill.bind(w))
	ui.button(ui.body,"Показать на ферме",func():
		if is_instance_valid(w):g.expansion.nav.go(w.position))
	ui.info("Выбрать сотрудника",26)
	for i in m.workers.size():
		var employee=m.workers[i]
		var label:String=str(employee.get_meta("worker_name"))+" · "+m.crew.ROLES.get(employee.role,"Мастер")
		if i==staff.manager:label+=" · управляющий"
		var row:Button=ui.button(ui.body,label,select_worker.bind(ui,i))
		row.disabled=i==selected
