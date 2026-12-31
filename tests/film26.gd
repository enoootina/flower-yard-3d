extends "res://tests/views26.gd"
## Short portrait gameplay art reel. No edits to game models, animations or
## materials. Only the time of day, framing and movement input are directed.
const RATE:=24.
func pan(target:Vector3,extent:float,hour:float,rain:float,orbit:float,walk:Vector2)->void:
	g.camera.size=extent
	g.focus=target
	g.book.orbit=orbit
	c.day=hour
	m.daylife.previous_day=hour
	m.daylife.dampness=rain
	g.paving.material_override.set_shader_parameter("wet",rain)
	g.climate.light()
	g.position_camera()
	m.room_art.approach(g.player.position.distance_squared_to(m.DOCK)<8.,false,1./RATE)
	g.player.motion_input=walk.rotated(g.player.camera_yaw)
	await process_frame

func run()->void:
	seed(4567)
	await setup_view()
	c.weather="Ясно"
	g.player.rotation.y=0.
	g.player.position=Vector3(-7.02,0,-1.13)
	g.player.look.rotation.y=.27
	g.player.set_physics_process(true)
	print("Reel begins ",Engine.get_process_frames())
	var frame0:=Engine.get_process_frames()
	for k in 78:
		var t:=smoothstep(0.,77.,float(k))
		var pace:=.341*smoothstep(0.,14.,float(k))*(1.-smoothstep(43.,56.,float(k)))
		var point:Vector3=Vector3(-6.19,.67,-.92).lerp(Vector3(-7.38,.67,.91),t)
		await pan(point,7.99+4.12*t,45.+47.*t,0.,.047-.253*t,Vector2(-.112,1.)*pace)
		if k==26 or k==34:g.player.collect(0,g.bushes[0].position+Vector3.UP*.89)
	print("First walk ",g.player.position)
	g.player.set_physics_process(false)
	# A stocked counter, one two-flower order and two waiting customers.
	# Let the same checkout and handoff code used by the game finish the sale.
	for item in m.visitors:item.queue_free()
	m.visitors.clear()
	for booth in m.shops:
		for line in booth.lanes:line.clear()
	m.spawn_clock=1000.
	g.player.position=m.desk(0)
	g.player.look.rotation.y=-.67
	m.shops[0].stock=8
	m.update_stock(0)
	for j in 3:
		var buyer=m.Actor.new()
		m.add_child(buyer)
		buyer.setup("customer",m.ENTRY,[5,9,2][j])
		buyer.shop_id=0
		buyer.order=2
		buyer.lane=0
		buyer.patience=30.
		buyer.entry_step=2
		buyer.rotation.y=PI
		buyer.position=m.queue_spot(buyer,j)+Vector3.BACK*(.78 if j==0 else .44)
		m.visitors.append(buyer)
		m.shops[0].lanes[0].append(buyer)
	for k in 80:
		var t:=smoothstep(0.,79.,float(k))
		m.clients(1./RATE)
		for visitor in m.visitors:
			visitor.badge.hide()
			if visitor.order_seconds:visitor.order_seconds.hide()
		var at:Vector3=m.stall(0)+Vector3(.32+.41*t,.77,.42+.45*t)
		await pan(at,9.12-1.6*t,113.+12.*t,0.,-.23+.50*t,Vector2.ZERO)
	print("Shop sold ",8-m.shops[0].stock)
	if m.shops[0].stock==8:
		quit(1)
		return
	g.player.position=m.MILL+Vector3(-1.07,0,.08)
	g.player.look.rotation.y=1.79
	m.inputs=[2,2]
	m.jam_input=3
	for k in 65:
		var t:=smoothstep(0.,64.,float(k))
		m.industry(1./RATE)
		m.worktable.spin(2.-m.crafting,m.crafting>=0,false)
		m.stove.spin(2.5-m.jam_time,m.jam_time>=0,false)
		var point:Vector3=m.MILL+Vector3(.35+1.41*t,.73,-.84)
		await pan(point,10.36-1.53*t,127.+22.*t,.33*t,-.19-.26*t,Vector2.ZERO)
	print("Made bouquets and jam ",m.output," ",m.jam_output)
	g.player.position=m.DOCK+Vector3(-.25,0,.62)
	g.player.look.rotation.y=.19
	g.player.set_physics_process(true)
	for k in 136:
		var t:=smoothstep(0.,135.,float(k))
		var hour:=147.+37.*smoothstep(.0,85.,float(k))
		var damp:=.33+.56*smoothstep(5.,90.,float(k))
		var point:Vector3=m.DOCK+Vector3(.06,.68,-.46)
		await pan(point+Vector3(.08*t,0,-.22+.35*t),13.3-3.27*t,hour,damp,-.36+.432*t,Vector2.ZERO)
	print("Reel ends ",Engine.get_process_frames()," frames ",Engine.get_process_frames()-frame0)
	print("PASS: live farm reel")
	quit(0)
