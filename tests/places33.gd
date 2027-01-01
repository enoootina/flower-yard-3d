extends "res://tests/menus.gd"
## Render in an isolated late-game save. In headless mode the same game
## transitions and geometry checks run, without reading a dummy framebuffer.
const DEST:="res://build/places33/"
const COUNT:=79
var path:="user://places33-%d-%d.cfg"%[OS.get_process_id(),Time.get_ticks_usec()]
var frames:={}
var rendered:=0
var graphics:=DisplayServer.get_name()!="headless"

func open_farm(region:int)->void:
	var cfg:=ConfigFile.new()
	var shops:=[]
	for i in 8:shops.append([true,1,false,0])
	var stage:={"level":6,"sector":4,"day":71.,"free":true,"fountain":3,
		"structures":{"hive":true,"kettle":true,"perfume":true},
		"hired_artisans":{"mill":true,"jam":true,"kettle":true,"perfume":true}}
	var data:={"campaign":stage,"layout_version":2,"avenues_version":1,"shops":shops,
		"money":60000,"earned":3000,"florist":true,"jam":true,"coffee":true}
	for key in data:cfg.set_value("farm",key,data[key])
	cfg.set_value("atlas","region",region)
	cfg.set_value("atlas","profile",{"sound_on":false,"gems":100,"steps17":true,"detail":2,
		"mastered":[true,true,true],"unlocked":[true,true,true]})
	check(cfg.save(path)==OK,"fixture")
	g=load("res://scenes/garden.tscn").instantiate()
	g.trade_save_path=path
	root.add_child(g)
	g.set_process(false)
	g.set_physics_process(false)
	g.player.set_physics_process(false)
	g.set_meta("filming",true)
	m=g.market
	m.audio.set_enabled(false)
	ui=m.region_menu
	ui.close()
	c=m.campaign
	check(m.save_path==path and c.region==region and c.free and c.sector==4,"isolated region")
	c.guild.state.done=23
	c.guild.remember()
	c.profile.calm=false
	c.weather="Ясно"
	c.day=71.
	g.apply_quality()
	g.climate.light()
	g.expansion.nav.stop()
	g.first17.lesson.ring.hide()
	g.wildlife.set_process(false)
	await process_frame

func close_farm()->void:
	m.saving=false
	g.free()
	check(DirAccess.remove_absolute(path)==OK,"fixture cleanup")
	await process_frame

func shot(id:String,subject:Node3D,at:Vector3,extent:float,orbit:=-.33,pitch:=0.)->void:
	check(not frames.has(id),"duplicate "+id)
	frames[id]=true
	g.book.orbit=orbit
	g.focus=at
	g.camera.size=extent
	g.position_camera()
	if pitch>0.:
		# A steeper overview keeps the distant edge of shallow maps in frame.
		var ray:=Vector3(0,sin(pitch),cos(pitch)).rotated(Vector3.UP,g.player.camera_yaw)
		g.camera.look_at_from_position(at+ray*g.camera.position.distance_to(at),at)
	g.camera.reset_physics_interpolation()
	g.player.reset_physics_interpolation()
	g.guide.hide()
	for layer in g.find_children("*","CanvasLayer",true,false):layer.hide()
	if id.begins_with("farm"):
		# Project each enamel sign together with its text, just as in play.
		g.remove_meta("filming")
		m.refresh_status()
		for pad in m.pads.values():
			if pad.visible:pad.tick(0.,g.player,m)
		m.fit_fixed_signs()
		m.fit_manifest()
		g.signs25.display(g)
		g.set_meta("filming",true)
	await process_frame
	check(root.get_camera_3d()==g.camera and g.camera.is_position_in_frustum(at),"camera "+id)
	check(subject.is_visible_in_tree() and subject.global_transform.is_finite(),"subject "+id)
	var meshes:=subject.find_children("*","MeshInstance3D",true,false)
	if subject is MeshInstance3D:meshes.append(subject)
	var shown:=0
	for child in meshes:
		if not child.is_visible_in_tree() or not child.mesh:continue
		check(child.global_transform.is_finite(),"invalid transform "+id+" "+str(child.get_path()))
		if child.mesh.get_surface_count()>0:shown+=1
	check(shown>0,"empty scene "+id)
	print("Place ",id," meshes=",shown," size=",extent)
	if not graphics:return
	await RenderingServer.frame_post_draw
	var pic:=root.get_texture().get_image()
	if not pic or pic.is_empty():
		check(false,"readback "+id)
		return
	var light:=0.
	var dark:=1.
	for y in range(1,16):
		for x in range(1,16):
			var value:=pic.get_pixel(pic.get_width()*x/16,pic.get_height()*y/16).get_luminance()
			light=maxf(light,value)
			dark=minf(dark,value)
	check(light-dark>.08,"flat image "+id)
	var ok:=pic.save_jpg(DEST+id+".jpg",.95)==OK
	check(ok,"save "+id)
	if ok:rendered+=1

