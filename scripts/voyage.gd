extends Node3D
## Fifteen extra campaign stages share a passport but no production inventory.
const Art=preload("res://scripts/route_art.gd")
const NAMES:=["Прованс","Голландия","Альпы","Оазис","Светящийся лес"]
const PLANTS:=[["Лаванда","Шалфей","Белая лаванда"],["Алый тюльпан","Золотой тюльпан","Пионовидный тюльпан"],["Эдельвейс","Горечавка","Альпийская роза"],["Гибискус","Жасмин","Лилия пустыни"],["Лунник","Звёздный мак","Сон-трава"]]
const PRODUCTS:=["Масло лаванды","Букет тюльпанов","Горный чай","Аттар","Лесной фонарь"]
const QUOTAS:=[4,5,6,7,8]
const TITLE:=["Лавандовые поля","Мельница у канала","Горная деревня","Сад в пустыне","Поляна светлячков"]
const KITCHENS:=["Маслобойня","Мельница","Чайный дом","Мастерская","Лесная арка"]
const ORIGIN:=Vector3(-160,0,168)
const WORK:=Vector3(0,0,-6.32)
const DEPOT:=Vector3(0,0,6.47)
const WELL:=Vector3(-6.86,0,0)
const LAMP:=Vector3(6.87,0,0)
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

func setup(game)->void:
	g=game
	g.add_child(self)
	e=g.estate
	m=g.market
	c=m.campaign
	ui=m.region_menu
	states=c.profile.get("routes",[])
	while states.size()<5:states.append({"stock":[0,0,0],"herbarium":[0,0,0],"stage":0,"made":0,"boxes":0,"sent":0,"visits":0,"water":0,"light":0,"nectar":0,"cool":[]})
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
		2:return "Причал · %d/%d"%[state.sent,QUOTAS[region]]
	return "Заказы причала · "+str(state.sent)+" выполнено"
func note(msg:String)->void:
	text=msg
	remaining=2.3
func goal()->int:return 2+region/2
func recipe()->Array:
	var portion:Array=BASE_NEED[region].duplicate()
	if state.made>=goal():portion[(int(state.made)+region)%3]+=1+region/2
	return portion
func ready()->bool:
	for k in 3:
		if state.stock[k]<recipe()[k]:return false
	return true

