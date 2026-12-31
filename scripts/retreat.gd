extends Node3D
## A shared side garden. The three trading farms keep independent local coordinates.
const Art=preload("res://scripts/hanami_art.gd")
const Folio=preload("res://scripts/folio.gd")
const Atlas=preload("res://scripts/pocket_map.gd")
const Pages=preload("res://scripts/retreat_pages.gd")
const FURNITURE:=["Клумба","Скамейка","Указатель","Каменный фонарь","Цветочная арка","Три фонарика","Дорожка","Штакетник","Дерево"]
const PRICES:=[25,50,20,70,160,90,1,4,12]
const FLOWERS:=["Сакура","Ирис","Камелия","Розовая дымка","Лунная звезда","Коралловый шёлк","Золотая заря"]
const PAIRS:=[[0,1],[1,2],[0,2],[3,4,5]]
const DAILY:=["Собрать растения","Обслужить покупателей","Собрать цветы в саду"]
const TARGETS:=[20,6,6]
const EVENTS:=["Праздник огней","Цветение сакуры","Ночь светлячков","Кленовый лист"]
const HOME_STAGE:=["Чайный дом","Веранда","Цветочная галерея","Второй этаж","Павильон рассвета"]
const HOME_COST:=[110,320,660,1200]
const ORIGIN:=Vector3(128,0,128)
const HOME:=Vector3(0,0,-5.82)
const GROVES:=[Vector3(-3.3,0,-1.92),Vector3(3.55,0,-1.65),Vector3(3.48,0,5.57)]
const POTS:=[Vector3(-4.67,0,-4.58),Vector3(3.86,0,-4.67),Vector3(5.79,0,-4.67)]
var g
var m
var c
var ui
var pages:=Pages.new()
var rooms:=preload("res://scripts/home_interior.gd").new()
var data:Dictionary
var inside:=false
var return_at:=Vector3.ZERO
var walk_goal:=Vector3.INF
var garden:Node3D
var trees:Array=[]
var fish:Array=[]
var drifts:Array=[]
var plant_views:Array=[]
var beds:Array=[]
var house:MeshInstance3D
var terrace_time:=0.
var tick_clock:=0.
var notice:=""
var note_left:=0.
var playing:=0.
var mini:=Atlas.new()
var actions:=HBoxContainer.new()
var hub:Button
var back:Button
var spin:Button
var confirm:Button
var cancel:Button
var edit:=-1
var chosen:=-1
var turn:=0
var cursor:=Vector3.ZERO
var ghost:MeshInstance3D
var halo:MeshInstance3D
var props:Array=[]
var locked:=false
var featured:=-1

func setup(game)->void:
	g=game
	m=g.market
	c=m.campaign
	ui=m.region_menu
	g.add_child(self)
	data=c.profile.get("garden_v1",{})
	c.profile["garden_v1"]=data
	data.merge({"home":1,"stock":[0,0,0,0,0,0,0],"known":[true,true,true,false,false,false,false],"grow":[0.,0.,0.],"beds":[{},{},{}],"picked":0,"placed":[],"gifts":0,"rewards":[],"orders":0})
	if not m.daylife.state.has("decorations"):m.daylife.state["decorations"]=[]
	roll_date()
	timers(maxf(0.,Time.get_unix_time_from_system()-float(data.get("stamp",Time.get_unix_time_from_system()))))
	data.stamp=Time.get_unix_time_from_system()
	pages.estate=self
	g.controls.add_child(actions)
	actions.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	actions.add_theme_constant_override("separation",10)
	hub=ui.button(actions,"Дом и сад",open_hub)
	back=ui.button(actions,"На ферму",go_back)
	spin=ui.button(actions,"Повернуть",rotate_preview)
	confirm=ui.button(actions,"Поставить",place)
	cancel=ui.button(actions,"Отмена",cancel_edit)
	for btn in [hub,back,spin,confirm,cancel]:
		btn.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		btn.focus_mode=Control.FOCUS_NONE
		btn.add_theme_font_size_override("font_size",29)
		btn.custom_minimum_size.y=84.
	var berry:=StyleBoxFlat.new()
	berry.bg_color=Color("#a74937")
	berry.border_color=Color("#ffddad")
	berry.set_border_width_all(3)
	berry.set_corner_radius_all(24)
	for state in ["normal","hover","pressed"]:
		var panel:=berry.duplicate() as StyleBoxFlat
		if state=="pressed":panel.bg_color=panel.bg_color.darkened(.2)
		elif state=="hover":panel.bg_color=panel.bg_color.lightened(.1)
		hub.add_theme_stylebox_override(state,panel)
		hub.add_theme_color_override("font_color" if state=="normal" else "font_"+state+"_color",Color("#fff6d8"))
	rooms.setup(self)
	g.controls.add_child(mini)
	mini.setup(self,false)
	refresh_bar()
	rebuild_props()
	get_viewport().size_changed.connect(refresh_bar)

