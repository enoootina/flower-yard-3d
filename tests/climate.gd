extends SceneTree
# Time is advanced on the farm's own clock. Each run uses an isolated profile.
var path:="user://climate-%d.cfg"%Time.get_ticks_usec()
var failures:=0
var checks:=0
var g
var m
var c
var a
func _initialize()->void:call_deferred("run")
func check(ok:bool,what:String)->void:
	checks+=1
	if not ok:
		failures+=1
		push_error(what)
func load_garden()->void:
	g=load("res://scenes/garden.tscn").instantiate()
	g.trade_save_path=path
	root.add_child(g)
	m=g.market
	c=m.campaign
	a=g.climate
	g.set_physics_process(false)
	g.set_process(false)
	g.player.set_physics_process(false)
	m.audio.set_enabled(false)
func dispose()->void:
	m.saving=false
	g.free()
func run()->void:
	seed(2084)
	load_garden()
	await process_frame
	m.money=8000
	g.land.grass_quality(0)
	var first:int=g.land.turfs[0].visible_instance_count
	g.land.grass_quality(2)
	check(first<g.land.turfs[0].visible_instance_count and g.land.turfs[0].instance_count==g.land.turfs[0].visible_instance_count,"grass detail changes without a new mesh")
	var old_goods:Array=m.goods.duplicate()
	var climate_colors:={}
	var flower_meshes:={}
	var accessories:={}
	if m.visitors.is_empty():m.client_spawn(true)
	var v=m.visitors[0]
	v.vip=false
	v.position=Vector3(-6,0,5.1)
	g.focus=v.position+Vector3.UP
	g.position_camera()
	for i in 4:
		if i:
			c.day=239.96
			m.daylife.previous_day=c.day
			m.world_tick(.1)
		c.weather="Ясно"
		c.day=12.
		a.light()
		var early:float=a.haze
		c.day=50.
		a.light()
		check(a.haze<early,"morning mist lifted")
		check(a.index()==i and a.rendered==i,"quarter "+str(i))
		flower_meshes[a.sprig.mesh]=true
		climate_colors[g.land.ground_mat.get_shader_parameter("meadow_dark")]=true
		check(g.land.blade_mat.get_shader_parameter("quarter")==i and g.land.canopy_mat.get_shader_parameter("quarter")==i,"seasonal vegetation")
		check(a.retail(a.SPECIAL[i],100)==120 and a.retail(0,100)==100,"seasonal till")
		a.seasonal_dress()
		check(a.details.has(v.get_instance_id()),"seasonal clothing")
		if a.details.has(v.get_instance_id()):accessories[a.details[v.get_instance_id()].mesh]=true
		g.player.position=a.bed.position
		a.advance(.16)
		check(a.state.reserve[i]==0,"no accidental collection on pass-through")
		a.advance(.25)
		check(a.state.reserve[i]==1 and a.state.seconds==a.REGROW,"harvest limited crop")
		a.advance(.5)
		check(a.state.reserve[i]==1 and a.state.seconds<a.REGROW,"no duplicate")
		check(a.price(i)>a.VALUE[i] and a.price((i+1)%4)==a.VALUE[(i+1)%4],"current crop premium")
		g.player.position=Vector3(-6,0,1.5)
	check(flower_meshes.size()==4 and climate_colors.size()==4 and accessories.size()==4,"four distinct palettes, plants and accessories")
	check(m.goods==old_goods and g.player.bundles.size()==0,"no recipe inventory consumed")
	c.day=48.
	c.weather="Дождь"
	a.advance(.1)
	c.weather="Ясно"
	a.advance(.1)
	a._process(.01)
	check(a.rainbow_time>13 and a.rainbow.visible,"rainbow after rain")
	c.profile.calm=true
	a._process(.01)
	check(not a.rainbow.visible,"calm mode")
	c.profile.calm=false
	a.advance(15.)
	a._process(.01)
	check(not a.rainbow.visible and not a.is_processing(),"rainbow bounded")
	c.day=152.
	a.light()
	var amber:Color=g.sun.light_color
	c.day=200.
	a.light()
	check(a.night>.99 and g.sun.light_color.b>amber.b and g.sun.light_energy<.45,"amber dusk to blue night")
	check(m.lanterns[0].visible and a.lamps.has("store"),"neighbourhood lights")
	c.day=51.
	a.light()
	check(not m.lanterns[0].visible and not a.lamps.store.visible,"day light limit")
	var ui=m.region_menu
	ui.show_page("Дневник")
	for tick in 5:await process_frame
	ui.refresh()
	check(ui.body.size.x<=ui.scroll.size.x+1.,"journal fits phone")
	var marked:=false
	for b in ui.body.get_children():
		if b is Button and b.text.begins_with("К клумбе"):
			b.pressed.emit()
			marked=c.focus==a.bed.position and not ui.modal.visible
			break
	check(marked,"journal points to bed")
	ui.close()
	var previous:=float(a.state.seconds)
	var price:int=a.worth()
	var paid:int=m.money
	m.save_game()
	dispose()
	await process_frame
	load_garden()
	check(a.index()==3 and a.worth()==price and a.state.reserve==[1,1,1,1],"winter inventory restored")
	check(is_equal_approx(previous,a.state.seconds),"regrowth restored")
	a.sell()
	a.sell()
	check(m.money==paid+price and a.worth()==0,"single payment for flowers")
	check(m.growth.buy("open0"),"renovate stall")
	check(m.growth.sites.open0.has("faces") and not m.shop_views[0].get_child(0).visible,"old canopy replaces at seam")
	m.growth.tick(5.)
	check(m.shop_views[0].get_child(0).visible,"new canopy visible")
	m.bought(m.pads.store)
	m.growth.tick(5.)
	m.bought(m.pads.store)
	check(m.growth.sites.store.has("faces") and not m.room_art.tier_view.visible,"barn extension seam")
	m.growth.tick(5.)
	check(m.room_art.tier_view.visible and m.storage_tier==2,"finished barn extension")
	check(m.growth.buy("open0"),"upgrade existing facade")
	var build:Dictionary=m.growth.sites.open0
	check(build.has("faces") and not build.target.visible,"preserve the existing shell")
	if build.has("faces"):
		m.growth.tick(2.)
		check(build.faces[0].get_shader_parameter("edge")>build.edge.x and build.faces[1].get_shader_parameter("edge")<build.edge.y,"complementary reveal")
		c.profile.calm=true
		m.growth.tick(.05)
		check(build.target.visible and m.growth.sites.is_empty(),"finish in calm mode")
	dispose()
	DirAccess.remove_absolute(path)
	for tick in 4:await process_frame
	print("Climate checks ",checks)
	print("FAILED" if failures else "PASS: four seasonal harvests, price rotation, weather, accessories, sunset, lighting, renovation and save")
	quit(1 if failures else 0)
