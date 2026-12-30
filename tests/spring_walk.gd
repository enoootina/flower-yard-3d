extends SceneTree
## Use a disposable level-seven save to film the actual game. Gameplay assertions
## and progression without these resources are in roundtrip, routes and machines.
var g
var m
var c
var e
var v
var shot:=-1
var clock:=0.
var axis:=Vector3.ZERO
var roll:=false
const TIME:=[2.6,2.45,2.6,2.85,2.65,2.5,2.4,2.55,3.2,2.6,2.4,2.6,2.65,2.5,2.5,2.5,3.2,2.4]
func _initialize()->void:
	call_deferred("start")
func start()->void:
	seed(2081)
	g=load("res://scenes/garden.tscn").instantiate()
	var cfg:=ConfigFile.new()
	var path:="user://tour_%d.cfg"%OS.get_process_id()
	cfg.set_value("farm","campaign",{"level":6,"sector":4,"day":32.,"fountain":3,"structures":{"hive":true,"kettle":true,"perfume":true},"hired_artisans":{"mill":true,"jam":true},"comb":6})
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
	for name in ["tractor","mower","sprinklers","mill","jam","freight"]:
		if not g.machines.buy(name):
			push_error("Missing tour machine "+name)
			quit(1)
			return
	roll=true
	cut()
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
		print("PASS: spring tour, 18 scenes")
		roll=false
		quit()
		return
	print("Shot ",shot)
	match shot:
		0:take(m.stall(1)+Vector3(0,.84,1.15),12.8,m.desk(1))
		1:
			g.machines.drive("mower")
			take(Vector3(-4.75,.65,-1),9.2,Vector3(-6.34,0,-1.47),Vector3(.34,0,.07))
		2:
			g.machines.drive("tractor")
			take(Vector3(.5,.8,-.74),10.85,Vector3(-1.72,0,-1.15),Vector3(.33,0,.065))
		3:
			g.machines.dismount()
			take((m.DOCK+m.MILL)*.5+Vector3(0,.69,-1.95),16.6,m.DOCK)
		4:take(m.facility_at("kettle")+Vector3(0,.83,-.65),9.14,m.facility_at("kettle")+Vector3(1.,0,1.48))
		5:take(Vector3(-11.46,.75,14.4),9.45,Vector3(-9.92,0,15.1))
		6:
			c.weather="Дождь"
			take(m.stall(3)+Vector3(0,.87,2.48),11.35,m.desk(3))
		7:
			c.weather="Ясно"
			take(g.fountain_view.position+Vector3(1.48,.88,1.95),11.7,g.fountain_view.position+Vector3(-.25,0,2.02))
		8:
			c.royal_priority=false
			m.goods.fill(10)
			g.fair.launch(0)
			for j in 3:g.fair.advance()
			if g.fair.effect<=0:push_error("Unable to start ceremony")
			take(g.fair.SITE+Vector3(0,.9,-.35),13.8,g.fair.SITE+Vector3(-.22,0,1.47))
		9:
			e.data.home=5
			e.rooms.enter()
			e.rooms.adopt(0)
			e.rooms.adopt(1)
			e.rooms.apply_finish(0,1)
			e.rooms.apply_finish(1,1)
			e.rooms.pet()
			e.ui.close()
			take(e.rooms.to_global(Vector3(0,.65,-.32)),16.95,g.player.position)
		10:
			e.rooms.open_room(3)
			take(e.rooms.to_global(Vector3(0,.65,-.32)),15.75,g.player.position)
		11:
			e.rooms.leave()
			e.leave()
			take(Vector3(-5.65,1.,20.35),16.95,Vector3(-7.71,0,19.35))
			m.daylife.play_departure()
		12,13,14,15,16:
			if v.active:v.leave()
			for row in v.states:row.stage=3
			v.enter(shot-12)
			if not v.active:push_error("No tour destination")
			take(v.ORIGIN+Vector3(0,.77,-3.78),16.8,v.ORIGIN+Vector3(-.7,0,-1.38),Vector3(.062,0,-.224))
		17:
			v.leave()
			take(Vector3(-4.7,.65,1.2),19.6,Vector3(-4.5,0,.44))
			g.controls.get_parent().show()
			g.book.toggle()
func _physics_process(dt:float)->bool:
	if not roll:return false
	clock+=dt
	if clock>=TIME[shot]:cut()
	for pair in [["ui_right",axis.x],["ui_left",-axis.x],["ui_down",axis.z],["ui_up",-axis.z]]:
		if pair[1]>.005 and clock<2.:Input.action_press(pair[0],pair[1])
		else:Input.action_release(pair[0])
	return false
