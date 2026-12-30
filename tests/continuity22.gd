extends "res://tests/startup.gd"
# Exercise the transitions that are not covered by the individual area tests.
func redirect(n:Node)->void:
	if n.get_script()==preload("res://scripts/garden.gd") and n.persist_trade:
		n.trade_save_path=path

func sleep_for(m,seconds:int)->void:
	m._notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	m.suspended_at-=seconds
	m._notification(Node.NOTIFICATION_APPLICATION_RESUMED)

func crossing(m,dt:float)->void:
	var pair:=[m.Actor.new(),m.Actor.new()]
	var ends:=[Vector3(2.,0,16.25),Vector3(0.,0,18.25)]
	for i in 2:
		m.add_child(pair[i])
		pair[i].setup("customer",ends[i]-Vector3(4.,0,0.) if i==0 else ends[i]-Vector3(0.,0,4.),i)
	pair[0].leaving=true
	var closest:=INF
	for tick in ceili(3./dt):
		m.routes.index_actors([],pair)
		for i in 2:
			var a=pair[i]
			a.position=m.routes.separated_step(a,a.position.move_toward(ends[i],dt*(2.8 if a.leaving else 2.6)),dt)
		closest=minf(closest,pair[0].position.distance_to(pair[1].position))
	print("Crossing dt ",dt,": ",closest,", positions ",pair[0].position," / ",pair[1].position)
	check(closest>=.3 and pair[0].position==ends[0] and pair[1].position==ends[1],"customers clear crossing at dt="+str(dt))
	m.routes.index_actors(m.workers,m.visitors)
	for a in pair:a.free()

func run()->void:
	seed(2084)
	change_scene_to_file("res://scenes/garden.tscn")
	await settle(12)
	var g=current_scene
	var m=g.market
	var c=m.campaign
	var v=g.valley
	var e=g.estate
	var ui=m.region_menu
	g.set_physics_process(false)
	g.player.set_physics_process(false)
	ui.close()
	crossing(m,1./60.)
	crossing(m,.1)
	var seller=m.hire("seller",0)
	m.shops[0].seller=true
	m.goods[0]=10
	v.shift.state.active=true
	c.level=6
	c.sector=4
	c.free=true
	c.profile.mastered[0]=true
	c.guild.state.done=4
	c.guild.remember()
	c.fair_clock=.01
	c.tick(.02)
	c.tick(89.75)
	v.start(1)
	var wins:int=c.fair_wins
	c.on_revenue(c.challenge(550))
	check(c.fair_wins==wins and c.fair_income==0 and c.fair_left>0,"paused exhibition cannot be won remotely")
	e.data.grow[0]=19.
	e.data.today=20210101
	e.calendar_second=-1
	for i in 2161:g._physics_process(1./60.)
	check(e.data.grow[0]==0. and e.progress(1)==6,"farm timers and daily sales continue in the valley")
	v.fishing_spot()
	g.player.position=v.ORIGIN+v.target+Vector3.RIGHT*1.31
	v.tick(.016)
	check(not v.target.is_finite() and v.village.prompt(v.local())=="Забросить","the guide stops inside the cast area")
	v.data.owned.append(13)
	v.data.clothes=[2,3,-1,-1,-1]
	v.data.style=false
	v.kit.dress(3,1)
	check(v.data.clothes==[-1,-1,-1,1,-1],"boots do not resurrect another outfit")
	sleep_for(m,180)
	check(v.zone==0 and ui.page=="С возвращением" and m.offline_credit>0,"valley welcome")
	ui.back()
	v.leave()
	ui.home()
	check(ui.body.get_children().any(func(node):return node is Button and node.text.begins_with("Забрать монеты")),"pending payout remains reachable")
	ui.close()
	m.claim_offline()
	g.expansion.visit(8)
	g.expansion.visit(10,true)
	for i in 128:g._physics_process(1./60.)
	var trip=g.expansion.world
	var boxes:int=trip.boxes
	var clock:float=trip.ride_clock
	sleep_for(m,180)
	for i in 30:g._physics_process(1./60.)
	check(ui.page=="С возвращением" and boxes>0 and trip.active and trip.riding and trip.boxes==boxes and trip.ride_clock==clock,"welcome preserves drive and boxes")
	m.claim_offline()
	ui.close()
	var wallet:int=m.money
	for i in 390:g._physics_process(1./60.)
	check(not trip.riding and trip.active and m.money>wallet,"resumed drive pays at finish")
	g.expansion.exit_world()
	m.coffee=true
	seller.rest="coffee"
	seller.position=m.CAFE
	seller.cooldown=.76
	ui.show_page("Настройки")
	if m.audio.enabled:m.hud.toggle_sound()
	if not c.profile.get("battery",false):ui.toggle_battery()
	g.expansion.data.adaptive=false
	ui.benchmark()
	await settle(12)
	var test=current_scene
	if not test.has_method("finish_window"):
		push_error("benchmark did not start")
		quit(1)
		return
	test.set_process(false)
	check(test.farm.frame_limit()==30 and test.farm.graphics_level()==0 and not test.farm.living15.auto and AudioServer.is_bus_mute(0),"benchmark preferences")
	test.active_usec=3_000_000
	test.previous=Time.get_ticks_usec()-20_000
	test._process(.02)
	check(test.frame_ms.size()==1,"measurement started")
	test.observe_size(test.last_size+Vector2i(16,16))
	check(test.frame_ms.is_empty(),"resize resets the current frame sample")
	test.observe_size(test.window_size())
	test.quick_result="OK"
	test.previous=Time.get_ticks_usec()-910_000_000
	test._process(.02)
	check(test.active_usec<4_000_000 and not test.done,"background time does not count towards warm up")
	test.propagate_notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	await settle(15)
	check(current_scene.scene_file_path=="res://scenes/garden.tscn","system back exits benchmark")
	if current_scene.scene_file_path=="res://scenes/garden.tscn":
		m=current_scene.market
		m.crew.rest_tick(m.workers[0],.11)
		check(m.workers[0].rest=="" and m.workers[0].actions==0,"coffee break resumes from the saved timer")
		m.saving=false
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	print("Continuity checks ",checks,", failures ",failures)
	print("FAILED" if failures else "PASS: valley, district ride, offline payout, exhibition, calendar, coffee and benchmark")
	quit(1 if failures else 0)
