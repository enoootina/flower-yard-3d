extends "res://tests/paths_camera21.gd"
## Isolated conveyor inspection. 658x1536 for stills, or 540x960, 24 fps
## with --write-movie <filename>.avi and -- film for the tracking shot.
## Drive the real parcel animation at 48% speed to show the lane changes.
var tech
var sent:=0

func workshop()->void:
	seed(304921)
	var file:="user://belt-view-%d-%d.cfg"%[OS.get_process_id(),Time.get_ticks_usec()]
	var cfg:=ConfigFile.new()
	var shops:=[]
	for i in 8:shops.append([i<6,1,false,0])
	var stage:={"level":3,"sector":4,"day":71.,"weather":"Ясно",
		"structures":{"hive":true,"kettle":true,"perfume":true},
		"hired_artisans":{"mill":true,"jam":true},"sold":[18,10,5,4,0,0,0,0]}
	var data:={"campaign":stage,"layout_version":2,"avenues_version":1,
		"shops":shops,"money":5000,"florist":true,"jam":true,"yard_day":{"days":3},
		"player":Vector3(-4.1,0.,-13.65)}
	for key in data:cfg.set_value("farm",key,data[key])
	cfg.set_value("atlas","profile",{"sound_on":false,"detail":2,"steps17":true})
	require(cfg.save(file)==OK,"Save isolated winter farm")
	g=load("res://scenes/garden.tscn").instantiate()
	g.trade_save_path=file
	g.set_meta("filming",true)
	root.add_child(g)
	g.market.saving=false
	DirAccess.remove_absolute(file)
	g.market.region_menu.close()
	g.set_physics_process(false)
	g.set_process(false)
	g.player.set_physics_process(false)
	tech=g.machines
	require(tech.buy("mill"),"Purchase florist line")
	require(is_instance_valid(tech.rail) and tech.rail.visible,"Missing conveyor")
	for layer in g.find_children("*","CanvasLayer",true,false):layer.hide()
	for kind in ["Label3D","Sprite3D"]:
		for item in g.find_children("*",kind,true,false):item.hide()
	g.guide.hide()
	for marker in g.route_marks:marker.hide()
	g.sun.directional_shadow_max_distance=58.
	light(3,68.)
	await process_frame
	await physics_frame

func light(season:int,hour:float)->void:
	var m=g.market
	m.campaign.day=hour
	m.daylife.previous_day=hour
	m.daylife.state.days=season
	g.climate.plant()
	g.climate.light()
	require(g.climate.index()==season,"Incorrect season")

func aim(x:float,z:float,size:float,yaw:float,pitch:float)->void:
	var angle:=deg_to_rad(pitch)
	var at:=Vector3(x,.61,z)
	g.camera.size=size
	g.camera.position=at+Vector3(0,sin(angle),cos(angle)).rotated(Vector3.UP,deg_to_rad(yaw))*maxf(21.,size*.77)
	g.camera.look_at(at)

func send(id:String,kind:int,back:=false)->void:
	var before:int=tech.packages.size()
	tech.dispatch(id,kind,back)
	require(tech.packages.size()==before+1,"Missing parcel for "+id)
	sent+=1

func traffic(line:String,kind:int,product:int)->void:
	tech.animate_belts(10.)
	require(tech.packages.is_empty(),"Previous deliveries still on belt")
	send(line,kind)
	send(line,product,true)
	tech.animate_belts(.33)
	send(line,kind)
	send(line,product,true)
	tech.animate_belts(.205)

func capture(label:String,x:float,z:float,size:float,yaw:float,pitch:float)->void:
	aim(x,z,size,yaw,pitch)
	await process_frame
	if real:
		await RenderingServer.frame_post_draw
		var shot:=root.get_texture().get_image()
		require(shot!=null and not shot.is_empty() and shot.get_size()==PHONE,"Portrait image "+label)
		if shot!=null:require(shot.save_png("res://build/belt-%s.png"%label)==OK,"Save "+label)
	total+=1
	print(label," | ",tech.rail.mesh.get_aabb()," | ",tech.packages.size()," parcels")

func stills()->void:
	if real:DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://build"))
	traffic("mill",0,3)
	await capture("winter",-4.37,-10.29,23.2,28.,45.)
	await capture("store",-7.83,-10.65,9.3,25.,61.)
	await capture("mill",-.91,-10.52,10.6,20.,56.)
	require(tech.buy("jam"),"Purchase kitchen line")
	traffic("jam",2,4)
	send("mill",3,true)
	tech.animate_belts(.21)
	await capture("fork",.52,-10.36,12.5,13.,63.)
	light(3,201.)
	await capture("night",.39,-10.5,13.7,24.,52.)
	require(tech.buy("kettle") and tech.buy("perfume"),"Purchase distant lines")
	light(0,51.)
	traffic("kettle",0,5)
	send("perfume",7,true)
	tech.animate_belts(.35)
	await capture("honey",14.12,-6.67,16.9,13.,65.)
	send("perfume",7,true)
	tech.animate_belts(.14)
	await capture("perfume",21.69,-10.,13.4,28.,53.)
	await capture("map",7.,-6.64,35.8,90.,87.)
	require(total==8,"Incomplete views")
	if not bad:print("PASS: 8 conveyor views")

func film()->void:
	# Follow a flower shipment from the barn to the florist and back,
	# then show the additional kitchen branch at a higher angle.
	for f in 240:
		if f==159:
			require(tech.buy("jam"),"Add the second line")
			light(0,103.)
		if f<159:
			var t:=smoothstep(20.,131.,f)
			aim(lerpf(-7.88,-.80,t),-10.59-.15*sin(t*PI),9.2+1.4*sin(t*PI),lerpf(29.,14.,t),lerpf(63.,54.,t))
			if f%21==0:send("mill",(f/21)%2)
			if f%24==9:send("mill",3,true)
		else:
			var t:=smoothstep(159.,239.,f)
			aim(lerpf(.97,.41,t),-10.31,lerpf(10.8,13.6,t),lerpf(10.,23.,t),lerpf(66.,55.,t))
			if f%28==2:send("jam",4,true)
			if f%28==15:send("mill",3,true)
			if f%20==4:send("jam" if f%40==4 else "mill",2 if f%40==4 else 0)
		tech.animate_belts(.48/24.)
		for box in tech.packages:require(box.node.position.is_finite(),"Invalid parcel")
		await process_frame
	tech.animate_belts(10.)
	require(sent>=20 and tech.packages.is_empty(),"All film parcels delivered")
	if not bad:print("PASS: conveyor film, ",sent," parcels")

func run()->void:
	await workshop()
	if "film" in OS.get_cmdline_user_args():await film()
	else:await stills()
	g.free()
	quit(1 if bad else 0)
