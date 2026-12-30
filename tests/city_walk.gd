extends SceneTree
# A directed camera pass over a disposable end-game profile. The bus route,
# people, facade meshes, truck and animated doors all use the game controllers.
const PanelUI=preload("res://scripts/welcome_panel.gd")
const LENGTH:=[3.88,3.04,1.52,1.52,1.52,1.36,4.76,1.36,1.82,1.89,3.20,3.89]
const INSTANT:=[3.17,1.75,1.47,1.47,1.47,.73,2.27,.76,1.28,1.04,2.86,3.05]
const CAPTIONS:=[
	["ЦВЕТОЧНЫЙ ДВОРИК 3D","Первый автобус на рынок"],
	["КОМАНДА ФЕРМЫ","Ася руководит сменой"],
	["ГОСТИНИЦА    /    1 ИЗ 5","Открываем двери"],
	["ГОСТИНИЦА    /    3 ИЗ 5","Добавляем отделку"],
	["ГОСТИНИЦА    /    5 ИЗ 5","Фирменный стиль"],
	["АВТОПАРК    /    ТЕПЛИЦА","Загружаем саженцы"],
	["МАРШРУТ    /    УРОВНИ 8 И 9","Водитель везёт заказ"],
	["АВТОПАРК    /    АВТОПОЛИВ","Доставка на участок"],
	["КУРОРТ У ОЗЕРА","По главной улице"],
	["РЕСТОРАН    /    УРОВЕНЬ 20","Гости идут на обед"],
	["ЦВЕТОЧНЫЙ ДВОРЕЦ","Вечерние огни"],
	["ЗА ГОРОДОМ    /    ПОСЛЕ 30","Собственный особняк"]
]
var g
var x
var w
var m
var c
var town
var cargo
var facades
var banner:CanvasLayer
var card:Panel
var name_tag:Label
var place:Label
var bar:ColorRect
var ready:=false
var cut:=-1
var age:=0.
var total:=0.
var duration:=0.
var frame:=0
var photos:=false
var headless:=false
var arrivals:=0
var visited:=[]
var truck_poses:=[]
var checked_lights:=false
var hotel_graded:=false
var staff_poses:=[]
var error:=false

func _initialize()->void:call_deferred("start")

func start()->void:
	photos="--photos" in OS.get_cmdline_user_args()
	headless=DisplayServer.get_name()=="headless"
	seed(162034)
	g=load("res://scenes/garden.tscn").instantiate()
	g.persist_trade=false
	g.set_meta("filming",true)
	root.add_child(g)
	# We advance only the game controllers needed in each shot. This keeps
	# unrelated orders, popups and camera input out of the recording.
	g.set_process(false)
	g.set_physics_process(false)
	g.player.set_physics_process(false)
	m=g.market
	x=g.expansion
	w=x.world
	c=m.campaign
	town=g.edition.town
	cargo=g.edition.cargo
	facades=g.edition.buildings
	c.level=6
	c.sector=4
	c.free=true
	c.guild.state.done=23
	c.guild.remember()
	c.profile.calm=false
	c.profile.detail=2
	c.profile.ultra=false
	c.profile.battery=false
	c.weather="Ясно"
	c.day=82.
	m.money=31200
	x.economy.group.house=5
	x.economy.group.stores[0]=3
	x.economy.group.land[0]=3
	x.economy.group.manager[0]=true
	x.data.breed=[0,1,2,3,4,5]
	for n in range(8,35):facades.stages[n]=5
	facades.stages[21]=1
	g.climate.light()
	m.region_menu.close()
	g.controls.get_parent().hide()
	g.guide.hide()
	for arrow in g.route_marks:arrow.hide()
	g.living15.quality=2
	g.living15.measure=false
	g.player.position=Vector3(-5.,0,16.)
	g.living15.tick(.01)
	if photos or headless:m.audio.set_enabled(false)
	for length in LENGTH:duration+=length
	if not photos:titles()
	elif not headless:DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://build"))
	next()
	ready=true

func titles()->void:
	banner=CanvasLayer.new()
	card=Panel.new()
	bar=ColorRect.new()
	banner.layer=95
	root.add_child(banner)
	banner.add_child(card)
	card.set_anchors_preset(Control.PRESET_CENTER_TOP)
	card.offset_left=-458
	card.offset_right=458
	card.offset_top=77
	card.offset_bottom=238
	var panel:=StyleBoxFlat.new()
	panel.bg_color=Color("#123e37ed")
	panel.border_color=Color("#ffdd99")
	panel.set_border_width_all(3)
	panel.set_corner_radius_all(41)
	panel.shadow_color=Color("#162c3266")
	panel.shadow_size=12
	panel.shadow_offset=Vector2(0,7)
	card.add_theme_stylebox_override("panel",panel)
	place=PanelUI.caption("",30,Color("#ffd489"))
	name_tag=PanelUI.caption("",49,Color("#fff6e3"))
	card.add_child(place)
	card.add_child(name_tag)
	place.position=Vector2(20,14)
	place.size=Vector2(876,48)
	name_tag.position=Vector2(20,58)
	name_tag.size=Vector2(876,76)
	var rail:=ColorRect.new()
	card.add_child(rail)
	rail.position=Vector2(138,142)
	rail.size=Vector2(640,5)
	rail.color=Color("#33695d")
	rail.add_child(bar)
	bar.color=Color("#ffcc6d")

