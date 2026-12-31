extends Node3D
## Passport, hero and wallet travel together. The work in progress belongs to
## the local farm, including unfinished deliveries on the alpine cableway.
const Landscape=preload("res://scripts/voyage_landscape.gd")
const Folio=preload("res://scripts/folio.gd")
const Art=preload("res://scripts/route_art.gd")
const NAMES:=["Прованс","Голландия","Альпы","Оазис","Светящийся лес"]
const PLANTS:=[["Лаванда","Шалфей","Белая лаванда"],["Алый тюльпан","Золотой тюльпан","Пионовидный тюльпан"],["Эдельвейс","Горечавка","Альпийская роза"],["Гибискус","Жасмин","Лилия пустыни"],["Лунник","Звёздный мак","Сон-трава"]]
const PRODUCTS:=["Лавандовое масло","Букет тюльпанов","Горный чай","Аттар","Лесной фонарь"]
const SELECT:=["Прованское масло трёх трав","Парадный тюльпановый венок","Молочный чай с альпийской розой","Цветочный бальзам","Светильник лунного сада"]
const QUOTAS:=[4,5,6,7,8]
const TITLE:=["Виноградники и лаванда","Мельница у канала","Канатная дорога","Караванный путь","Поляна светлячков"]
const KITCHENS:=["Маслобойня","Мельница","Чайный дом","Мастерская","Лесная арка"]
const ORIGIN:=Vector3(-160,0,168)
const WORK:=Vector3(0,0,-6.32)
const DEPOT:=Vector3(0,0,6.47)
const WELL:=Vector3(-8.99,0,0)
const LAMP:=Vector3(9.42,0,0)
const VINES:=Vector3(-9.36,0,1.9)
const PRESS:=Vector3(-9.52,0,-4.77)
const SLUICE:=Vector3(-10.6,0,-4.25)
const PORT:=Vector3(-10.62,0,4.14)
const GRASS:=Vector3(9.55,0,4.6)
const PASTURE:=Vector3(9.89,0,-3.77)
const CANALS:=[Vector3(-9.5,0,-4.25),Vector3(-9.5,0,4.25)]
const CARAVAN:=Vector3(10.03,0,5.24)
const GLOW:=[Vector3(-9.5,0,-3.1),Vector3(-9.5,0,3.1)]
const LIMITS:=Vector2(11.92,10.05)
const UPGRADE:=[65,140,270]
const BUILDINGS:=["Пресс","Шлюз","Пастбище","Оросители","Светильник"]
const TIPS:=[
	"Сорвите гроздья на западе. Отожмите косточки на прессе чуть севернее и добавьте настой трёх трав на маслобойне.",
	"Откройте шлюз к западу от мельницы. Поток запустит жернова. Отправьте готовые букеты на лодке от южной пристани.",
	"Заготовьте сено на юго-востоке и угостите коз у верхней станции. Кабинка доставит молоко к чайному дому. За водой идите к роднику.",
	"Набирайте воду у колодца. По обе стороны от него есть затворы для северных и южных грядок. Караван ждёт флаконы на юго-востоке.",
	"Найдите рой в западной роще и отнесите светлячков к фонарю на востоке. В его свете открывается сон-трава. Арка превращает цветы и свет в лесные фонари."
]
const SIGNS:=["Лавка масел","Лодка на канале","Горная лавка","Караван","Лавка огоньков"]
const BASE_NEED:=[[3,1,1],[2,2,2],[1,3,2],[2,3,2],[3,3,3]]
var g
var e
var c
var m
var ui
var states:Array
var state:Dictionary
var active:=false
var region:=-1
var tile:Node3D
var plots:Array=[]
var flies:Array=[]
var rotor:MeshInstance3D
var clock:=0.
var delay:=0.
var text:=""
var remaining:=0.
var previous_color:Color
var previous_energy:=1.
var destination:=Vector3.INF
var guide_clock:=0.
var tag:Label3D
var visible_goal:=Vector3.INF
var landscape=Landscape.new()

func setup(game)->void:
	g=game
	g.add_child(self)
	e=g.estate
	m=g.market
	c=m.campaign
	ui=m.region_menu
	states=c.profile.get("routes",[])
	while states.size()<5:states.append({})
	for row in states:
		row.merge({"stock":[0,0,0],"herbarium":[0,0,0],"stage":0,"made":0,"boxes":0,"sent":0,"visits":0,"water":0,"light":0,"cool":[]})
		row.merge({"tier":0,"power":0,"material":0,"irrigation":[0,0],"trips":0,"travel":0.,"swarm":0,"contracts":0,"income":0,"special":false,"premium_sales":0})
		row.tier=clampi(int(row.tier),0,3)
	c.profile.routes=states
