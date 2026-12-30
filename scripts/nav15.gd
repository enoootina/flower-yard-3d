extends RefCounted
## Farm navigation uses the same walkable mesh as the customers, and yields
## to the first nonzero stick input. It never warps the farmer or the goods.
const Paper=preload("res://scripts/paper17.gd")
var g
var m
var c
var ui
var hud
var trip:=HBoxContainer.new()
var use_btn:Button
var mini:Control
var bell:Button
var target:=Vector3.INF
var route:=PackedVector3Array()
var ptr:=0
var refresh:=0.
var stuck:=0.
var prev:=Vector3.ZERO
var press:=Vector2.ZERO
var held:=-1.
var context=preload("res://scripts/context25.gd").new()
var pointer:=-1
var indoor:=""
var ping:=0.
var chores:=[]
const JOY:=[84.,108.,142.,178.]
const ZOOM:=["Мелкий","Обычный","Крупный"]
const PLACES:={"mill":"Флорист","kettle":"Медоварня","jam":"Варенье","perfume":"Парфюмерия","hive":"Пасека"}
func setup(game)->void:
	g=game
	m=g.market
	c=m.campaign
	hud=g.controls
	ui=m.region_menu
	hud.add_child(trip)
	trip.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	trip.offset_left=-470
	trip.offset_right=470
	trip.add_theme_constant_override("separation",12)
	var back:Button=ui.button(trip,"На ферму",g.expansion.back_home)
	back.custom_minimum_size.x=204
	use_btn=ui.button(trip,"Войти",interact)
	use_btn.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	use_btn.add_theme_font_size_override("font_size",29)
	for state in ["normal","pressed","hover"]:
		var ink:StyleBoxFlat=use_btn.get_theme_stylebox(state).duplicate()
		ink.bg_color=Color("#ffce69")
		use_btn.add_theme_stylebox_override(state,ink)
		use_btn.add_theme_color_override("font_"+("color" if state=="normal" else state+"_color"),Color("#47311a"))
	var list:Button=ui.button(trip,"Районы",ui.show_page.bind("Районы"))
	list.custom_minimum_size.x=212
	mini=preload("res://scripts/pocket_map.gd").new()
	hud.add_child(mini)
	mini.setup(g.estate,false)
	bell=ui.button(hud,"",inspect)
	bell.add_theme_font_size_override("font_size",23)
	bell.custom_minimum_size.y=64
	bell.size=Vector2(268,68)
	bell.hide()
	mini.hide()
	trip.hide()
func inspect()->void:
	if target.is_finite():stop()
	else:ui.show_page("Подсказки фермы")
func configure()->void:
	hud.RADIUS=JOY[clampi(int(c.profile.get("stick15",1)),0,3)]
	g.fit_window()
	hud.update_insets()
	if g.edition.ready:g.edition.touch.arrange()
	g.pause_menu.fit()
	refresh_trip()
func settings()->void:
	ui.button(ui.body,"Камера и сбор   ·   Удержание, метки пути",ui.show_page.bind("Камера и сбор"))
	ui.button(ui.body,"Расположение кнопок",ui.show_page.bind("Расположение кнопок"))
	ui.info("Перетяните палец, чтобы идти. Нажмите точку на большой карте для автопути. Задержите палец на здании полсекунды, чтобы открыть его меню.",25)
	ui.info("Размер джойстика",27)
	choose(["Малый","Обычный","Большой","Огромный"],c.profile.get("stick15",1),choose_size.bind("stick15"),"StickSize")
	ui.info("Размер интерфейса",27)
	choose(ZOOM,c.profile.get("ui15",1),choose_size.bind("ui15"),"DisplaySize")
	for item in [["auto15","Автопуть по карте"],["notify15","Подсказки о нехватке товара"],["hold15","Удержание на здании"]]:
		ui.button(ui.body,item[1]+"   ·   "+("Вкл" if c.profile.get(item[0],true) else "Выкл"),toggle.bind(item[0]))
	ui.button(ui.body,"Детализация по нагрузке   ·   "+("Вкл" if g.expansion.data.adaptive else "Выкл"),toggle.bind("adaptive"))
	ui.info("На широком экране меню сдвигается вправо. При смене размера окна джойстик отпускается.",24)
func toggle(k:String)->void:
	if k=="adaptive":g.expansion.data.adaptive=not g.expansion.data.adaptive
	else:c.profile[k]=not c.profile.get(k,true)
	stop()
	m.save_game()
	ui.rebuild()