var calendar_second:=-1
func sync_calendar()->void:
	var now:=int(Time.get_unix_time_from_system())
	if calendar_second==now:return
	calendar_second=now
	roll_date()

func roll_date(date:Dictionary=Time.get_datetime_dict_from_system())->void:
	var today:int=date.year*10000+date.month*100+date.day
	var season:int=int(date.month)%12/3
	var year:int=date.year+(1 if date.month==12 else 0)
	if today>int(data.get("today",0)):
		data.today=today
		data.begin=[int(c.profile.stats[0]),int(c.profile.stats[1]),int(data.picked)]
		data.claimed=[false,false,false]
		data["festival_today"]=false
		m.dirty=true
	if year*4+season>int(data.get("calendar",0)):
		data.calendar=year*4+season
		data.orders=0
		m.dirty=true

func progress(id:int)->int:
	var count:int=[c.profile.stats[0],c.profile.stats[1],data.picked][id]
	return clampi(count-int(data.begin[id]),0,TARGETS[id])
func claim_daily(id:int)->void:
	roll_date()
	if id<0 or id>=3 or data.claimed[id] or progress(id)<TARGETS[id]:return
	data.claimed[id]=true
	m.change_money([30,45,20][id])
	if data.claimed.count(true)==3:c.change_gems(2)
	m.audio.cue("coin")
	save()
	ui.rebuild()

func season_kind()->int:return int(data.calendar)%4
func festival_plant()->int:return [4,3,5,3][season_kind()]
func gift()->int:return [5,4,3,0][season_kind()]
func present()->void:
	roll_date()
	var id:=festival_plant()
	if data.festival_today or int(data.stock[id])<1:return
	data.festival_today=true
	data.stock[id]-=1
	data.orders+=1
	c.change_gems(2)
	m.change_money(65)
	data.rewards.append(gift())
	m.audio.cue("win")
	save()
	ui.rebuild()

func save()->void:
	data.stamp=Time.get_unix_time_from_system()
	m.dirty=true
	m.hud.queue_redraw()
	m.save_game()
func remember()->Vector3:
	if data!=null and data.has("stamp"):data.stamp=Time.get_unix_time_from_system()
	return return_at if inside else g.player.position

func go_back()->void:
	if g.valley.editor.active:
		g.valley.editor.stop()
		return
	if rooms.active:rooms.leave()
	else:leave()

func open_hub()->void:
	if g.valley.zone>=0:
		if g.valley.editor.active:g.valley.editor.stop()
		else:ui.show_page("Долина")
		return
	if g.voyage.active:
		ui.show_page("Путешествия")
		return
	roll_date()
	ui.show_page("Мой дом" if rooms.active else "Усадьба")