func mooring()->void:
	# pasture.gdshader flattens the centre of the island lagoon to y=-.025.
	# Sample the crest and trough, with freight on deck, via the live tick.
	var day:float=c.day
	var pier:AABB=m.fixtures.pier.global_transform*m.fixtures.pier.get_aabb()
	for phase in [.25,.75]:
		c.day=(floorf(day/PI)+phase)*PI
		m.world_tick(0.)
		var hull:AABB=m.boat.global_transform*m.boat.get_aabb()
		var draft:float=-.025-hull.position.y
		var clearance:float=pier.position.x-hull.end.x
		print("Island draft ",draft," pier gap ",clearance)
		check(draft>.01 and draft<.16,"island waterline")
		check(clearance>.02 and clearance<.38,"clear of pier")
		var crate:MeshInstance3D=m.freight_crates[0]
		var cargo:AABB=crate.global_transform*crate.get_aabb()
		check(crate.visible and absf(cargo.position.y-m.boat.global_position.y-.55)<.02,"crate on boat deck")
		var second:MeshInstance3D=m.freight_crates[1]
		var adjacent:AABB=second.global_transform*second.get_aabb()
		check(second.visible and adjacent.position.x>cargo.end.x,"island cargo separation")
	c.day=day
	m.world_tick(0.)

func farm(region:int)->void:
	var key:="farm%d_"%region
	m.goods=[7,4,9,1,1,1,1,2]
	m.room_art.inspect_stock(m.goods,m.LIMIT[m.storage_tier])
	m.stock25.sync(m.goods,m.LIMIT[m.storage_tier])
	m.truck_pause=0.
	m.world_tick(.016)
	for i in m.freight_goal.size():m.loaded[i]=ceili(.43*m.freight_goal[i])
	for i in 8:
		m.shops[i].stock=4
		m.stocks[i].sync(4,false)
	m.district_tick()
	if region==1:mooring()
	check(m.shop_views.size()==8 and g.hive.visible and g.fountain_view.visible,"retail and landmarks")
	for id in ["mill","jam","kettle","perfume"]:
		check(m.workshop_built(id) and m.workshop_model(id).is_visible_in_tree(),"production "+key+id)
	check(g.bushes.size()>=36 and g.bushes.all(func(b):return b.visible),"active beds "+key)
	await shot(key+"yard",m,Vector3(11.5,.9,3.),68.,-.49)
	await shot(key+"flowers",g.bushes[0],g.bushes[0].position+Vector3(1.45,.64,-.42),7.8,-.19,.67)
	await shot(key+"production",m.worktable,Vector3(1.6,1.19,-8.),12.8)
	var carrier:Node3D=m.boat if region==1 else g.truck
	if region==1:
		# View the lagoon across the hull, away from the western tree line.
		await shot(key+"freight",carrier,carrier.position+Vector3(.32,.85,0),7.7,-.12,.78)
	else:
		await shot(key+"freight",carrier,carrier.position+Vector3.UP*.95,10.8,-1.03)
	await shot(key+"market",m.shop_views[0],m.stall(0)+Vector3(1.41,.94,0),12.8)
	if region!=0:return
	for id in ["mower","tractor"]:
		g.machines.activate(id)
		g.player._physics_process(.033)
		check(g.player.driving==id,"equipped "+id)
		await shot(key+id,g.player,g.player.position+Vector3.UP*.92,7.5,1.04,.83)
		g.machines.dismount()

func home()->void:
	var e=g.estate
	var r=e.rooms
	e.data.home=5
	e.enter()
	check(e.inside and e.trees.size()==12 and e.fish.size()==8,"garden")
	e.animate(.033)
	await shot("estate",e.garden,e.ORIGIN+Vector3(0,1.2,-1.),21.)
	r.enter()
	for i in r.ROOMS.size():
		if i>0:r.open_room(i)
		check(r.active and r.current==i and r.items().size()==4 and not e.garden.visible,r.ROOMS[i])
		await shot("room%d"%i,r.pieces,r.to_global(Vector3(0,.65,-.32)),12.5,0.)
	r.leave()
	check(e.inside and e.garden.visible,"room to garden")
	e.leave()

