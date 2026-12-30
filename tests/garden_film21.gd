extends "res://tests/paths_camera21.gd"
## Short inspection reel. The final shot invokes the tutorial action and
## follows a real stop, trigger, and opening with no change to the wallet.
func shot(at:Vector3,target:Vector3,size:float,day:float)->void:
	var m=g.market
	g.player.position=at
	g.player.motion_input=Vector2.ZERO
	g.player.velocity=Vector3.ZERO
	g.camera.size=size
	g.focus=target
	g.set_meta("shot_size",size)
	g.set_meta("shot_focus",target)
	m.campaign.day=day
	m.daylife.previous_day=day
	m.light_clock=0.
	g.climate.light()
	g.position_camera()

func run()->void:
	await farm(0)
	g.set_meta("filming",true)
	g.controls.get_parent().hide()
	g.controls.modal_layer.hide()
	var m=g.market
	m.campaign.weather="Ясно"
	shot(Vector3(-11.58,0,-12.1),Vector3(-10.,.57,-10.9),13.3,36.)
	g.expansion.nav.go(Vector3(-11.58,0,-6.85))
	for j in 52:
		g.set_meta("shot_focus",Vector3(-10.,.57,-10.9+2.3*smoothstep(.0,50.,j)))
		await process_frame
	shot(Vector3(-.72,0,20.78),Vector3(-1.11,.57,17.4),13.2,68.)
	g.expansion.nav.go(Vector3(-.72,0,15.73))
	for j in 52:
		g.set_meta("shot_focus",Vector3(-1.11,.57,17.4-2.27*smoothstep(.0,50.,j)))
		await process_frame
	shot(Vector3(-1.23,0,11.02),Vector3(.92,.44,12.41),12.65,149.)
	g.controls.get_parent().show()
	g.controls.modal_layer.show()
	var entering=m.orchard
	for j in 21:await process_frame
	var balance:int=m.money
	g.first17.go()
	var passed:=-1
	for j in 93:
		if m.campaign.sector==1 and passed<0:passed=j
		if passed>=0:
			if m.showing_new_plot():require(not m.region_menu.modal.visible,"Reward covers gate")
			var t:=smoothstep(.0,48.,j-passed)
			g.set_meta("shot_focus",Vector3(.92+2.82*t,.44,12.41-1.42*t))
			g.set_meta("shot_size",12.65+3.13*t)
		await process_frame
	# The offline movie uses 24 fps. A faster logic test still needs
	# to wait for the real-time swing and retraction to complete.
	for frame_index in 90:
		if not is_instance_valid(entering):break
		await process_frame
	require(passed>=0 and m.money==balance and not is_instance_valid(entering),"Free gate must open and retire")
	print("Gate opened at ",passed,". Player ",g.player.position,", wallet ",m.money)
	g.free()
	if not bad:print("PASS: live garden expansion")
	quit(1 if bad else 0)
