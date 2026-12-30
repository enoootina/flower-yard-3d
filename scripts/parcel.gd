extends Node3D
## Footprints, approach lanes and arrival squares are protected even for
## carried objects. Preview is disposable and never changes the save.
const A=preload("res://scripts/riverside.gd")
const NAMES:=["Дорожка","Штакетник","Дерево","Клумба","Убрать"]
const COST:=[1,4,12,6,0]
var v
var active:=false
var key:=""
var index:=-1
var first_site:=""
var turn:=0
var cursor:=Vector3.ZERO
var centre:=Vector3.ZERO
var zoom:=56.
var valid:=false
var hint:=""
var marker:MeshInstance3D
var cursor_shape:=Vector2.ONE
var rotate:Button
var last_action:=""
var overlay:=Node3D.new()
func setup(valley)->void:
	v=valley
	v.map.add_child(self)
	add_child(overlay)
	rotate=v.ui.button(v.e.actions,"Поворот",spin)
	v.e.actions.move_child(rotate,2)
	rotate.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	rotate.hide()
	rotate.add_theme_font_size_override("font_size",25)
func tiles()->Array:
	var list:Dictionary=v.data.objects
	if not list.has(v.zone):list[v.zone]=[]
	return list[v.zone]
func populate()->void:
	for child in overlay.get_children():
		overlay.remove_child(child)
		child.queue_free()
	for tile in tiles():
		var a:=A.new()
		a.feature(tile.kind)
		var m:=A.instance(overlay,a.finish(),tile.at)
		m.rotation.y=tile.angle*PI*.5
func menu()->void:
	v.ui.info("Планировка   ·   "+v.ZONES[v.zone],29)
	v.ui.info("Коснитесь земли и подтвердите место. Дома переносятся бесплатно. Перед входом и между постройками нужен свободный проход.",24)
	if first_site!="" and not v.subjects.has(first_site):first_site=""
	if first_site!="":
		v.option("Отменить обмен   ·   "+v.subjects[first_site].title,swap.bind(""))
		for id in v.subjects:
			if id!=first_site:v.option("Поменять с   ·   "+v.subjects[id].title,swap.bind(id))
		return
	for id in v.subjects:
		v.option("Перенести   ·   "+v.subjects[id].title,begin.bind(id,-1))
	v.ui.info("Обмен местами",27)
	for id in v.subjects:v.option("Обменять   ·   "+v.subjects[id].title,swap.bind(id))
	v.ui.info("Оформление    %d/52"%tiles().size(),28)
	for i in 5:v.option(NAMES[i]+("  ·  "+str(COST[i])+" монет" if i!=4 else "  ·  вернуть в кошелёк"),begin.bind("",i),i==4 or v.m.money>=COST[i])
	v.option("Долина",v.ui.show_page.bind("Долина"))
func swap(id:String)->void:
	if id=="" or first_site=="" or not v.subjects.has(first_site):
		first_site=id
		v.ui.rebuild()
		return
	if v.subjects.has(id) and first_site!=id:
		var a:Vector3=v.subjects[first_site].at
		var b:Vector3=v.subjects[id].at
		v.data.placements[id]=a
		v.data.placements[first_site]=b
		v.ui.close()
		v.refresh_area()
		v.aim(b+Vector3.BACK*(v.subjects[id].size.y*.5+.7))
		v.e.say("Здания поменялись местами")
		v.e.save()
	first_site=""
func begin(id:String,kind:int)->void:
	if v.zone<0:return
	v.ui.close()
	v.g.controls.release()
	v.g.book.reset_view()
	v.target=Vector3.INF
	active=true
	key=id
	index=kind
	turn=0
	centre=Vector3.ZERO
	last_action=""
	cursor=v.subjects[key].at if key!="" else Vector3(3,0,9)
	cursor_shape=v.subjects[key].size if key!="" else Vector2.ONE
	v.e.refresh_bar()
	frame()
	preview()
func frame()->void:
	if not active:return
	var size:Vector2=get_viewport().get_visible_rect().size
	zoom=maxf(43.,(48. if v.zone==0 else 41.)*size.y/size.x)
	rotate.visible=index==1
	v.g.focus=v.ORIGIN+centre
	v.g.camera.size=zoom
	v.g.position_camera()
func stop()->void:
	if not active:return
	active=false
	rotate.hide()
	if is_instance_valid(marker):marker.queue_free()
	v.g.controls.release()
	v.e.refresh_bar()
	v.update_ui()
func spin()->void:
	if active and index==1:
		turn=1-turn
		preview()
func pointer(ev:InputEvent)->bool:
	if not active:return false
	if ev is InputEventKey and ev.pressed and ev.keycode==KEY_ESCAPE:stop()
	if (ev is InputEventScreenTouch and ev.pressed) or ev is InputEventScreenDrag or (ev is InputEventMouseButton and ev.pressed) or (ev is InputEventMouseMotion and ev.button_mask&MOUSE_BUTTON_MASK_LEFT):
		var pos:Vector2=ev.position
		if v.e.actions.get_global_rect().has_point(pos):return true
		var cam:Camera3D=v.g.camera
		var hit=Plane(Vector3.UP,0.).intersects_ray(cam.project_ray_origin(pos),cam.project_ray_normal(pos))
		if hit!=null:
			var p:Vector3=hit-v.ORIGIN
			var snapped:=Vector3(roundf(p.x),0,roundf(p.z))
			if cursor!=snapped:
				cursor=snapped
				preview()
	return true