func choose_size(index:int,k:String)->void:
	c.profile[k]=index
	configure()
	m.save_game()
	ui.rebuild()
func refresh_trip()->void:
	var w=g.expansion.world
	trip.visible=w.active
	mini.visible=w.active and not w.riding
	if w.active:
		trip.offset_top=-142-hud.end_inset.y
		trip.offset_bottom=-39-hud.end_inset.y
		trip.get_child(2).disabled=w.riding
		mini.arrange()
		mini.refresh_points()
		mini.queue_redraw()
		use_btn.text=w.hint()
		g.estate.mini.hide()
		g.estate.actions.hide()
		ui.nav.hide()
		hud.toggle.hide()
		hud.zoom_button.hide()
		bell.hide()
func interact()->void:
	g.controls.release()
	g.expansion.world.use()
	refresh_trip()
func local_map()->void:
	var w=g.expansion.world
	if not w.active:
		ui.button(ui.body,"Выбрать район",ui.show_page.bind("Районы"))
		return
	ui.info(w.ZONES[w.zone]+"   ·   Нажмите на метку для маршрута",25)
	var map:=preload("res://scripts/pocket_map.gd").new()
	ui.body.add_child(map)
	map.setup(g.estate,true)
	for rec in w.map_points():
		ui.button(ui.body,str(rec.level)+"   ·   "+rec.title+("   ›" if rec.open else "   ·   Позже"),w.aim.bind(rec.level))
	ui.button(ui.body,"Другие районы",ui.show_page.bind("Районы"))
func handle(e:InputEvent)->bool:
	if not (e is InputEventScreenTouch or e is InputEventScreenDrag or e is InputEventMouseButton or e is InputEventMouseMotion):return false
	var pt:Vector2=e.position
	var down:bool=(e is InputEventScreenTouch and e.pressed) or (e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT)
	if down:
		if held>=0. and hud.finger==pointer and pt.distance_to(press)<2. and ((e is InputEventMouseButton and pointer>=0) or (e is InputEventScreenTouch and pointer==-2)):return false
		for b in [trip,mini,bell]:
			if b.is_visible_in_tree() and b.get_global_rect().has_point(pt):
				held=-1.
				return true
		if not g.estate.inside and not g.book.open and not g.book.gesture and not g.has_meta("filming") and not g.expansion.world.riding and not g.book.button_at(pt) and hud.finger==-1:
			held=0.
			press=pt
			pointer=e.index if e is InputEventScreenTouch else -2
		else:held=-1.
	elif held>=0.:
		var touch:bool=e is InputEventScreenTouch and e.index==pointer and not e.pressed
		var mouse:bool=e is InputEventMouseButton and pointer==-2 and e.button_index==MOUSE_BUTTON_LEFT and not e.pressed
		if touch or mouse:
			var tap:bool=held<.44 and pointer==hud.finger and press.distance_to(pt)<=19. and hud.offset.length()<=19. and not e.canceled
			held=-1.
			if tap and context.open(g,press):
				g.get_viewport().set_input_as_handled()
				return true
		elif press.distance_to(pt)>19.:held=-1.
	return false
func hold_action()->void:
	var cam:Camera3D=g.camera
	var w=g.expansion.world
	var near:=maxf(64.,g.get_viewport().get_visible_rect().size.y/cam.size*1.52)
	if not w.active and g.edition.touch.begin_harvest(press):return
	if not c.profile.get("hold15",true):return
	var site:=-1
	var page:=""
	if w.active:
		for rec in w.map_points():
			var distance:=cam.unproject_position(w.ORIGIN+rec.at+Vector3(0,1.35,-1.6)).distance_to(press)
			if distance<near:
				near=distance
				site=rec.level
		if site>=0:
			hud.release()
			g.book.cancel_pointers()
			g.expansion.open_site(site)
		return
	var sites:=[[m.DOCK+Vector3.FORWARD*1.3,"Запасы"],[m.TREASURY,"Отчёт"]]
	if m.freight_open():sites.append([m.FREIGHT,"Поставки"])
	for id in PLACES:
		if m.workshop_built(id):sites.append([m.workshop_location(id),"Производство"])
	for i in m.shops.size():
		if m.shops[i].open:sites.append([m.stall(i),"Цены и спрос"])
	for rec in sites:
		var distance:=cam.unproject_position(rec[0]+Vector3.UP*1.18).distance_to(press)
		if distance<near:
			near=distance
			page=rec[1]
	if not page.is_empty():
		hud.release()
		g.book.cancel_pointers()
		ui.show_page(page)
