extends "res://tests/startup.gd"
## Render the live gallery viewport. Scene, skeleton, outfit, lights, materials
## and camera gestures are all production resources. Only the time is stepped.
const STUDIO=preload("res://scripts/studio27.gd")
const RATE:=24
const N:=RATE*12
const FRAME_SIZE:=Vector2i(864,960)
const FACE_YAW:=11.
const TURNS:=[FACE_YAW,-78.,FACE_YAW,101.,FACE_YAW]

func still(view,dir:String,label:String)->void:
	view.frame_model()
	await settle(2)
	await RenderingServer.frame_post_draw
	var shot:Image=view.stage.get_texture().get_image()
	check(shot and shot.get_size()==FRAME_SIZE and shot.save_png(dir+label+".png")==OK,label)

# Use the same idle sample and lens for both ears. The profile view
# isolates the cheek even with the idle head turn and brim inclination.
func portraits(view,dir:String)->void:
	view.stage.size=FRAME_SIZE
	view.zoom=2.80
	view.centre_y=.58
	for pose in [[0,3,"front"],[-36,4,"cheek"],[-78,3,"left"],[58,4,"reverse"],[101,3,"right"],[-160,4,"back"]]:
		view.yaw=deg_to_rad(pose[0])
		view.pitch=deg_to_rad(pose[1])
		await still(view,dir,pose[2])
	# Keep the head still and vary only the face mesh. The idle head
	# is turned eleven degrees relative to the shoulders.
	var actor=view.model.get_child(0)
	view.zoom=5.
	view.centre_y=.645
	view.yaw=deg_to_rad(FACE_YAW)
	view.pitch=deg_to_rad(3.)
	for label in ["direct","joy","sad","blink"]:
		actor.expression(label if label in ["joy","sad"] else "smile")
		actor.blink(label=="blink")
		await still(view,dir,label)
	actor.blink(false)
	view.zoom=3.75

func run()->void:
	if DisplayServer.get_name()=="headless":
		quit(0)
		return
	var view:=STUDIO.new()
	root.add_child(view)
	await settle(5)
	var actor=view.model.get_child(0)
	var dir:="res://build/orbit/"
	DirAccess.make_dir_recursive_absolute(dir)
	view.stage.size=FRAME_SIZE
	view.stage.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	view.camera.current=true
	view.frame_model()
	actor.animator.play(&"Idle",0.)
	actor.animator.seek(.2,true)
	actor.animator.pause()
	await settle(3)
	await portraits(view,dir)
	var last_clip:="Idle"
	for i in N:
		var t:=float(i)/RATE
		var clip:="Idle"
		var pos:=.2+fmod(t,3.2)
		if t<8.:
			# Ease to a stop on each profile and return through the smile.
			var leg:=clampf((t-.25)/1.875,.0,4.)
			var k:=mini(floori(leg),3)
			var yaw:=lerpf(TURNS[k],TURNS[k+1],smoothstep(.0,1.,leg-k))
			view.yaw=deg_to_rad(yaw)
			view.pitch=deg_to_rad(3.)
			actor.blink((i>=18 and i<21) or (i>=110 and i<113))
		else:
			if i==8*RATE:
				view.zoom=1.
				view.centre_y=.0
			view.yaw=deg_to_rad(-38.)
			view.pitch=deg_to_rad(6.)
			clip="market/Walk"
			pos=fmod(t-8.,.47)
			if t>=10.:
				view.yaw=deg_to_rad(48.)
				clip="Running_A"
				pos=fmod(t-10.,.46)
		if clip!=last_clip:
			actor.animator.play(clip,.0)
			last_clip=clip
		actor.animator.seek(fmod(pos,actor.animator.current_animation_length),true)
		actor.animator.pause()
		view.frame_model()
		await RenderingServer.frame_post_draw
		var image:=view.stage.get_texture().get_image()
		check(image!=null and image.get_size()==FRAME_SIZE,"stage size")
		if failures:break
		check(image.save_jpg(dir+"%04d.jpg"%i,.975)==OK,"save frame")
		if i%48==0:print("frame ",i)
		await process_frame
	check(await preload("res://tests/cast29.gd").record(view,dir),"cast portraits")
	view.free()
	if failures==0:print("PASS: wardrobe orbit and movement")
	quit(1 if failures>0 else 0)
