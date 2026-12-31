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
	g.player.position=m.DOCK+Vector3(-.25,0,.62)
	g.player.look.rotation.y=.19
	g.player.set_physics_process(true)
	for k in 136:
		var t:=smoothstep(0.,135.,float(k))
		var hour:=82.+102.*smoothstep(.0,94.,float(k))
		var damp:=.89*smoothstep(30.,93.,float(k))
		var point:Vector3=m.DOCK+Vector3(.06,.68,-.46)
		await pan(point+Vector3(.08*t,0,-.22+.35*t),13.3-3.17*t,hour,damp,-.36+.432*t,Vector2.ZERO)
	print("Reel ends ",Engine.get_process_frames()," frames ",Engine.get_process_frames()-frame0)
	print("PASS: live farm reel")
	quit(0)
