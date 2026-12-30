extends "res://tests/guided19.gd"
## Deliver real touches to both display profiles. Inventory and the timer
## jump are fixtures. The game decides what a touch means and what it costs.
const PHONE:=Vector2i(658,1536)
const OPEN:=Vector2i(608,648)
const SIDE:=Vector2i(900,393)
var gestures:=0

func contact(at:Vector2,down:bool,id:=0)->void:
	var e:=InputEventScreenTouch.new()
	e.position=root.get_final_transform()*at
	e.index=id
	e.pressed=down
	Input.parse_input_event(e)
	Input.flush_buffered_events()
	if down:gestures+=1
	await process_frame

func system_back()->void:
	# Bypass the wall-clock key/notification debounce in this fixed-FPS test.
	g.pause_menu.used_at=-300
	g.pause_menu.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	await settle()

func first_farm()->void:
	g=load("res://scenes/garden.tscn").instantiate()
	g.persist_trade=false
	root.add_child(g)
	current_scene=g
	g.set_physics_process(false)
	g.player.set_physics_process(false)
	m=g.market
	c=m.campaign
	ui=m.region_menu
	m.audio.set_enabled(false)
	ui.close()
	var guide=g.first17
	for size in [Vector2i(432,768),PHONE,OPEN]:
		root.size=size
		await settle()
		guide.timer=0.
		guide.tick(0.)
		await settle()
		var caption:Label=guide.detail
		check(caption.is_visible_in_tree() and "Идти" in caption.text,"First action visible")
		check(caption.get_line_count()<=2 and caption.get_line_count()==caption.get_visible_line_count(),"Full first message "+str(size))
		check(guide.banner.get_global_rect().encloses(caption.get_global_rect()),"Intro text inside guide")
	# The till empties and a paid violet shop replaces the current action
	# while the same physical gesture is still held.
	c.sold[0]=4
	root.size=PHONE
	await settle()
	for key in ["field","Меню","Первые шаги","Кампания"]:
		m.money=42
		m.treasury.set_amount(13)
		ui.close()
		guide.timer=0.
		guide.tick(0.)
		var button:Button=guide.banner
		if key!="field":
			ui.show_page(key)
			if key=="Меню":button=ui.body.find_child("DirectAction",true,false)
			elif key=="Первые шаги":button=named("Идти к цели")
			else:button=ui.body.get_node_or_null("NextAction")
		await settle()
		if not button or not button.is_visible_in_tree():
			check(false,"Missing shortcut "+key)
			continue
		check(guide.plan.kind=="cash","Till before hold "+key)
		var point:Vector2=button.get_global_rect().get_center()
		await contact(point,true)
		m.money=55
		m.treasury.set_amount(0)
		if key=="field":
			guide.timer=0.
			guide.tick(0.)
		else:ui.refresh()
		await settle()
		check(guide.plan.kind=="buy","Current offer changed "+key)
		if key=="Меню" or key=="Первые шаги":check("Купить за 50" in button.text,"Price disclosed on "+key)
		await contact(point,false)
		await settle()
		check(not g.expansion.nav.target.is_finite() and not guide.approach.is_finite(),"Stale tap cannot start a payment "+key)
		check(m.money==55 and not m.shops[1].open and m.pads.open1.remaining==50,"No debit "+key)
	ui.home()
	await settle()
	var quick:Button=ui.body.find_child("DirectAction",true,false)
	await tap(quick)
	check(g.expansion.nav.target.is_finite() and guide.tile=="open1","Fresh, priced tap still starts the walk")
	ui.close()
	g.free()
	await settle()

