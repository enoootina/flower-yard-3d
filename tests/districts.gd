extends SceneTree
var failed:=false
func check(ok:bool,what:String)->void:
	if not ok:
		failed=true
		push_error(what)
func _initialize():call_deferred("run")
func run():
	var g=load("res://scenes/garden.tscn").instantiate()
	g.persist_trade=false
	root.add_child(g)
	g.set_physics_process(false)
	var m=g.market
	var c=m.campaign
	c.sector=4
	c.level=6
	c.fountain=3
	c.structures={"perfume":true,"kettle":true,"hive":true}
	m.bought(m.pads.open1)
	m.shops[2].open=true
	m.apply_sector()
	check(m.fixtures.has("square") and not m.bee_views.is_empty(),"Festival court and apiary")
	c.region=1
	m.apply_sector()
	c.free=true
	c.fair_kind=2
	c.fair_left=60
	m.loaded[0]=4
	m.world_tick(.016)
	check(m.boat.visible and m.boat.position.x<-12.7 and m.freight_crates[0].visible,"Loaded boat at water berth")
	check(m.fair_display!=null and g.bushes[0].crop_region==1,"Exhibition and island crop")
	m.jam=true
	var advertised:Array=m.next_boat_manifest()
	m.freight_clock=.005
	m.industry(.01)
	check(m.freight_goal==advertised and m.freight_goal[3]==8,"Next tropical cargo matches preview after a departure")
	m.station_readout("kettle")
	check(m.station_trays.has("kettle") and m.fixtures.has("path_perfume"),"Station shelf and district landmarks")
	m.region_menu.show_page("Новый сезон")
	check(m.region_menu.legacy_picker.is_visible_in_tree() and not m.region_menu.return_button.visible,"Touchscreen prestige card")
	m.region_menu.close()
	c.region=2
	m.apply_sector()
	g.player.position=m.fixtures.glasshouse.position
	m.world_tick(.01)
	check(not m.fixtures.glasshouse.get_node("Front").visible,"Roof clears indoor camera")
	check(g.bushes[0].crop_region==2,"Regional crops replaced")
	var crop=g.bushes[0]
	crop.cut()
	crop.water()
	crop.advance(.1,g.player,false)
	check(crop.thaw.visible and is_equal_approx(crop.age,.15*crop.growth),"Watering thaws the winter planting")
	c.fountain=3
	c.celebration=7.
	g._process(.03)
	check(not g.upper_jets[1].visible,"Fountain waits for upper tier")
	c.celebration=2.
	g._process(.03)
	check(g.upper_jets[1].visible,"Fountain reaches its crown")
	print("PASS: districts, expedition freight, prestige and seasonal court" if not failed else "FAILED")
	quit(1 if failed else 0)
