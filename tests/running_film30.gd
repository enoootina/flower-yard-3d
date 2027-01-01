extends "res://tests/views26.gd"
## Release recording, 720x900 at 24 fps. Sample the live controllers at
## normal speed. The studio isolates the silhouette, the last pass uses
## the actual forecourt, player, paving, light and collision shapes.
const RATE:=24
const DT:=1./RATE
const OUTPUT:="res://build/running30/"
const RESOLUTION:=Vector2i(720,900)
const Studio=preload("res://scripts/studio27.gd")
const Runner=preload("res://scripts/farmer.gd")
const Walker=preload("res://scripts/market_actor.gd")
var frames:=0

class Track:
	extends Node3D
	var market
	var climate

func expose(viewport:Viewport)->void:
	await process_frame
	if DisplayServer.get_name()!="headless":
		await RenderingServer.frame_post_draw
		var shot:=viewport.get_texture().get_image()
		check(shot!=null and shot.get_size()==RESOLUTION and shot.save_jpg(OUTPUT+"%04d.jpg"%frames,.975)==OK,"save "+str(frames))
	frames+=1

func track_view(view:Studio,origin:Vector3,angle:float,magnification:float)->void:
	view.yaw=angle
	view.pitch=.107
	view.zoom=magnification
	view.frame_model()
	view.camera.position+=origin
	view.camera.reset_physics_interpolation()

func check_profile(view:Studio,sk:Skeleton3D)->void:
	# Leave additional room beyond both ankle centres for the boot tips.
	var screen:=view.camera.global_transform.affine_inverse()*sk.global_transform
	for side in [".l",".r"]:
		var joint:=sk.find_bone("foot"+side)
		var point:=screen*sk.get_bone_global_pose(joint).origin
		check(absf(point.x)<view.camera.size*.4-.175 and absf(point.y)<view.camera.size*.5-.148,"boot in frame "+str(frames))

func advance_player(p:Runner,amount:float)->void:
	p.motion_input=Vector2.RIGHT*amount
	p._physics_process(DT)
	p.body.animator.advance(DT)
	p.body.play_face(DT)

func player_pass(view:Studio,track:Track)->void:
	var p:=Runner.new()
	track.add_child(p)
	p.set_physics_process(false)
	p.body.get_node("ContactShadow").position.y=.006
	p.look.rotation.y=PI/2.
	p.camera_yaw=.0
	p.body.animator.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	# Walk into frame already carrying a few peonies. Use the same
	# balance, leg solver, contact events and pack motion as real play.
	for i in 4:p.collect(0,Vector3.UP)
	for i in 26:
		advance_player(p,.32)
		await process_frame
	for i in 6*RATE:
		var amount:=lerpf(.32,1.,smoothstep(20.,40.,i))
		if i>=96:
			p.speed_tier=2
			amount=lerpf(2./3.,1.,smoothstep(96.,105.,i))
		advance_player(p,amount)
		# The camera stays in profile through the acceleration. Only
		# the last portion swings gently towards a three-quarter view.
		var orbit:=smoothstep(78.,143.,i)
		track_view(view,p.position,.073+.408*orbit,.928-.045*orbit)
		check_profile(view,p.pack_rig)
		for stamp in p.tracks:stamp.position.y=.006
		if i in [8,62,127]:
			print("Player frame ",frames," speed ",p.get_position_delta().length()*RATE)
			check(absf(p.get_position_delta().length()*RATE-amount*p.recalculate_player_speed())<.025,"unobstructed studio speed")
		await expose(view.stage)
	p.free()
	for mark in track.get_children():mark.free()

func cast_pass(view:Studio,track:Track,job:String,outfit:int,speed:float)->void:
	var visitor:=Walker.new()
	track.add_child(visitor)
	visitor.setup(job,Vector3.ZERO,outfit)
	visitor.set_process(false)
	visitor.skin.get_node("ContactShadow").position.y=.006
	visitor.rotation.y=PI/2.
	visitor.skin.animator.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	for i in range(-10,2*RATE):
		var last:=visitor.position
		visitor.position.x+=speed*DT
		visitor.skin.locomotion(visitor.position.distance_to(last)/(DT*3.))
		visitor.skin.animator.advance(DT)
		visitor.skin.play_face(DT)
		if i<0:
			await process_frame
			continue
		var turn:=smoothstep(.0,47.,i)
		var heading:=.40-.30*turn if job=="gatherer" else .19+.31*turn
		track_view(view,visitor.position,heading,.865)
		check_profile(view,visitor.skin.head_socket.get_parent() as Skeleton3D)
		await expose(view.stage)
	visitor.free()

func garden_pass()->void:
	var p:Runner=g.player
	p.position=Vector3(-10.45,0.,18.05)
	p.look.rotation.y=PI/2.
	p.camera_yaw=.0
	p.body.animator.active=true
	p.body.animator.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	p.body.animator.play(&"Idle")
	var begin:=p.position
	for i in 2*RATE:
		advance_player(p,1.)
		var target:=p.position+Vector3(.034,.952,.0)
		var yaw:=lerpf(.22,.78,smoothstep(.0,47.,i))
		var eye:=Vector3(0.,sin(.327),cos(.327)).rotated(Vector3.UP,yaw)
		g.camera.size=2.69
		g.camera.near=3.79
		g.camera.far=45.
		g.camera.look_at_from_position(target+eye*5.,target)
		g.camera.reset_physics_interpolation()
		await expose(root)
	print("Garden run ",p.position-begin)
	check(p.position.x-begin.x>8.9,"clear route in the live garden")

func run()->void:
	DirAccess.make_dir_recursive_absolute(OUTPUT)
	seed(300162)
	await setup_view()
	c.day=61.
	c.weather="Ясно"
	g.climate.light()
	g.hide()
	var view:=Studio.new()
	root.add_child(view)
	for i in 5:await process_frame
	view.model.hide()
	view.stage.size=RESOLUTION
	view.stage.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	view.camera.current=true
	var track:=Track.new()
	view.stage.add_child(track)
	track.market=m
	track.climate=g.climate
	await player_pass(view,track)
	await cast_pass(view,track,"gatherer",-1,2.2)
	await cast_pass(view,track,"customer",0,2.6)
	view.free()
	g.show()
	await garden_pass()
	await cleanup()
	check(frames==288,"complete gait recording")
	if bad==0:print("PASS: ",frames," live gait frames")
	quit(1 if bad else 0)
