extends SceneTree
## godot --headless --script res://tests/orchard_hud.gd
var failed:=false
var game
var m
var c
var ui
var hud

func _initialize()->void:call_deferred("run")

func check(ok:bool,message:String)->void:
	if not ok:
		failed=true
		push_error("%s · %s"%[root.size,message])

func settle()->void:
	for i in 4:await process_frame

func button(fragment:String)->Button:
	for b in ui.body.get_children():
		if b is Button and b.is_visible_in_tree() and fragment in b.text:return b
	check(false,"Missing button: "+fragment)
	return null

func buy(id:String)->void:
	check(m.pads.has(id),"Missing pad: "+id)
	if m.pads.has(id):m.bought(m.pads[id])

func check_routes()->void:
	ui.all_goals=true
	buy("open1")
	for level in range(1,5):
		buy("gate")
		c.level=level
		m.refresh_pads()
		if level==1:buy("open2")
		if level==3:buy("hive")
		if level==4:buy("open6")
		var k:int=[0,3,4,5,7][level]
		var label:String="Открыть лавку · "+m.TYPES[k]
		ui.show_page("Кампания")
		var stall:=button(label)
		check(stall!=null and stall.disabled and "✓" not in stall.text,"Locked "+label)
		if level<4:
			var gate:=button("Расширить территорию")
			check(gate!=null and gate.disabled,"Unavailable gate on level %d"%(level+1))
		buy(["","mill","jam","kettle","perfume"][level])
		ui.refresh()
		stall=button(label)
		var pad:="open%d"%k
		check(stall!=null and not stall.disabled and m.pads.has(pad) and stall.get_meta("at")==m.pads[pad].position,"Route to "+pad)
		if stall and not stall.disabled:
			stall.pressed.emit()
			check(not hud.modal_open() and m.demand_target()==m.stall(k),"Select "+pad)
		buy(pad)
		ui.show_page("Кампания")
		if level!=2:
			var sale:=button("Продать · ")
			check(sale!=null and not sale.disabled and sale.get_meta("at")==m.desk(k),"Sale at desk %d"%k)
		if level<4:
			if level==1:c.sold[3]=3
			if level==2:c.shipments=1
			if level==3:c.sold[5]=3
			m.refresh_pads()
			ui.refresh()
			var unlocked:=button("Расширить территорию")
			check(unlocked!=null and not unlocked.disabled and m.pads.has("gate") and unlocked.get_meta("at")==m.pads.gate.position,"Gate route %d"%(level+1))
		ui.close()

func check_recipe()->void:
	m.goods[3]=3
	m.goods[5]=3
	ui.show_page("Кампания")
	var recipe:Label
	for child in ui.body.get_children():
		if child is Label and "Свободно" in child.text:recipe=child
	check(recipe!=null and "Свободно 3 / 3" in recipe.text,"Initial ingredients")
	m.world_tick(.1)
	c.sold[7]+=1
	ui.refresh()
	check(recipe!=null and "Свободно 2 / 2" in recipe.text and "1/5" in recipe.text,"Live recipe and sales")
	ui.close()

func check_settings()->void:
	ui.show_page("Настройки")
	await settle()
	check(root.get_visible_rect().encloses(ui.modal.get_global_rect()),"Settings outside viewport")
	for q in [2,0,1]:
		var quality:=button("Графика")
		if quality:quality.pressed.emit()
		check(c.profile.get("detail")==q and game.sun.shadow_enabled==(q>0) and root.msaa_3d==q and is_equal_approx(root.scaling_3d_scale,[.75,.9,1.][q]),"Quality %d"%q)
	# Headless deliberately skips applying the renderer's frame cap.
	for rate in [90,120,30,60]:
		var fps:=button("Кадры в секунду")
		if fps:fps.pressed.emit()
		check(c.profile.get("fps")==rate and button("Кадры в секунду · %d"%rate)!=null,"FPS setting %d"%rate)
	ui.return_button.pressed.emit()
	check(not hud.modal_open() and hud.is_processing_input(),"Return to farm")

func check_layout()->void:
	var screen:=root.get_visible_rect()
	game.player.position=m.facility_at("perfume")+Vector3.BACK*1.1
	m.refresh_status()
	m.life.tick(.3)
	m.daylife.tick(.3)
	await settle()
	var actions:=[m.life.help_button,m.life.day_button,m.daylife.context]
	check(actions[1].text=="Резерв сырья" and actions[2].text=="Позвать грузчика","Perfume actions")
	for i in actions.size():
		var b:Button=actions[i]
		check(b.is_visible_in_tree() and screen.encloses(b.get_global_rect()),"Missing or clipped: "+b.text)
		for j in i:check(not b.get_global_rect().intersects(actions[j].get_global_rect()),"Overlap: "+b.text)
		var touch:=InputEventScreenTouch.new()
		touch.pressed=true
		touch.position=screen.get_center()
		root.push_input(touch,true)
		var drag:=InputEventScreenDrag.new()
		drag.position=b.get_global_rect().get_center()
		root.push_input(drag,true)
		check(not hud.stick_value().is_zero_approx(),"Stick did not start")
		touch.position=drag.position
		touch.pressed=false
		root.push_input(touch,true)
		check(hud.finger==-1 and hud.stick_value().is_zero_approx(),"Stick stuck over "+b.text)
	hud.toggle.pressed.emit()
	await settle()
	check(hud.panel.is_visible_in_tree() and screen.encloses(hud.panel.get_global_rect()),"Crew panel outside viewport")
	await check_settings()

func exercise(size:Vector2i)->void:
	root.size=size
	game=load("res://scenes/garden.tscn").instantiate()
	game.persist_trade=false
	root.add_child(game)
	game.set_physics_process(false)
	game.player.set_physics_process(false)
	m=game.market
	c=m.campaign
	ui=m.region_menu
	hud=game.controls
	m.audio.set_enabled(false)
	await settle()
	var farm_center:Vector3=game.focus
	game.focus=m.depot_sign.position
	game.position_camera()
	m.fit_fixed_signs()
	check(m.depot_sign.visible and m.depot_plate.visible,"Visible warehouse sign")
	game.focus+=game.camera.global_basis.x*game.camera.size*root.get_visible_rect().size.aspect()*.499
	game.position_camera()
	m.fit_fixed_signs()
	check(not m.depot_sign.visible and not m.depot_plate.visible,"No partial sign on the edge")
	game.focus=farm_center
	game.position_camera()
	if m.pads.has("seller0"):
		var offer=m.pads.seller0
		check(offer.signs.size()==2 and offer.caption.text=="Продавец · "+str(offer.remaining),"Recruit price on one plate")
	check_routes()
	check_recipe()
	c.level=5
	for verb in ["take","sell","mill","store","truck","output"]:
		m.hire("porter").job={"verb":verb}
	await check_layout()
	game.queue_free()
	await settle()

func run()->void:
	for size in [Vector2i(392,898),Vector2i(432,768),Vector2i(880,940)]:
		await exercise(size)
	print("FAILED" if failed else "PASS: level 2–5 routes, live recipe, touch controls, panels, graphics and FPS settings on three screen sizes")
	quit(1 if failed else 0)
