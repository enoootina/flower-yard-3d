extends SceneTree
## Off-device review of the farm geometry. The game loads only test farms.
## xvfb-run -a -s '-screen 0 1920x1600x24' godot --rendering-method gl_compatibility \
##   --resolution 658x1536 --audio-driver Dummy --fixed-fps 30 --script res://tests/paths_camera21.gd
## Optional views after --, e.g. -- gate night entry
const PHONE:=Vector2i(658,1536)
const MAP:=Vector2i(1740,1420)
const VIEWS:=[
	["gate",0,Vector3(.34,0,11.46)],
	["barn",0,Vector3(-10.84,0,-9.6)],
	["entry",0,Vector3(-1.85,0,16.9)],
	["night",0,Vector3(.34,0,11.46)],
	["area0",0,Vector3(-4.9,0,3.8)],
	["opened",1,Vector3(.34,0,11.46)],
	["gate1",1,Vector3(10.,0,11.46)],
	["area4",4,Vector3(11.9,0,3.8)]
]
var g
var bad:=false
var total:=0
var real:=DisplayServer.get_name()!="headless"

func _initialize()->void:call_deferred("run")

func require(ok:bool,what:String)->void:
	if not ok:
		bad=true
		push_error(what)

func farm(n:int)->void:
	if g!=null:g.free()
	seed(921+n)
	var file:="user://path-review-%d-%d.cfg"%[OS.get_process_id(),Time.get_ticks_usec()]
	var cfg:=ConfigFile.new()
	var shops:=[]
	for i in 8:shops.append([i<(2 if n==0 else (4 if n==1 else 8)),1+i%3 if n==4 else 1,false,0])
	var stage:={"level":n,"sector":n,"day":65.,"sold":[18,10,0,3 if n>0 else 0,0,0,0,0],"collected":[12,8,0,0,0,0,0,0,0]}
	if n==4:
		stage.structures={"hive":true,"kettle":true,"perfume":true}
		stage.fountain=2
	var data:={"campaign":stage,"layout_version":2,"avenues_version":1,"shops":shops,"money":85,"earned":200,"florist":n>0,"jam":n==4,"spawn":10.}
	for key in data:cfg.set_value("farm",key,data[key])
	cfg.set_value("atlas","profile",{"sound_on":false,"detail":2,"steps17":true})
	require(cfg.save(file)==OK,"Save test fixture")
	g=load("res://scenes/garden.tscn").instantiate()
	g.trade_save_path=file
	root.add_child(g)
	var m=g.market
	m.saving=false
	DirAccess.remove_absolute(file)
	m.region_menu.close()
	if n==1:m.hire("gatherer")
	if n<4:require(m.pads.has("gate"),"Expansion should be available")
	for i in 3:m.client_spawn(true)
	await process_frame
	await physics_frame

func frame(view:String,at:Vector3)->void:
	var wide:=view.begins_with("area")
	var m=g.market
	var dims:=MAP if view=="area4" else PHONE
	if root.size!=dims:
		root.size=dims
		await process_frame
		await process_frame
	m.campaign.day=198. if view=="night" else 65.
	m.daylife.previous_day=m.campaign.day
	m.daylife.state.days=0
	m.campaign.weather="Ясно"
	m.light_clock=0.
	g.player.position=at
	g.focus=at+Vector3(.05,.65,-1.15)
	g.position_camera()
	g.climate.light()
	g.first17.timer=0.
	g.guide_clock=0.
	for i in 3:await process_frame
	if wide:
		# Use a near-vertical plan of the whole farm with no HUD or labels.
		g.set_process(false)
		g.set_physics_process(false)
		for layer in g.find_children("*","CanvasLayer",true,false):layer.hide()
		for kind in ["Label3D","Sprite3D"]:
			for sign_view in g.find_children("*",kind,true,false):sign_view.hide()
		g.guide.hide()
		for marker in g.route_marks:marker.hide()
		g.camera.size=42.
		g.camera.position=at+Vector3(0,44,6.)
		g.camera.look_at(at)
		g.sun.directional_shadow_max_distance=70.
	elif view in ["gate","night","gate1"]:
		require(g.first17.banner.visible and g.first17.plan.kind=="gate","Expansion must be highlighted in "+view)
	await process_frame
	if real:
		await RenderingServer.frame_post_draw
		var shot:=root.get_texture().get_image()
		require(shot!=null and not shot.is_empty() and shot.get_size()==dims,"Expected %s for %s"%[dims,view])
		if shot!=null:require(shot.save_png("res://build/paths21-%s.png"%view)==OK,"Save frame "+view)
	total+=1
	print(view," | ",dims," | ",g.camera.size," | ",g.first17.plan.kind," | ",g.player.position)

func run()->void:
	if real:DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://build"))
	var selected:=OS.get_cmdline_user_args()
	var sector:=-1
	for item in VIEWS:
		if not selected.is_empty() and item[0] not in selected:continue
		if sector!=item[1]:
			sector=item[1]
			await farm(sector)
		await frame(item[0],item[2])
	if g!=null:g.free()
	require(total>0,"Unknown camera selection")
	if not bad:print("PASS: ",total," farm views, ","PNG capture" if real else "headless geometry check only")
	quit(1 if bad else 0)
