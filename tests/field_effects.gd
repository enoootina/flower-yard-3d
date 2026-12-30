extends SceneTree
# Cold starts in each region. Cosmetic animation must not change any goods.
var failed:=false
func check(ok:bool,what:String)->void:
	if not ok:
		push_error(what)
		failed=true
func _initialize()->void:call_deferred("run")
func run()->void:
	for region in 3:
		var path:="user://field-effects-%d-%d.cfg"%[Time.get_ticks_usec(),region]
		var cfg:=ConfigFile.new()
		cfg.set_value("atlas","region",region)
		cfg.set_value("farm","layout_version",2)
		cfg.set_value("farm","avenues_version",1)
		cfg.set_value("farm","goods",[5,4,0,3,7,0,1,6])
		cfg.set_value("farm","campaign",{"sector":4,"level":6,"structures":{"hive":true,"kettle":true,"perfume":true}})
		check(cfg.save(path)==OK,"fixture")
		var g=load("res://scenes/garden.tscn").instantiate()
		g.trade_save_path=path
		root.add_child(g)
		g.set_physics_process(false)
		g.player.set_physics_process(false)
		var m=g.market
		m.saving=false
		m.audio.set_enabled(false)
		var fx=g.effects
		var stock:Array=m.goods.duplicate()
		m.campaign.profile.detail=1
		m.campaign.profile.calm=false
		fx.tick(.05)
		for i in 6:
			check(fx.display[i].visible==(m.goods[i+2]>0),"Pantry item %d"%(i+2))
		var bush=g.bushes[0]
		g.player.position=bush.position+Vector3.RIGHT*.61
		fx.tick(.04)
		check(bush.flowers.rotation.length()>.05,"Leaves move away from player")
		var old:=int(fx.flecks.size())
		bush.cut()
		fx.tick(.03)
		check(fx.batch.visible_instance_count>old,"Harvest scatter")
		for i in 20:fx.scatter(bush)
		fx.tick(.03)
		check(fx.batch.visible_instance_count==fx.LIMIT,"Bounded particle count")
		fx.tick(2.)
		check(fx.batch.visible_instance_count==0,"Flecks return to pool")
		m.room_art.approach(true,false,.2)
		fx.tick(.05)
		check(absf(fx.bell.rotation.z)>.02 and m.room_art.left.rotation.y!=-m.room_art.right.rotation.y,"Asynchronous hinges and bell")
		for id in ["kettle","perfume"]:
			m.fixtures[id].spin(.32,true,false)
			fx.tick(.04)
			check(fx.vents[id].mist[0].visible,"Active vent")
			m.fixtures[id].spin(.42,false,false)
			fx.tick(.04)
			check(not fx.vents[id].mist[0].visible,"No steam while idle")
		m.campaign.weather="Дождь"
		g.player.tracks[0].show()
		g.player.track_cursor=1
		fx.tick(.03)
		check(fx.batch.visible_instance_count==3,"Wet heel splash")
		fx.tick(.45)
		m.growth.construction("open0",m.stall(0),m.shop_views[0])
		m.growth.tick(1.70)
		fx.tick(.04)
		check(fx.batch.visible_instance_count>0,"Builder placed first load")
		m.campaign.profile.calm=true
		m.growth.tick(.05)
		fx.tick(.03)
		check(fx.batch.visible_instance_count==0 and fx.bell.rotation.z==0. and bush.flowers.rotation==Vector3.ZERO,"Reduced motion")
		m.campaign.profile.calm=false
		m.campaign.profile.detail=0
		fx.tick(.02)
		fx.scatter(bush)
		fx.tick(.02)
		check(fx.batch.visible_instance_count==0,"Low detail")
		check(m.goods==stock,"Stock remains authoritative")
		g.free()
		DirAccess.remove_absolute(path)
	if not failed:print("PASS: regional prints, moving foliage, harvest, vents, doors, pantry, assembly, low detail and calm")
	quit(1 if failed else 0)
