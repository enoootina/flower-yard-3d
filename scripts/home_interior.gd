extends Node3D
## A shared suite. Inventory, unlocked finishes and awards are separate from
## outdoor decorations. Exiting any room first restores the garden position.
const Art=preload("res://scripts/tea_room_art.gd")
const Folio=preload("res://scripts/folio.gd")
const ADDRESS:=Vector3(232.,0.,128.)
const ROOMS:=["Чайная","Веранда","Цветочная галерея","Спальня","Мастерская"]
const ITEMS:=["Чайный столик","Подушка для сидения","Бонсай","Шёлковый фонарь","Кровать с покрывалом","Комод для семян","Диван с подушками","Ваза с цветами","Стол для икебаны","Книжный шкаф"]
const COST:=[60,15,45,38,95,85,90,25,100,75]
const SIZE:=[Vector2(1.58,1.05),Vector2(.94,.94),Vector2(1.15,.85),Vector2(.76,.76),Vector2(1.61,2.1),Vector2(1.36,.81),Vector2(1.91,.99),Vector2(1.25,1.22),Vector2(1.71,1.),Vector2(1.38,.67)]
const SURFACE:=[["Рисовая бумага","Цветение сливы","Волны","Бамбук"],["Дуб","Татами","Тёмный орех","Нефритовая плитка"]]
const RATE:=[[0,35,55,80],[0,38,65,90]]
const PETS:=["Кошка Моти","Пёс Тофу"]
const PET_PRICE:=[80,100]
const TROPHIES:=["Цветочный дворик","Тропический остров","Зимняя оранжерея","Золотая заря","Первая награда"]
const MAX_ITEMS:=14
const HALL:=Vector3(0,0,1.14)
const FIRST_SPOTS:=[Vector3(-2,0,-1.7),Vector3(2,0,-1.7),Vector3(-2,0,1.88),Vector3(2,0,1.88)]
const START:=[[0,2,1,3],[2,1,7,1],[9,5,7,2],[4,3,1,5],[8,9,7,3]]
var e
var state:Dictionary
var active:=false
var current:=0
var vestibule:=Vector3.ZERO
var doorway:Button
var pieces:=Node3D.new()
var animal_root:=Node3D.new()
var inventory_colliders:=Node3D.new()
var elapsed:=0.
var cuddle:=0.
var patter:=[0.,0.]
var animals:=[null,null]

func setup(estate)->void:
	e=estate
	state=e.data.get("interior",{})
	e.data["interior"]=state
	state.merge({"rooms":[],"stock":[],"surfaces":[[0],[0]],"pets":[false,false],"awards":[],"visits":0})
	while state.rooms.size()<ROOMS.size():
		var id:int=state.rooms.size()
		var items:=[]
		for k in 4:
			items.append({"id":START[id][k],"at":Vector3(-2.25,0,-1.7) if id==3 and k==0 else FIRST_SPOTS[k],"turn":0})
		state.rooms.append({"items":items,"wall":[0,3,1,2,0][id],"floor":[0,1,0,2,0][id]})
	e.add_child(self)
	position=ADDRESS
	rotation.y=deg_to_rad(e.g.YAW-9.)
	add_child(pieces)
	add_child(animal_root)
	add_child(inventory_colliders)
	hide()
	doorway=e.ui.button(e.actions,"Войти в дом",shortcut)
	doorway.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	doorway.add_theme_font_size_override("font_size",28)
	doorway.focus_mode=Control.FOCUS_NONE
	doorway.hide()
	e.actions.move_child(doorway,1)

func shortcut()->void:
	if active:e.ui.show_page("Комнаты")
	else:enter()

func near_door()->bool:
	return e.inside and not active and (e.g.player.position-e.ORIGIN).distance_to(Vector3(0,0,-3.86))<1.6

func update_door()->void:
	var reveal:bool=(active or near_door()) and e.chosen<0
	if doorway.visible!=reveal:e.refresh_bar()

func title()->String:
	if e.chosen>=0:return "Выберите свободное место на полу"
	if e.note_left>0:return e.notice
	return "%s   ·   Дом %d/5   ·   %d монет"%[ROOMS[current],e.data.home,e.m.money]

