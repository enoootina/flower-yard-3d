extends SceneTree
# Isolated playthrough. Exercise the real menus, locked site gates and save
# system before checking all 108 add-ons and their evening materials.
const PATH_PREFIX:="user://architecture16-"
var path:=PATH_PREFIX+"%d-%d.cfg"%[OS.get_process_id(),Time.get_ticks_usec()]
var bad:=0
var checks:=0
var g
var x
var w
var b
var m
var c
var ui

func _initialize()->void:
	call_deferred("run")

func check(ok:bool,msg:String)->void:
	checks+=1
	if not ok:
		bad+=1
		push_error(msg)

func spawn()->void:
	g=load("res://scenes/garden.tscn").instantiate()
	g.trade_save_path=path
	root.add_child(g)
	g.set_process(false)
	g.set_physics_process(false)
	g.player.set_physics_process(false)
	m=g.market
	m.audio.set_enabled(false)
	x=g.expansion
	w=x.world
	c=m.campaign
	b=g.edition.buildings
	ui=m.region_menu
	ui.close()
	check(x.ready and g.edition.ready and m.saving,"isolated scene")

func button(prefix:String)->Button:
	for widget in ui.body.get_children():
		if widget is Button and widget.text.begins_with(prefix) and not widget.is_queued_for_deletion():return widget
	return null

func run()->void:
	spawn()
	c.level=6
	c.sector=4
	c.free=true
	m.money=500000
	check(not b.buy(7,1) and not b.buy(8,1) and not b.buy(9,1),"invalid, unseen and locked")
	ui.show_page("Здания")
	check(ui.tabs.visible and ui.tabs.get_child(1).get_meta("target")=="Постройки","direct farm tab")
	ui.tabs.get_child(1).pressed.emit()
	check(ui.page=="Постройки" and ui.trail.is_empty(),"no extra submenu")
	ui.close()
	x.visit(8)
	w.use()
	var more:=button("Ещё")
	check(more!=null,"workshop details")
	if more:more.pressed.emit()
	var offer:=button(x.title(8)+"   ·   1/5")
	check(offer!=null,"district shortcut")
	var price:int=b.cost(8)
	var before:int=m.money
	if offer:offer.pressed.emit()
	check(b.rank(8)==2 and m.money==before-price and not b.buy(8,1),"exactly one charge on a repeated press")
	m.money=1
	check(not b.buy(8,2) and m.money==1,"insufficient funds")
	m.money=500000
	var target=w.tile.get_node("Site8")
	var footprint:Array=w.blocked.duplicate()
	for tier in [2,3,4]:
		check(b.buy(8,tier) and is_equal_approx(b.factor(8),1.+tier*.05),"level %d"%tier)
	check(not b.buy(8,5) and b.cost(8)==0,"max level")
	check(footprint==w.blocked and w.reached()==8,"entrance and collision map unchanged")
	check(target.get_node_or_null("Facade")!=null,"current tile updated immediately")
	var old:Vector3=g.player.position
	g.player.position=w.ORIGIN+target.position+Vector3.FORWARD*2.85
	w.sightline(.19)
	check(target.material_override!=null and target.get_node("Facade").material_override==target.material_override,"both layers fade together")
	g.player.position=old
	w.sightline(.19)
	check(target.material_override==null and target.get_node("Facade").material_override==null,"cutaway restored")
	var terrain=w.tile.get_node("Turf16")
	b.tune(terrain,true)
	check(terrain.material_override==null,"lightweight surface")
	b.tune(terrain,false)
	check(terrain.material_override is ShaderMaterial and terrain.material_override.shader.get_shader_uniform_list().size()==3,"normal surface restored")
	check(x.works.rate(8)==roundi(x.works.ROWS[0][6]*1.2),"retail markup at stage five")
	ui.close()
	m.save_game()
	m.saving=false
	g.free()
	spawn()
	check(b.rank(8)==5 and b.rank(9)==1 and b.factor(31)==1.,"restore and non-production limits")
	c.guild.state.done=23
	c.guild.remember()
	var network:Dictionary=x.economy.group
	for n in [31,32,33]:
		x.data.seen.append(n)
		check(not b.buy(n,1),"empty site cannot be decorated")
	network.house=5
	network.land[c.region]=3
	network.stores[c.region]=3
	for zone in w.SITES.size():
		x.visit(w.SITES[zone][0])
		footprint=w.blocked.duplicate()
		for n in w.SITES[zone]:
			var house=w.tile.get_node("Site%d"%n)
			var count:=0
			for grade in range(2,6):
				b.stages[n]=grade
				b.mount(house,n)
				var part=house.get_node("Facade")
				var bounds:AABB=part.get_aabb()
				check(bounds.position.x>=-4.5 and bounds.end.x<=4.51 and bounds.end.z<3.36,"bounds %d tier %d"%[n,grade])
				var vertices:int=part.mesh.surface_get_array_len(0)
				check(vertices>count and part.mesh.get_surface_count()==1,"unique single surface %d tier %d"%[n,grade])
				count=vertices
			check(house.get_node_or_null("Lights16")!=null,"lamps %d"%n)
		c.day=168.
		b.tick(.26)
		check(w.tile.get_node("Lights16").visible,"dusk in zone %d"%zone)
		c.day=58.
		b.tick(.26)
		check(not w.tile.get_node("Lights16").visible,"day in zone %d"%zone)
		check(footprint==w.blocked,"unchanged zone %d"%zone)
		await process_frame
	m.saving=false
	g.free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	await process_frame
	print("Architecture ",checks," checks, ",bad," failures")
	if bad==0:print("PASS: 27 premises, 108 upgrades, five silhouettes, doors, evening lights, menus, wallet and save")
	quit(1 if bad else 0)