func progress()->int:
	var count:=0
	for entry in states:count+=entry.stage
	return count
func unlocked(id:int)->bool:
	return id==0 or states[id-1].stage>=2 or c.profile.mastered.count(true)>id
func heading()->String:
	if remaining>0:return text
	return NAMES[region]+" · "+task()
func task()->String:
	match int(state.stage):
		0:return "Найдите все три сорта · %d/3"%(3-state.herbarium.count(0))
		1:return PRODUCTS[region]+" · %d/%d"%[state.made,goal()]
		2:return "Отправлено · %d/%d"%[state.sent,QUOTAS[region]]
	return "Новый заказ · %d/3"%surplus()
func note(msg:String)->void:
	text=msg
	remaining=2.3
func goal()->int:return 2+region/2
func product()->String:return SELECT[region] if state.special else PRODUCTS[region]
func special_order()->void:
	if not active or state.stage<3 or state.tier==0 or state.boxes>0:return
	state.special=not state.special
	guide_clock=0.
	e.save()
	ui.rebuild()

func recipe()->Array:
	var portion:Array=BASE_NEED[region].duplicate()
	if state.made>=goal():portion[(int(state.made)+region)%3]+=1+region/2
	if state.special:
		for i in 3:portion[i]+=1
		portion[region%3]+=1
	return portion
func ready()->bool:
	var portion:=recipe()
	for k in 3:
		if state.stock[k]<portion[k]:return false
	return true

func surplus()->int:return maxi(0,state.sent-QUOTAS[region])%3
func dock()->Vector3:return PORT if region==1 else (CARAVAN if region==3 else DEPOT)
func batch()->int:return 2+state.tier
func duration()->float:return 9.-state.tier*1.25
func bonus()->int:return 40+15*region
func upgrade_ready()->bool:
	return active and state.tier<3 and state.stage>state.tier and m.money>=UPGRADE[state.tier]
func upgrade()->void:
	if not upgrade_ready():return
	m.change_money(-UPGRADE[state.tier])
	state.tier+=1
	for plot in plots:
		plot.time=minf(plot.time,duration())
	m.audio.cue("craft")
	note(BUILDINGS[region]+" · уровень "+str(state.tier+1))
	e.save()
	ui.rebuild()
func local_stock()->String:
	match region:
		0:return "Гроздья %d   ·   Масляная основа %d"%[state.material,state.power]
		1:return "Вода у мельницы на %d партий"%state.power
		2:return "Сено %d   ·   Вода %d   ·   Молоко %d%s"%[state.material,state.water,state.power,"   ·   Кабинка в пути" if state.travel>0 else ""]
		3:return "Вода %d   ·   Север %d   ·   Юг %d"%[state.water,state.irrigation[0],state.irrigation[1]]
	return "Поймано роёв %d   ·   Огоньки %d"%[state.material,state.light]
func next_stop()->String:
	var at:=target()
	if not at.is_finite():return "Дождаться молока" if state.travel>0 else "Подождать, пока вырастут цветы"
	for plant in plots:
		if plant.pos==at:return "Собрать   ·   "+PLANTS[region][plant.kind]
	if at==WORK:return "Приготовить   ·   "+product()
	if at==dock():return "Сдать заказ   ·   "+SIGNS[region]
	return destination_text(at)