func refresh_bar()->void:
	if not hub:return
	actions.show()
	var placing:=chosen>=0
	var bottom:float=g.controls.end_inset.y
	for button in [spin,confirm,cancel]:button.visible=placing
	hub.visible=not placing
	back.visible=inside and not placing
	rooms.doorway.visible=not placing and (rooms.active or rooms.near_door())
	rooms.doorway.text="Комнаты" if rooms.active else "Войти в дом"
	back.text="В сад" if rooms.active else "На ферму"
	hub.text="Обставить" if rooms.active else "Дом и сад"
	var wide:=440. if placing else (415. if rooms.doorway.visible else (262. if inside else 144.))
	actions.offset_left=-wide
	actions.offset_right=wide
	actions.offset_top=-126-bottom
	actions.offset_bottom=-40-bottom
	g.controls.toggle.visible=not inside and not placing
	ui.nav.visible=not inside and not placing
	ui.heading.disabled=placing
	g.controls.zoom_button.visible=not placing
	g.controls.audio_button.visible=not placing
	ui.queue_redraw()
	g.controls.queue_redraw()
	if inside or placing:
		for b in [m.daylife.context,m.life.day_button,m.life.help_button]:b.hide()
	mini.visible=not placing and not rooms.active and not g.voyage.active
	if g.voyage.active:hub.text="Задание"
	if g.valley.g:
		hub.icon=g.book.icon("home")
		g.valley.bar()
	mini.arrange()
	if g.expansion.ready and g.expansion.world.active:
		actions.hide()
		mini.hide()
		g.controls.toggle.hide()
		ui.nav.hide()
		g.controls.zoom_button.hide()

func blocked(point:Vector2)->bool:
	return chosen>=0 or (actions.is_visible_in_tree() and actions.get_global_rect().has_point(point)) or (mini.is_visible_in_tree() and mini.get_global_rect().has_point(point))
func snap_ground(point:Vector3)->Vector3:
	return Vector3(snappedf(point.x,.25),0,snappedf(point.z,.25))
func _unhandled_input(event:InputEvent)->void:
	if chosen<0 or m.hud.modal_open():return
	if event is InputEventKey and event.pressed and event.keycode==KEY_ESCAPE:
		cancel_edit()
		get_viewport().set_input_as_handled()
		return
	if event is InputEventScreenDrag or (event is InputEventScreenTouch and event.pressed) or (event is InputEventMouseButton and event.pressed) or (event is InputEventMouseMotion and event.button_mask&MOUSE_BUTTON_MASK_LEFT):
		var screen:Vector2=event.position
		if actions.get_global_rect().has_point(screen):return
		var plane:=Plane(Vector3.UP,0.)
		var ray=plane.intersects_ray(g.camera.project_ray_origin(screen),g.camera.project_ray_normal(screen))
		if ray!=null:
			cursor=snap_ground(rooms.to_local(ray) if rooms.active else ray-(ORIGIN if inside else Vector3.ZERO))
			draw_ghost()
		get_viewport().set_input_as_handled()
func placements()->Array:
	if rooms.active:return rooms.items()
	return data.placed if inside else m.daylife.state.decorations
func stockpile()->Array:return rooms.state.stock if rooms.active else data.rewards
func tariffs()->Array:return rooms.COST if rooms.active else PRICES
func prop_mesh(id:int)->Mesh:
	if not rooms.active and id>=6:
		var art:=preload("res://scripts/riverside.gd").new()
		art.feature(id-6)
		return art.finish()
	return rooms.Art.part("piece",id) if rooms.active else Art.asset("furniture",id)
func at_world(local:Vector3)->Vector3:
	return rooms.to_global(local) if rooms.active else local+(ORIGIN if inside else Vector3.ZERO)