func valley()->void:
	var v=g.valley
	var o=v.outlands
	o.d.shops=3
	o.d.glass=0.
	var details:=[Vector3(5,1,-5),Vector3(0,1,-5),Vector3(0,1,-5),Vector3(13,1,3.8),Vector3(14,1,-5),Vector3(12,1,-8)]
	for i in v.ZONES.size():
		v.start(i)
		v.animate(.033)
		check(v.zone==i and v.map.visible and v.local().is_equal_approx(v.START),v.ZONES[i])
		if i in [1,2]:check(v.ranch.sites.size()==6,"six plots "+v.ZONES[i])
		if i==3:check(o.moving.has("tree8") and o.moving.orchid0.visible,"fruit and orchids")
		await shot("valley%d_all"%i,v.map,v.ORIGIN+Vector3.UP,46. if i<3 else 50.,-.49,1.04)
		await shot("valley%d_detail"%i,v.map,v.ORIGIN+details[i],16.)
		if i==4:
			g.player.position=v.ORIGIN+o.points.pier
			o.board()
			o.animate(.033)
			check(o.afloat and not g.player.look.visible,"embark")
			await shot("lake_boat",o.moving.boat,g.player.position,9.4,.61)
			o.moor()
			check(not o.afloat and g.player.look.visible,"disembark")
	for i in 2:
		o.d.vehicle=i
		var goal:=3 if i==0 else 5
		o.go(goal)
		o.motor(2.)
		o.animate(.033)
		check(o.riding and o.progress>0. and not g.player.look.visible,"road vehicle")
		await shot("road%d"%i,o.moving.vehicle,g.player.position+Vector3.UP,10.6,.42)
		o.motor(16.)
		check(v.zone==goal and not o.riding and g.player.look.visible,"arrived by road")
	v.leave()

func voyages()->void:
	var v=g.voyage
	for state in v.states:state.stage=3
	for i in v.NAMES.size():
		v.enter(i)
		v.animate(.033)
		check(v.active and v.region==i and v.plots.size()==24,v.NAMES[i])
		await shot("voyage%d_all"%i,v.tile,v.ORIGIN+Vector3.UP,41. if i==1 else 35.,-.49,.98)
		await shot("voyage%d_work"%i,v.tile,v.ORIGIN+v.WORK+Vector3.UP,14.4)
		v.leave()
		check(not v.active and not v.tile,"release "+v.NAMES[i])

func districts()->void:
	var x=g.expansion
	var w=x.world
	x.economy.group.house=5
	x.economy.group.stores[c.region]=3
	x.economy.group.land[c.region]=3
	x.economy.group.manager[c.region]=true
	x.data.breed=[0,1,2,3,4,5]
	# Without land and stores an unlocked post-game site is still a vacant
	# plot. Include the upgraded facades in the silhouette checks as well.
	for n in range(8,35):g.edition.buildings.stages[n]=5
	var visited:={}
	for z in w.SITES.size():
		for n in w.SITES[z]:
			x.visit(n)
			w.animate(.033)
			check(w.active and w.zone==z and w.reached()==n and x.unlocked(n),"enter "+x.title(n))
			check(not visited.has(n),"unique business")
			visited[n]=true
			var house:MeshInstance3D=w.tile.get_node("Site%d"%n)
			check(house.mesh!=null and house.has_node("Facade"),"built facade "+str(n))
			var at:Vector3=w.ORIGIN+w.site_position(n)+Vector3(0,1.39,.83)
			# The lamps by the railway and the orchard trees align with
			# the entrance pads when viewed head-on.
			var orbit:=-.33
			if n in [19,21,9]:orbit=-1.02
			if n in [23,25]:orbit=-1.34
			await shot("site%02d"%n,house,at,13.8,orbit)
	check(visited.size()==27 and w.SITES.size()==7,"business coverage")
	for i in 4:
		var n:int=[8,15,25,29][i]
		x.visit(n,true)
		w.motor(2.6)
		w.animate(.033)
		check(w.riding and w.road_mode==i and not g.player.look.visible,"cargo route")
		await shot("delivery%d"%i,w.car,w.car.global_position+Vector3.UP,11.4,.46)
		w.motor(w.ROAD_SECONDS)
		check(not w.riding and w.reached()==n and g.player.look.visible,"cargo arrival")
	x.exit_world()

func returned(at:Vector3)->void:
	check(g.player.position.is_equal_approx(at) and not g.estate.inside and not g.voyage.active and g.valley.zone<0 and not g.expansion.world.active,"return to farm")

func run()->void:
	seed(4567)
	if graphics:check(DirAccess.make_dir_recursive_absolute(DEST)==OK,"output")
	for region in [1,2,0]:
		await open_farm(region)
		await farm(region)
		if region==0:
			var start:Vector3=g.player.position
			await home()
			returned(start)
			await valley()
			returned(start)
			await voyages()
			returned(start)
			await districts()
			returned(start)
		await close_farm()
	check(frames.size()==COUNT and rendered==(COUNT if graphics else 0),"coverage")
	if graphics:
		for i in 4:await RenderingServer.frame_post_draw
	print("Places33 ",checks," checks, ",frames.size()," views, ",rendered," JPEG, ",bad," failures")
	if bad==0:print("PASS: places33")
	quit(1 if bad else 0)
