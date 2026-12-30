extends SceneTree
# Drive the actual CharacterBody3D, with the farm's camera transform,
# inventory transfers, changes of direction and normal collision geometry.
var fail:=0
var checks:=0
var p
var d
var g
var m
func check(ok:bool,msg:String)->void:
	checks+=1
	if not ok:
		fail+=1
		if fail<12:push_error(msg)
func _initialize():call_deferred("run")
func attached()->void:
	var delta:Vector3=d.cart.global_position-p.global_position
	check(delta.dot(p.look.global_basis.z)>.99,"ahead")
	check(absf(delta.dot(p.look.global_basis.x))<.001,"centred")
	check(d.cart.global_basis.z.dot(p.look.global_basis.z)>.999,"cart heading")
	if p.velocity.length()>.05:
		check(p.velocity.normalized().dot(d.cart.global_basis.z)>.999,"no strafe")
	for i in 2:
		var arm:SkeletonIK3D=p.harvest_arms[i]
		check(arm.is_running() and arm.get_node(arm.target_node)==p.grips[i],"two hands")
		var pos:Vector3=d.cart.to_local(p.grips[i].global_position)
		check(pos.distance_to(d.cart.GRIP*Vector3(1 if i==0 else -1,1,1)-Vector3.BACK*d.cart.OFFSET)<.00001,"handle socket")