func place_cost()->int:return 0 if edit>=0 or chosen in stockpile() else tariffs()[chosen]
func can_place()->bool:
	if rooms.active:return rooms.allowed(cursor,turn)
	var p:=Vector2(cursor.x,cursor.z)
	if not p.is_finite():return false
	if inside:
		if absf(p.x)>7.1 or absf(p.y)>7.55 or absf(p.y-2.7)<1.9 or (absf(p.x)<2.57 and p.y< -3.48):return false
		for center in GROVES+POTS+[Vector3(0,0,4.62)]:
			if cursor.distance_to(center)<1.42:return false
		for t in trees:
			if cursor.distance_to(t.position)<.91:return false
	else:
		if p.x>c.EAST[c.sector]-.87 or m.Roads.reserved(p):return false
		if g.machines.occupies(cursor) or g.climate.occupies(cursor):return false
		for rect in g.footprints:
			if rect.grow(.62).has_point(p):return false
		for b in g.bushes:
			if b.position.distance_to(cursor)<1.07:return false
		for pad in m.pads.values():
			if pad.visible and pad.position.distance_to(cursor)<1.38:return false
		for k in 8:
			var d:Vector3=cursor-m.stall(k)
			if absf(d.x)<1.88 and d.z> -1.7 and d.z<8.9:return false
		for at in [m.TREASURY,m.DOCK,m.WELL,m.loading_point(),m.MILL,m.KITCHEN,m.CAFE,m.facility_at("hive"),m.facility_at("perfume"),m.facility_at("kettle"),m.facility_at("fountain")]:
			if at.distance_to(cursor)<1.72:return false
	for i in placements().size():
		var clear:=.97 if chosen in [6,7] and placements()[i].id in [6,7] else 1.36
		if i!=edit and placements()[i].at.distance_to(cursor)<clear:return false
	return g.player.position.distance_to(cursor+(ORIGIN if inside else Vector3.ZERO))>.64
func begin_place(id:int,index:=-1)->void:
	if id<0 or id>=tariffs().size() or index< -1 or index>=placements().size() or chosen>=0:return
	if index<0 and (placements().size()>=(rooms.MAX_ITEMS if rooms.active else 24) or (id not in stockpile() and m.money<tariffs()[id])):return
	if index>=0 and int(placements()[index].id)!=id:return
	ui.close()
	g.controls.release()
	m.daylife.watch=null
	if m.daylife.departure_time>0:m.daylife.clear_departure()
	m.growth.preview=null
	terrace_time=0.
	chosen=id
	edit=index
	turn=0
	cursor=snap_ground(g.player.position-(ORIGIN if inside else Vector3.ZERO)+Vector3(-1,0,1.36))
	if index>=0:
		turn=placements()[index].turn
		props[index].hide()
		cursor=placements()[index].at
	elif rooms.active:cursor=rooms.opening()
	ghost=Art.instance(self,prop_mesh(id))
	halo=MeshInstance3D.new()
	var ring:=TorusMesh.new()
	ring.inner_radius=.856
	ring.outer_radius=.927
	ring.rings=32
	ring.ring_segments=6
	halo.mesh=ring
	halo.material_override=StandardMaterial3D.new()
	halo.material_override.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	add_child(halo)
	draw_ghost()
	refresh_bar()
	ui.refresh()
func rotate_preview()->void:
	if chosen<0:return
	turn=(turn+1)%4
	draw_ghost()
func draw_ghost()->void:
	ghost.position=at_world(cursor)
	ghost.rotation.y=turn*PI*.5+(rooms.rotation.y if rooms.active else 0.)
	if rooms.active:
		var scale_factor:float=rooms.SIZE[chosen].length()*.6
		halo.scale=Vector3(scale_factor,1.,scale_factor)
	halo.position=ghost.position+Vector3.UP*.096
	var good:=can_place()
	halo.material_override.albedo_color=Color("#7affb5") if good else Color("#ff4254")
	confirm.text="Поставить"+(" · "+str(place_cost()) if place_cost()>0 else "") if good else "Занято"
	confirm.disabled=not good
func place()->void:
	if chosen<0 or not can_place() or m.money<place_cost():return
	if edit>=0 and (edit>=placements().size() or placements()[edit].id!=chosen):
		cancel_edit()
		return
	var row:={"at":cursor,"turn":turn,"id":chosen}
	if edit>=0:placements()[edit]=row
	else:
		if chosen in stockpile():stockpile().erase(chosen)
		else:m.change_money(-place_cost())
		placements().append(row)
	m.audio.cue("wrap")
	cancel_edit()
	save()