func menu()->void:
	if not active:
		ui.tip17("Поездки для отдыха   ·   %d/15 этапов"%progress(),"Соберите три сорта, приготовьте местный товар и сдайте заказ. Ферма в это время отдыхает. Следующий край откроется после двух этапов.","route")
		var recommended:=-1
		for id in 5:
			var allowed:=unlocked(id)
			var hint:="Пройдите два этапа в краю «%s»"%NAMES[id-1]
			if allowed:
				var stage:int=states[id].stage
				var action:="Начать" if states[id].visits==0 else "Продолжить"
				hint=action+"   ·   Пройдено %d/3"%stage if stage<3 else "Повторить заказы   ·   3/3"
				if stage<3 and recommended<0:recommended=id
			var btn:Button=ui.button(ui.body,NAMES[id]+"   ·   "+TITLE[id]+"\n"+hint,enter.bind(id))
			btn.disabled=not allowed
			if recommended==id:ui.Paper.primary(btn)
		ui.button(ui.body,"Гербарий и статистика",ui.show_page.bind("Дневник"))
		return
	var guide:String=["Пройдите рядом с каждым сортом. Цветы попадут в запас сами.","Приготовьте товар из собранных цветов. Стрелка укажет на то, чего не хватает.","Отнесите готовый товар к месту отправки. Сдавайте партии по одной.","Каждые три новые поставки дают ещё %d монет. Заказов выполнено %d."%[bonus(),state.contracts]][state.stage]
	ui.tip17(NAMES[region]+"   ·   "+task(),guide,"check")
	var focus:Button=ui.primary17("",follow)
	ui.task_readouts.append(func():
		if active:focus.text="К цели   ·   "+next_stop())
	var herbs:=PackedStringArray()
	var portion:=recipe()
	for i in 3:
		if state.stage==0:
			herbs.append(PLANTS[region][i]+("   ✓" if state.herbarium[i]>0 else ""))
		else:herbs.append("%s   %d/%d"%[PLANTS[region][i],state.stock[i],portion[i]])
	if state.stage>0:ui.info(KITCHENS[region]+"   ·   "+product(),28)
	ui.info("   ·   ".join(herbs),26)
	if state.stage>0 or region in [3,4]:
		ui.info(local_stock(),26)
		ui.info(TIPS[region],24)
	if state.stage>0:ui.info("%s   ·   Готово %d   ·   По %d монет"%[SIGNS[region],state.boxes,price()])
	if state.stage>=3:
		ui.info("Выручка %d монет   ·   Особых поставок %d"%[state.income,state.premium_sales])
		if state.tier==0:ui.info("Первое улучшение откроет дополнительный рецепт.")
		else:
			ui.info("За особый рецепт платят на 80% больше. Для смены рецепта сначала сдайте все партии.")
			var offer:Button=ui.button(ui.body,"Вернуть обычный рецепт" if state.special else "Заказ  ·  "+SELECT[region],special_order)
			offer.disabled=state.boxes>0
	if state.tier<3:
		var fee:int=UPGRADE[state.tier]
		var preview:String=("%s   ·   Рост %.2f → %.2f с"%[BUILDINGS[region],duration(),duration()-1.25]).replace(".",",")
		var label:="Улучшить   ·   %d монет"%fee
		if state.stage<=state.tier:label="Откроется после этапа %d"%(state.tier+1)
		elif m.money<fee:label+="   ·   Не хватает %d"%(fee-m.money)
		var buy:Button=ui.button(ui.body,preview+"\n"+label,upgrade)
		buy.disabled=not upgrade_ready()
	else:ui.info(BUILDINGS[region]+"   ·   Максимальный уровень")
	ui.button(ui.body,"На ферму",leave)
func follow()->void:
	ui.close()
	destination=target()
	remaining=0.
func enter(id:int)->void:
	if active or e.inside or e.chosen>=0 or id<0 or id>=5 or not unlocked(id):return
	g.machines.dismount()
	ui.close()
	g.controls.release()
	if m.daylife.departure_time>0:m.daylife.clear_departure()
	m.daylife.watch=null
	m.daylife.towing=false
	e.return_at=g.player.position
	e.inside=true
	active=true
	region=id
	state=states[id]
	state.visits+=1
	previous_color=g.sun.light_color
	previous_energy=g.sun.light_energy
	if region==4:
		g.sun.light_color=Color("#bba4fc")
		g.sun.light_energy=.45
	clock=0
	delay=0
	remaining=0
	build()
	g.player.position=ORIGIN+Vector3(0,0,3.98)
	g.player.motion_input=Vector2.ZERO
	g.player.velocity=Vector3.ZERO
	g.focus=g.player.position+Vector3(0,.63,-.9)
	g.camera.size=16.7
	g.position_camera()
	g.controls.sleep_point=null
	g.controls.depot_near=false
	g.controls.pad_title=""
	for arrow in g.route_marks:arrow.hide()
	e.refresh_bar()
	e.mini.hide()
	e.hub.text="Задание"
	g.guide.hide()
	note(TITLE[id]+" · идите за стрелкой")
	ui.refresh()
	e.save()