func enter()->void:
	if active or e.chosen>=0 or ("voyage" in e.g and e.g.voyage.active):return
	if not e.inside:e.enter()
	if not e.inside:return
	vestibule=e.g.player.position
	active=true
	e.terrace_time=0.
	e.walk_goal=Vector3.INF
	e.g.guide.hide()
	e.garden.hide()
	state.visits+=1
	if get_child_count()==3:
		Art.instance(self,Art.part("pool"))
		for i in 12:
			var side:float=-1. if i%2 else 1.
			var pos:=Vector3(side*(2.25+3.46*absf(sin(i*1.72))),-1.42,(-8.68 if i<6 else 10.1)+sin(i*1.77))
			var tree:=Art.instance(self,Art.asset("cherry",i%3),pos)
			tree.rotation.y=i*2.39
			tree.scale=Vector3.ONE*(.65+.14*sin(i*.27))
	show()
	open_room(0)
	if state.visits==1:e.say("Потяните за экран, чтобы пройти по дому",3.1)
	e.save()

func leave()->void:
	if not active:return
	e.cancel_edit()
	e.ui.close()
	e.g.controls.release()
	active=false
	hide()
	clear_children(inventory_colliders)
	e.garden.show()
	e.g.player.position=vestibule
	e.g.player.velocity=Vector3.ZERO
	e.g.player.motion_input=Vector2.ZERO
	e.g.focus=vestibule+Vector3(0,.65,-.87)
	e.g.camera.size=20. if e.c.profile.wide_view else 14.8
	e.g.position_camera()
	e.note_left=0.
	e.refresh_beds()
	e.rebuild_props()
	e.refresh_bar()
	e.ui.refresh()
	e.save()

func clear_children(group:Node3D)->void:
	for child in group.get_children():
		group.remove_child(child)
		child.queue_free()

func open_room(index:int)->void:
	if not active or index<0 or index>=mini(e.data.home,ROOMS.size()):return
	e.cancel_edit()
	current=index
	e.ui.close()
	e.g.controls.release()
	e.g.player.position=to_global(HALL)
	e.g.player.velocity=Vector3.ZERO
	e.g.player.motion_input=Vector2.ZERO
	# Face the open side of the house on arrival.
	e.g.player.look.rotation.y=rotation.y
	e.note_left=0.
	cuddle=0.
	update_shell()
	e.rebuild_props()
	e.refresh_bar()
	e.ui.refresh()
	spawn_pets()
	animate(0.)

func update_shell()->void:
	clear_children(pieces)
	var room:Dictionary=state.rooms[current]
	Art.instance(pieces,Art.part("interior",room.wall))
	Art.instance(pieces,Art.part("floor",room.floor))
	Art.instance(pieces,Art.part("shelf"))
	for side in [-1,1]:
		var lantern:=Folio.place(pieces,19,6,.52,Vector3(side*3.47,2.47,-3.03))
		lantern.position.y-=lantern.get_aabb().size.y
	for i in state.awards.size():
		var id:int=state.awards[i]
		Art.instance(pieces,Art.part("award",id),Vector3((i-1)*.73,1.369,-3.13))
	# A carved miniature of the current room sits between two plants.
	# Move it to the left windowsill once the display is used by trophies.
	if state.awards.is_empty():
		Folio.place(pieces,19,current,1.16,Vector3(0,1.369,-3.13))
		for side in [-1,1]:
			var plant:=Art.instance(pieces,Art.asset("plant",side+1),Vector3(side*.939,1.369,-3.13))
			plant.scale=Vector3.ONE*.33
	else:
		Folio.place(pieces,19,current,.79,Vector3(-2.54,.80,-3.23))

func items()->Array:return state.rooms[current].items

func bounds(id:int,at:Vector3,turn:int)->Rect2:
	var size:Vector2=SIZE[id]
	if turn%2:size=Vector2(size.y,size.x)
	return Rect2(Vector2(at.x,at.z)-size*.5,size)

func allowed(at:Vector3,turn:int)->bool:
	if not at.is_finite() or e.chosen<0 or e.chosen>=ITEMS.size():return false
	var box:=bounds(e.chosen,at,turn)
	if not Rect2(-3.59,-3.17,7.18,6.58).encloses(box):return false
	# Keep a path through the front door and an aisle in every direction.
	if box.intersects(Rect2(-.62,-3.7,1.24,7.4)) or box.intersects(Rect2(-3.8,-.52,7.6,1.04)):return false
	if box.intersects(Rect2(-1.38,-3.6,2.76,.94)):return false
	var player:=to_local(e.g.player.position)
	if box.grow(.4).has_point(Vector2(player.x,player.z)):return false
	for i in items().size():
		if i==e.edit:continue
		var row:Dictionary=items()[i]
		if box.grow(.074).intersects(bounds(row.id,row.at,row.turn)):return false
	return true

