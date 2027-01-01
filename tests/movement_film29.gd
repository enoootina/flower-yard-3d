extends "res://tests/views26.gd"
## Close inspection in the playable yard. Drive the existing animation,
## physics and hand solvers at a fixed timestep, with the HUD hidden.
const FPS:=24
const Actor=preload("res://scripts/market_actor.gd")
const STEP:=1./FPS
const DIR:="res://build/motion29/"
var frame_id:=0

func capture(at:Vector3,extent:float,heading:float,pitch:float)->void:
	var eye:=Vector3(0.,sin(pitch),cos(pitch)).rotated(Vector3.UP,heading)
	g.camera.size=extent
	g.camera.near=3.48
	g.camera.far=46.
	g.camera.look_at_from_position(at+eye*5.,at)
	g.camera.reset_physics_interpolation()
	await process_frame
	if DisplayServer.get_name()!="headless":
		await RenderingServer.frame_post_draw
		var shot:Image=root.get_texture().get_image()
		check(shot!=null and shot.save_jpg(DIR+"%04d.jpg"%frame_id,.975)==OK,"save "+str(frame_id))
	frame_id+=1

func run()->void:
	DirAccess.make_dir_recursive_absolute(DIR)
	seed(29371)
	await setup_view()
	c.day=61.
	c.weather="Ясно"
	g.climate.light()
	var p=g.player
	var start:=Vector3(-6.1,0.,18.83)
	p.position=start
	p.look.rotation.y=.0
	p.body.animator.play(&"Idle")
	p.body.animator.active=true
	p.body.expression("smile")
	p.body.play_face(STEP)
	p.body._next_blink=.44
	for i in 3*FPS:
		if i==15:p.body.look_at_point(start+Vector3(.88,1.31,1.81),.57)
		if i==25:p.body.expression("joy")
		if i==49:p.body.expression("smile")
		p.body.play_face(STEP)
		await capture(start+Vector3.UP*1.59,1.07,.15+.17*i/(3.*FPS),.238)
	p.hide()
	var worker:=Actor.new()
	m.add_child(worker)
	worker.setup("seller",start)
	worker.set_process(false)
	for i in 2*FPS:
		worker.coffee_pose(float(i)/(2*FPS-1))
		worker.skin.play_face(STEP)
		var eye:=worker.skin.face.global_position
		await capture(eye+Vector3(.04,.023,.084),1.24,.68,.193)
	worker.free()
	var walkers:=[]
	for i in [3,11]:
		var customer:=Actor.new()
		m.add_child(customer)
		var off:=Vector3(-.15,0.,.65) if i==3 else Vector3(.15,0.,-.65)
		customer.setup("customer",start+Vector3.LEFT*3.1+off,i)
		customer.rotation.y=PI/2.
		customer.shop_id=0
		customer.order=2
		customer.carry_purchase(0)
		customer.reaction=.0
		customer.skin.locomotion(.71)
		walkers.append(customer)
	for i in 3*FPS:
		for guest in walkers:
			guest.position.x+=2.13*STEP
			guest.skin.play_face(STEP)
		var midpoint:Vector3=(walkers[0].position+walkers[1].position)*.5
		await capture(midpoint+Vector3.UP*.94,3.53,1.43-i*.006,.316)
	for guest in walkers:guest.free()
	p.show()
	p.position=start+Vector3.LEFT*4.68
	p.look.rotation.y=PI/2.
	p.camera_yaw=.0
	p.motion_input=Vector2.RIGHT
	for i in 2*FPS:
		if i==16:p.collect(0,p.position+Vector3(.55,.65,.66))
		p._physics_process(STEP)
		p.body.play_face(STEP)
		await capture(p.position+Vector3(.056,1.,0.),2.88,.69+i*.009,.321)
	await cleanup()
	check(frame_id==240,"complete film")
	if bad==0:print("PASS: ",frame_id," live animation frames")
	quit(1 if bad else 0)
