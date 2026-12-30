extends "res://tests/lesson18.gd"
## Match the player's late-game situation. Open each panel with touch events.
## Drive the production clocks separately in tests so the snapshots are stable.
var x
var f
var physical:=DisplayServer.get_name()!="headless"
var film:="--film" in OS.get_cmdline_user_args()
var prefix:="wide" if "--wide" in OS.get_cmdline_user_args() else "phone"
var spot:=Panel.new()
var sample:=0

func pause_frames(count:int)->void:
	for tick in count:await process_frame

func frame(label:String,record:=true)->void:
	ui.refresh()
	await settle()
	layout()
	sample+=1
	print("State ",sample," ",label," ",ui.page," · ",root.size," · ",ui.body.size," / ",ui.scroll.size)
	if record and physical and not film:
		await RenderingServer.frame_post_draw
		var shot:=root.get_texture().get_image()
		check(shot!=null and not shot.is_empty() and shot.get_size()==root.size,"Screenshot "+label)
		check(shot.save_png("res://build/%s%02d-%s.png"%[prefix,sample,label])==OK,"Save "+label)
	if film:await pause_frames(56 if label in ["district","route","send","irrigation"] else 39)

func press(b:Button)->void:
	if not b or not b.is_visible_in_tree() or b.disabled:
		check(false,"Missing action in "+ui.page)
		return
	check(ui.scroll.get_global_rect().grow(1.).encloses(b.get_global_rect()),"Needs scrolling "+ui.page+" → "+b.text)
	if film:
		spot.position=b.get_global_rect().get_center()-spot.size*.5
		spot.show()
		await pause_frames(7)
	await tap(b)
	spot.hide()

func prepare()->void:
	seed(921)
	g=load("res://scenes/garden.tscn").instantiate()
	g.persist_trade=false
	root.add_child(g)
	m=g.market
	x=g.expansion
	ui=m.region_menu
	f=g.edition.cargo
	c=m.campaign
	m.audio.set_enabled(false)
	ui.close()
	c.level=6
	c.free=true
	c.sector=4
	c.guild.state.done=1
	c.guild.remember()
	m.money=161300
	x.data.seen=[8,9]
	x.data.made[8]=1
	for j in 3:
		f.buy()
		f.hire(j)
		f.upgrade(j)
		f.upgrade(j)
	# Initialise the HUD as the save loader does after the test fleet purchase.
	m.money=161300
	m.hud.balance=m.money
	m.hud.queue_redraw()
	c.profile.gems=662
	c.profile.sound_on=false
	m.hud.update_switches()
	m.goods[0]=2
	x.visit(9)
	await settle()
	g.set_physics_process(false)
	g.player.set_physics_process(false)
	await settle()
	if film:
		var pointer:=CanvasLayer.new()
		pointer.layer=125
		root.add_child(pointer)
		pointer.add_child(spot)
		spot.mouse_filter=Control.MOUSE_FILTER_IGNORE
		spot.size=Vector2(95,95)
		var style:=StyleBoxFlat.new()
		style.bg_color=Color("#ffb44c80")
		style.border_color=Color("#fffdf1")
		style.set_border_width_all(7)
		style.set_corner_radius_all(46)
		style.shadow_color=Color("#33402e9e")
		style.shadow_size=8
		spot.add_theme_stylebox_override("panel",style)
		spot.hide()

func tour()->void:
	ui.show_page("Районы")
	await frame("district")
	await press(named("Заказы и управление"))
	await frame("management")
	await go("Автопарк")
	await frame("fleet")
	await press(ui.body.get_node_or_null("Truck2"))
	await frame("truck")
	await press(named("Выбрать маршрут"))
	check(ui.page=="Автомаршруты" and f.destination==9 and f.selected==2,"A free truck defaults to the current level")
	await frame("route")
	check("Открыть теплицу" in words(ui.body),"No seedlings")
	await press(named("Открыть теплицу"))
	check(ui.page=="Предприятие" and x.choice==8,"Correct supplier")
	await frame("supplier")
	await press(named("Посеять цветы"))
	check(x.data.orders.has(8) and m.goods[0]==0 and m.money==161300,"The shown recipe only used two peonies")
	await frame("progress")
	if film:
		g.set_physics_process(true)
		for count in 250:
			await process_frame
			if x.data.orders[8].left<=0:break
		g.set_physics_process(false)
	else:x.works.tick(10.)
	await frame("ready")
	await press(named("Забрать"))
	check(x.works.stock(8)==4,"4 seedlings")
	await frame("next")
	await press(named("Вернуться к маршруту"))
	check(ui.page=="Автомаршруты" and f.destination==9 and f.selected==2,"Return to same driver and delivery")
	await frame("send")
	await press(named("Запустить маршрут"))
	check(ui.page=="Автопарк" and f.d.fleet[2].on,"First confirmed departure")
	f.tick(.2)
	check(f.d.fleet[2].phase==f.ROAD and f.d.fleet[2].load==4,"Trip active")
	await frame("in-transit")
	if film:
		# Follow the first consignment in real game time.
		await press(ui.body.get_node_or_null("Truck2"))
		g.set_physics_process(true)
		await frame("moving")
		for tick in 230:
			if f.d.fleet[2].phase==f.JOB:break
			await process_frame
		check(f.d.fleet[2].phase==f.JOB,"Arrival at irrigation workshop")
		await settle()
		await press(named("Посмотреть производство"))
		check(ui.page=="Предприятие" and x.choice==9,"Watch the batch")
		for tick in 300:
			if x.data.made.has(9):break
			await process_frame
		await settle()
		check(x.works.stock(9)==3 and x.data.water and x.data.made.has(9),"First shipment enabled irrigation")
		await frame("irrigation")
	else:
		for i in 560:
			x.works.tick(.1)
			f.tick(.1)
		check(x.works.stock(9)==12 and x.data.water and x.data.made.has(9),"Water enabled, 12 tapes from 4 seedlings")
		x.open_site(9)
		await frame("irrigation")
		ui.close()
		ui.show_page("Автопарк")
		await frame("waiting")
		await press(ui.body.get_node_or_null("Truck2"))
		await press(named("Остановить рейсы"))
		check(not f.d.fleet[2].on,"Stop the waiting truck")
		await tap(ui.back_button)
		check(f.truck19==-1 and ui.page=="Автопарк","Back to all trucks")

func run()->void:
	if not physical:root.size=Vector2i(658,1536)
	if physical and not film:DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://build"))
	await prepare()
	await tour()
	if not physical and not film:
		for dim in [Vector2i(390,850),Vector2i(432,768),Vector2i(608,648),Vector2i(898,392),Vector2i(1968,2184)]:
			root.size=dim
			for scale in [0,1,2]:
				c.profile.ui15=scale
				x.nav.configure()
				ui.close()
				ui.show_page("Автопарк")
				await settle()
				layout()
				f.edit(2,9)
				await settle()
				layout()
				check(ui.scroll.get_global_rect().encloses(ui.body.get_node("RouteAction").get_global_rect()),"Route step on screen")
				ui.close()
	if film:spot.get_parent().free()
	else:spot.free()
	g.free()
	print("Guided19 checks ",checks," taps ",taps," errors ",bad)
	if bad==0:print("PASS: live level nine controls, missing stock, return to driver and shipment")
	quit(1 if bad else 0)
