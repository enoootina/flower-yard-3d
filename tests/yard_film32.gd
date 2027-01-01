extends "res://tests/views26.gd"
## Use an unmodified farm, its controllers and its camera. The close passes
## follow moving rigs on the same aisle on both sides of the comparison.
const Walker=preload("res://scripts/market_actor.gd")
const RATE:=24
const DT:=1./RATE
const OUTPUT:="res://build/yard32/"
const START:=Vector3(-10.45,0.,18.05)
const GOAL:=Vector3(.32,0.,18.05)
var frames:=0

func capture()->void:
	if DisplayServer.get_name()!="headless":
		await RenderingServer.frame_post_draw
		var shot:=root.get_texture().get_image()
		check(shot!=null and shot.get_size()==Vector2i(720,900) and shot.save_jpg(OUTPUT+"%04d.jpg"%frames,.963)==OK,"save "+str(frames))
	frames+=1

func follow_camera(target:Vector3,yaw:float,pitch:float,extent:float)->void:
	var eye:=Vector3(0.,sin(pitch),cos(pitch)).rotated(Vector3.UP,yaw)
	g.camera.near=3.12
	g.camera.far=45.
	g.camera.size=extent
	g.camera.look_at_from_position(target+eye*5.,target)
	g.camera.reset_physics_interpolation()

func farm()->void:
	await spawn(false)
	g.set_physics_process(true)
	g.player.set_physics_process(true)
	for i in 8:await process_frame
	var start:Vector3=g.player.position
	Input.action_press("ui_right",.68)
	for i in 48:
		if i==20:
			Input.action_release("ui_right")
			Input.action_press("ui_up",.78)
		if i==42:Input.action_release("ui_up")
		await process_frame
		await capture()
	# Keep the real HUD, navigation and first sale in the demonstration.
	for i in 144:
		if i%12==0 and g.first17.banner.visible and not g.expansion.nav.target.is_finite() and not g.first17.approach.is_finite():
			g.first17.pressed()
		await process_frame
		await capture()
	print("Guided sales ",c.sold[0]," balance ",m.money)
	check(c.sold[0]>0,"first guided sale")
	print("Playing ",start," to ",g.player.position," HUD ",g.controls.get_parent().visible)
	check(g.player.position.distance_to(start)>.6 and g.controls.get_parent().visible,"live joystick route")
	await cleanup()

func run_player()->void:
	var p=g.player
	p.position=START
	p.camera_yaw=0.
	p.look.rotation.y=PI/2.
	p.motion_input=Vector2.RIGHT*.48
	p.body.animator.play(&"Idle")
	p.reset_physics_interpolation()
	p.set_physics_process(true)
	for i in range(-5,72):
		p.motion_input=Vector2.RIGHT*lerpf(.48,1.,smoothstep(8.,28.,i))
		await process_frame
		p.body.play_face(DT)
		follow_camera(p.position+Vector3(.09,.985,0),-.4+.94*smoothstep(0.,70.,i),.244,2.83)
		if i>=0:await capture()
	print("Player ",START," to ",p.position," ",p.body.animator.current_animation)
	check(p.position.x-START.x>7.5,"actual stride")
	p.set_physics_process(false)
	p.hide()
	for b in p.bundles:b.hide()

func follow_worker(job:String,outfit:int)->void:
	var actor:=Walker.new()
	m.add_child(actor)
	actor.setup(job,START,outfit)
	actor.rotation.y=PI/2.
	var speed:=actor.staff_speed() if job!="customer" else actor.visitor_speed(2.6)
	if job=="gatherer":
		actor.bag=[0,1,0,2,0,2,0,1]
	elif job=="porter":
		actor.cart=outfit==-1
		actor.bag=[0,0,1,2,1,2,0,1]
	else:
		actor.shop_id=0
		actor.order=2
		actor.carry_purchase(0)
		actor.leaving=true
		actor.reaction=.0
	if job!="customer":m.crew.show_pack(actor)
	actor.reset_physics_interpolation()
	for i in range(-6,72):
		await process_frame
		m.routes.index_actors([actor] if job!="customer" else [],[actor] if job=="customer" else [])
		actor.walk(GOAL,DT,speed)
		actor.skin.play_face(DT)
		var ease:=smoothstep(.0,71.,i)
		var yaw:=lerpf(-1.019,.31,ease) if job=="gatherer" else lerpf(.025,.88,ease)
		var target:=actor.position+Vector3(.57 if actor.cart else .0,.96,.0)
		follow_camera(target,yaw,.29+.103*ease,3.54 if actor.cart else 2.908)
		if i>=0:await capture()
	print("Route ",job," #",outfit," ",START," to ",actor.position," clip ",actor.skin.animator.current_animation)
	check(actor.position.x-START.x>2. and actor.skin.moving,"walking "+job)
	m.routes.index_actors([],[])
	actor.free()

func run()->void:
	DirAccess.make_dir_recursive_absolute(OUTPUT)
	seed(29320)
	await farm()
	await setup_view()
	c.day=60.
	c.weather="Ясно"
	g.climate.light()
	await run_player()
	await follow_worker("gatherer",-1)
	await follow_worker("customer",11)
	await follow_worker("porter",-2)
	await follow_worker("porter",-1)
	await cleanup()
	check(frames==552,"all field frames")
	if bad==0:print("PASS: ",frames," live yard frames")
	quit(1 if bad else 0)
