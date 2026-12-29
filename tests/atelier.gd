extends SceneTree
# Cold-load real regional saves. Simulate production, doors and inventory
# without depending on the graphics driver or externally staged screenshots.
const Workshop=preload("res://scripts/atelier_view.gd")
var failed:=false
var variants:Dictionary={}

func check(ok:bool,label:String)->void:
	if ok:return
	failed=true
	push_error(label)

func _initialize()->void:
	call_deferred("run")

func run()->void:
	for region in 3:
		var path:="user://atelier_%d_%d.cfg"%[OS.get_process_id(),region]
		var cfg:=ConfigFile.new()
		cfg.set_value("atlas","region",region)
		cfg.set_value("farm","layout_version",2)
		for flag in ["florist","jam","coffee"]:cfg.set_value("farm",flag,true)
		cfg.set_value("farm","campaign",{"sector":4,"level":6,"structures":{"hive":true,"kettle":true,"perfume":true}})
		check(cfg.save(path)==OK,"fixture write")
		var game=load("res://scenes/garden.tscn").instantiate()
		game.trade_save_path=path
		root.add_child(game)
		game.set_physics_process(false)
		game.player.set_physics_process(false)
		var m=game.market
		m.saving=false
		m.audio.set_enabled(false)
		var c=m.campaign
		check(c.region==region,"region read")
		for view in [m.room_art,m.worktable,m.stove,m.coffeemaker,m.apiary,m.fixtures.kettle,m.fixtures.perfume]:
			check(view is Workshop and view.region==region,"matching building skin")
			var mesh:Mesh=view.get_child(0).mesh
			check(not variants.has(mesh),"separate styles")
			variants[mesh]=true
			check(mesh.get_surface_count()==1,"single rigid surface")
			var bounds:=mesh.get_aabb()
			check(bounds.size.is_finite() and bounds.size.y>.30,"finite building")
		var barn=m.room_art
		for i in m.LIMIT.size():
			m.storage_tier=i
			m.refresh_facilities()
			check((i>0)==is_instance_valid(barn.tier_view),"warehouse upgrade %d"%i)
		game.player.position=m.DOCK
		m.goods=[30,100,6,9,0,9,0,0]
		m.inputs=[2,2]
		m.jam_input=3
		c.comb=8
		for i in 45:m.tick(1./60.)
		check(barn.progress>.99 and barn.right.rotation.y>1.5,"loading doors")
		check(barn.crates[0].visible and not barn.crates[2].visible and barn.crates[5].visible,"actual warehouse fill")
		check(m.stove.clouds[0].visible and m.stove.spoon.position!=Vector3.ZERO,"jam steam and stirring")
		check(m.fixtures.perfume.drop.visible and m.fixtures.kettle.drop.visible,"two dispensers active")
		check(m.worktable.wrapping.scale.x<1.,"bouquet being wrapped")
		check(m.life.lines.size()==4 and m.station_trays.size()==4,"single belt and tray per machine")
		game.player.position=m.facility_at("perfume")
		m.refresh_status()
		check(m.readouts.perfume.visible and not m.readouts.mill.visible,"local signs")
		c.profile.calm=true
		m.tick(.05)
		check(not m.stove.clouds[0].visible and not m.fixtures.kettle.drop.visible,"reduced animation")
		c.profile.calm=false
		for i in 265:m.tick(1./60.)
		check(m.output>0 and m.jam_output>0 and m.goods[7]>0,"production still running")
		check(barn.progress<.20,"door return")
		check(m.bottle_badge!=null,"missing completion icon")
		m.bottle_time=.5
		m.refresh_status()
		check(m.bottle_badge.visible and m.readouts.perfume.lettering.text.contains("+1"),"finished perfume")
		game.player.position=m.DOCK
		m.refresh_status()
		check(not m.bottle_badge.visible,"distant perfume icon")
		game.free()
		DirAccess.remove_absolute(path)
		await process_frame
	print("FAILED" if failed else "PASS: distinct regional buildings, all warehouse stages, active recipes, input trays and reduced motion")
	quit(1 if failed else 0)