func set_lighting(t:float)->void:
	c.day=t
	g.climate.light()

func visit(n:int)->void:
	x.visit(n)
	if not w.active or w.zone!=w.region(n):
		push_error("Missing district for "+str(n))
		error=true
		return
	if not n in x.data.seen:x.data.seen.append(n)
	g.player.position=w.ORIGIN+w.entrances[n]+Vector3(1.33,0,.53)
	g.player.look.rotation.y=-.83
	w.near_ring.hide()
	facades.clock=0.
	m.region_menu.close()
	g.controls.get_parent().hide()
	visited.append(n)

func setup_staff()->void:
	var jobs:=["gatherer","seller","porter"]
	for i in 3:
		var actor=m.hire(jobs[i],0 if i==1 else -1)
		actor.set_meta("xp",[186,54,112][i])
		actor.set_meta("grade",[4,2,3][i])
		actor.position=Vector3(-4.84,0,.69)+[Vector3(0,0,.39),Vector3(-1.59,0,-.27),Vector3(1.59,0,-.27)][i]
		actor.rotation.y=[.23,.56,-.39][i]
		actor.tag(actor.get_meta("worker_name"),Color.WHITE)
		staff_poses.append(actor)
	town.staff.manager=0
	town.refresh_staff()
	for bush in g.bushes:
		if bush.visible:bush.advance(17.,g.player,false)

func hotel(rank:int)->void:
	facades.stages[21]=rank
	var house=w.tile.get_node("Site21")
	facades.mount(house,21)
	if rank==5:hotel_graded=house.has_node("Facade")
	if rank>1 and not photos:m.audio.cue("wrap")

func dispatch()->void:
	visit(9)
	visit(8)
	x.data.stock[8]=16
	cargo.buy()
	cargo.hire(0)
	cargo.assign(0,9,false,2,true)
	cargo.tick(.15)
	if not cargo.views.has(0):
		push_error("Could not dispatch delivery")
		error=true
		return
	g.player.position=w.ORIGIN+w.entrances[8]+Vector3(4.31,0,0)
	# Start the road traffic further along the avenue so the passing car
	# never eclipses the truck in the reverse angle during loading.
	for item in w.dynamic:
		if item.motion=="avenue":item.distance=12.

func next()->void:
	age=0.
	cut+=1
	if cut>=LENGTH.size():return
	if not photos:
		place.text=CAPTIONS[cut][0]
		name_tag.text=CAPTIONS[cut][1]
		print("Shot ",cut+1," ",name_tag.text)
	match cut:
		0:
			g.focus=Vector3(0,0,23)
			town.tick(.01)
			town.street.clock=3.78
			m.spawn_clock=1.84
		1:setup_staff()
		2:
			visit(21)
			hotel(1)
		3:hotel(3)
		4:hotel(5)
		5:dispatch()
		8:
			cargo.tick(.36)
			visit(20)
			g.player.position=w.ORIGIN+w.entrances[20]+Vector3(-1.91,0,.62)
			g.player.look.rotation.y=.49
			town.tick(.01)
			town.district.pedal_time=1.23
		9:
			var item:Dictionary=town.district.guests[0]
			item.person.position=item.route[1]
			item.wait=0.
			item.target=0
		10:
			set_lighting(147.)
			visit(28)
		11:
			set_lighting(93.)
			g.edition.company.d.garden=3
			g.edition.company.d.rare=[0,1,2,3,4,5]
			g.edition.company.d.brand="Василёк"
			g.edition.company.d.logo=1
			visit(31)
			g.edition.company.update_scene()
			if w.tile.get_node("Site31/Company").get_child_count()!=21:
				error=true
				push_error("Missing rose garden or branded entrance")
	aim()
	step(.0)

func shot(focus:Vector3,yaw:float,pitch:float,span:float,wide:float)->void:
	g.focus=focus
	g.book.orbit=deg_to_rad(yaw-g.YAW)
	g.camera.size=wide if photos else span
	g.set_meta("shot_size",g.camera.size)
	g.set_meta("shot_focus",focus)
	var up:=deg_to_rad(pitch)
	g.camera.position=focus+Vector3(0,sin(up),cos(up)).rotated(Vector3.UP,deg_to_rad(yaw))*maxf(24.,span*1.52)
	g.camera.look_at(focus)

