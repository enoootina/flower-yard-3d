extends SceneTree
## Use a disposable level-seven save to film the actual game. Gameplay assertions
## and progression without these resources are in roundtrip, routes and machines.
var g
var m
var c
var e
var v
var h
var shot:=-1
var clock:=0.
var axis:=Vector3.ZERO
var roll:=false
const TIME:=[2.6,2.52,2.2,2.5,2.6,2.48,2.78,2.92,2.25,2.6,2.6,2.96,2.8,2.92,2.8,2.63,2.9,3.8]
func _initialize()->void:
	call_deferred("start")
func start()->void:
	seed(2081)
	g=load("res://scenes/garden.tscn").instantiate()
	var cfg:=ConfigFile.new()
	var path:="user://tour_%d.cfg"%OS.get_process_id()
	cfg.set_value("farm","campaign",{"level":6,"free":true,"royal":[0,0,0],"sector":4,"day":32.,"fountain":3,"structures":{"hive":true,"kettle":true,"perfume":true},"hired_artisans":{"mill":true,"jam":true},"comb":6})
	cfg.set_value("farm","storage",5)
	cfg.set_value("farm","money",30000)
	cfg.set_value("farm","florist",true)
	cfg.set_value("farm","jam",true)
	cfg.set_value("farm","goods",[8,8,7,6,6,5,4,4])
	cfg.set_value("farm","layout_version",2)
	var shops:=[]
	for i in 8:shops.append([true,2,true,9])
	cfg.set_value("farm","shops",shops)
	if cfg.save(path)!=OK:
		quit(1)
		return
	g.trade_save_path=path
	root.add_child(g)
	m=g.market
	m.saving=false
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	c=m.campaign
	e=g.estate
	v=g.voyage
	g.controls.get_parent().hide()
	g.controls.modal_layer.hide()
	g.set_meta("filming",true)
	g.player.body.change_outfit(1)
	for i in 32:m.client_spawn(true)
	h=g.valley
	roll=true
	cut()
func season(index:int,at:float)->void:
	m.daylife.state.days=index
	c.day=at
	c.weather="Ясно"
	m.daylife.previous_day=c.day
	m.light_clock=0.
	g.climate.light()
func take(at:Vector3,span:float,pos:Vector3,walk:=Vector3.ZERO)->void:
	g.player.position=pos
	g.player.velocity=Vector3.ZERO
	g.player.motion_input=Vector2.ZERO
	g.focus=at
	g.camera.size=span
	g.set_meta("shot_size",span)
	g.set_meta("shot_focus",at)
	g.position_camera()
	axis=walk.rotated(Vector3.UP,-g.player.camera_yaw)
func cut()->void:
	shot+=1
	clock=0.
	if shot==TIME.size():
		print("PASS: valley tour, 18 scenes")
		roll=false
		quit()
		return
	print("Shot ",shot)
	match shot:
		0:
			season(0,39.)
			take(m.stall(1)+Vector3(0,.71,2.1),12.8,m.desk(1))
		1:
			h.start(3)
			take(h.ORIGIN+Vector3(-13,1.1,-7.),15.,h.ORIGIN+Vector3(-14.,0,-5.43),Vector3.RIGHT*.7)
		2:
			take(h.ORIGIN+Vector3(-13,1.1,4.4),13.1,h.ORIGIN+h.outlands.points.press)
			h.outlands.d.press=0.
			h.outlands.update_props()
		3:
			h.outlands.d.glass=0.
			h.outlands.update_props()
			take(h.ORIGIN+Vector3(13,1.15,4.62),14.7,h.ORIGIN+h.outlands.points.glass)
		4:
			h.start(4)
			take(h.ORIGIN+Vector3(0,.1,4.66),13.,h.ORIGIN+h.outlands.points.pier)
		5:
			h.outlands.board()
			take(h.ORIGIN+Vector3(-8.57,.14,-4.73),11.,h.ORIGIN+Vector3(-7.3,0,-4.3),Vector3(-.44,0,-.055))
		6:
			h.outlands.moor()
			h.outlands.d.rent[0]=21.
			h.outlands.update_props()
			take(h.ORIGIN+Vector3(13,1.,-8.16),14.93,h.ORIGIN+h.outlands.points.cabin0)
		7:
			h.outlands.d.shops=3
			h.start(5)
			take(h.ORIGIN+Vector3(-13,1.,-8.),12.7,h.ORIGIN+h.outlands.points.caravan)
		8:
			take(h.ORIGIN+Vector3(0,1.1,-7.72),14.5,h.ORIGIN+h.outlands.points.auction)
		9:
			take(h.ORIGIN+Vector3(.1,1.,4.31),12.8,h.ORIGIN+h.outlands.points.shop)
		10:
			take(h.ORIGIN+Vector3(13.,.92,-7.6),13.4,h.ORIGIN+h.outlands.points.garage)
		11:
			h.outlands.d.vehicle=0
			h.outlands.go(0)
			take(h.ORIGIN+Vector3(0,.6,-1.62),15.,h.ORIGIN)
		12:
			h.start(0)
			h.village.town.clock=70.
			take(h.ORIGIN+Vector3(-1.11,1.05,-6.8),11.2,h.ORIGIN+h.village.door(2))
		13:
			h.ranch.nursery.data.age[0]=2
			h.ranch.nursery.data.berries[0]=true
			h.start(1)
			h.ranch.upgrade(0)
			var pos:Vector3=h.ranch.sites[0].at
			take(h.ORIGIN+pos+Vector3(0,.8,.71),12.6,h.ORIGIN+pos+Vector3.BACK*3.22)
		14:
			h.start(2)
			var pos:Vector3=h.ranch.sites[6].at
			take(h.ORIGIN+pos+Vector3(0,.95,.6),11.5,h.ORIGIN+pos+Vector3.BACK*3.17)
		15:
			h.leave()
			season(2,157.)
			g.fair.data.last=0
			g.fair.data.grand=true
			g.fair.effect=6.
			g.fair.refresh_stage()
			take(g.fair.SITE+Vector3(0,1.,-.7),14.8,g.fair.SITE+Vector3.BACK*2.)
		16:
			season(3,188.)
			take(m.stall(3)+Vector3(0,.84,1.33),12.7,m.desk(3))
		17:
			season(0,38.)
			c.event_left=0.
			take(Vector3(-4.44,.65,1.8),19.6,Vector3(-4.54,0,.4))
			g.controls.get_parent().show()
			m.region_menu.show_page("Кампания")
func _physics_process(dt:float)->bool:
	if not roll:return false
	clock+=dt
	if clock>=TIME[shot]:cut()
	if shot==11 and h.outlands.riding:g.set_meta("shot_focus",g.player.position+Vector3(0,.6,-1.62))
	for pair in [["ui_right",axis.x],["ui_left",-axis.x],["ui_down",axis.z],["ui_up",-axis.z]]:
		if pair[1]>.005 and clock<1.38:Input.action_press(pair[0],pair[1])
		else:Input.action_release(pair[0])
	return false
