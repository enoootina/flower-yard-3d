extends "res://tests/views26.gd"
## Capture with --fixed-fps 24 --resolution 720x900. Use the same aisle,
## navigation goal and camera on every pass, including the previous build.
const Walker=preload("res://scripts/market_actor.gd")
const RATE:=24
const DT:=1./RATE
const OUTPUT:="res://build/walk31/"
const RESOLUTION:=Vector2i(720,900)
const START:=Vector3(-10.45,0.,18.05)
const GOAL:=Vector3(.32,0.,18.05)
const LEAD:=8
var frames:=0

func follow_actor(actor:Walker)->void:
	var target:=actor.position+Vector3(.032,.952,.0)
	var eye:=Vector3(.194,.311,.931).normalized()
	g.camera.look_at_from_position(target+eye*5.,target)
	g.camera.reset_physics_interpolation()

func take(job:String,outfit:int,speed:float,purchase:=false)->void:
	var actor:=Walker.new()
	m.add_child(actor)
	actor.setup(job,START,outfit)
	actor.rotation.y=PI/2.
	if job=="customer" and actor.has_method("visitor_speed"):
		speed=actor.call("visitor_speed",speed)
	if job!="customer" and actor.has_method("staff_speed"):
		speed=actor.call("staff_speed")
	if purchase:
		actor.shop_id=0
		actor.order=2
		actor.carry_purchase(0)
		actor.leaving=true
	actor.reset_physics_interpolation()
	var max_error:=0.
	var start_frame:=frames
	for i in range(-LEAD,3*RATE):
		await process_frame
		m.routes.index_actors([actor] if job!="customer" else [],[actor] if job=="customer" else [])
		actor.walk(GOAL,DT,speed)
		actor.skin.play_face(DT)
		follow_actor(actor)
		var expected:=START+Vector3.RIGHT*(speed*DT*(i+LEAD+1))
		max_error=maxf(max_error,actor.position.distance_to(expected))
		if i<0:continue
		if DisplayServer.get_name()!="headless":
			await RenderingServer.frame_post_draw
			var shot:=root.get_texture().get_image()
			check(shot!=null and shot.get_size()==RESOLUTION and shot.save_jpg(OUTPUT+"%04d.jpg"%frames,.975)==OK,"save "+str(frames))
		frames+=1
	print("Frames ",start_frame,"–",frames-1," ",job," ",outfit," speed ",speed," end ",actor.position," max drift ",max_error," clip ",actor.skin.animator.current_animation)
	check(max_error<.01 and actor.skin.moving and actor.skin.animator.is_playing(),"clear walking path for "+job+str(outfit))
	m.routes.index_actors([],[])
	actor.free()

func run()->void:
	DirAccess.make_dir_recursive_absolute(OUTPUT)
	seed(310162)
	await setup_view()
	c.day=61.
	c.weather="Ясно"
	g.climate.light()
	g.player.hide()
	g.camera.size=2.60
	g.camera.near=3.85
	g.camera.far=45.
	await take("gatherer",-1,2.2)
	await take("customer",0,2.6)
	await take("customer",3,2.8,true)
	await cleanup()
	check(frames==216,"walk recording")
	if bad==0:print("PASS: ",frames," live walking frames")
	quit(1 if bad else 0)
