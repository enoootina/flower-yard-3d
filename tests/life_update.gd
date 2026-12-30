extends SceneTree
var checks:=0
var bad:=0
var g
var hud
var ui
var m
var c
var pad
var file:="user://festival-%d.cfg"%Time.get_ticks_usec()
func _initialize()->void:call_deferred("run")
func check(result:bool,label:String)->void:
	checks+=1
	if not result:
		bad+=1
		push_error(label)
func settle()->void:
	for tick in 5:await process_frame
func tap(b:Control)->void:
	await settle()
	for pressed in [true,false]:
		var event:=InputEventScreenTouch.new()
		event.position=root.get_final_transform()*b.get_global_rect().get_center()
		event.pressed=pressed
		Input.parse_input_event(event)
		Input.flush_buffered_events()
		await process_frame
func screen(id:int,at:Vector2,mode:int)->void:
	if mode==0:
		var drag:=InputEventScreenDrag.new()
		drag.index=id
		drag.position=at
		hud._input(drag)
	else:
		var touch:=InputEventScreenTouch.new()
		touch.index=id
		touch.pressed=mode>0
		touch.position=at
		hud._input(touch)
func spawn()->void:
	g=load("res://scenes/garden.tscn").instantiate()
	g.trade_save_path=file
	root.add_child(g)
	g.set_physics_process(false)
	g.player.set_physics_process(false)
	m=g.market
	hud=g.controls
	ui=m.region_menu
	c=m.campaign
	pad=g.book
	m.audio.set_enabled(false)
func run()->void:
	spawn()
	await settle()
	for dimension in [Vector2i(392,898),Vector2i(880,940),Vector2i(608,648),Vector2i(432,768)]:
		root.size=dimension
		await settle()
		await tap(pad.launch)
		pad._process(.34)
		await settle()
		check(pad.open and pad.tray.visible and pad.get_viewport_rect().encloses(pad.tray.get_global_rect()),"drawer "+str(dimension))
		await tap(pad.tray.get_child(0).get_child(6))
		check(ui.modal.visible and ui.page=="Дневник","journal touch "+ui.page)
		ui.close()
		var base:float=g.camera.size
		var point:Vector2=pad.size*.5
		screen(0,point-Vector2(112,0),1)
		screen(1,point+Vector2(112,0),1)
		screen(1,point+Vector2(270,16),0)
		screen(0,point+Vector2(-94,20),0)
		g._process(.03)
		check(g.camera.size<base and pad.free and not pad.centre_cam.is_equal_approx(g.focus),"pinch and pan")
		screen(0,point,-1)
		screen(1,point,-1)
		check(hud.finger==-1 and not pad.gesture,"release")
		await settle()
		await tap(pad.reset)
		check(not pad.free and pad.zoom==0,"reset camera")
		for title in pad.PAGES:
			ui.show_page(title)
			ui.refresh()
			await settle()
			check(ui.body.get_child_count()>0 and ui.body.size.x<=ui.scroll.size.x+1. and ui.get_viewport_rect().encloses(ui.modal.get_global_rect()),"layout "+title+" "+str(ui.body.size))
			ui.close()
		g.set_wide_view(false,true)
	ui.show_page("Дневник")
	var date:=Time.get_date_dict_from_system()
	var stamp:int=date.year*10000+date.month*100+date.day
	pad.claim(stamp)
	pad.claim(stamp)
	check(m.money==45,"daily reward once")
	ui.close()
	var w=m.hire("porter")
	for i in 12:m.crew.record(w)
	ui.show_page("Люди и доставка")
	m.crew.promotion(w,ui)
	m.crew.promotion(w,ui)
	check(w.get_meta("grade")==1 and w.get_meta("xp")==12,"honest XP")
	ui.close()
	c.sector=4
	c.level=6
	c.royal_priority=false
	m.apply_sector()
	g.fair.refresh_stage()
	for k in 5:
		var fair=g.fair
		m.goods.fill(0)
		g.estate.data.stock[6]=1
		check(not fair.ready_for(k),"no free festival")
		for id in fair.NEED[k]:m.goods[id]=fair.NEED[k][id]
		var first:int=fair.NEED[k].keys()[0]
		c.policies[first]=1
		check(not fair.ready_for(k),"reserve")
		c.policies[first]=0
		var coins:int=m.money
		var gems:int=c.profile.gems
		ui.show_page("Праздники")
		fair.launch(k)
		check(fair.data.id==k and m.goods.count(0)==8,"start event "+str(k))
		for point in 3:
			g.player.position=fair.SITE+fair.SPOTS[point]
			for step in 10:fair.tick(.1)
			if k==1 and point==1:
				m.save_game()
				m.saving=false
				g.free()
				spawn()
				fair=g.fair
				check(fair.data.step==2 and fair.data.id==1 and m.workers[0].get_meta("grade")==1,"resume event and staff")
		check(m.money==coins+fair.PRIZE[k] and c.profile.gems==gems+3 and fair.party.size()==8,"paid event")
		fair.advance()
		fair.tick(16.)
		check(fair.data.wins[k]==1 and fair.data.id<0 and c.profile.party_cups[k]==1,"single award")
	m.saving=false
	g.free()
	DirAccess.remove_absolute(file)
	print("Checked ",checks," actions and layouts")
	print("FAILED" if bad else "PASS: pinch zoom, free camera, drawer, journal, qualifications, reserves and five celebrations")
	quit(1 if bad else 0)
