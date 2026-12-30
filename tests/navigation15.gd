extends "res://tests/startup.gd"
var g
var x
var m
var ui
func point(pt:Vector2,hold_frames:=2)->void:
	var at:Vector2=root.get_final_transform()*pt
	for down in [true,false]:
		var e:=InputEventScreenTouch.new()
		e.pressed=down
		e.position=at
		Input.parse_input_event(e)
		Input.flush_buffered_events()
		if down and hold_frames>4:
			for i in hold_frames:await physics_frame
		else:await settle(hold_frames if down else 3)
func run()->void:
	root.size=Vector2i(390,850)
	g=load("res://scenes/garden.tscn").instantiate()
	g.persist_trade=false
	root.add_child(g)
	x=g.expansion
	m=g.market
	m.audio.set_enabled(false)
	ui=m.region_menu
	var c=m.campaign
	c.sector=4
	c.level=6
	c.free=true
	c.guild.state.done=23
	c.guild.remember()
	ui.close()
	await settle(15)
	x.visit(8)
	var w=x.world
	await settle(6)
	await point(x.nav.mini.get_global_rect().get_center())
	check(ui.page=="Карта района" and ui.modal.visible,"small map opens")
	var large=ui.body.get_child(1)
	print("Big map ",large," ",ui.page)
	if large and large.has_method("project"):
		await point(large.global_position+large.project(w.entrances[10]))
		check(w.target==10 and not ui.modal.visible,"large map path")
		for i in 540:
			await physics_frame
			if w.target<0:break
		print("Walk end ",w.local()," reached ",w.reached())
		check(w.reached()==10,"walk to orchard")
	else:ui.close()
	await settle(14)
	var loc:Vector2=g.camera.unproject_position(w.ORIGIN+w.entrances[10]+Vector3(0,1.35,-1.6))
	await point(loc,44)
	print("Long press ",loc," ",ui.page," ",x.choice," ",g.controls.finger)
	check(ui.page=="Предприятие" and ui.modal.visible and x.choice==10,"long press")
	ui.close()
	for sz in [Vector2i(390,850),Vector2i(432,768),Vector2i(360,900),Vector2i(832,832),Vector2i(608,648),Vector2i(898,392)]:
		root.size=sz
		for k in [1,2,0]:
			c.profile.ui15=k
			x.nav.configure()
			x.visit(27)
			await settle(8)
			var rect:=root.get_visible_rect()
			print("Layout ",sz," scale ",k," ",rect.size," ",x.nav.trip.get_global_rect())
			for b in [x.nav.mini,x.nav.trip,x.nav.use_btn,g.pause_menu.pause_key,ui.heading]:
				check(rect.encloses(b.get_global_rect()),"off screen "+str([sz,k,b.name,b.get_global_rect()]))
			await point(x.nav.use_btn.get_global_rect().get_center())
			check(ui.modal.visible and ui.page=="Предприятие" and x.choice==27,"open from trip button")
			check(rect.encloses(ui.modal.get_global_rect()),"site bounds "+str([sz,k]))
			ui.close()
	c.profile.ui15=1
	root.size=Vector2i(432,768)
	x.nav.configure()
	x.exit_world()
	await settle(20)
	await point(g.estate.mini.get_global_rect().get_center())
	check(ui.modal.visible and ui.page=="Карта двора","yard map")
	ui.close()
	g.player.position=Vector3(-4.,0.,-.7)
	await settle(6)
	x.nav.go(m.DOCK)
	for i in 430:
		await physics_frame
		if not x.nav.target.is_finite():break
	print("To dock ",g.player.position," distance ",g.player.position.distance_to(m.DOCK))
	check(g.player.position.distance_to(m.DOCK)<1.9,"autowalk to stock")
	await settle(24)
	var loc2:Vector2=g.camera.unproject_position(m.DOCK+Vector3(0,1.18,-1.3))
	await point(loc2,45)
	check(ui.modal.visible and ui.page=="Запасы","farm long press "+str([loc2,ui.page]))
	print("Interaction ",checks," checks, failures ",failures)
	if not failures:print("PASS: live touch, two maps, press and hold, autowalk and 18 window/layout combinations")
	g.queue_free()
	await settle()
	quit(1 if failures else 0)