func existing(p:Vector3)->int:
	var entries:=tiles()
	for i in entries.size():
		if entries[i].at.distance_squared_to(p)<.33:return i
	return -1
func footprint(at:Vector3,area:Vector2)->Rect2:
	return Rect2(Vector2(at.x,at.z)-area*.5,area)
func test_place()->String:
	if index==4:return "" if existing(cursor)>=0 else "Коснитесь дорожки, дерева, ограды или клумбы"
	var bounds:=footprint(cursor,cursor_shape)
	var limit:=Rect2(-18.52,-13.52,37.04,27.04) if v.zone==0 else Rect2(-15.52,-11.52,31.04,23.04)
	if not limit.encloses(bounds):return "Выберите место внутри участка"
	if key=="" and tiles().size()>=52:return "Сначала уберите один предмет"
	if index>=0 and v.m.money<COST[index]:return "Мало монет"
	if bounds.intersects(Rect2(-1.6,6.,3.2,5.6)):return "Оставьте свободным вход в район"
	if v.zone==0:
		if bounds.intersects(Rect2(-8.99,-14.,4.89,28.)):return "Оставьте свободным берег"
		if bounds.intersects(Rect2(2.84,-2.96,4.87,3.21)):return "Здесь площадь кафе"
		if index!=0:
			for z in A.CROSS:
				if bounds.intersects(Rect2(-19,z-1.,38.,2.)):return "Здесь дорога к мосту"
			if bounds.intersects(Rect2(.35,-4.4,1.42,16.3)):return "Здесь главная улица"
			for at in v.village.berries:
				if bounds.grow(.58).has_point(Vector2(at.position.x,at.position.z)):return "Здесь растут ягоды"
	if index!=0 and bounds.grow(.5).has_point(Vector2(v.local().x,v.local().z)):return "Герой стоит на этом месте"
	for id in v.subjects:
		if id==key:continue
		var obj:Dictionary=v.subjects[id]
		var rect:=footprint(obj.at,obj.size)
		if bounds.intersects(rect.grow(1.34 if key!="" else (.0 if index==0 else .44))):return "Слишком близко к постройке"
		if index!=0 and bounds.intersects(Rect2(rect.position.x,rect.end.y,rect.size.x,1.58)):return "Оставьте проход перед входом"
		if key!="" and rect.intersects(Rect2(bounds.position.x,bounds.end.y,bounds.size.x,1.58)):return "Вход будет закрыт"
	for tile in tiles():
		if bounds.intersects(footprint(tile.at,Vector2.ONE).grow(.19 if key!="" else -.04)):return "Здесь уже стоит предмет"
	if key!="":
		if bounds.end.y>(11.25 if v.zone==0 else 9.15):return "Оставьте место у входа"
		if bounds.position.x<limit.position.x+1.12 or bounds.end.x>limit.end.x-1.12 or bounds.position.y<limit.position.y+1.04:return "Оставьте проход вдоль границы"
		if v.zone==0 and bounds.end.x> -9.52 and bounds.position.x< -3.67:return "Слишком близко к воде"
		if v.zone>0 and bounds.intersects(Rect2(-15.6,-2.24,31.2,1.40)):return "Оставьте центральный проезд"
	return ""
func message()->String:
	if not valid:return "Занято"
	return "Перенести" if key!="" else ("Убрать" if index==4 else "Поставить")
func preview()->void:
	if is_instance_valid(marker):marker.queue_free()
	var error:=test_place()
	valid=error==""
	var a:=A.new()
	var ink:=Color("#7affb8") if valid else Color("#ff655c")
	var w:=cursor_shape.x
	var z:=cursor_shape.y
	for side in [-1,1]:
		a.shape("box",Vector3(w*.5*side,.23,0),Vector3(.139,.21,z+.12),ink)
		a.shape("box",Vector3(0,.23,z*.5*side),Vector3(w,.21,.139),ink)
		a.shape("post",Vector3(w*.5*side,.77,z*.5),Vector3(.13,1.4,.13),ink)
	if key!="":
		a.soft(Vector3(0,.13,0),w,.16,z,.1,ink)
		a.soft(Vector3(0,.26,z*.5),1.23,.14,.53,.04,A.DAWN)
	elif index<4:a.feature(index)
	marker=A.instance(self,a.finish(),cursor)
	if index==1:marker.rotation.y=turn*PI*.5
	hint=error if not valid else ((v.subjects[key].title if key!="" else NAMES[index])+"   ·   Выберите место")
	if last_action!="":hint=last_action
	last_action=""
	v.update_ui()
func commit()->void:
	if not active or test_place()!="":return
	if key!="":
		v.data.placements[key]=cursor
		stop()
		v.refresh_area()
		v.e.say("Здание перенесено")
	elif index==4:
		var id:=existing(cursor)
		if id<0:return
		v.m.change_money(COST[tiles()[id].kind])
		tiles().remove_at(id)
		populate()
		last_action="Предмет убран, монеты возвращены"
		preview()
	else:
		v.m.change_money(-COST[index])
		tiles().append({"kind":index,"at":cursor,"angle":turn})
		populate()
		last_action="Готово   ·   Коснитесь следующего места"
		preview()
	v.m.audio.cue("wrap")
	v.e.save()