func leave()->void:
	if not active:return
	ui.close()
	active=false
	e.inside=false
	g.player.position=e.return_at
	g.player.motion_input=Vector2.ZERO
	g.player.velocity=Vector3.ZERO
	g.focus=g.player.position+Vector3(0,.65,-1.15)
	g.camera.size=24. if c.profile.wide_view else 18.
	g.position_camera()
	g.sun.light_color=previous_color
	g.sun.light_energy=previous_energy
	g.guide.hide()
	g.controls.release()
	landscape.clear()
	tile.queue_free()
	tile=null
	plots.clear()
	flies.clear()
	rotor=null
	e.hub.text="Дом и сад"
	e.refresh_bar()
	e.rebuild_props()
	m.refresh_status()
	ui.refresh()
	e.save()

func build()->void:
	tile=Node3D.new()
	add_child(tile)
	tile.position=ORIGIN
	Art.instance(tile,Art.get_piece("base",region))
	if region==3:
		# The oasis landmark belongs at the well, away from the workbench.
		Art.instance(tile,Art.get_piece("roof",region),WORK+Vector3.FORWARD*1.68)
	else:
		Folio.place(tile,27,region,4.14,WORK+Vector3.FORWARD*1.51)
	landscape.build(self)
	for i in 42:
		var a:=TAU*i/42.
		var at:=Vector3(16.8*sin(a),0,13.2*cos(a))
		if absf(at.x)<13.4 and absf(at.z)<11.1:continue
		if region==3 and at.x>11.1:continue
		if region==1 and absf(at.x)>11.5 and absf(at.x)<15.4:continue
		var oak:=Art.instance(tile,Art.get_piece("tree",region,i%2),at)
		oak.scale=Vector3.ONE*(.95+.27*sin(i*1.6))
		if at.z>6.:oak.scale*=.52
	if region==3:
		for i in 5:
			var palm:=Art.instance(tile,Art.get_piece("tree",region,i%2),Vector3(14.81,0,-6.84+3.887*i))
			palm.scale=Vector3.ONE*(.67+.12*sin(i*1.82))
	var t:=Time.get_unix_time_from_system()
	for j in 4:
		for i in 6:
			var pos:=Art.plant_point(region,j,i)
			var kind:int=(i+j)%3
			var plant:=Art.instance(tile,Art.get_piece("crop",region,kind),pos)
			if state.cool.size()<plots.size()+1:state.cool.append(0.)
			plots.append({"index":plots.size(),"half":j/2,"pos":pos,"kind":kind,"plant":plant,"time":clampf(float(state.cool[plots.size()])-t,0.,duration())})
	if region==4:
		var mat:=StandardMaterial3D.new()
		mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_color=Color("#ccff83")
		for i in 32:
			var spark:=Art.instance(tile,Art.get_piece("spark",4))
			spark.material_override=mat
			flies.append(spark)
		for point in [LAMP,WORK,Vector3.ZERO,Vector3(-4,0,3)]:
			var light:=OmniLight3D.new()
			tile.add_child(light)
			light.position=point+Vector3.UP*2.15
			light.light_color=Color("#76ffd8")
			light.light_energy=2.3
			light.omni_range=6.
	tag=Label3D.new()
	tile.add_child(tag)
	tag.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	tag.no_depth_test=true
	tag.font_size=32
	tag.outline_size=9
	tag.pixel_size=.0076
	tag.modulate=Color("#fff6c1")
	visible_goal=Vector3.INF
	guide_clock=0.
func price()->int:return roundi((20+region*8)*(1.+.15*state.tier)*(1.8 if state.special else 1.))
func next_stage()->void:
	if state.stage>=3:return
	state.stage+=1
	c.change_gems(state.stage)
	m.change_money(15*int(state.stage))
	m.audio.cue("win")
	note("Этап %d/3 пройден · +%d 💎"%[state.stage,state.stage])
func needs()->Vector3:
	match region:
		0:
			if state.power<=0:return VINES if state.material<=0 else PRESS
		1:
			if state.power<=0:return SLUICE
		2:
			if state.power<=0 and state.travel<=0:return GRASS if state.material<=0 else PASTURE
			if state.water<=0:return WELL
			if state.power<=0:return Vector3.INF
		4:
			if state.light<=0:return GLOW[state.swarm] if state.material<=0 else LAMP
	return WORK
func open_bed(plot:Dictionary)->bool:
	if region==3:return state.irrigation[plot.half]>0
	if region==4 and plot.kind==2:return state.light>0
	return true

