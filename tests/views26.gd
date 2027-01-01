extends "res://tests/find24.gd"
## Render the same game meshes and weather on both sides of sunset.
func setup_view()->void:
	await spawn(true)
	g.set_process(false)
	g.set_meta("filming",true)
	g.controls.get_parent().hide()
	g.controls.modal_layer.hide()
	for layer in g.find_children("*","CanvasLayer",true,false):layer.hide()
	for kind in ["Label3D","Sprite3D"]:
		for item in g.find_children("*",kind,true,false):item.hide()
	g.guide.hide()
	g.first17.lesson.ring.hide()
	for marker in g.route_marks:marker.hide()
	m.goods=[7,4,9,1,1,1,1,2]
	m.room_art.inspect_stock(m.goods,m.LIMIT[m.storage_tier])
	m.stock25.sync(m.goods,m.LIMIT[m.storage_tier])
	c.profile.detail=2
	c.profile.calm=false
	g.apply_quality()
	m.hud.release()
	g.expansion.nav.stop()
	g.player.look.rotation.y=-.25
	g.player.position=m.DOCK+Vector3(-.54,0,2.06)
	m.room_art.approach(false,false,.8)
	g.wildlife.set_process(false)
	for i in 200:g.wildlife.tabby.tick(g,1./30.,2,false)
	for i in 4:g.player.collect(0,g.player.position+Vector3.UP)
	for i in 25:
		g.player._physics_process(1./30.)
		# The fixture advances physics without rendering. Advance the
		# interaction too, so animation_finished releases both arms.
		g.player.body.animator.advance(1./30.)
	check(not g.player.body.acting,"basket preload action ended")
	g.player.body.animator.play("Idle")
	g.player.body.animator.seek(.17,true)
	g.player.body.animator.pause()

func shoot(id:String,at:Vector3,target:Vector3,extent:float,hour:float,rain:float,orbit:=0.)->void:
	g.player.position=at
	g.player.velocity=Vector3.ZERO
	g.player.motion_input=Vector2.ZERO
	for i in 5:g.player._physics_process(1./30.)
	g.camera.size=extent
	g.focus=target
	g.book.orbit=orbit
	c.day=hour
	c.weather="Ясно"
	m.daylife.previous_day=hour
	m.daylife.dampness=rain
	g.paving.material_override.set_shader_parameter("wet",rain)
	g.climate.light()
	g.wildlife.update_world(.035)
	g.position_camera()
	g.camera.reset_physics_interpolation()
	g.player.reset_physics_interpolation()
	await process_frame
	await process_frame
	await process_frame
	if DisplayServer.get_name()=="headless":return
	await RenderingServer.frame_post_draw
	var pic:=root.get_texture().get_image()
	check(pic and pic.save_png("res://build/yard26-"+id+".png")==OK,id)
	print("Shot ",id," ",pic.get_size()," · draws ",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))

func capture_play(id:String)->void:
	await process_frame
	await process_frame
	if DisplayServer.get_name()=="headless":return
	await RenderingServer.frame_post_draw
	var pic:=root.get_texture().get_image()
	check(pic and pic.save_png("res://build/yard26-"+id+".png")==OK,id)
	print("Shot ",id," ",pic.get_size()," · actual camera ",g.camera.size," · balance ",m.money," · world ",g.player.position," · cat ",g.wildlife.tabby.position)

func make_walk()->void:
	await spawn(false)
	g.set_physics_process(true)
	g.player.set_physics_process(true)
	for i in 12:await process_frame
	check(not g.has_meta("filming") and g.controls.get_parent().visible,"Normal gameplay")
	await capture_play("playing")
	# Skip off-screen rasterisation while running each intermediate input
	# and physics frame. Restore the normal renderer for the final capture.
	RenderingServer.render_loop_enabled=false
	ui.show_page("Настройки")
	await settle()
	var b:=named("Вечер у склада")
	check(b!=null,"Walk button")
	if b:b.pressed.emit()
	for i in 150:
		await physics_frame
		if g.book.porch_arrived or not c.porch_light:break
	check(g.book.porch_arrived,"Arrive at doorstep")
	for i in 330:await physics_frame
	check(c.porch_light and not g.controls.get_parent().visible,"Live full-screen walk")
	RenderingServer.render_loop_enabled=true
	await settle()
	await capture_play("walk")
	g.pause_menu.back()
	await settle()
	check(not c.porch_light and g.controls.get_parent().visible,"HUD restored")
	await cleanup()

func run()->void:
	DirAccess.make_dir_recursive_absolute("res://build")
	seed(4567)
	await setup_view()
	var p:Vector3=g.player.position
	await shoot("sun",p,m.DOCK+Vector3(-.143,.74,.071),8.06,52.,0.)
	await shoot("dusk",p,m.DOCK+Vector3(-.143,.74,.071),8.06,184.,.89)
	m.room_art.approach(false,false,.85)
	await shoot("market",m.stall(0)+Vector3(-1.48,0,-.8),m.stall(0)+Vector3(0,.84,-1.),11.8,160.,.64)
	await shoot("bloom",Vector3(-6.48,0,.23),Vector3(-5.65,.65,-.64),7.4,68.,0.)
	await cleanup()
	await make_walk()
	# Retire the last readback and all queued mesh destructions before
	# tearing down the Vulkan window on a software-rendered CI host.
	if DisplayServer.get_name()!="headless":
		for i in 6:await RenderingServer.frame_post_draw
		await process_frame
	if bad==0:print("PASS: live spring, wet dusk, shops, workstations and flowers")
	quit(1 if bad else 0)