func run():
	g=load("res://scenes/garden.tscn").instantiate()
	g.persist_trade=false
	root.add_child(g)
	g.set_physics_process(false)
	g.set_process(false)
	p=g.player
	m=g.market
	d=m.daylife
	m.audio.set_enabled(false)
	m.campaign.sector=4
	m.campaign.level=6
	m.campaign.profile.calm=false
	m.refresh_pads()
	m.bought(m.pads.open2)
	m.apply_sector()
	m.region_menu.close()
	d.ensure_cart()
	p.position=d.cart.position-Vector3.BACK*d.cart.OFFSET
	p.look.rotation.y=.78
	d.interact()
	check(p.pushing and d.towing,"pick up")
	check(p.look.basis.z.dot(Vector3.BACK)>.999,"face parked cart")
	attached()
	m.freight_goal=[8,4,0,0,0,0,0,0]
	m.goods=[9,5,0,0,0,0,0,0]
	for step in 4:d.tick(.6)
	check(d.state.cart.size()==12 and m.goods[0]==1 and m.goods[1]==1,"auto-load limit and counts")
	check(d.cart_boxes.all(func(b):return b.visible),"physical cargo")
	var start:Vector3=p.position
	p.camera_yaw=.63
	p.motion_input=Vector2.DOWN.rotated(p.camera_yaw)
	for t in 36:
		await physics_frame
		attached()
	check(p.position.z>start.z+1. and absf(p.position.x-start.x)<.001,"real movement follows rotated stick")
	check(absf(d.cart.wheels[0].rotation.x)>.001,"wheels")
	p.collect(0,p.position+Vector3.RIGHT)
	p.work_pose(Vector3.LEFT,2,0.)
	check(p.reach_time==0.,"harvest does not break grip")
	p.unload(0,m.DOCK)
	check_arm()
	for motion in [Vector2.UP,Vector2.RIGHT,Vector2.DOWN,Vector2.LEFT,Vector2.RIGHT]:
		p.motion_input=motion.rotated(p.camera_yaw)
		for _t in 25:
			await physics_frame
			attached()
		check(p.look.global_basis.z.dot(Vector3(motion.x,0,motion.y))>.999,"turn and reverse")
	p.motion_input=Vector2.ZERO
	await physics_frame
	var stop:Vector3=p.position
	for _t in 4:
		await physics_frame
		attached()
	check(stop.is_equal_approx(p.position),"stop without sliding")
	p.position=m.loading_point()-p.look.basis.z*2.35
	await physics_frame
	await physics_frame
	check(d.can_unload_cart(),"reach delivery with front axle")
	var pad=m.pads.values().front()
	var target:Vector3=p.position
	m.money=2500
	p.position=pad.position
	m.nearest_pad=pad
	for frame in 45:pad.tick(.025,p,m)
	check(m.money==2500 and pad.hold==0 and pad.signs.all(func(t):return not t.visible),"delivery does not buy an upgrade or obscure the truck")
	p.position=target
	d.align_cart()
	m.refresh_status()
	g.camera.size=11.9
	g.focus=p.position+Vector3.UP*.75
	for r in 12:
		g.book.orbit=TAU*r/12.
		g.position_camera()
		m.fit_fixed_signs()
		m.fit_manifest()
		var rect:Vector2=g.camera.unproject_position(m.truck_sign.global_position)
		var cargo:Vector2=g.camera.unproject_position(d.cart.global_position+Vector3.UP*.7)
		var unit:float=g.get_viewport().get_visible_rect().size.y/g.camera.size
		check(absf(rect.y-cargo.y)>unit*.95 or absf(rect.x-cargo.x)>unit*1.7,"manifest clear at camera bearing "+str(r))
	g.book.orbit=0.
	m.truck_pause=3.
	check(not d.can_unload_cart(),"departed")
	m.truck_pause=0.
	d.interact()
	check(m.loaded==m.freight_goal and d.state.cart.is_empty() and d.towing,"full unloading")
	d.interact()
	check(not d.towing and not p.pushing and d.cart_boxes.all(func(b):return not b.visible),"park at truck")
	verify_signs()
	var parked:Vector3=d.cart.position
	p.position=m.DOCK
	m.loaded.fill(0)
	d.load_cart()
	check(d.state.cart.is_empty() and d.cart.position==parked,"no remote loading")
	p.position=parked-Vector3.BACK
	d.interact()
	check(d.towing,"can pick up after stopping")
	g.machines.activate("tractor")
	check(not p.pushing and not d.towing and not d.can_take_cart(),"vehicle exclusive")
	g.machines.dismount()
	d.interact()
	g.valley.start(1)
	check(not d.towing and not p.pushing and not d.can_take_cart(),"trip releases grips")
	g.valley.leave()
	var w=m.hire("porter")
	w.cart=true
	w.bag=[0,1,0,1]
	m.crew.show_pack(w)
	check(w.cart_view.position.z>1. and w.pack.get_parent()==w.cart_view,"porter cart")
	w.coffee_pose(.5)
	w.end_break()
	for ik in w.carrying_arms:
		check(ik.is_running() and ik.get_node(ik.target_node).get_parent()==w.cart_view,"porter grip after coffee")
	g.free()
	print("Handcart checks ",checks," failures ",fail)
	if fail==0:print("PASS: handcart direction, grip, turns, cargo, loading and unloading, machine, trip and porter")
	quit(1 if fail else 0)
func check_arm()->void:
	check(not p.support_arm.is_running(),"no conflicting IK")

func verify_signs()->void:
	var hire=m.pads.seller0
	p.position=hire.position+Vector3.FORWARD*.6
	m.nearest_pad=hire
	hire.tick(.02,p,m)
	check(hire.signs[0].visible,"clerk price on foot")
	var price:Sprite3D=hire.signs[0]
	var board:Sprite3D=m.truck_sign.get_meta("board")
	var unit:float=g.get_viewport().get_visible_rect().size.y/g.camera.size
	for r in 12:
		g.book.orbit=TAU*r/12.
		# Reproduce the first kiosk and vehicle together on a narrow phone.
		g.focus=(price.global_position+m.FREIGHT+Vector3.UP*1.6)*.5
		g.position_camera()
		m.fit_fixed_signs()
		m.fit_manifest()
		var offset:Vector2=(g.camera.unproject_position(price.global_position)-g.camera.unproject_position(board.global_position)).abs()
		check(offset.x>(price.scale.x+board.scale.x)*1.8*unit or offset.y>(price.scale.y+board.scale.y)*.64*unit,"price clear of ticket "+str(r))
	g.book.orbit=0.