func menu()->void:
	if not active:
		ui.info("Путешествия  ·  %d/15 этапов"%progress(),31)
		ui.info("В каждом краю соберите три сорта, освойте местный рецепт и выполните заказ. Следующий край откроется после двух этапов. Ферма на время поездки встаёт на паузу.")
		for id in 5:
			var btn:Button=ui.button(ui.body,NAMES[id]+"  ·  "+TITLE[id]+"\n"+("%d из 3 этапов  ·  В путь"%states[id].stage if unlocked(id) else "Пройдите два этапа · "+NAMES[id-1]),enter.bind(id))
			btn.disabled=not unlocked(id)
		ui.button(ui.body,"Гербарий и статистика",ui.show_page.bind("Дневник"))
		return
	ui.info(NAMES[region]+" · "+task(),31)
	ui.info(["Подходите к цветам в полях. Соберите по одному образцу каждого цвета.","Отнесите наборы к мастерской у дальней тропы. Изготовление автоматическое.","Для поставок у причала нужен дополнительный цветок. Состав меняется после каждой партии. См. количество в рецепте.","После завершения маршрута можно продолжать торговать."][state.stage])
	ui.info(["Наполните флаконы в мастерской среди кипарисов.","Соберите одинаковое количество тюльпанов трёх цветов.","У родника на западе тропы запаситесь водой на два чайника.","Каждые четыре сбора наполняйте лейку в западном источнике.","Перед созданием фонаря возьмите огонёк у светлячков на востоке."][region])
	ui.info(KITCHENS[region]+"  ·  "+PRODUCTS[region],28)
	for i in 3:ui.info("%s   %d / %d"%( [PLANTS[region][i],state.stock[i],recipe()[i]] ))
	ui.info("Готово к отправке  ·  %d  ·  за штуку %d монет"%[state.boxes,price()])
	ui.button(ui.body,"Показать следующую цель",follow)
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
	tile.queue_free()
	tile=null
	plots.clear()
	flies.clear()
	rotor=null
	e.hub.text="Усадьба"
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
	Art.instance(tile,Art.get_piece("roof",region),WORK+Vector3.FORWARD*.94)
	Art.instance(tile,Art.get_piece("boat",region),DEPOT+Vector3.BACK*.51)
	Art.instance(tile,Art.get_piece("jet",region),WELL)
	Art.instance(tile,Art.get_piece("stump",region),LAMP)
	for i in 32:
		var a:=TAU*i/32.
		var at:=Vector3(11.5*sin(a),0,10.7*cos(a))
		var oak:=Art.instance(tile,Art.get_piece("tree",region,i%2),at)
		oak.scale=Vector3.ONE*(.95+.27*sin(i*1.6))
		if at.z>6.:oak.scale*=.52
	if region==1:rotor=Art.instance(tile,Art.get_piece("sails",region),WORK+Vector3(0,2.77,.41))
	var t:=Time.get_unix_time_from_system()
	for j in 4:
		for i in 6:
			var pos:=Vector3((-1 if j%2==0 else 1)*(2.76+1.58*(i%3)),0,(-1 if j<2 else 1)*(2.52+1.85*(i/3)))
			var kind:int=(i+j)%3
			var plant:=Art.instance(tile,Art.get_piece("crop",region,kind),pos)
			if state.cool.size()<plots.size()+1:state.cool.append(0.)
			plots.append({"pos":pos,"kind":kind,"plant":plant,"time":clampf(float(state.cool[plots.size()])-t,0.,10.)})
	if region==4:
		for i in 36:
			var spark:=Art.instance(tile,Art.get_piece("spark",4))
			var mat:=StandardMaterial3D.new()
			mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
			mat.albedo_color=Color("#ccff83")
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
func price()->int:return 20+region*8
func next_stage()->void:
	if state.stage>=3:return
	state.stage+=1
	c.change_gems(state.stage)
	m.change_money(15*int(state.stage))
	m.audio.cue("win")
	note("Этап %d/3 пройден · +%d 💎"%[state.stage,state.stage])
func target()->Vector3:
	if state.boxes>0 and state.stage>=2:return DEPOT
	if ready() and state.stage>=1:
		if region==2 and state.water==0:return WELL
		if region==4 and state.light==0:return LAMP
		return WORK
	if region==3 and state.water==0:return WELL
	var best:=INF
	var point:=Vector3.INF
	for plot in plots:
		var k:int=plot.kind
		if plot.time>0. or (state.stage==0 and state.herbarium[k]>0) or (state.stage!=0 and state.stock[k]>=recipe()[k]):continue
		var d:float=g.player.position.distance_squared_to(ORIGIN+plot.pos)
		if d<best:
			point=plot.pos
			best=d
	return point
