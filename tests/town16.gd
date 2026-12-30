extends SceneTree
# Exercise real saves, staff actions, paying customer queues and tile changes.
var path:="user://town16-%d-%d.cfg"%[OS.get_process_id(),Time.get_ticks_usec()]
var bad:=0
var checks:=0
var g
var m
var c
var ui
var town

func _initialize()->void:call_deferred("run")
func check(ok:bool,what:String)->void:
	checks+=1
	if not ok:
		bad+=1
		push_error(what)

func spawn()->void:
	g=load("res://scenes/garden.tscn").instantiate()
	g.trade_save_path=path
	root.add_child(g)
	g.set_process(false)
	g.set_physics_process(false)
	g.player.set_physics_process(false)
	m=g.market
	m.audio.set_enabled(false)
	c=m.campaign
	ui=m.region_menu
	ui.close()
	town=g.edition.town
	check(g.edition.ready and m.saving,"edition")
	c.profile.calm=false
	c.profile.detail=2
	c.day=66.
	c.weather="Ясно"
	g.living15.quality=2

func press(prefix:String)->void:
	ui.refresh()
	for b in ui.body.get_children():
		if b is Button and b.text.begins_with(prefix):
			check(not b.disabled,"action enabled "+prefix)
			if not b.disabled:b.pressed.emit()
			return
	check(false,"missing "+prefix)

func run()->void:
	spawn()
	ui.show_page("Сотрудники")
	check(ui.modal.visible and ui.body.get_child_count()>0,"empty staff page")
	var a=m.hire("porter")
	var b=m.hire("gatherer")
	var e=m.hire("gatherer")
	m.money=500
	town.tick(.51)
	check(b.skin.variant!=e.skin.variant and b.skin.suit.mesh!=e.skin.suit.mesh,"individual faces and uniforms")
	var base:float=m.crew.walk_rate(a)
	ui.rebuild()
	press("Назначить управляющим")
	check(town.staff.manager==0 and a.skin.supervisor and m.crew.walk_rate(a)>base,"foreman")
	press("Выдать премию")
	check(town.remaining(a)==30 and m.money==475,"bonus")
	town.award(ui,a)
	check(m.money==475,"no duplicate bonus")
	b.actions=m.crew.limit(b)-1
	m.crew.record(b)
	town.refresh_staff()
	check(b.rest=="sleep" and town.fatigue(b)==100 and town.mood(b)<50,"rest needed")
	town.tick(18.5)
	check(b.rest.is_empty() and b.actions==0,"supervisor on duty")
	for i in 12:m.crew.record(a)
	press("Повысить")
	town.tick(.51)
	check(a.skin.stars==1 and town.remaining(a)==18,"rank and progress")
	m.save_game()
	m.saving=false
	g.free()
	spawn()
	a=m.workers[0]
	check(town.staff.manager==0 and a.skin.supervisor and town.remaining(a)==18 and a.skin.stars==1,"save staff")
	for i in 18:m.crew.record(a)
	check(town.remaining(a)==0,"bonus expires")
	ui.show_page("Сотрудники")
	press("Снять с должности")
	check(town.staff.manager==-1 and not a.skin.supervisor,"release supervisor")
	ui.close()
	g.focus=Vector3(0,0,23)
	town.tick(.1)
	var lane=town.street
	lane.clock=5.61
	m.shops[0].open=true
	check(m.client_spawn(),"first customer")
	var buyer=m.visitors.back()
	town.tick(.1)
	check(lane.door.position.z<0. and buyer.get_meta("arrival16","")=="bus","bus arrival")
	check(not lane.seats[0].visible and lane.fleet.size()==2,"bus disembarks")
	buyer.position.z=20.
	buyer.entry_step=1
	lane.clock=22.
	check(m.client_spawn(),"second customer")
	town.tick(.1)
	check(m.visitors.back().get_meta("arrival16","")=="car","car arrival")
	c.day=182.
	town.tick(.1)
	check(lane.lights.visible and lane.fleet[1].headlamps.visible,"night lights")
	check(lane.find_children("*","CollisionShape3D",true,false).is_empty(),"no traffic collisions")
	c.weather="Снег"
	town.tick(.1)
	var origin:Vector3=g.player.position
	for i in 8:
		g.player.position.x+=.6
		town.tick(.1)
	check(town.trails.multimesh.visible_instance_count==8 and town.trails.stamps[0][0].z!=town.trails.stamps[1][0].z,"alternate feet")
	g.player.position=origin
	town.tick(.1)
	check(town.trails.stamps.size()==8,"no teleport trail")
	c.weather="Ясно"
	c.day=64.
	c.level=6
	c.sector=4
	c.free=true
	c.guild.state.done=23
	c.guild.remember()
	var w=g.expansion.world
	g.expansion.visit(20)
	town.tick(.1)
	var city=town.district
	check(not lane.visible and city.guests.size()==2,"restaurant and hotel")
	check(city.bike.bike.visible and city.birds.size()==2 and city.bugs.size()==4,"wildlife and cyclist")
	var bike_x:float=city.bike.bike.position.x
	var automatic:=false
	g.player.position=w.ORIGIN+w.entrances[20]+Vector3(3,0,0)
	for i in 80:
		town.tick(.05)
		w.animate(.05)
		automatic=automatic or city.guests[0].door.get("guest_at_door",false)
	check(automatic and city.bike.bike.position.x!=bike_x,"patron arrives and pedals turn")
	c.weather="Дождь"
	town.tick(1.2)
	check(not city.bike.visible and city.wet_floor.visible and city.puddles[0].material_override!=null,"reflections")
	g.living15.quality=0
	town.tick(.1)
	check(city.puddles[0].material_override==null,"simple rain material")
	c.weather="Ясно"
	c.profile.calm=true
	town.tick(14.)
	check(not city.wet_floor.visible and not city.bike.visible,"drying and reduced motion")
	g.expansion.visit(18)
	town.tick(.1)
	check(town.district!=city and town.district.guests.size()==2,"replace district")
	w.leave()
	town.tick(.1)
	check(not town.trails.visible,"tracks cleared")
	m.saving=false
	g.free()
	if FileAccess.file_exists(path):DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	print(("PASS: " if bad==0 else "FAIL: ")+"town16 · %d checks, %d failures"%[checks,bad])
	quit(1 if bad else 0)