func aim()->void:
	var amount:float=clampf(age/LENGTH[cut],0.,1.)
	var u:=smoothstep(.0,1.,amount)
	match cut:
		0:
			shot(Vector3(-2.28+1.52*u,1.02,25.39-1.6*u),154.+20.*u,35.+7.*u,12.76-2.12*u,7.44)
		1:
			shot(Vector3(-4.84,.85,.58),-18.+32.*u,27.+5.*u,10.45-1.31*u,5.51)
		2,3,4:
			var t:=smoothstep(.0,1.,(float(cut-2)+amount)/3.)
			shot(w.ORIGIN+w.site_position(21)+Vector3(0,3.28+.76*t,.88),-26.+49.*t,39.-6.*t,22.94-4.81*t,12.65)
		5,6,7:
			if not cargo.views.has(0):return
			var truck=cargo.views[0]
			var t:=smoothstep(.0,1.,clampf((.0 if cut==5 else (1.36 if cut==6 else 6.12))+age,0.,7.48)/7.48)
			var travel:=sin(t*PI)
			shot(truck.position+Vector3(-.25*travel,.61,-.53),151.-47.*t,36.+11.*t,8.45+1.68*travel,5.56)
		8:
			var rider=town.district.bike.bike
			shot(rider.global_position+Vector3(.32,.68,0),-15.+30.*u,27.+8.*u,9.42+1.88*u,6.53)
		9:
			shot(w.ORIGIN+w.site_position(20)+Vector3(0,2.59,1.69),-20.+17.*u,34.+5.*u,14.67+4.49*u,10.32)
		10:
			shot(w.ORIGIN+w.site_position(28)+Vector3(0,3.09,.98),18.-36.*u,33.+7.*u,20.72+3.4*u,12.54)
		11:
			shot(w.ORIGIN+w.site_position(31)+Vector3(0,3.15,.84),-25.+37.*u,40.-7.*u,24.14-5.67*u,12.55)

func step(dt:float)->void:
	if cut==0:
		m.clients(dt)
		for person in m.visitors:
			if person.get_meta("arrival16","")=="bus":arrivals=maxi(arrivals,1)
	if cut==1:
		c.day+=dt
		for i in staff_poses.size():
			var actor=staff_poses[i]
			if age>=.21+i*.53 and not actor.has_meta("greet"):
				actor.set_meta("greet",true)
				actor.skin.handoff()
	if cut in [5,6,7] and cargo.views.has(0):
		# Compress a single complete, continuous eleven-second trip.
		cargo.tick(dt*1.435)
		if truck_poses.size()<cut-4:truck_poses.append(cargo.views[0].position.x)
		truck_poses[cut-5]=cargo.views[0].position.x
	if cut==10:
		set_lighting(147.+27.*smoothstep(.0,2.65,age))
	town.tick(dt)
	facades.tick(dt)
	if w.active:w.animate(dt)
	if cut==10:
		var lamps=w.tile.get_node_or_null("Lights16")
		if lamps and lamps.visible:checked_lights=true
	aim()
	if not photos:bar.size=Vector2(640.*minf(1.,total/duration),5)

func finish()->bool:
	var route_ok:bool=truck_poses.size()==3 and truck_poses[0]-truck_poses[2]>13.
	if arrivals==0 or not route_ok or not checked_lights or not hotel_graded or visited.size()!=6:
		push_error("Missing footage: bus %d, truck %s, hotel %s, lights %s, sites %s"%[arrivals,truck_poses,hotel_graded,checked_lights,visited])
		error=true
	if not error:print("PASS: district photos" if photos else "PASS: district tour")
	quit(1 if error else 0)
	return true

# Render only a handful of frames for each landscape photo. Traverse the
# skipped seconds at normal simulation intervals to preserve door and cargo
# states, without paying for hundreds of high-resolution software renders.
func seek_photo(t:float)->void:
	while age<t:
		var dt:=minf(1./17.,t-age)
		age+=dt
		total+=dt
		step(dt)

func shoot()->bool:
	if frame==2:seek_photo(INSTANT[cut])
	if frame==6:
		if not headless:
			var file:="res://build/zone%02d.png"%(cut+1)
			if root.get_texture().get_image().save_png(file)!=OK:
				push_error("Image could not be saved")
				error=true
		seek_photo(LENGTH[cut])
		next()
		if cut>=LENGTH.size():return finish()
		frame=0
	else:frame+=1
	return false

func _process(dt:float)->bool:
	if not ready:return false
	if error:return finish()
	if photos:return shoot()
	if age>=LENGTH[cut]:
		next()
		if cut>=LENGTH.size():return finish()
	var delta:float=minf(dt,LENGTH[cut]-age)
	age+=delta
	total+=delta
	step(delta)
	return false
