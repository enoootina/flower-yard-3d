extends Control
## A small live plan in world coordinates. The expanded version marks any real destination.
var estate
var large:=false
var clock:=0.
var frame:=StyleBoxFlat.new()
var points:Array=[]
var logical:=Rect2()
var map_area:=Rect2()
const MINT:=Color("#94ecad")
const INK:=Color("#22473d")
const CREAM:=Color("#ffefd0")
const ALARM:=Color("#fa675f")
const GOLD:=Color("#ffcf66")

func setup(e,big:bool)->void:
	estate=e
	large=big
	frame.bg_color=Color("#234f46f0")
	frame.border_color=Color("#f5d399")
	frame.set_border_width_all(3)
	frame.set_corner_radius_all(23)
	mouse_filter=Control.MOUSE_FILTER_STOP
	if large:custom_minimum_size=Vector2(0,510)
	else:arrange()
	refresh_points()

func arrange()->void:
	if large or not estate:return
	var pad:Vector2=estate.g.controls.inset
	position=Vector2(28+pad.x,376+pad.y)
	size=Vector2(260,189) if estate.m.campaign.profile.get("ui15",1)==2 else Vector2(222,175)
func _process(dt:float)->void:
	clock-=dt
	if clock>0. or not is_visible_in_tree() or not estate:return
	clock=.21
	refresh_points()
	queue_redraw()

func refresh_points()->void:
	var m=estate.m
	points.clear()
	var w=estate.g.expansion.world
	if w.active:
		logical=w.BOUNDS
		for row in w.map_points():points.append([row.at,str(row.level),GOLD if row.open else Color("#abb9b0"),false,row.level])
		return
	if estate.inside:
		logical=Rect2(-8.6,-8.6,17.2,17.2)
		points.append([Vector3(0,0,-3.85),"Дом",GOLD,false])
		for i in 3:
			var ready:bool=estate.data.grow[i]<=0.
			points.append([estate.GROVES[i],estate.FLOWERS[i],Color("#ffb8d2") if ready else Color("#81aa7a"),false])
			if i>=estate.capacity():continue
			var row:Dictionary=estate.data.beds[i]
			var pick:bool=not row.is_empty() and row.left<=0
			points.append([estate.POTS[i],"Грядка "+str(i+1),GOLD if pick else MINT,pick])
	else:
		logical=Rect2(-13.1,-15.99,m.campaign.EAST[m.campaign.sector]+13.7,39.05)
		points.append([m.DOCK,"Склад",GOLD,false])
		points.append([m.TREASURY,"Казна",Color("#ffe892"),false])
		if m.freight_open():
			points.append([m.loading_point(),"Рейс",Color("#9deaff"),m.freight_clock<16 and m.truck_pause<=0 and m.loaded!=m.freight_goal])
		for i in 8:
			var s:Dictionary=m.shops[i]
			if not s.open:continue
			var waiting:=0
			for lane in s.lanes:
				if not lane.is_empty():waiting=maxi(waiting,lane[0].order)
			points.append([m.desk(i),m.TYPES[i],CREAM,waiting>s.stock or (waiting>0 and not m.service(i))])
		for id in ["mill","jam","hive","kettle","perfume"]:
			if m.workshop_built(id):points.append([m.workshop_location(id),{"mill":"Стол","jam":"Кухня","hive":"Ульи","kettle":"Мёд","perfume":"Ароматы"}[id],Color("#9ce6ff"),false])
		for b in m.game.bushes:
			if b.visible and b.infested:points.append([b.position,"Вредители",ALARM,true])
		for staff in m.workers:
			if staff.rest!="":points.append([staff.position,"Отдых",Color("#d4aff9"),true])
		if m.pads.has("gate"):points.append([m.pads.gate.position,"Ворота",GOLD,false])

func project(p:Vector3)->Vector2:
	return map_area.position+map_area.size*((Vector2(p.x,p.z)-logical.position)/logical.size).clamp(Vector2.ZERO,Vector2.ONE)
func _draw()->void:
	if not estate or logical.size.x<=0:return
	draw_style_box(frame,Rect2(Vector2.ZERO,size))
	var edge:=29. if large else 16.
	map_area=Rect2(edge,edge,size.x-2.*edge,size.y-2.*edge-(38. if large else 23.))
	var mine:Vector3=estate.g.player.position
	var dest:Vector3
	var w=estate.g.expansion.world
	if w.active:
		mine=w.local()
		dest=w.entrances.get(w.target,Vector3.INF)
		draw_line(project(Vector3(-25,0,0)),project(Vector3(25,0,0)),Color("#639385"),20 if large else 8)
		for p in points:draw_line(project(p[0]),project(Vector3(p[0].x,0,0)),Color("#639385"),14 if large else 6)
	elif estate.inside:
		mine-=estate.ORIGIN
		dest=estate.walk_goal
		draw_line(project(Vector3(-8,0,2.7)),project(Vector3(8,0,2.7)),Color("#63bbca"),36 if large else 9)
		draw_line(project(Vector3(0,0,-4)),project(Vector3(0,0,6)),Color("#b8784e"),19 if large else 7)
	else:
		dest=estate.c.focus
		draw_line(project(Vector3(-12,0,4)),project(Vector3(27,0,4)),Color("#598474"),30 if large else 11)
		for bush in estate.g.bushes:
			if bush.visible:draw_circle(project(bush.position),7. if large else 2.85,MINT if bush.age>=bush.REGROW else Color("#538663"))
	var alerts:=0
	for p in points:
		var at:=project(p[0])
		var col:Color=ALARM if p[3] else p[2]
		if p[3]:alerts+=1
		var r:=(23. if w.active else 12.5) if large else (7.2 if p[3] else 4.65)
		draw_circle(at,r+1.6,INK)
		draw_circle(at,r,col)
		if large:
			draw_string(ThemeDB.fallback_font,at+Vector2(-20,7),"!" if p[3] else str(p[1]).left(2 if w.active else 1),HORIZONTAL_ALIGNMENT_CENTER,40,20,INK)
	if dest.is_finite():draw_arc(project(dest),17 if large else 8.5,0,TAU,24,GOLD,4,true)
	var here:=project(mine)
	draw_circle(here,15 if large else 8.3,Color.WHITE)
	draw_circle(here,10 if large else 5.5,Color("#3195fc"))
	var text:="Нажмите на метку для маршрута" if large else ("Карта  ·  ! "+str(alerts) if alerts>0 else "Карта")
	draw_string(ThemeDB.fallback_font,Vector2(0,size.y-13),text,HORIZONTAL_ALIGNMENT_CENTER,size.x,25,CREAM if not alerts else GOLD)
func _gui_input(e:InputEvent)->void:
	if not (e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT):return
	accept_event()
	if e.pressed or not Rect2(Vector2.ZERO,size).has_point(e.position):return
	if not large:
		estate.ui.show_page("Карта района" if estate.g.expansion.world.active else ("Карта сада" if estate.inside else "Карта двора"))
		return
	var close:=48.
	var dest:=Vector3.INF
	for p in points:
		var d:=project(p[0]).distance_to(e.position)
		if d<close:
			close=d
			dest=p[0]
	if dest.is_finite():
		if estate.g.expansion.world.active:
			for rec in points:
				if rec[0]==dest:estate.g.expansion.world.aim(rec[4]);return
		else:estate.goal(dest)
