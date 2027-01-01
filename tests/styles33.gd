extends "res://tests/models32.gd"
## Freeze the actual pose, weather and lens while switching ONLY the light.
func triplet(key:String,focus:Vector3,yaw:float,tilt:float,extent:float)->void:
	paused=true
	for i in 3:
		c.profile.light33=i
		g.climate.light()
		await see("style%d-"%i+key,focus,yaw,tilt,extent)
	c.profile.light33=1
	g.climate.light()
	paused=false

func run()->void:
	DirAccess.make_dir_recursive_absolute(DIR)
	seed(29320)
	await setup_view()
	c.day=60.
	c.weather="Ясно"
	var p=g.player
	p.position=CEN
	p.look.rotation.y=.0
	for i in 4:
		p.body.change_outfit(i)
		for j in 10:
			p._physics_process(DT)
			p.body.play_face(DT)
		await process_frame
		await triplet("hero%d"%i,CEN+Vector3.UP*.997,.32,.232,2.77)
		if i==0:
			await triplet("portrait",p.body.face.global_position+Vector3(0.,.111,.081),.212,.087,.896)
			await triplet("side",CEN+Vector3.UP*1.29,-1.08,.22,1.98)
			await triplet("street",CEN+Vector3.UP*.91,.42,.76,9.12)
	p.hide()
	for i in [3,4,12,14,18,19]:
		var a:=Walker.new()
		m.add_child(a)
		a.setup("customer" if i<12 else Rig.ROLES[i-12],CEN,i)
		for j in 5:
			a.skin.play_face(DT)
			await process_frame
		await triplet("actor%02d"%i,CEN+Vector3.UP*.976,.326,.225,2.68)
		a.free()
	RenderingServer.render_loop_enabled=true
	await cleanup()
	check(shots==39,"thirteen matched views")
	if bad==0:print("PASS: lighting triplets ",shots)
	quit(1 if bad else 0)
