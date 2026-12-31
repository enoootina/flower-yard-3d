extends "res://tests/views26.gd"
## Capture a normal level-eight game first. Keep its lighting, cargo and
## collision coordinates when inspecting the same models from both sides.
func run()->void:
	DirAccess.make_dir_recursive_absolute("res://build")
	seed(4567)
	await spawn(true)
	g.set_process(false)
	check(c.guild.cleared()==7,"level eight")
	c.day=13.
	m.daylife.previous_day=c.day
	c.lots["ramp"]=true
	m.build_annex()
	c.weather="Ясно"
	m.daylife.state.days=2
	g.climate.plant()
	g.climate.light()
	c.profile.detail=2
	g.apply_quality()
	m.truck_pause=0.
	m.money=151500
	m.world_tick(.016)
	for i in m.freight_goal.size():m.loaded[i]=ceili(.43*m.freight_goal[i])
	for i in 3:
		m.shops[i].stock=4
		m.stocks[i].sync(4,false)
	m.district_tick()
	g.player.position=m.stall(0)+Vector3(-.565,0,-2.222)
	g.focus=g.player.position+Vector3(.05,.65,-1.15)
	g.player.look.rotation.y=-.25
	m.refresh_status()
	ui.refresh()
	g.position_camera()
	for pad in m.pads.values():
		if pad.visible:pad.tick(.001,g.player,m)
	g.first17.timer=0.
	g.first17.tick(0.)
	m.fit_fixed_signs()
	m.fit_manifest()
	m.daylife.behind_shop()
	g.signs25.display(g)
	g.player.reset_physics_interpolation()
	g.camera.reset_physics_interpolation()
	var f:Node3D=m.shop_views[0].get_child(0)
	check(g.truck.visible and g.truck.get_child(0).has_node("RoadWheels"),"real truck")
	check(m.truck_sign.text.contains("Пионы 3/6") and m.truck_sign.text.contains("Фиалки 2/4"),"named cargo without an emoji font")
	check(not m.daylife.highlighting,"clear line of sight from the loading bay")
	check(not m.daylife.roof_parts.has(f) and not f.material_override,"fixed awning")
	print("Scene ",g.truck.position, " player ",g.player.position," camera ",g.camera.size," store ",m.stall(0)," shop ",f.get_aabb())
	await capture_play("level8")
	g.set_meta("filming",true)
	g.controls.get_parent().hide()
	g.controls.modal_layer.hide()
	for layer in g.find_children("*","CanvasLayer",true,false):layer.hide()
	for kind in ["Label3D","Sprite3D"]:
		for item in g.find_children("*",kind,true,false):item.hide()
	g.guide.hide()
	g.first17.lesson.ring.hide()
	for marker in g.route_marks:marker.hide()
	m.hud.release()
	g.expansion.nav.stop()
	var p:Vector3=g.player.position
	var t:Vector3=g.truck.position+Vector3.UP*.856
	await shoot("cab",p,t,11.02,52.,0.,-.987)
	await shoot("tail",p,t,10.64,68.,0.,1.937)
	var box:Node3D=g.truck.get_child(0)
	var wheel:Node3D=box.get_node("RoadWheels").get_child(0)
	var parked:float=wheel.rotation.x
	check(box.get_meta("open_hatch")==1. and m.freight_crates[0].visible,"loaded into open hatch")
	m.departing_crates=m.loaded_crates()
	m.boat_wait_span=5.
	m.loaded.fill(0)
	for i in 23:
		m.truck_pause=5.-i/30.
		m.world_tick(1./30.)
	check(not is_equal_approx(parked,wheel.rotation.x) and g.truck.position.x<t.x-.25,"wheels rotate on departure")
	check(box.get_meta("open_hatch")==0. and not m.freight_crates[0].visible,"hatch closed over cargo")
	await shoot("leaving",p,g.truck.position+Vector3.UP*.856,10.784,43.,.0,-.974)
	m.truck_pause=0.
	m.world_tick(.016)
	await shoot("shop",p,m.stall(0)+Vector3(.0,1.202,.0),7.82,58.,0.,.17)
	g.player.position=m.stall(0)+Vector3(-.25,0,-1.23)
	m.daylife.behind_shop()
	await shoot("aisle",g.player.position,m.stall(0)+Vector3(.62,.98,-.21),12.92,163.,.4,-.02)
	check(m.daylife.highlighting and not f.material_override,"hidden player is marked separately")
	m.goods=[7,4,9,1,1,1,1,2]
	g.player.position=m.DOCK
	m.daylife.behind_shop()
	check(not m.daylife.highlighting and not g.player.body.suit.material_overlay,"highlight cleared on exit")
	m.room_art.inspect_stock(m.goods,m.LIMIT[m.storage_tier])
	m.stock25.sync(m.goods,m.LIMIT[m.storage_tier])
	g.wildlife.set_process(false)
	for i in 200:g.wildlife.tabby.tick(g,1./30.,2,false)
	for i in 4:g.player.collect(0,g.player.position+Vector3.UP)
	g.player.position=m.DOCK+Vector3(-.54,0,2.06)
	m.room_art.approach(false,false,.85)
	for i in 25:g.player._physics_process(1./30.)
	g.player.body.animator.play("Idle")
	g.player.body.animator.seek(.17,true)
	g.player.body.animator.pause()
	p=g.player.position
	m.daylife.state.days=0
	g.climate.plant()
	await shoot("dusk",p,m.DOCK+Vector3(-.143,.74,.071),8.06,184.,.89)
	await shoot("barn",p,m.DOCK+Vector3(.026,.914,.135),12.43,183.,.82,.146)
	await shoot("bloom",Vector3(-6.48,0,.23),Vector3(-5.65,.65,-.64),7.4,68.,0.)
	m.saving=false
	DirAccess.remove_absolute(path)
	if bad==0:print("PASS: live level 8 haulage, retail, nursery")
	quit(1 if bad else 0)