func opening()->Vector3:
	# Find the nearest free quarter tile to the centre, or show an invalid
	# preview if the player needs to move or first put another piece away.
	for dx in [1.25,1.5,1.75,2.,2.25,2.5,2.75,3.]:
		for dz in [1.25,1.5,1.75,2.,2.25,2.5,2.75,3.]:
			for side in [Vector3(-1,0,1),Vector3(1,0,1),Vector3(-1,0,-1),Vector3(1,0,-1)]:
				var pos:=Vector3(dx*side.x,0,dz*side.z)
				if allowed(pos,e.turn):return pos
	return Vector3(1.75,0,1.5)

func obstacles()->void:
	clear_children(inventory_colliders)
	var surface:=StaticBody3D.new()
	inventory_colliders.add_child(surface)
	solid(surface,Rect2(-1.25,-3.58,2.50,.83))
	for row in items():solid(surface,bounds(row.id,row.at,row.turn))

func solid(body:StaticBody3D,area:Rect2)->void:
	var hit:=CollisionShape3D.new()
	var box:=BoxShape3D.new()
	box.size=Vector3(area.size.x,1.48,area.size.y)
	hit.shape=box
	hit.position=Vector3(area.get_center().x,.74,area.get_center().y)
	body.add_child(hit)

func animate(_dt:float)->void:
	var screen:Vector2=e.g.get_viewport().get_visible_rect().size
	var target:=to_global(Vector3(0,.65,-.32))
	var zoom:float=maxf(11.45,9.52*screen.y/maxf(1.,screen.x))
	if e.c.profile.wide_view and e.chosen<0:zoom*=1.17
	if e.g.has_meta("filming"):
		zoom=e.g.get_meta("shot_size",zoom)
		target=e.g.get_meta("shot_focus",target)
	e.g.focus=target
	e.g.camera.size=zoom
	e.g.position_camera()

func tick(dt:float)->void:
	var at:=to_local(e.g.player.position)
	at.x=clampf(at.x,-3.33,3.33)
	at.z=clampf(at.z,-3.03,3.21)
	at.y=0.
	e.g.player.position=to_global(at)
	# Keep upgrade speed boosts for the fields. Indoors, a short step should
	# not carry the player across a room or through a table.
	e.g.player.motion_input*=minf(1.,3.45/e.g.player.recalculate_player_speed())
	if not e.c.profile.calm:
		elapsed+=dt
		for i in 2:
			if animals[i]:pet_motion(i,dt)
	cuddle=maxf(0.,cuddle-dt)

func spawn_pets()->void:
	clear_children(animal_root)
	for n in 2:
		animals[n]=null
		if not state.pets[n]:continue
		var pet:=Art.instance(animal_root,Art.part("pet",n),Vector3(0,0,-1.5 if n==0 else .5))
		animals[n]=pet
		Art.instance(pet,Art.part("tail",n),Vector3(0,.31,-.302))
		for k in 4:Art.instance(pet,Art.part("leg",n),Vector3(.138*(-1 if k%2 else 1),.213,(.177 if k<2 else -.177)))
		Art.instance(pet,Art.part("heart"),Vector3.UP*1.17).hide()
		pet_motion(n,0.)

func pet_motion(n:int,dt:float)->void:
	var animal:MeshInstance3D=animals[n]
	var phase:=elapsed*.86+n*PI
	var target:=Vector3(2.81*sin(phase),0,0)
	if n==0:target=Vector3(0,0,2.04*sin(phase)-.19)
	var owner:=to_local(e.g.player.position)
	var close:bool=(animal.position-owner).length()<1.25
	if cuddle>0:
		var goal:=Vector3(clampf(owner.x,-2.61,2.61),0,0) if n==1 else Vector3(0,0,clampf(owner.z,-1.92,1.98))
		if goal.length()<.75:goal+=Vector3.RIGHT if n==1 else Vector3.FORWARD
		target=goal
	if (target-owner).length()<.58:target=animal.position
	if animals[1-n] and n==1 and target.distance_to(animals[0].position)<.66:target=Vector3.RIGHT*signf(animal.position.x+0.001)*.89
	var movement:=target-animal.position
	var travel:=minf(dt*1.72,movement.length())
	if travel>0.:animal.position+=movement.normalized()*travel
	var facing:Vector3=owner-animal.position if cuddle>0. or (close and travel<.01) else movement
	if facing.length_squared()>.002:animal.rotation.y=lerp_angle(animal.rotation.y,atan2(facing.x,facing.z),1.-exp(-9.*dt))
	patter[n]+=travel*13.
	animal.position.y=.019*absf(sin(patter[n]))
	animal.get_child(0).rotation.z=.62*sin(elapsed*(12. if close or cuddle>0. else 6.))
	for k in 4:animal.get_child(k+1).rotation.x=.64*sin(patter[n]+(PI if k in [0,3] else 0.))*minf(1.,travel/maxf(.001,dt))
	var happy:MeshInstance3D=animal.get_child(5)
	happy.visible=cuddle>0. and not e.c.profile.calm
	happy.position.y=1.18+.067*cos(elapsed*5.)
	happy.rotation.y=-animal.rotation.y

