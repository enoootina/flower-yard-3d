extends "res://tests/views26.gd"
## Inspect the real game nodes in the live forecourt with the gameplay
## lights, equipment, skeleton modifiers and outfit variants.
const Walker=preload("res://scripts/market_actor.gd")
const Rig=preload("res://scripts/cast_rig.gd")
const CEN:=Vector3(-6.48,0,18.05)
const DIR:="res://build/check32/"
const DT:=1./24.
var shots:=0

func expose(id:String)->void:
	RenderingServer.render_loop_enabled=true
	await process_frame
	if DisplayServer.get_name()!="headless":
		await RenderingServer.frame_post_draw
		var shot:=root.get_texture().get_image()
		check(shot!=null and shot.save_jpg(DIR+id+".jpg",.985)==OK,"shot "+id)
	shots+=1
	RenderingServer.render_loop_enabled=false

func see(id:String,focus:Vector3,yaw:float,tilt:float,extent:float)->void:
	var eye:=Vector3(0.,sin(tilt),cos(tilt)).rotated(Vector3.UP,yaw)
	g.camera.near=1. if extent>8. else 3.
	g.camera.far=52.
	g.camera.size=extent
	g.camera.look_at_from_position(focus+eye*5.,focus)
	g.camera.reset_physics_interpolation()
	await expose(id)

func detail(person,id:String)->void:
	var at:Vector3=person.global_position
	for i in 6:
		person.play_face(DT)
		await process_frame
	await see(id+"-front",at+Vector3.UP*.997,.32,.232,2.77)
	await see(id+"-side",at+Vector3.UP*.96,-1.23,.302,2.85)
	await see(id+"-back",at+Vector3.UP*.996,2.67,.37,2.86)
	for j in 73:person.play_face(DT)
	# Expose the portrait between blinks, without suspending the eyelids.
	for j in 10:
		if person._lid<.025:break
		person.play_face(DT)
	await see(id+"-face",person.face.global_position+Vector3(0.,.111,.081),.212,.087,.896)
	await see(id+"-far",at+Vector3.UP*.92,.55,.69,6.12)

func run()->void:
	DirAccess.make_dir_recursive_absolute(DIR)
	seed(29320)
	await spawn(false)
	g.set_physics_process(true)
	g.player.set_physics_process(true)
	for i in 8:await process_frame
	await expose("start")
	Input.action_press("ui_right",.67)
	for i in 16:await process_frame
	await expose("play")
	Input.action_release("ui_right")
	await cleanup()
	await setup_view()
	c.day=60.
	c.weather="Ясно"
	g.climate.light()
	var p=g.player
	p.position=CEN
	p.look.rotation.y=.0
	p.body.animator.play(&"Idle")
	for i in 4:
		p.body.change_outfit(i)
		for j in 9:p._physics_process(DT)
		await detail(p.body,"hero%d"%i)
	p.hide()
	for i in 20:
		var id:="actor%02d"%i
		var job:String="customer" if i<12 else Rig.ROLES[i-12]
		var a:Walker
		if job in ["mill","jam","kettle","perfume"]:
			var fixture:=Node3D.new()
			fixture.position=CEN-Vector3(-1.07,0,.38)
			c.hired_artisans[job]=true
			m.staff_workshop(job,fixture)
			fixture.free()
			a=m.artisans[job].get_parent()
			a.rotation.y=.0
			m.work_gesture(job)
		else:
			a=Walker.new()
			m.add_child(a)
			a.setup(job,CEN,i)
		if job=="gatherer":
			a.bag=[0,1,0,2,0,2,0,1]
			m.crew.show_pack(a)
		await detail(a.skin,id)
		if i<12:
			a.order=2
			a.shop_id=0
			a.carry_purchase(0)
			a.leaving=true
			a.reaction=.0
			for j in 14:
				a.skin.play_face(DT)
				await process_frame
			await see(id+"-take",CEN+Vector3.UP*1.03,-.21,.255,2.7)
			await see(id+"-hold",CEN+Vector3.UP*.98,.95,.285,2.83)
		elif job in ["gatherer","seller","porter"]:
			a.set_process(false)
			a.coffee_pose(.52)
			for j in 7:
				a.skin.play_face(DT)
				await process_frame
			await see(id+"-sip",CEN+Vector3.UP*1.26,.74,.24,1.92)
		m.artisans.erase(job)
		a.free()
	var w:=Walker.new()
	m.add_child(w)
	w.setup("porter",CEN)
	w.cart=true
	w.fit_cart()
	for i in 5:await process_frame
	await see("cart",CEN+Vector3(.0,.92,.57),1.27,.36,3.54)
	w.free()
	RenderingServer.render_loop_enabled=true
	await cleanup()
	print("Camera samples ",shots)
	check(shots==150,"all live samples")
	if bad==0:print("PASS: live model views")
	quit(1 if bad else 0)
