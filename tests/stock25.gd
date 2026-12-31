extends SceneTree
# Cold-load regional saves and exercise the warehouse through normal refreshes.
const District=preload("res://scripts/district_art.gd")
var failures:=0
var checks:=0

func _initialize()->void:
	call_deferred("run")

func check(ok:bool,label:String)->void:
	checks+=1
	if ok:return
	failures+=1
	push_error(label)

func run()->void:
	for region in 3:
		var path:="user://stock25_%d_%d.cfg"%[OS.get_process_id(),region]
		var cfg:=ConfigFile.new()
		cfg.set_value("atlas","region",region)
		cfg.set_value("farm","layout_version",2)
		cfg.set_value("farm","goods",[3,0,1,2,0,3,0,4])
		check(cfg.save(path)==OK,"fixture write")
		var game=load("res://scenes/garden.tscn").instantiate()
		game.trade_save_path=path
		root.add_child(game)
		game.set_physics_process(false)
		game.player.set_physics_process(false)
		var m=game.market
		m.saving=false
		m.audio.set_enabled(false)
		var barn=m.room_art
		var rack=m.stock25
		check(m.campaign.region==region and rack.get_parent()==barn,"correct barn and region")
		check(rack.find_children("*","CollisionObject3D",true,false).is_empty(),"no new obstacles")
		check(rack.levels==[2,0,1,1,0,1,0,1],"actual stock restored")
		var nodes:int=rack.get_child_count()
		check(not rack.tools.visible,"no tools over existing shelf items")
		check(rack.tools.mesh.get_surface_count()==1,"one batch for wrapping supplies")
		var last_edge:=-1.172
		for k in 5:
			var item:MeshInstance3D=rack.products[k]
			check(item.mesh==District.goods(m,k+3),"regional product")
			var bounds:=item.transform*item.mesh.get_aabb()
			check(absf(bounds.position.y-1.206)<.002 and bounds.end.y<1.55 and bounds.position.z>.27 and bounds.end.z<.61,"rests on the inner shelf behind the door leaves")
			check(bounds.position.x>last_edge and bounds.end.x<1.172,"regional goods are spaced apart")
			last_edge=bounds.end.x
			check(game.effects.display[k+1]==item,"the pantry references the single live product")
		for box:MeshInstance3D in rack.boxes:
			var bounds:=box.transform*box.mesh.get_aabb()
			check(bounds.position.x>1.45 and bounds.position.y>.56 and bounds.end.y<1.17 and bounds.end.z<.83 and bounds.end.x<2.1,"contained in greenhouse below the glazing, clear of ramp and purchase pad %s"%bounds)
		for tier in m.LIMIT.size():
			var capacity:int=m.LIMIT[tier]
			m.storage_tier=tier
			m.goods.fill(0)
			m.goods[0]=5
			m.refresh_facilities()
			m.light_clock=0.
			m.world_tick(.016)
			check(rack.harvest[0].visible_instance_count==ceili(20./capacity),"updated tier")
			check(rack.tools.visible,"raw flowers do not occupy pantry shelf")
			for count in [0,1,capacity/2,capacity]:
				m.goods.fill(count)
				var amounts:Array=m.goods.duplicate()
				m.light_clock=0.
				m.world_tick(.016)
				check(m.goods==amounts and nodes==rack.get_child_count(),"no mutations or new nodes")
				for k in 3:
					check(rack.boxes[k].visible==(count>0),"bin visibility")
					check(rack.harvest[k].instance_count==4 and rack.harvest[k].visible_instance_count==ceili(4.*count/capacity),"stock level")
				for item in rack.products:check(item.visible==(count>0),"product visibility")
				check(rack.tools.visible==(count==0),"tools only on empty shelf")
		barn.approach(true,false,1.)
		check(barn.progress>.99 and barn.right.rotation.y>1.5,"loading doors")
		game.free()
		DirAccess.remove_absolute(path)
		await process_frame
	print("FAILED" if failures else "PASS: %d regional warehouse checks"%checks)
	quit(1 if failures else 0)