func stop()->void:
	var was:=target.is_finite()
	if was and c.focus==target:c.focus=Vector3.INF
	target=Vector3.INF
	held=-1.
	route.clear()
	stuck=0.
	if was:g.player.motion_input=Vector2.ZERO
	ping=0.
func go(at:Vector3)->void:
	if not at.is_finite():return
	if g.expansion.world.active:g.expansion.exit_world()
	stop()
	c.focus=at
	ui.close()
	if not c.profile.get("auto15",true) or g.estate.inside or g.machines.active!="" or m.daylife.towing:return
	target=at
	refresh=0.
	prev=g.player.position
	g.book.reset_view()
func steer(dt:float)->void:
	if not target.is_finite():return
	var p=g.player
	if g.estate.inside or hud.modal_open() or g.expansion.world.active or p.motion_input.length()>.05 or m.daylife.towing or g.machines.active!="":
		stop()
		return
	if p.position.distance_to(target)<.67:
		stop()
		return
	refresh-=dt
	if refresh<=0.:
		refresh=.44
		var graph=m.routes.get_navigation_map()
		route.clear()
		if NavigationServer3D.map_get_iteration_id(graph)>0:
			route=NavigationServer3D.map_get_path(graph,p.position,target,true)
		ptr=1
	# The map can report its first iteration before its regions are ready.
	# Hold the goal through startup, keeping the usual path request interval.
	if route.size()<2 and stuck<1.3:
		stuck+=dt
		return
	if prev.distance_squared_to(p.position)<.00001:stuck+=dt
	else:stuck=0.
	prev=p.position
	# Do not round a corner through the counter. Only skip a nearby
	# waypoint if the entire capsule can clear the following segment.
	while ptr<route.size() and p.position.distance_to(route[ptr])<.28:
		if ptr+1<route.size() and p.position.distance_to(route[ptr])>.015 and p.test_move(p.global_transform,route[ptr+1]-p.position):break
		ptr+=1
	if stuck>1.3 or ptr>=route.size():
		var final_target:=target
		stop()
		if p.position.distance_to(final_target)>1.65:c.focus=final_target
		return
	var vec:Vector3=p.position.direction_to(route[ptr])
	var stride:float=p.recalculate_player_speed()*dt
	var strength:=minf(1.,p.position.distance_to(route[ptr])/maxf(stride,.001))
	p.motion_input=Vector2(vec.x,vec.z).rotated(p.camera_yaw)*strength
func tick(dt:float)->void:
	if held>=0.:
		if g.book.gesture or hud.modal_open() or pointer!=hud.finger or g.estate.inside:held=-1.
		else:
			held+=dt
			if held>=.54:
				held=-1.
				hold_action()
	if g.edition.ready:g.edition.touch.harvest_input()
	steer(dt)
	if g.expansion.world.active or g.estate.inside or g.estate.chosen>=0 or hud.modal_open() or g.book.open or g.has_meta("filming") or m.daylife.towing:
		bell.hide()
		return
	ping-=dt
	if ping>0.:return
	ping=1.3
	find_alerts()
	bell.position=Vector2(26+hud.inset.x,567+hud.inset.y)
	bell.visible=target.is_finite() or (c.profile.get("notify15",true) and not chores.is_empty())
	if bell.visible:bell.text="Иду   ·   Стоп" if target.is_finite() else "Нужно сырьё   ·   "+str(chores.size())
func find_alerts()->void:
	chores.clear()
	if c.level<1:return
	for id in ["mill","jam","kettle","perfume"]:
		if not m.workshop_built(id):continue
		var message:String=m.workshop_hint(id)
		if message.begins_with("Не хватает") or message.begins_with("Нужен") or message.begins_with("Ждём") or message.begins_with("Резерв"):
			chores.append([id,message.replace("Не хватает: ","Не хватает ")])
func alerts()->void:
	find_alerts()
	if chores.is_empty():ui.info("Сейчас мастерским хватает сырья.")
	for row in chores:
		ui.button(ui.body,"Идти   ·   "+m.growth.title(row[0])+"   ›\n"+row[1],go.bind(m.workshop_location(row[0])))
	ui.button(ui.body,"Склад и резервы   ›",ui.show_page.bind("Запасы"))
	ui.button(ui.body,"Рецепты и конвейеры   ›",ui.show_page.bind("Производство"))
	ui.button(ui.body,"Поручить доставку   ›",ui.show_page.bind("Люди и доставка"))
