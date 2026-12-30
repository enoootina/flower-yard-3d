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
const TIME:=[2.6,2.4,2.45,2.48,2.56,2.37,2.61,2.61,2.2,2.23,2.27,2.3,2.64,2.36,2.57,2.5,2.25,2.56,2.45,2.65,2.25]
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
		print("PASS: valley tour, 21 scenes")
		roll=false
		quit()
		return
	print("Shot ",shot)
	match shot:
		0:
			season(0,39.)
			take(m.stall(1)+Vector3(0,.71,2.1),12.8,m.desk(1))
		1:
			season(1,56.)
			g.climate.rainbow_time=14.
			take(g.climate.bed.position+Vector3(0,.7,-.34),11.85,g.climate.bed.position+Vector3(1.,0,.47))
		2:
			season(2,153.)
			take(m.stall(3)+Vector3(0,.79,1.53),12.45,m.desk(3))
		3:
			season(3,197.)
			take(m.stall(2)+Vector3(0,.85,1.12),12.7,m.desk(2))
		4:
			season(0,60.)
			h.start(0)
			take(h.ORIGIN+Vector3(-6.34,.4,-8.79),11.28,h.ORIGIN+Vector3(-4.18,0,-8.11))
			h.use()
		5:
			h.village.town.clock=177.
			take(h.ORIGIN+Vector3(-6.43,.57,4.52),12.2,h.ORIGIN+Vector3(-8.72,0,5.6),Vector3(.774,0,0))
		6:
			h.village.town.clock=77.
			take(h.ORIGIN+Vector3(-1.11,1.4,-7.3),12.74,h.ORIGIN+Vector3(-1.,0,-5.27))
		7:
			h.data.clothes=[3,3,2,1,1]
			h.data.style=true
			h.kit.wear()
			take(h.ORIGIN+Vector3(5.5,1.28,-6.8),11.61,h.ORIGIN+Vector3(5.7,0,-5.2))
			g.player.look.rotation.y=.27
			g.player.body.action(&"Cheer")
		8,9,10,11:
			if shot==8:h.start(1)
			var id:int=[0,1,2,4][shot-8]
			h.ranch.upgrade(id)
			h.ranch.upgrade(id)
			var at:Vector3=h.ranch.sites[id].at
			take(h.ORIGIN+at+Vector3(0,.76,.64),12.37,h.ORIGIN+at+Vector3(.2,0,3.32))
			h.use()
		12:
			h.start(2)
			var at:Vector3=h.ranch.sites[6].at
			take(h.ORIGIN+at+Vector3(0,1.,.34),14.45,h.ORIGIN+at+Vector3(.2,0,3.14))
		13:
			take(h.ORIGIN+Vector3(0,.88,2.3),14.4,h.ORIGIN+Vector3(0,0,5.51))
			for k in [6,7,10]:h.ranch.data.stock[k]=1
			h.use()
			h.ranch.passive(4.)
		14,15,16,17,18:
			if h.zone>=0:h.leave()
			if v.active:v.leave()
			for row in v.states:row.stage=3
			v.enter(shot-14)
			var pos:Vector3=[Vector3(-9.8,.85,-2.),Vector3(-10.75,.8,3.8),Vector3(7.4,1.8,-5.7),Vector3(9.5,1.,4.7),Vector3(9.52,1.35,0.)][shot-14]
			take(v.ORIGIN+pos,13.68,v.ORIGIN+Vector3(pos.x+.88,0,pos.z+1.79))
			if shot==15:v.state.power=3
			if shot in [15,17]:v.landscape.ship()
			if shot==16:v.state.travel=3.4
			if shot==17:v.state.irrigation=[8,8]
			if shot==18:v.state.light=2
		19:
			v.leave()
			h.start(0)
			h.village.town.clock=140.
			take(h.ORIGIN+Vector3(5.24,.75,-.53),14.62,h.ORIGIN+Vector3(4.,0,1.52))
		20:
			h.leave()
			season(0,47.)
			take(Vector3(-4.44,.65,1.8),19.6,Vector3(-4.54,0,.4))
			g.controls.get_parent().show()
			g.book.toggle()
func _physics_process(dt:float)->bool:
	if not roll:return false
	clock+=dt
	if clock>=TIME[shot]:cut()
	for pair in [["ui_right",axis.x],["ui_left",-axis.x],["ui_down",axis.z],["ui_up",-axis.z]]:
		if pair[1]>.005 and clock<1.38:Input.action_press(pair[0],pair[1])
		else:Input.action_release(pair[0])
	return false