func stock_hold(dims:Vector2i,second_finger:bool)->void:
	root.size=dims
	await settle()
	ui.close()
	ui.show_page("Районы")
	await settle()
	var pos:Vector3=g.player.position
	var initial:int=m.money
	await visible_tap(ui.body.get_node("DistrictNext"))
	print("Stock gesture ",dims," second=",second_finger," supplier=",ui.page)
	check(ui.page=="Предприятие" and x.choice==8,"Reached the supplier")
	var pay:Button=named("Купить сырьё")
	if not pay:
		ui.close()
		return
	var pt:=pay.get_global_rect().get_center()
	await visible_tap(named("Проверить склад"))
	check(ui.page=="Запасы" and ui.scroll.get_v_scroll_bar().visible,"Scrollable farm stock")
	check(x.world.active and pos==g.player.position and ui.back_button.visible,"Keep district and history")
	await contact(pt,true)
	check(ui.scroll.finger==0,"Stock list claimed first touch")
	if second_finger:
		var back_at:Vector2=ui.back_button.get_global_rect().get_center()
		await contact(back_at,true,1)
		check(ui.scroll.back_finger==1 and ui.scroll.finger==-1,"Back owns only its own fingertip")
		await contact(back_at,false,1)
		await settle()
	else:await system_back()
	print("Release over ",ui.page," active stock finger ",ui.scroll.finger)
	check(ui.page=="Предприятие" and x.choice==8,"Back from stock to greenhouse")
	if not named("Купить сырьё"):
		await contact(pt,false)
		ui.close()
		return
	check(ui.scroll.finger==-1,"No stock touch inherited")
	check(named("Купить сырьё").get_global_rect().has_point(pt),"Old finger lies above purchase")
	await contact(pt,false)
	await settle()
	check(m.money==initial and not x.data.orders.has(8),"No purchase on release "+str(dims))
	check(x.world.active and pos==g.player.position,"No surprise travel")
	ui.close()

func font_of(node:Node,prefix:String)->int:
	if (node is Label or node is Button) and node.text.begins_with(prefix):return node.get_theme_font_size("font_size")
	for child in node.get_children():
		var found:=font_of(child,prefix)
		if found>0:return found
	return 0

func reading()->void:
	root.size=PHONE
	await settle()
	var initial:=[]
	for big in [1,2]:
		c.profile.ui15=big
		x.nav.configure()
		ui.show_page("Районы")
		await settle()
		var values:=[font_of(ui.body,"Нужен один саженец"),font_of(ui.body,"Открыть теплицу")]
		await visible_tap(named("Заказы и управление"))
		await go("Автопарк")
		values.append(font_of(ui.body,"Свободна"))
		await visible_tap(ui.body.get_node("Truck2"))
		await visible_tap(named("Выбрать маршрут"))
		values.append(font_of(ui.body,"На одну партию"))
		values.append(font_of(ui.body,"Открыть теплицу"))
		if big==1:initial=values
		else:
			for i in values.size():check(initial[i]>0 and values[i]>initial[i],"Large cards "+str(i))
		ui.close()

func route_back()->void:
	ui.show_page("Районы")
	await settle()
	await visible_tap(named("Заказы и управление"))
	await go("Автопарк")
	await visible_tap(ui.body.get_node("Truck2"))
	await visible_tap(named("Выбрать маршрут"))
	await visible_tap(named("Открыть теплицу"))
	await visible_tap(named("Проверить склад"))
	root.size=OPEN
	await settle()
	await system_back()
	check(ui.page=="Предприятие" and x.choice==8 and x.world.active,"Return to supplier after unfolding")
	await system_back()
	check(ui.page=="Автомаршруты" and f.selected==2 and f.destination==9,"Preserve driver and destination")
	ui.close()

func drag_layout()->void:
	root.size=SIDE
	c.profile.ui15=2
	x.nav.configure()
	ui.home()
	await settle()
	await go("Настройки")
	await visible_tap(named("Переместить кнопки"))
	var ctrl=g.edition.touch
	ctrl.reset()
	await settle()
	var panel:Panel
	for child in ui.body.get_children():
		if child is Panel:panel=child
	var start:Vector2=panel.get_child(0).get_global_rect().get_center()
	var movement:=Vector2(-485,-205)
	var scroll_before:int=ui.scroll.scroll_vertical
	await contact(start,true)
	for j in 7:
		var event:=InputEventScreenDrag.new()
		event.index=0
		event.position=root.get_final_transform()*(start+movement*((j+1)/7.))
		event.relative=root.get_final_transform().basis_xform(movement/7.)
		Input.parse_input_event(event)
		Input.flush_buffered_events()
		await process_frame
	await contact(start+movement,false)
	await settle()
	check(ctrl.pref.wide==[3,0,true],"Move layout chip in large landscape mode")
	check(ui.scroll.scroll_vertical==scroll_before,"Drag must not scroll the settings")

func run()->void:
	await first_farm()
	root.size=PHONE
	await prepare()
	current_scene=g
	m.goods[0]=0
	for dims in [PHONE,OPEN,SIDE]:
		for second in [false,true]:await stock_hold(dims,second)
	await reading()
	await route_back()
	await drag_layout()
	ui.close()
	g.free()
	spot.free()
	print("Navigator20 checks ",checks," taps ",taps," held gestures ",gestures," failures ",bad)
	if bad==0:print("PASS: held payment guards, district stack, text scale, fold changes and drag ownership")
	quit(1 if bad else 0)