func target()->Vector3:
	if state.boxes>0 and state.stage>=2:return dock()
	if ready() and state.stage>=1:return needs()
	var best:=INF
	var point:=Vector3.INF
	var blocked:=-1
	var amount:=recipe()
	for plot in plots:
		var k:int=plot.kind
		if plot.time>0. or (state.stage==0 and state.herbarium[k]>0) or (state.stage!=0 and state.stock[k]>=amount[k]):continue
		if not open_bed(plot):
			if blocked<0:blocked=plot.half
			continue
		var d:float=g.player.position.distance_squared_to(ORIGIN+plot.pos)
		if d<best:
			point=plot.pos
			best=d
	if point.is_finite() or blocked<0:return point
	if region==4:return needs()
	return WELL if state.water==0 else CANALS[blocked]
func process_local(p:Vector3)->String:
	match region:
		0:
			if p.distance_to(VINES)<1.17 and state.material==0 and state.power==0:
				state.material=1
				return "Гроздья собраны · к прессу"
			if p.distance_to(PRESS)<1.17 and state.material>0 and state.power==0:
				state.material=0
				state.power=batch()
				state.trips+=1
				return "Основа · %d порций"%state.power
		1:
			if p.distance_to(SLUICE)<1.16 and state.power==0:
				state.power=batch()
				state.trips+=1
				return "Шлюз открыт · %d партий"%state.power
		2:
			if p.distance_to(WELL)<1.17 and state.water==0:
				state.water=batch()
				return "Вода · "+str(state.water)
			if p.distance_to(GRASS)<1.12 and state.material==0 and state.power==0 and state.travel<=0:
				state.material=1
				return "Сено · к козам на пастбище"
			if p.distance_to(PASTURE)<1.14 and state.material>0:
				state.material=0
				state.travel=3.4
				state.trips+=1
				return "Молоко отправлено в кабинке"
		3:
			if p.distance_to(WELL)<1.17 and state.water==0:
				state.water=batch()
				return "Запас воды · откройте затвор"
			for i in 2:
				if p.distance_to(CANALS[i])<1.17 and state.water>0 and state.irrigation[i]==0:
					state.water-=1
					state.irrigation[i]=6+state.tier*2
					state.trips+=1
					return "Политы "+("северные" if i==0 else "южные")+" грядки"
		4:
			if p.distance_to(GLOW[state.swarm])<1.25 and state.material==0 and state.light==0:
				state.material=1
				state.swarm=1-state.swarm
				return "Рой в сачке · к фонарю"
			if p.distance_to(LAMP)<1.17 and state.material>0:
				state.material=0
				state.light=1+state.tier
				state.trips+=1
				return "Сон-трава раскрылась"
	return ""
func dispatch()->void:
	state.boxes-=1
	state.sent+=1
	var reward:=price()
	if state.special:state.premium_sales+=1
	if state.sent>QUOTAS[region] and surplus()==0:
		state.contracts+=1
		reward+=bonus()
	state.income+=reward
	m.change_money(reward)
	landscape.ship()
	note("Доставка · +%d монет"%reward)
	if state.stage==2 and state.sent>=QUOTAS[region]:next_stage()

func interact(p:Vector3)->void:
	var message:=process_local(p)
	if message!="":
		note(message)
	elif p.distance_to(WORK)<1.22 and state.stage>=1 and ready() and needs()==WORK:
		var portion:=recipe()
		for k in 3:state.stock[k]-=portion[k]
		if region<=2:state.power-=1
		if region==2:state.water-=1
		if region==4:state.light-=1
		state.boxes+=1
		state.made+=1
		note(product()+" · готово "+str(state.boxes))
		if state.stage==1 and state.made>=goal():next_stage()
	elif p.distance_to(dock())<1.19 and state.stage>=2 and state.boxes>0:
		dispatch()
	else:
		var found:=-1
		var dist:=1.03
		var portion:=recipe()
		for i in plots.size():
			var d:float=p.distance_to(plots[i].pos)
			var k:int=plots[i].kind
			if plots[i].time>0 or d>dist or state.stock[k]>=12 or not open_bed(plots[i]):continue
			if region==3 and state.stock[k]>=portion[k]:continue
			dist=d
			found=i
		if found<0:return
		var plant:Dictionary=plots[found]
		state.stock[plant.kind]+=1
		state.herbarium[plant.kind]+=1
		plant.time=duration()
		state.cool[found]=Time.get_unix_time_from_system()+plant.time
		if region==3:state.irrigation[plant.half]-=1
		note(str(PLANTS[region][plant.kind])+" +1")
		if state.stage==0 and not state.herbarium.has(0):next_stage()
	delay=.33
	m.audio.cue("pick")
	g.player.body.action(&"Interact")
	e.save()
	guide_clock=0.
