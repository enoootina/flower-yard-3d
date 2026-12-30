extends SceneTree
# Isolated functional + touch regression. Economic progression is tested separately.
var errors:=0
var checks:=0
var g
var e
var m
var ui
var file:="user://retreat_qa_%d.cfg"%OS.get_process_id()
func check(ok:bool,what:String)->void:
	checks+=1
	if not ok:
		errors+=1
		push_error(what)
func _initialize()->void:call_deferred("run")
func start()->void:
	g=load("res://scenes/garden.tscn").instantiate()
	g.trade_save_path=file
	root.add_child(g)
	g.set_physics_process(false)
	g.player.set_physics_process(false)
	e=g.estate
	m=g.market
	ui=m.region_menu
	m.audio.set_enabled(false)
func touch(p:Vector2)->void:
	for down in [true,false]:
		var event:=InputEventScreenTouch.new()
		event.index=0
		event.pressed=down
		event.position=root.get_final_transform()*p
		Input.parse_input_event(event)
		Input.flush_buffered_events()
		await process_frame
func tap(b:Control)->void:
	for i in 4:await process_frame
	await touch(b.get_global_rect().get_center())
func run()->void:
	start()
	var p:Vector3=g.player.position
	var start_day:float=m.campaign.day
	for dim in [Vector2i(392,898),Vector2i(880,940),Vector2i(392,898)]:
		g.controls.finger=5
		g.controls.offset=Vector2(80,0)
		root.size=dim
		await process_frame
		await process_frame
		check(g.controls.finger==-1 and g.controls.stick_value().is_zero_approx(),"stale joystick at "+str(dim))
		check(not e.actions.get_global_rect().intersects(g.controls.toggle.get_global_rect()) and not e.actions.get_global_rect().intersects(ui.nav.get_global_rect()),"bottom controls overlap")
		await tap(e.hub)
		check(ui.modal.visible and ui.page=="Усадьба","open estate")
		ui.close()
		await tap(e.mini)
		check(ui.modal.visible and ui.page=="Карта двора","open pocket map")
		ui.close()
		check(g.controls.finger==-1,"tap stole joystick")
	for page in e.pages.TITLES:
		if page=="Карта сада":continue
		ui.show_page(page)
		ui.refresh()
		check(ui.body.get_child_count()>1,"empty "+page)
	ui.show_page("Усадьба")
	await tap(ui.body.get_child(0))
	check(e.inside and e.garden.visible and e.fish.size()==8 and e.trees.size()==12,"enter Japanese garden")
	if not e.inside:e.enter()
	g._physics_process(.25)
	check(is_equal_approx(m.campaign.day,start_day),"farm time spent in garden")
	check(e.data.home==1 and e.capacity()==1,"start")
	e.home_upgrade()
	check(e.data.home==1 and m.money==30,"no overdraft")
	ui.show_page("Дом и одежда")
	e.pages.outfit(2)
	check(g.player.body.outfit_index==2,"wardrobe")
	ui.close()
	for round_id in 3:
		for id in 3:
			g.player.position=e.ORIGIN+e.GROVES[id]
			e.tick(.1)
			e.tick(.1)
			check(e.data.stock[id]==round_id+1,"regrowth or double collection")
		e.timers(14.)
	ui.show_page("Календарь")
	e.claim_daily(2)
	e.claim_daily(2)
	check(e.data.claimed[2] and m.money==50,"daily exactly once")
	ui.show_page("Скрещивание")
	e.breed(3)
	e.breed(4)
	check(not e.can_cross(4) and e.data.stock[1]==2,"capacity or stock")
	e.reap(0)
	check(not e.data.known[3],"unripe")
	e.timers(21.)
	e.reap(0)
	check(e.data.known[3] and e.data.stock[3]==1,"first hybrid")
	m.money=3200
	for level in 4:
		e.home_upgrade()
		m.growth.tick(3.)
		check(e.data.home==level+2,"house stage")
	check(m.money==910 and e.capacity()==3,"home cost")
	ui.show_page("Скрещивание")
	e.breed(4)
	e.breed(5)
	e.timers(20.)
	e.reap(0)
	e.reap(1)
	check(e.can_cross(6),"golden recipe")
	e.breed(6)
	e.timers(48.)
	e.reap(0)
	check(e.data.known.count(true)==7 and e.data.stock[6]==1 and m.campaign.profile.gems==16,"seven flowers")
	e.breed(e.festival_plant())
	e.timers(22.)
	e.reap(0)
	ui.show_page("Календарь")
	e.present()
	e.present()
	check(e.data.festival_today and e.data.rewards.size()==1 and m.money==975,"single seasonal gift")
	ui.close()
	g.player.position=e.ORIGIN
	g.focus=e.ORIGIN
	g.position_camera()
	e.begin_place(1)
	e.cursor=Vector3(0,0,2.7)
	e.place()
	check(e.chosen==1 and e.placements().is_empty() and m.money==975,"pond protected")
	await touch(g.camera.unproject_position(e.ORIGIN+Vector3(2,0,0)))
	check(e.cursor==Vector3(2,0,0) and e.can_place(),"touch moves preview")
	e.rotate_preview()
	await tap(e.confirm)
	check(m.money==925 and e.placements().size()==1,"paid placement")
	if e.placements().size()==1:
		e.begin_place(1,0)
		e.cursor=Vector3(-2,0,0)
		e.place()
		check(e.placements()[0].turn==1 and e.placements()[0].at==Vector3(-2,0,0) and m.money==925,"free move")
		ui.show_page("Украшения")
		e.store_item(0)
		e.begin_place(1)
		e.cursor=Vector3(2,0,0)
		e.place()
		check(e.placements().size()==1 and m.money==925,"reused stored item")
	e.cancel_edit()
	e.mini.refresh_points()
	check(e.mini.points.size()==7,"garden markers")
	e.save()
	g.free()
	start()
	check(g.player.position.is_equal_approx(p) and not e.inside,"resume farm after garden")
	check(e.data.known.count(true)==7 and e.data.home==5 and e.placements().is_empty() and e.data.placed.size()==1 and e.data.festival_today and g.player.body.outfit_index==2,"garden reload")
	e.enter()
	g.player.position=e.ORIGIN+Vector3(0,0,2.7)
	e.tick(.02)
	check(g.player.position.y>.36,"bridge height")
	await tap(e.back)
	check(not e.inside and g.player.position.is_equal_approx(p),"touch leave")
	# A resumed Android app can open the offline earnings dialog mid-move.
	var free_spot:=Vector3.INF
	e.begin_place(1)
	for x in range(-10,0):
		for z in range(-6,10):
			e.cursor=Vector3(x,0,z)
			if e.can_place():free_spot=e.cursor
	check(free_spot.is_finite(),"free plot")
	e.cursor=free_spot
	e.place()
	check(e.placements().size()==1,"local furniture")
	e.begin_place(1,0)
	e.store_item(0)
	check(e.placements().size()==1,"guard held furniture")
	m.hire("gatherer")
	m._notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	m.suspended_at-=150
	m._notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	check(e.chosen<0 and ui.page=="С возвращением" and e.placements().size()==1,"resume safely cancels edit")
	m.claim_offline()
	ui.close()
	var date:=Time.get_datetime_dict_from_system()
	for month in [3,6,9,12]:
		e.roll_date({"year":date.year+1,"month":month,"day":3})
		check(e.season_kind()==(month/3)%4 and not e.data.festival_today and e.data.claimed.count(true)==0,"calendar roll")
	var stored:int=e.data.rewards.count(1)
	m.campaign.free=true
	current_scene=g
	node_added.connect(func(node):
		if node.get_script()==preload("res://scripts/garden.gd"):node.trade_save_path=file)
	m.start_new_season()
	check(m.saving,"new season blocked before finishing level 30")
	m.campaign.guild.state.done=23
	m.start_new_season()
	var cfg:=ConfigFile.new()
	check(cfg.load(file)==OK and cfg.get_value("atlas","profile").garden_v1.rewards.count(1)==stored+1,"season returns placed object")
	check(e.data.rewards.count(1)==stored and cfg.get_value("atlas","profile").garden_v1.placed.size()==1,"no live duplication or lost garden items")
	var previous:int=g.get_instance_id()
	for i in 12:
		await process_frame
		if current_scene and current_scene.get_instance_id()!=previous:break
	if current_scene:
		check(current_scene.get_instance_id()!=previous and current_scene.market.campaign.prestige==1 and current_scene.estate.placements().is_empty(),"reloaded new season")
		current_scene.free()
	else:check(false,"missing scene after new season")
	DirAccess.remove_absolute(file)
	print("Retreat QA checks ",checks)
	print("FAILED" if errors else "PASS: garden, touch, aspect changes, crossing, home, outfits, furniture, daily and seasonal progress, reload")
	quit(1 if errors else 0)