# These four pages are siblings. A tab changes the view without adding
# another stop to Back or causing travel when the player is away.
func at_team_desk()->bool:
	return not g.estate.inside and not g.expansion.world.active and not g.voyage.active and g.valley.zone<0

func team_bar()->void:
	if not at_team_desk():return
	var row:=HBoxContainer.new()
	row.name="TeamTabs"
	row.add_theme_constant_override("separation",10)
	ui.body.add_child(row)
	var tabs:={"Команда":"Работники","Бригады":"Участки","Люди и доставка":"Доставка","Смена на ферме":"В отъезде"}
	for page in tabs:
		var selected:bool=page==ui.page or (page=="Команда" and ui.page=="Сотрудники")
		var tab:Button=ui.button(row,tabs[page],ui.show_page.bind(page,true))
		tab.set_meta("team_page",page)
		tab.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		tab.custom_minimum_size.y=88
		tab.focus_mode=Control.FOCUS_NONE
		if selected:tab.mouse_filter=Control.MOUSE_FILTER_IGNORE
		Paper.skin(tab,Paper.LEAF if selected else Paper.PALE,Paper.PINE if selected else Paper.LINE,Paper.PALE if selected else Paper.INK,18,4,5)
		Paper.weight(tab,29 if c.profile.get("ui15",1)==2 else 26,selected)

# All choices are visible. Selecting a skill, area or priority is a single
# non-paid action, with no cycling through the previous values.
func choose(labels:Array,current:int,action:Callable,key:String)->void:
	var row:=HBoxContainer.new()
	row.name=key
	row.add_theme_constant_override("separation",9)
	ui.body.add_child(row)
	for i in labels.size():
		var selected:bool=i==current
		var b:Button=ui.button(row,labels[i],action.bind(i))
		b.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		b.custom_minimum_size.y=85
		b.focus_mode=Control.FOCUS_NONE
		if selected:b.mouse_filter=Control.MOUSE_FILTER_IGNORE
		Paper.skin(b,Paper.LEAF if selected else Paper.PALE,Paper.PINE if selected else Paper.LINE,Paper.PALE if selected else Paper.INK,17,4,8)
		Paper.weight(b,28 if c.profile.get("ui15",1)==2 else 26,selected)

func recruitment()->void:
	var row:=HBoxContainer.new()
	row.add_theme_constant_override("separation",14)
	ui.body.add_child(row)
	for role in 2:
		var job:String=["gatherer","porter"][role]
		var count:int=m.workers.filter(func(w):return w.role==job).size()
		var limit:int=m.hire_cap(role)
		var price:int=m.hire_cost(role)
		var label:String=["Нанять сборщика","Нанять грузчика"][role]
		if limit>0:label+="  ·  %d/%d"%[count,limit]
		var b:Button=ui.button(row,"",recruit.bind(role,price))
		b.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		b.custom_minimum_size.y=126
		Paper.skin(b,Paper.HONEY,Color("#d59136"),Paper.BROWN,21,5,8)
		Paper.weight(b,28 if c.profile.get("ui15",1)==2 else 27,true)
		ui.task_readouts.append(func():
			b.disabled=price<0 or price>m.money
			var detail:="%d монет"%price
			if price<0:detail="С уровня 2" if limit==0 else ("Все наняты" if count>=limit else "Откройте восточный сектор")
			elif price>m.money:detail+=" · Не хватает %d"%(price-m.money)
			b.text=label+"\n"+detail)

func recruit(role:int,price:int)->void:
	if price<0 or m.hire_cost(role)!=price:return
	m.buy_staff(role)
	ui.rebuild()

func staff()->void:
	g.edition.town.panel(ui,"Команда")

func priority(index:int)->void:
	if index<0 or index>2 or m.mode==index:return
	m.set_mode(index)
	ui.rebuild()

func wake(w)->void:
	if not m.workers.has(w) or w.rest!="sleep":return
	m.crew.wake(w)
	m.save_game()
	ui.rebuild()
func hire()->void:
	ui.close()
	hud.panel.show()
	hud.sync_modal()
	hud.update_menu()