func store_item(index:int)->void:
	if chosen>=0 or index<0 or index>=placements().size():return
	stockpile().append(placements()[index].id)
	placements().remove_at(index)
	rebuild_props()
	save()
	ui.rebuild()
func cancel_edit()->void:
	if chosen<0:return
	ghost.queue_free()
	halo.queue_free()
	ghost=null
	halo=null
	chosen=-1
	edit=-1
	rebuild_props()
	refresh_bar()
	ui.refresh()
func rebuild_props()->void:
	for item in props:item.queue_free()
	props.clear()
	for item in placements():
		var view:=Art.instance(self,prop_mesh(item.id),at_world(item.at))
		view.rotation.y=item.turn*PI*.5+(rooms.rotation.y if rooms.active else 0.)
		props.append(view)
	if rooms.active:rooms.obstacles()

func create_garden()->void:
	garden=Node3D.new()
	add_child(garden)
	garden.position=ORIGIN
	for id in ["garden","pond","bridge","torii"]:
		var pos:=Vector3.ZERO
		if id in ["pond","bridge"]:pos.z=2.7
		elif id=="torii":pos.z=4.63
		Art.instance(garden,Art.asset(id),pos)
	# Only the middle span is walkable. The east span closes the pond
	# beyond the bamboo fence without changing the walking surface.
	Folio.place(garden,18,4,3.54,Vector3(8.86,.015,2.7),-.29)
	Folio.place(garden,18,5,2.68,Vector3(-8.27,0,-5.75),.43)
	house=Art.instance(garden,Art.asset("home",data.home),HOME)
	refresh_terrace()
	for i in 12:
		var canopy:=Folio.model(18,3,3.76) if i<2 else Art.asset("cherry",i%3)
		var tree:=Art.instance(garden,canopy,[Vector3(-4.78,0,-.1),Vector3(5.08,0,-.34),Vector3(-5.96,0,5.53),Vector3(6.7,0,6.53),Vector3(-4.07,0,-7.26),Vector3(4.05,0,-7.4),Vector3(7.5,0,-3.15),Vector3(-7.3,0,-3.29),Vector3(-8.1,0,2.1),Vector3(8.9,0,2.06),Vector3(-2.87,0,8.85),Vector3(2.94,0,9.3)][i])
		tree.rotation.y=(.29-.44*i) if i<2 else i*2.39
		tree.scale=Vector3.ONE*(.83+.18*sin(i))
		trees.append(tree)
		if i<8:drifts.append(Art.instance(garden,Art.asset("petals"),tree.position))
	for i in 3:
		plant_views.append(Art.instance(garden,Art.asset("plant",i),GROVES[i]))
		Art.instance(garden,Art.asset("planter"),POTS[i])
		beds.append(Art.instance(garden,Art.asset("plant",3+i),POTS[i]+Vector3.UP*.34))
	for side in [-1,1]:
		for z in [-3.6,.72,5.38,7.23]:Art.instance(garden,Art.asset("lamp"),Vector3(side*1.52,0,z))
	for i in 8:fish.append(Art.instance(garden,Art.asset("koi",i%2)))
	refresh_beds()