func adopt(id:int)->void:
	if not active or id<0 or id>1 or state.pets[id] or e.m.money<PET_PRICE[id]:return
	e.m.change_money(-PET_PRICE[id])
	state.pets[id]=true
	spawn_pets()
	e.save()
	if e.ui.modal.visible:
		e.m.audio.cue("pick")
		e.ui.rebuild()
	else:pet()

func pet()->void:
	if not active or not state.pets.has(true):return
	e.ui.close()
	e.g.player.body.action(&"Interact")
	e.m.audio.cue("pick")
	cuddle=3.45
	e.say("Моти и Тофу рады вам!" if state.pets.count(true)==2 else PETS[state.pets.find(true)]+" радуется встрече!")

func finish_owned(kind:int,id:int)->bool:
	return id in state.surfaces[kind] or id==[ [0,3,1,2,0],[0,1,0,2,0] ][kind][current]

func apply_finish(kind:int,id:int)->void:
	if not active or kind<0 or kind>1 or id<0 or id>=SURFACE[kind].size():return
	var room:Dictionary=state.rooms[current]
	var key:String=["wall","floor"][kind]
	if room[key]==id:return
	if not finish_owned(kind,id):
		if e.m.money<RATE[kind][id]:return
		e.m.change_money(-RATE[kind][id])
		state.surfaces[kind].append(id)
	room[key]=id
	update_shell()
	e.m.audio.cue("craft")
	e.save()
	if e.ui.modal.visible:e.ui.rebuild()
	e.say(SURFACE[kind][id]+" · "+ROOMS[current])

func earned(id:int)->bool:
	match id:
		0,1,2:return e.c.profile.mastered[id]
		3:return e.data.known[6]
		4:return e.c.profile.ranks.any(func(rank):return rank>0)
	return false

func toggle_award(id:int)->void:
	if not active or not earned(id):return
	if id in state.awards:state.awards.erase(id)
	elif state.awards.size()<3:state.awards.append(id)
	else:return
	update_shell()
	e.save()
	e.ui.rebuild()

const ROOMS_BAR:={"Комнаты":"Комнаты","Мебель":"Мебель","Стены и пол":"Отделка","Питомцы":"Питомцы","Витрина наград":"Награды"}
func room_bar(ui)->void:
	var bar:=HBoxContainer.new()
	bar.add_theme_constant_override("separation",8)
	ui.body.add_child(bar)
	var selected:String="Мебель" if ui.page=="Расстановка" else ui.page
	for key in ROOMS_BAR:
		var b:Button=ui.button(bar,ROOMS_BAR[key],ui.show_page.bind(key,true))
		b.set_meta("room_tab",key)
		b.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		b.custom_minimum_size.y=90
		b.focus_mode=Control.FOCUS_NONE
		var on:bool=key==selected
		ui.Paper.skin(b,ui.Paper.LEAF if on else ui.Paper.PALE,ui.Paper.PINE if on else ui.Paper.LINE,ui.Paper.PALE if on else ui.Paper.INK,19,4,6)
		ui.Paper.weight(b,26,on)

