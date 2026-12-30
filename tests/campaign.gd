extends SceneTree
var failed:=false
func check(ok:bool,msg:String)->void:
	if not ok:
		push_error(msg)
		failed=true
func tap_control(control:Control)->void:
	await process_frame
	await process_frame
	var point:=control.get_global_rect().get_center()
	for pressed in [true,false]:
		var tap:=InputEventScreenTouch.new()
		tap.position=control.get_viewport().get_final_transform()*point
		tap.index=0
		tap.pressed=pressed
		Input.parse_input_event(tap)
		Input.flush_buffered_events()
		await process_frame

func _initialize():call_deferred("run")
func run():
	var g=load("res://scenes/garden.tscn").instantiate()
	g.persist_trade=false
	root.add_child(g)
	g.set_physics_process(false)
	var m=g.market
	var c=m.campaign
	for i in 4:await physics_frame
	m.treasury.set_amount(501)
	check(m.treasury.glow.visible,"High treasury lights up")
	m.treasury.set_amount(500)
	check(not m.treasury.glow.visible,"Treasury threshold is strict")
	m.treasury.set_amount(0)
	c.rare_clocks[0]=0
	m.world_tick(.01)
	var butterfly:Node3D=m.rare_nodes[0]
	check(is_equal_approx(butterfly.scale.x,2.8) and is_equal_approx(butterfly.position.y,1.7),"Butterfly scale and height")
	g.player.position=Vector3(butterfly.position.x,0,butterfly.position.z)
	m.world_tick(.01)
	check(c.boost==25. and m.rare_nodes[0]==null,"Ground-level player can catch raised butterfly")
	c.boost=0.
	check(m.treasury.coin.top_radius<.054 and m.treasury.slot(39).y<.54,"Small treasury stacks")
	var hud=g.controls
	hud.zoom_button.pressed.emit()
	g._process(2.)
	check(is_equal_approx(g.camera.size,24.) and hud.zoom_button.text=="Дальше","Overview zoom")
	hud.zoom_button.pressed.emit()
	g._process(2.)
	check(is_equal_approx(g.camera.size,18.),"Return to normal zoom")
	for id in m.audio.NOTES:
		m.audio.cue(id)
	check(m.audio.voices.filter(func(v):return v.playing and v.get_stream_playback() is AudioStreamGeneratorPlayback).size()==m.audio.NOTES.size(),"All procedural cues queued")
	hud.audio_button.pressed.emit()
	m.audio.cue("coin")
	check(AudioServer.is_bus_mute(0) and not c.profile.sound_on and not m.audio.voices.any(func(v):return v.playing),"Mute silences current and future notes")
	hud.audio_button.pressed.emit()
	check(not AudioServer.is_bus_mute(0) and c.profile.sound_on,"HUD restores sound")
	c.record_stat(0,100)
	check(m.region_menu.award_dot.visible,"Claimable rank shows badge immediately")
	m.region_menu.claim(0)
	check(not m.region_menu.award_dot.visible and c.profile.gems==2,"Claim clears badge immediately")
	m.bought(m.pads.open1)
	check(c.prestige==0 and c.challenge(200)==400 and m.money==30,"New farm starts at first-season difficulty without prestige unlocks")
	m.drop_cash(m.stall(0),320)
	check(m.earned==400 and m.money==30,"Sale counts before cash is collected")
	g.player.position=m.TREASURY
	m.pickup()
	check(m.earned==400 and m.money==430,"Treasury transfers cash only")
	m.world_tick(.01)
	check(m.pads.has("gate") and c.percent()<100,"Sector needs physical expansion")
	for k in 2:c.record_collection(k,c.COLLECTION_TARGETS[0][k])
	m.bought(m.pads.gate)
	check(c.sector==1 and m.pads.has("mill") and c.percent()==100,"First border opens eastern garden")
	var menu=m.region_menu
	menu.refresh()
	check(m.showing_new_plot() and not menu.modal.visible,"Gate opening must stay visible on a level win")
	if m.showing_new_plot():await m.gate_reveal.finished
	menu.refresh()
	check(menu.modal.visible and menu.next_level_button.visible and menu.next_level_button.text=="Следующий уровень (+5 💎)","Explicit completion action")
	check(hud.modal_layer.layer==25 and not hud.is_processing_input(),"Modal owns input")
	await tap_control(menu.modal.get_child(0).get_child(-1))
	menu.refresh()
	check(not menu.modal.visible,"Dismissed victory stays closed")
	menu.show_page("Кампания")
	await tap_control(menu.next_level_button)
	check(c.level==1 and not menu.modal.visible,"Touch advances once")
	menu.next_level_button.pressed.emit()
	menu.refresh()
	check(not menu.modal.visible,"Advancing closes victory")
	check(c.level==1 and c.profile.gems==7 and m.earned==0,"Level reward and income reset")
	m.region_menu.buy(0)
	check(c.profile.gems==5 and c.profile.talents[0]==1,"Permanent talent purchase")
	c.transact(0)
	for k in c.deals[0].need:m.goods[k]=c.deals[0].need[k]
	c.transact(0)
	check(c.active==-1 and c.profile.gems==7,"Stock consumed and contract paid once")
	c.day=149.99
	m.world_tick(.1)
	check(c.evening() and c.sale(20)==31,"Evening bonus")
	c.weather="Дождь"
	c.duration=60.
	check(c.growth()==2. and c.traffic()<c.RATE[1]*1.5,"Rain alters growth and footfall")
	# Verify actual navigation and standing occupants, before the multi-shop capacity check.
	m.spawn_clock=0.
	m.shops[1].open=false
	for frame in 900:
		m.routes.index_actors(m.workers,m.visitors)
		m.clients(.033)
		if frame%6==0:await physics_frame
	var line:Array=m.shops[0].lanes[0]
	check(line.size()==6,"Six clients reached the shop")
	for i in line.size():
		check(line[i].position.distance_to(m.queue_spot(line[i],i))<.25,"Customer standing at reserved slot")
	m.shops[1].open=true
	m.shops[0].width=3
	for i in 40:
		m.client_spawn()
		for v in m.visitors:v.position=Vector3(0,0,9.7)
	for shop in m.shops:
		for lane in shop.lanes:check(lane.size()<=6,"All queues capped at six")
	check(m.visitors.size()==24 and m.shops[1].lanes[0].size()==6,"Eighteen in first shop and six in second")
	var departed=m.shops[0].lanes[1].pop_front()
	m.visitors.erase(departed)
	departed.queue_free()
	check(m.client_spawn() and m.shops[0].lanes[1].size()==6,"Vacancy refilled in its own lane")
	var v=m.visitors[0]
	check(is_equal_approx(m.queue_spot(v,1).z-m.queue_spot(v,0).z,m.LINE_GAP),"Fixed queue spacing")
	for i in 8:m.shops[i].open=true
	m.hire("gatherer")
	m.hire("porter")
	m.florist=true
	m.jam=true
	c.sector=4
	c.structures={"hive":true,"kettle":true,"perfume":true}
	c.fountain=3
	c.retail(3,3)
	c.shipments=1
	c.retail(5,3)
	c.retail(7,5)
	for k in [3,5,7]:m.goods[k]=3

	for i in range(1,7):
		check(c.collected.all(func(n):return n==0),"New stage starts a fresh collection")
		for k in c.collected.size():c.record_collection(k,c.COLLECTION_TARGETS[i][k])
		if i==5:
			c.begin_rush()
			for guest in 12:c.retail(guest%3,1)
			check(c.rush_won,"Timed service across three counters")
		if i==6:c.submit_royal()
		m.earned=c.challenge(c.GOALS[i])
		check(c.percent()==100,"Campaign stage %d completable"%i)
		menu.refresh()
		if i==6:check(menu.next_level_button.text=="Открыть фестиваль (+5 💎)","Final action")
		menu.next_level_button.pressed.emit()
	check(c.free and c.profile.mastered[0],"Festival grants expedition permit")
	var gems:int=c.profile.gems
	c.advance()
	check(c.profile.gems==gems and m.earned==0 and not menu.modal.visible,"Final reward once")
	m.money=500
	m.buy_run_upgrade()
	var runner=g.player
	c.boost_kind=0
	c.boost=25.
	for frame in 120:m.world_tick(.016)
	check(is_equal_approx(runner.recalculate_player_speed(),4.8*1.25*1.8),"No turbo accumulation")
	c.boost=0.
	m.world_tick(.016)
	check(is_equal_approx(runner.recalculate_player_speed(),4.8*1.25),"Normal speed after turbo")
	var snap:Dictionary=c.snapshot().duplicate(true)
	c.sector=0
	c.restore(snap)
	check(c.sector==4 and c.free,"Regional campaign restore")
	print("PASS: territory, seven levels, talent, contract, weather, slots and expedition permit" if not failed else "FAILED")
	m.audio.set_enabled(false)
	await process_frame
	await process_frame
	quit(1 if failed else 0)