func enter()->void:
	if inside or chosen!=-1:return
	g.machines.dismount()
	m.daylife.watch=null
	if m.daylife.towing:
		m.daylife.towing=false
	if m.daylife.departure_time>0:m.daylife.clear_departure()
	ui.close()
	g.controls.release()
	return_at=g.player.position
	inside=true
	mini.refresh_points()
	mini.queue_redraw()
	if not garden:create_garden()
	garden.show()
	g.player.position=ORIGIN+Vector3(.24,0,.24)
	g.player.velocity=Vector3.ZERO
	g.player.motion_input=Vector2.ZERO
	g.controls.sleep_point=null
	g.controls.pad_title=""
	g.controls.depot_near=false
	g.focus=g.player.position+Vector3(0,.66,-.83)
	g.camera.size=15.4
	g.position_camera()
	g.guide.hide()
	for arrow in g.route_marks:arrow.hide()
	if not data.known[3] and data.beds[0].is_empty() and (data.stock[0]==0 or data.stock[1]==0):
		var next:int=0 if data.stock[0]==0 else 1
		walk_goal=GROVES[next]
		say("Идите по стрелке к "+("сакуре" if next==0 else "ирису"),3.3)
	else:say("Подойдите к цветущему кусту для сбора",3.3)
	refresh_beds()
	refresh_bar()
	rebuild_props()
	ui.refresh()
	save()
func leave()->void:
	if g.valley.zone>=0:
		g.valley.leave()
		return
	if g.voyage.active:
		g.voyage.leave()
		return
	if not inside:return
	if rooms.active:rooms.leave()
	cancel_edit()
	ui.close()
	inside=false
	mini.refresh_points()
	mini.queue_redraw()
	garden.hide()
	walk_goal=Vector3.INF
	note_left=0.
	g.player.position=return_at
	g.player.motion_input=Vector2.ZERO
	g.player.velocity=Vector3.ZERO
	g.focus=return_at+Vector3(0,.65,-1.15)
	g.camera.size=24. if c.profile.wide_view else 18.
	g.position_camera()
	g.controls.release()
	rebuild_props()
	refresh_bar()
	m.refresh_status()
	ui.refresh()
	save()
func refresh_terrace()->void:
	var terrace:=house.get_node_or_null("Gallery")
	if terrace:terrace.free()
	if data.home<3:return
	terrace=Node3D.new()
	terrace.name="Gallery"
	house.add_child(terrace)
	for side in [-1,1]:
		var pot:=Art.instance(terrace,Art.asset("planter"),Vector3(side*1.83,0,1.31))
		pot.scale=Vector3.ONE*.61
		var sprig:=Art.instance(pot,Art.asset("plant",4+side),Vector3.UP*.38)
		sprig.scale=Vector3.ONE*.78
		if data.home==5:
			var hook:=Art.new()
			var top:=Vector3(2.28*side,2.11,1.35)
			hook.rod(Vector3(top.x,0,top.z),top,.061,Art.MULBERRY)
			hook.rod(top,top-Vector3.RIGHT*(.48*side),.068,Art.MULBERRY)
			Art.instance(terrace,hook.finish())
			var lantern:=Folio.place(terrace,19,6,.49,top-Vector3.RIGHT*(.39*side))
			lantern.position.y-=lantern.get_aabb().size.y

func home_upgrade(expected:=-1)->void:
	var stage:int=data.home
	if expected>=0 and expected!=stage:return
	if not inside or rooms.active or stage>=5 or m.money<HOME_COST[stage-1]:return
	m.change_money(-HOME_COST[stage-1])
	data.home+=1
	house.mesh=Art.asset("home",data.home)
	refresh_terrace()
	terrace_time=0. if ui.modal.visible else 3.
	if "growth" in m:m.growth.construction("home",house.global_position,house)
	m.audio.cue("craft")
	say("Новая комната · "+rooms.ROOMS[stage]+"   ·   Грядки "+str(capacity()),3.)
	save()
	if ui.modal.visible:ui.rebuild()

func timers(elapsed:float)->void:
	for i in 3:
		data.grow[i]=maxf(0.,data.grow[i]-elapsed)
		if not data.beds[i].is_empty():data.beds[i].left=maxf(0.,data.beds[i].left-elapsed)
func slots_at(level:int)->int:return mini(3,1+floori(level/2.))
func capacity()->int:return slots_at(data.home)
func grow_time(id:int,level:int)->float:return (38. if id==6 else 19.)*(1.-.08*(level-1))
func can_cross(id:int)->bool:
	if id<3 or id>6:return false
	for k in PAIRS[id-3]:
		if data.stock[k]<1:return false
	for i in capacity():
		if data.beds[i].is_empty():return true
	return false