func menu(ui)->void:
	var opt=e.pages
	var current_room:Dictionary=state.rooms[current]
	if ui.page in ROOMS_BAR or ui.page=="Расстановка":room_bar(ui)
	match ui.page:
		"Мой дом","Усадьба":
			ui.tip17(ROOMS[current]+"   ·   Дом %d/5"%e.data.home,"Обставьте комнату на свой вкус. Чтобы цветы росли быстрее, улучшите дом в саду.","home")
			opt.option(ui,"Комнаты   ·   Открыто %d из 5"%e.data.home,ui.show_page.bind("Комнаты"))
			opt.option(ui,"Мебель   ·   Добавить в комнату",ui.show_page.bind("Мебель"))
			if not items().is_empty():opt.option(ui,"Переставить или убрать мебель",ui.show_page.bind("Расстановка"))
			for key in ["Стены и пол","Питомцы","Витрина наград"]:opt.option(ui,key,ui.show_page.bind(key))
			if state.pets.has(true):opt.option(ui,"Позвать питомцев",pet)
			opt.option(ui,"Выйти в сад",leave)
			return
		"Комнаты":
			if e.data.home<5:
				ui.tip17("Открыто комнат   ·   %d/5"%e.data.home,"Следующая комната — «%s». Улучшайте дом в саду, чтобы открывать комнаты и быстрее выращивать цветы."%ROOMS[e.data.home],"home")
				ui.primary17("К улучшению в саду   ·   %d монет"%e.HOME_COST[e.data.home-1],opt.in_garden.bind("Дом и одежда"))
			else:ui.info("Все комнаты открыты")
			for i in ROOMS.size():
				var suffix:="" if e.data.home>i else "  ·  дом "+str(i+1)+"/5"
				opt.option(ui,("✓  " if current==i else "")+ROOMS[i]+suffix,open_room.bind(i),i<e.data.home and i!=current)
		"Мебель":
			ui.tip17(ROOMS[current]+"   ·   Предметы %d/%d"%[items().size(),MAX_ITEMS],"Выберите мебель и коснитесь пола. Монеты спишутся при установке. Оставьте проход в центре.","home")
			if not items().is_empty():opt.option(ui,"Переставить или убрать в запас",ui.show_page.bind("Расстановка",true))
			for i in ITEMS.size():
				var free:int=state.stock.count(i)
				var caption:String=ITEMS[i]+("  ·  в запасе "+str(free) if free else "  ·  "+str(COST[i])+" монет")
				opt.option(ui,caption,e.begin_place.bind(i),items().size()<MAX_ITEMS and (free>0 or e.m.money>=COST[i]))
		"Расстановка":
			ui.tip17(ROOMS[current]+"   ·   Перестановка бесплатна","Уберите предмет в запас, чтобы использовать его в другой комнате.","box")
			opt.option(ui,"Выбрать новую мебель",ui.show_page.bind("Мебель",true))
			for i in items().size():
				var item:Dictionary=items()[i]
				var caption:=str(ITEMS[item.id])+" №"+str(i+1)
				var row:=HBoxContainer.new()
				row.add_theme_constant_override("separation",10)
				ui.body.add_child(row)
				var place:Button=ui.button(row,"Перенести   ·   "+caption,e.begin_place.bind(item.id,i))
				place.size_flags_horizontal=Control.SIZE_EXPAND_FILL
				ui.Paper.skin(place,ui.Paper.PALE,ui.Paper.LINE,ui.Paper.INK)
				var storage:Button=ui.button(row,"В запас",e.store_item.bind(i))
				storage.custom_minimum_size.x=197
				ui.Paper.skin(storage,Color("#e1efd9"),Color("#acd2a8"),ui.Paper.INK)
		"Стены и пол":
			ui.tip17(ROOMS[current]+"   ·   Отделка","Купите покрытие один раз и используйте его в любой комнате. Отделка изменится только здесь.","home")
			for kind in 2:
				ui.info(["Обои","Пол"][kind],30)
				for i in SURFACE[kind].size():
					var used:bool=current_room[["wall","floor"][kind]]==i
					var fee:int=0 if finish_owned(kind,i) else RATE[kind][i]
					var suffix:="  ·  "+str(fee)+" монет" if fee else ("" if used else "   ·   Применить бесплатно")
					opt.option(ui,("✓  " if used else "")+SURFACE[kind][i]+suffix,apply_finish.bind(kind,i),not used and e.m.money>=fee)
		"Питомцы":
			ui.tip17("Домашние любимцы","Кошка и пёс будут встречать вас дома и переходить за вами в другие комнаты.","home")
			for i in 2:
				var owned:bool=state.pets[i]
				opt.option(ui,PETS[i]+("  ·  дома" if owned else "  ·  "+str(PET_PRICE[i])+" монет"),adopt.bind(i),not owned and e.m.money>=PET_PRICE[i])
			if state.pets.has(true):opt.option(ui,"Позвать питомцев",pet)
		"Витрина наград":
			ui.tip17("Витрина   ·   %d/3"%state.awards.size(),"Пройдите регион, вырастите «Золотую зарю» или получите первую награду за достижение.","cup")
			for i in TROPHIES.size():
				var on_shelf:bool=i in state.awards
				var caption:String=("Снять  ·  " if on_shelf else ("Поставить  ·  " if earned(i) else "Закрыто  ·  "))+TROPHIES[i]
				opt.option(ui,caption,toggle_award.bind(i),earned(i) and (on_shelf or state.awards.size()<3))
	if ui.trail.is_empty() or ui.trail.back().name not in ["Мой дом","Усадьба"]:
		opt.option(ui,"Обстановка дома",ui.show_page.bind("Мой дом",true))
