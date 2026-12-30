extends "res://tests/regional_progression.gd"
# Gate regression. Set up each level's prerequisites, then take the real
# free-purchase path with an empty wallet and reload its own autosave.
const UNLOCKS:=[["open1"],["open2","mill","open3"],["jam","open4"],["hive","kettle","open5"]]

func resume_farm()->void:
	start()
	garden.player.set_physics_process(false)

func check_sector(index:int)->void:
	check(c.sector==index,"Unexpected sector, expected %d" % index)
	check(m.pavement_sector==index and m.pavement_region==region,"Stale roads")
	check(m.pavement.mesh.get_surface_count()>0 and m.pavement.mesh.get_aabb().size.is_finite(),"Invalid pavement")
	check((m.hedge.get_child_count()>0)==(index<4),"Boundary not refreshed")
	garden.player.position=Vector3(c.EAST[index]+1.,0,12.77)
	m.world_tick(.01)
	check(is_equal_approx(garden.player.position.x,c.EAST[index]-.24),"Wrong eastern limit")

func expand(index:int)->void:
	c.level=index
	m.money=500000
	m.refresh_pads()
	check(not m.pads.has("gate"),"Early gate")
	for id in UNLOCKS[index]:purchase(id)
	if index==1:c.retail(3,3)
	if index==2:c.shipments=1
	if index==3:c.retail(5,3)
	m.money=0
	m.world_tick(.01)
	check(m.pads.has("gate"),"Missing gate %d"%index)
	if not m.pads.has("gate"):return
	# A zero-price pad must survive a save with no coins in the wallet.
	m.save_game()
	resume_farm()
	check(m.pads.has("gate"),"Missing gate after reload")
	if not m.pads.has("gate"):return
	var pad=m.pads.gate
	var plan=garden.first17.plan
	check(plan.buy("gate") and plan.kind=="gate" and plan.here==pad.position,"Guide lost free gate after reload")
	check(pad.visible and pad.price==0 and pad.remaining==0,"Inactive or paid gate")
	check(pad.position.x<c.EAST[index]-.24 and pad.position.x>c.EAST[index]-2.,"Pad outside approach")
	var player=garden.player
	var gate=m.orchard
	var calm:bool=(index+region)%2==1
	c.profile.calm=calm
	check(gate!=null and gate.get_node("LanternGlass").material_override.emission_energy_multiplier>1.,"Active light absent")
	player.position=pad.position+Vector3.BACK*.79
	player.motion_input=Vector2.ZERO
	pad.tick(.51,player,m)
	check(c.sector==index and pad.hold==0.,"Gate triggered outside the round marker")
	player.position=pad.position+Vector3.BACK*.69
	player.motion_input=Vector2.RIGHT
	pad.tick(.51,player,m)
	player.motion_input=Vector2.ZERO
	pad.tick(.44,player,m)
	check(c.sector==index and pad.visible,"Gate opened without stopping")
	pad.tick(.02,player,m)
	check(m.money==0 and not m.pads.has("gate"),"Gate charged or remained active")
	player.position.x=c.EAST[index]+.8
	m.world_tick(.01)
	check(player.position.x>c.EAST[index],"Old boundary retained")
	check_sector(index+1)
	if calm:
		check(not is_instance_valid(gate) and not m.showing_new_plot(),"Reduced motion retained gate or delayed the reward")
	else:
		check(is_instance_valid(gate) and gate.get_parent()==m,"Missing transition")
		for i in 33:await process_frame
		check(is_instance_valid(gate) and gate.get_node("GardenDoor0").rotation.y>1.35 and gate.get_node("GardenDoor1").rotation.y< -1.35,"Doors not opening")
		for i in 51:await process_frame
		check(not is_instance_valid(gate),"Old gate left over")
		check(m.showing_new_plot() and not m.region_menu.modal.visible,"New path covered too early")
		for i in 72:await process_frame
		check(not m.showing_new_plot(),"Reveal still blocks automatic reward")

func run()->void:
	for r in 3:
		region=r
		path="user://garden-paths-%d-%d.cfg"%[OS.get_process_id(),r]
		var cfg:=ConfigFile.new()
		cfg.set_value("atlas","region",r)
		cfg.set_value("atlas","profile",{"unlocked":[true,true,true],"sound_on":false})
		check(cfg.save(path)==OK,"Save fixture")
		resume_farm()
		check_sector(0)
		for index in 4:
			await expand(index)
			m.saving=false
			resume_farm()
			check_sector(index+1)
			check(m.money==0 and not m.pads.has("gate"),"Gate progress not persisted")
		m.saving=false
		garden.free()
		DirAccess.remove_absolute(path)
		await process_frame
	print("FAILED" if failed else "PASS: 12 free gates, eastern limits, road updates and autosave reloads across three regions")
	quit(1 if failed else 0)