func breed(id:int)->void:
	if not inside or not can_cross(id):return
	for i in capacity():
		if not data.beds[i].is_empty():continue
		for k in PAIRS[id-3]:data.stock[k]-=1
		var duration:float=grow_time(id,data.home)
		data.beds[i]={"id":id,"left":duration,"duration":duration}
		refresh_beds()
		m.audio.cue("wrap")
		save()
		ui.rebuild()
		break
func reap(i:int)->void:
	if not inside or i<0 or i>=capacity() or data.beds[i].is_empty() or data.beds[i].left>0:return
	var id:int=data.beds[i].id
	var reward:=0
	if not data.known[id]:
		data.known[id]=true
		reward=3 if id!=6 else 7
		c.change_gems(reward)
	data.stock[id]+=1
	data.picked+=1
	data.beds[i]={}
	m.audio.cue("craft")
	say(FLOWERS[id]+("   ·   +%d 💎"%reward if reward>0 else "   ·   +1"))
	refresh_beds()
	save()
	if ui.modal.visible:ui.rebuild()
func sell(id:int)->void:
	if id<3 or id>6 or data.stock[id]<=0:return
	data.stock[id]-=1
	m.change_money(80 if id==6 else 16)
	m.audio.cue("coin")
	save()
	ui.rebuild()
func refresh_beds()->void:
	if not garden:return
	for i in 3:
		var row:Dictionary=data.beds[i]
		var plant:MeshInstance3D=beds[i]
		plant.visible=not row.is_empty()
		if plant.visible:
			var model:=Art.asset("plant",row.id)
			if model!=plant.mesh:plant.mesh=model
			plant.scale=Vector3.ONE*lerpf(.18,1.,1.-float(row.left)/row.duration)
		plant_views[i].scale=Vector3.ONE*lerpf(.26,1.29,1.-float(data.grow[i])/14.)
func say(txt:String,secs:=2.)->void:
	notice=txt
	note_left=secs
func goal(where:Vector3)->void:
	if inside:walk_goal=where
	else:
		g.expansion.nav.go(where)
		return
	ui.close()
func handle_input(dt:float)->void:
	var p:Vector3=g.player.position-ORIGIN
	p.x=clampf(p.x,-7.49,7.49)
	p.z=clampf(p.z,-7.77,7.98)
	if absf(p.x)<2.44 and p.z< -4.03:p.z=-4.03
	var over:=absf(p.z-2.7)<1.47
	if over and absf(p.x)>.83:
		if absf(p.x)<1.15:p.x=signf(p.x)*.82
		else:p.z=1.23 if p.z<2.7 else 4.17
	for tree in trees:
		var delta:Vector3=p-tree.position
		delta.y=0
		if delta.length_squared()<.25:p+=delta.normalized()*(.5-delta.length())
	p.y=.09+.295*(1.-pow((p.z-2.7)/1.64,2.)) if absf(p.x)<1.11 and absf(p.z-2.7)<1.55 else 0.
	g.player.position=ORIGIN+p
	if ui.modal.visible or chosen>=0:return
	if g.player.motion_input.length()>.08:terrace_time=0.
	if walk_goal.is_finite() and p.distance_to(walk_goal)<1.16:walk_goal=Vector3.INF
	for i in 3:
		if p.distance_to(GROVES[i])<1.17 and data.grow[i]<=0:
			data.stock[i]+=1
			data.grow[i]=14.
			data.picked+=1
			m.audio.cue("pick")
			g.player.body.action(&"Interact")
			if i<2 and not data.known[3] and data.beds[0].is_empty() and not walk_goal.is_finite():
				if data.stock[1-i]==0:
					walk_goal=GROVES[1-i]
					say(FLOWERS[i]+" +1   ·   Теперь к "+("ирису" if i==0 else "сакуре"),3.6)
				else:say("Откройте «Дом и сад» и скрестите цветы",4.)
			else:say(FLOWERS[i]+" +1 · всего "+str(data.stock[i]))
			m.dirty=true
			save()
		if p.distance_to(POTS[i])<1.18:reap(i)