func interact(p:Vector3)->void:
	if (region==2 or region==3) and p.distance_to(WELL)<1.17 and int(state.water)<1:
		state.water=2 if region==2 else 4
		note("Вода · "+str(state.water))
	elif region==4 and state.light==0 and p.distance_to(LAMP)<1.2:
		state.light=1
		note("Огонёк пойман · к арке")
	elif p.distance_to(WORK)<1.22 and state.stage>=1 and ready() and (region!=2 or state.water>0) and (region!=4 or state.light>0):
		for k in 3:state.stock[k]-=recipe()[k]
		if region==2:state.water-=1
		if region==4:state.light=0
		state.boxes+=1
		state.made+=1
		note(PRODUCTS[region]+" · готово "+str(state.boxes))
		if state.stage==1 and state.made>=goal():next_stage()
	elif p.distance_to(DEPOT)<1.19 and state.stage>=2 and state.boxes>0:
		state.boxes-=1
		state.sent+=1
		m.change_money(price())
		note("Доставка · +%d монет"%price())
		if state.stage==2 and state.sent>=QUOTAS[region]:next_stage()
	else:
		if region==3 and state.water<=0:return
		var found:=-1
		var dist:=1.03
		for i in plots.size():
			var d:float=p.distance_to(plots[i].pos)
			var k:int=plots[i].kind
			if plots[i].time>0 or d>dist or state.stock[k]>=12:continue
			if region==3 and state.stock[k]>=recipe()[k]:continue
			dist=d
			found=i
		if found<0:return
		var plant:Dictionary=plots[found]
		state.stock[plant.kind]+=1
		state.herbarium[plant.kind]+=1
		plant.time=9.
		state.cool[found]=Time.get_unix_time_from_system()+9.
		if region==3:state.water-=1
		note(str(PLANTS[region][plant.kind])+" +1")
		if state.stage==0 and not state.herbarium.has(0):next_stage()
	delay=.33
	m.audio.cue("pick")
	g.player.body.action(&"Interact")
	e.save()
	guide_clock=0.
func tick(dt:float)->void:
	clock+=dt
	remaining=maxf(0.,remaining-dt)
	delay=maxf(0.,delay-dt)
	e.timers(dt)
	var p:Vector3=g.player.position-ORIGIN
	p.x=clampf(p.x,-7.98,7.98)
	p.z=clampf(p.z,-8.13,8.05)
	if absf(p.x)<1.85:p.z=clampf(p.z,-5.56,6.)
	g.player.position=p+ORIGIN
	for i in plots.size():
		var bed:Dictionary=plots[i]
		if bed.time>0:
			bed.time=maxf(0.,bed.time-dt)
			if bed.time<=0:state.cool[i]=0.
		var scale_value:float=1.-.86*bed.time/9.
		if not is_equal_approx(bed.plant.scale.x,scale_value):bed.plant.scale=Vector3.ONE*scale_value
	if not ui.modal.visible and delay<=0.:interact(p)
	guide_clock-=dt
	if guide_clock<=0:
		guide_clock=.22
		destination=target()
		if destination.is_finite() and destination!=visible_goal:
			visible_goal=destination
			tag.position=destination+Vector3.UP*(2.08 if destination in [WORK,DEPOT,LAMP] else 1.56)
			tag.text="Собрать"
			if destination==WORK:tag.text=KITCHENS[region]
			if destination==DEPOT:tag.text="Сдать заказ"
			if destination==WELL:tag.text="Набрать воду"
			if destination==LAMP:tag.text="Поймать огонёк"
func animate(dt:float)->void:
	var focus:Vector3=g.player.position+Vector3(0,.65,-.88)
	var zoom:=20. if c.profile.wide_view else 15.6
	if g.has_meta("filming"):
		focus=g.get_meta("shot_focus",focus)
		zoom=g.get_meta("shot_size",zoom)
	g.focus=g.focus.lerp(focus,1.-exp(-5.*dt))
	g.camera.size=lerpf(g.camera.size,zoom,1.-exp(-8.*dt))
	g.position_camera()
	if rotor and not c.profile.calm:rotor.rotation.z+=dt*.69
	for i in flies.size():
		var t:=clock*.8 if not c.profile.calm else 0.
		flies[i].position=Vector3(5.8*sin(i*1.9)+1.4*cos(t+i),1.3+.89*sin(t+i*1.7),5.*cos(i*4.62)+sin(i+t))
	g.guide.visible=destination.is_finite() and not ui.modal.visible and not g.has_meta("filming")
	tag.visible=g.guide.visible
	if g.guide.visible:
		var delta:Vector3=ORIGIN+destination-g.player.position
		g.guide.position=g.player.position+delta.limit_length(1.48)+Vector3.UP*.94
		g.guide.rotation=Vector3(0,deg_to_rad(28),0)