func destination_text(pt:Vector3)->String:
	if pt==WORK:return KITCHENS[region]
	if pt==dock():return SIGNS[region]
	if pt==WELL:return "Набрать воду"
	if pt==VINES:return "Собрать виноград"
	if pt==PRESS:return "Отжать масло"
	if pt==SLUICE:return "Открыть шлюз"
	if pt==PASTURE:return "Накормить коз"
	if pt==GRASS:return "Взять сено"
	if pt in CANALS:return "Открыть затвор"
	if pt in GLOW:return "Поймать светлячков"
	if pt==LAMP:return "Выпустить светлячков"
	return "Собрать"
func tick(dt:float)->void:
	clock+=dt
	remaining=maxf(0.,remaining-dt)
	delay=maxf(0.,delay-dt)
	e.timers(dt)
	var p:Vector3=g.player.position-ORIGIN
	p.x=clampf(p.x,-LIMITS.x,LIMITS.x)
	p.z=clampf(p.z,-LIMITS.y,LIMITS.y)
	if absf(p.x)<1.85:p.z=clampf(p.z,-5.56,6.6 if region not in [1,3] else LIMITS.y)
	# Outside fixtures face the inner walkways. Reserve a strip for their
	# footprints instead of interrupting the central paths with colliders.
	match region:
		0:p.x=clampf(p.x,-9.41,9.81)
		1:p.x=maxf(p.x,-10.98)
		2:
			p.x=minf(p.x,9.86)
			if absf(p.z)<.97:p.x=maxf(p.x,-8.01)
		3:
			if absf(p.z)<.97:p.x=maxf(p.x,-8.01)
			if absf(p.z)>2.94:p.x=clampf(p.x,-9.47,10.11)
		4:p.x=minf(p.x,8.94)
	g.player.position=p+ORIGIN
	if state.travel>0:
		state.travel=maxf(0.,state.travel-dt)
		if state.travel<=0:
			state.power=batch()
			note("Молоко в чайном доме")
			guide_clock=0.
			e.save()
	for bed in plots:
		if bed.time>0:
			bed.time=maxf(0.,bed.time-dt)
			if bed.time<=0:state.cool[bed.index]=0.
		var scale_value:float=1.-.86*bed.time/duration()
		if not open_bed(bed):scale_value*=.42
		if not is_equal_approx(bed.plant.scale.x,scale_value):bed.plant.scale=Vector3.ONE*scale_value
	if not ui.modal.visible and delay<=0.:interact(p)
	guide_clock-=dt
	if guide_clock<=0:
		guide_clock=.22
		destination=target()
		if destination.is_finite() and destination!=visible_goal:
			visible_goal=destination
			tag.position=destination+Vector3.UP*(2.08 if destination in [WORK,dock(),WELL,LAMP] else 1.56)
			tag.text=destination_text(destination)
func animate(dt:float)->void:
	var focus:Vector3=g.player.position+Vector3(0,.65,-.88)
	var zoom:=20. if c.profile.wide_view else 15.6
	if g.has_meta("filming"):
		focus=g.get_meta("shot_focus",focus)
		zoom=g.get_meta("shot_size",zoom)
	g.focus=g.focus.lerp(focus,1.-exp(-5.*dt))
	g.camera.size=lerpf(g.camera.size,zoom,1.-exp(-8.*dt))
	g.position_camera()
	landscape.animate(self,dt)
	if rotor and not c.profile.calm:rotor.rotation.z+=dt*(1.94 if state.power>0 else .19)
	for i in flies.size():
		var t:=clock*.8 if not c.profile.calm else 0.
		if i<14:
			var swarm:Vector3=LAMP if state.light>0 else (g.player.position-ORIGIN if state.material>0 else GLOW[state.swarm])
			flies[i].position=swarm+Vector3(.96*sin(i*1.9+t),.91+.49*sin(t+i*1.7),.84*cos(i*4.62+t))
		else:flies[i].position=Vector3(7.8*sin(i*1.9)+1.4*cos(t+i),1.3+.89*sin(t+i*1.7),6.*cos(i*4.62)+sin(i+t))
	g.guide.visible=destination.is_finite() and not ui.modal.visible and not g.has_meta("filming")
	tag.visible=g.guide.visible
	if g.guide.visible:
		var delta:Vector3=ORIGIN+destination-g.player.position
		g.guide.position=g.player.position+delta.limit_length(1.48)+Vector3.UP*.94
		g.guide.rotation=Vector3(0,g.player.camera_yaw,0)