func tick(dt:float)->void:
	timers(dt)
	playing+=dt
	note_left=maxf(0.,note_left-dt)
	terrace_time=maxf(0.,terrace_time-dt)
	tick_clock-=dt
	if tick_clock<=0:
		tick_clock=.25
		if inside and not rooms.active:refresh_beds()
		if not inside:hub.text="Дом и сад  •" if reward_ready() else "Дом и сад"
	if rooms.active:rooms.tick(dt)
	elif inside:
		handle_input(dt)
		rooms.update_door()
func reward_ready()->bool:
	for i in 3:
		if not data.claimed[i] and progress(i)==TARGETS[i]:return true
	return not data.festival_today and data.stock[festival_plant()]>0
# Point directly at a visible destination. The same pin lies flat and
# points along the path when the destination is beyond the screen.
func point_guide(destination:Vector3)->void:
	var high:=destination+Vector3.UP*1.35
	if g.camera.is_position_in_frustum(high):
		g.guide.position=high
		g.guide.rotation=Vector3(0,g.player.camera_yaw,0)
	else:
		var toward:Vector3=g.player.position.direction_to(destination)
		g.guide.position=g.player.position+toward*1.35+Vector3.UP*.43
		g.guide.rotation=Vector3(-PI*.5,atan2(toward.x,toward.z),0)
func animate(dt:float)->void:
	if not inside:return
	if rooms.active:
		rooms.animate(dt)
		return
	var p:Vector3=g.player.position-ORIGIN
	var focus:Vector3=p+Vector3(0,.65,-.87)
	if terrace_time>0 and not c.profile.calm:focus=HOME+Vector3.UP*1.33
	g.focus=g.focus.lerp(ORIGIN+focus,1.-exp(-5.*dt))
	var zoom:=20. if c.profile.wide_view else 14.8
	if terrace_time>0 and not c.profile.calm:zoom=12.
	if g.has_meta("filming"):
		zoom=g.get_meta("shot_size",zoom)
		if g.has_meta("shot_focus"):g.focus=g.get_meta("shot_focus")
	g.camera.size=lerpf(g.camera.size,zoom,1.-exp(-9.*dt))
	g.position_camera()
	g.guide.visible=walk_goal.is_finite() and not ui.modal.visible and not g.has_meta("filming")
	if g.guide.visible:
		var target:=walk_goal
		if (p.z>3.9 and target.z<1.35) or (p.z<1.4 and target.z>3.9):target=Vector3(0,0,2.7)
		point_guide(ORIGIN+target)
	for i in trees.size():
		var tree:MeshInstance3D=trees[i]
		var local:Vector3=(tree.position-p).rotated(Vector3.UP,-g.player.camera_yaw)
		var block:=absf(local.x)<1.17 and local.z>.22 and local.z<3.42
		var amount:=.37 if block else (.83+.18*sin(i))
		tree.scale=tree.scale.lerp(Vector3.ONE*amount,1.-exp(-10.*dt))
	for i in fish.size():
		var t:=playing*.47+i*1.67
		var pos:=Vector3(1.+i%4*1.71+sin(t)*1.13,.052,2.7+.61*sin(t*1.42))
		if i>3:pos.x*=-1
		fish[i].position=pos
		fish[i].rotation.y=atan2(-.87*cos(t*1.42),1.13*cos(t)*(1. if i<4 else -1.))
	for i in drifts.size():
		var leaves=drifts[i]
		leaves.visible=not c.profile.calm and int(c.profile.get("detail",1))>0
		if leaves.visible:
			leaves.position=trees[i].position+Vector3(.47*sin(playing+i),1.18-fmod(playing*.56+i,3.),.19*cos(playing))
			leaves.rotation.y=playing*.4+i
