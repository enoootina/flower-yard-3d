extends SceneTree
# Seven districts, route finding, stage changes and the four delivery modes.
var failures:=0
var checks:=0

func _initialize()->void:
	call_deferred("run")

func check(b:bool,label:String)->void:
	checks+=1
	if not b:
		failures+=1
		push_error(label)

func walk_leg(g,w,src:int,dest:int)->void:
	# Collision sweep over the same navigation path at each step. The
	# subsequent real-time walk also covers the player controller and HUD.
	g.player.position=w.ORIGIN+w.entrances[src]+Vector3.BACK*.53
	w.plan(dest)
	var dt:=.075
	for i in 200:
		g.player.motion_input=Vector2.ZERO
		w.tick(dt)
		if w.target<0:break
		var axis:Vector2=g.player.motion_input
		var step:=Vector3(axis.x,0,axis.y).rotated(Vector3.UP,g.player.camera_yaw)
		g.player.move_and_collide(step*dt*g.player.recalculate_player_speed())
	check(w.reached()==dest,"sweep %d to %d stopped at %s"%[src,dest,w.local()])
	w.stop_walking()

func run()->void:
	var g=load("res://scenes/garden.tscn").instantiate()
	g.persist_trade=false
	root.add_child(g)
	g.market.audio.set_enabled(false)
	var x=g.expansion
	var w=x.world
	var c=g.market.campaign
	c.level=6
	c.sector=4
	c.free=true
	g.market.region_menu.close()
	var base:Vector3=g.player.position
	x.visit(8)
	check(w.active and w.reached()==8 and not w.map_points()[1].open,"first workshop")
	c.guild.state.done=23
	c.guild.remember()
	var all:=[]
	for i in w.SITES.size():
		var n:int=w.SITES[i][0]
		x.visit(n)
		await physics_frame
		check(w.active and w.reached()==n and w.zone==i,"entered zone "+str(i))
		var locations:Array=w.map_points()
		for p in locations:
			check(p.open and not p.level in all,"unique, accessible "+str(p.level))
			all.append(p.level)
			check(w.tile.get_node("Site%d"%p.level).mesh.get_surface_count()>0,"visual")
			for q in locations:
				if q.level==p.level:continue
				check(p.at.distance_to(q.at)>12.,"room to walk")
				walk_leg(g,w,p.level,q.level)
		for t in [1.,5.,12.]:w.animate(t)
		if i==0:
			g.player.position=w.ORIGIN+w.site_position(n)+Vector3.FORWARD*3.1
			w.animate(.23)
			check(w.tile.get_node("Site8").material_override!=null,"see through an obstructing wall")
			g.player.position=w.ORIGIN+w.entrances[n]
			w.animate(.23)
			check(w.tile.get_node("Site8").material_override==null,"restore solid building")
	check(all.size()==27,"27 sites")
	x.visit(31)
	for stage in 6:
		x.economy.group.house=stage
		w.tick(.6)
		check(w.art_stamp[1]==stage,"estate stage "+str(stage))
	w.aim(34)
	for i in 750:
		await physics_frame
		if w.target<0:break
	check(w.reached()==34,"walking to another door, at "+str(w.local()))
	for mode in 4:
		var n:int=[8,15,25,29][mode]
		x.visit(n,true)
		var prev:int=g.market.money
		check(w.riding and w.road_mode==mode,"mode "+str(mode))
		for j in 300:
			if not w.riding:break
			var goal:float=0.
			for packet in w.cargo:
				if packet.get_parent()==w.car or packet.position.z>w.car.position.z+.8:continue
				goal=packet.position.x
				break
			var steer:=signf(goal) if mode==2 else clampf((goal-w.car_x)*5.,-1.,1.)
			g.controls.finger=5
			g.controls.offset=Vector2(steer*g.controls.RADIUS,0)
			w.motor(.035)
			w.animate(.035)
		check(not w.riding and w.reached()==n,"arrived")
		check(w.boxes==5 and g.market.money==prev+50,"cargo bonus "+str([mode,w.boxes]))
	x.visit(25,true)
	var before:int=g.market.money
	w.use()
	check(g.market.money==before and not w.riding and w.reached()==25,"skip")
	x.exit_world()
	await process_frame
	check(not w.active and g.player.position.distance_to(base)<.1,"return to farm")
	g.queue_free()
	await process_frame
	print("District routes %d checks, %d failures"%[checks,failures])
	if not failures:print("PASS: seven districts, 80 paths, four cargo routes, site access and return")
	quit(1 if failures else 0)
