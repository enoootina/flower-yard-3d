extends Node3D
const Models = preload("res://scripts/procedural_meshes.gd")
const Farmer = preload("res://scripts/farmer.gd")
const Bush = preload("res://scripts/bush.gd")
const Controls = preload("res://scripts/controls.gd")
const Library = preload("res://scripts/model_library.gd")
const Market = preload("res://scripts/market.gd")
var market:=Market.new()
var land:=Countryside.new()
var truck:Node3D
var hive:Node3D
var fountain_view:Node3D
var sun:=DirectionalLight3D.new()
var footprints:Array[Rect2]=[]
var persist_trade:=true
var trade_save_path:=Market.SAVE
const Countryside = preload("res://scripts/countryside.gd")
const YAW := 28.0
const PITCH := 48.0
var player := Farmer.new()
var controls := Controls.new()
var camera := Camera3D.new()
var bushes: Array[Bush]=[]
const NORMAL_CAMERA_SIZE:=18.0
var target_camera_size:=NORMAL_CAMERA_SIZE
var overview:=false
var focus := Vector3.ZERO

func _ready() -> void:
	make_light()
	add_child(land)
	Models.instance(self,Models.new().terrain())
	for limits in [[-8.35,-.98],[4.30,12.65]]:
		boundary(Vector3(-8.25,.75,(limits[0]+limits[1])*.5),Vector3(.32,1.5,limits[1]-limits[0]))
	boundary(Vector3(17.5,.75,2.1),Vector3(.3,1.5,21.))
	boundary(Vector3(4.5,.75,-8.15),Vector3(26.,1.5,.32))
	for side in [[-8.3,-1.45],[1.45,17.5]]:
		boundary(Vector3((side[0]+side[1])*.5,.75,12.45),Vector3(side[1]-side[0],1.5,.28))
	for k in 3:
		var buds := Models.new().bush_crown(k,true)
		var flowers := Models.new().bush_crown(k,false)
		for row in 2:
			for col in 3:
				var patch := Bush.new()
				add_child(patch)
				patch.position=Vector3((k-1)*4.7+(col-1)*1.32+row*.16,0,-1.7-row*1.63+.14*sin(k+col))
				patch.rotation.y=0.36*(col+row)
				patch.plant(k,buds,flowers)
				bushes.append(patch)
	for sector in [1,2,3]:
		for i in 6:
			var k:int=i%3
			var patch:=Bush.new()
			add_child(patch)
			patch.set_meta("sector",sector)
			patch.position=Vector3([-5.4,6.6,10.6][sector-1]+(i%2)*1.25,0,[-4.0,-3.0,-3.0][sector-1]+floori(i/2.)*1.24)
			if sector==1:patch.position=Vector3(2.16+(i%2)*1.10,0,-3.82+floori(i/2.)*1.21)
			patch.plant(k,Models.new().bush_crown(k,true),Models.new().bush_crown(k,false))
			bushes.append(patch)
	build_yard()
	add_child(player)
	player.position=Vector3(-.6,0,.4)
	player.camera_yaw=deg_to_rad(YAW)
	var full := Label3D.new()
	full.text="MAX"
	full.font_size=42
	full.pixel_size=.008
	full.modulate=Color("#ffe6a0")
	full.outline_size=8
	full.outline_modulate=Color("#425547")
	full.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	full.position=Vector3(0,2.50,0)
	full.visible=false
	player.add_child(full)
	player.inventory_changed.connect(func(count: int):
		full.visible=count==Farmer.CAPACITY
		controls.set_count(count))
	add_child(camera)
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	camera.size=NORMAL_CAMERA_SIZE
	camera.current=true
	focus=player.position+Vector3(.05,.45,-1.15)
	position_camera()
	var hud:=CanvasLayer.new()
	add_child(hud)
	hud.add_child(controls)
	controls.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(market)
	market.save_path=trade_save_path
	market.start(self,persist_trade)

func make_light() -> void:
	var sky_material:=ProceduralSkyMaterial.new()
	sky_material.sky_top_color=Color("#92bfd0")
	sky_material.sky_horizon_color=Color("#e2e8d1")
	sky_material.ground_horizon_color=Color("#cddfce")
	sky_material.ground_bottom_color=Color("#bad0bf")
	var sky:=Sky.new()
	sky.sky_material=sky_material
	var env:=Environment.new()
	env.background_mode=Environment.BG_SKY
	env.sky=sky
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("#dae6dd")
	env.ambient_light_energy=.31
	env.tonemap_mode=Environment.TONE_MAPPER_ACES
	env.tonemap_exposure=.86
	env.fog_enabled=true
	env.fog_light_color=Color("#f4cba3")
	env.fog_density=.0019
	env.fog_sky_affect=.46
	env.tonemap_white=4.0
	env.ssao_enabled=true
	env.ssao_radius=.88
	env.ssao_intensity=1.62
	env.ssao_detail=.35
	env.adjustment_enabled=true
	env.adjustment_saturation=1.12
	env.adjustment_contrast=1.035
	env.glow_enabled=true
	env.glow_intensity=.16
	env.glow_hdr_threshold=1.15
	var world:=WorldEnvironment.new()
	world.environment=env
	add_child(world)
	sun.rotation_degrees=Vector3(-35,-48,0)
	sun.light_color=Color("#ffdeb1")
	sun.light_energy=1.04
	sun.shadow_enabled=true
	sun.directional_shadow_max_distance=38
	sun.shadow_blur=1.8
	add_child(sun)
	var fill:=DirectionalLight3D.new()
	fill.rotation_degrees=Vector3(-53,132,0)
	fill.light_color=Color("#beceda")
	fill.light_energy=.22
	add_child(fill)

func boundary(at: Vector3, dimensions: Vector3) -> void:
	footprints.append(Rect2(Vector2(at.x-dimensions.x*.5,at.z-dimensions.z*.5),Vector2(dimensions.x,dimensions.z)))
	var wall:=StaticBody3D.new()
	var collision:=CollisionShape3D.new()
	var box:=BoxShape3D.new()
	box.size=dimensions
	collision.shape=box
	wall.add_child(collision)
	wall.position=at
	add_child(wall)

func position_camera() -> void:
	var pitch:=deg_to_rad(PITCH)
	var boom:=Vector3(0,sin(pitch),cos(pitch)).rotated(Vector3.UP,deg_to_rad(YAW))*19.0
	camera.position=focus+boom
	camera.look_at(focus)

func _physics_process(dt: float) -> void:
	player.motion_input=controls.stick_value()
	for patch in bushes:
		if patch.visible:patch.advance(dt,player)
	market.tick(dt)

func set_wide_view(wide:bool,instant:=false)->void:
	overview=wide and market.campaign.sector>=3 and market.campaign.profile.overview
	target_camera_size=NORMAL_CAMERA_SIZE/(.75 if wide else 1.)
	if instant:camera.size=target_camera_size

func _process(dt: float) -> void:
	var target_focus:=player.position+Vector3(.05,.45,-1.15)
	if overview:
		var east:float=market.campaign.EAST[market.campaign.sector]
		var span:=Vector3(east+10.,4.,21.)
		var viewport_size:=get_viewport().get_visible_rect().size
		var width:=camera.basis.x.abs().dot(span)
		var height:=camera.basis.y.abs().dot(span)
		target_camera_size=maxf(height*1.35,width*viewport_size.y/maxf(viewport_size.x,1.)*1.10)
		target_focus=Vector3((east-10.)*.5,2.,2.)
	camera.size=lerpf(camera.size,target_camera_size,1.-exp(-10.*dt))
	focus=focus.lerp(target_focus,1-exp(-5*dt))
	position_camera()

func build_yard() -> void:
	var scenery := {
		"warehouse":Vector3(-5.65,0,-6.12), "apiary_hive":Vector3(6.7,0,-6.0),
		"well":Market.WELL,"fountain":Vector3(11,0,-5.75),
		"delivery_truck":Vector3(-8.99,0,.48)}
	for key in scenery:
		var at:Vector3=scenery[key]
		var view:=Library.place(self,key,at)
		if key=="delivery_truck":
			truck=view
			truck.rotation.y=PI/2
			continue
		if key=="apiary_hive":
			hive=view
			continue
		if key=="fountain":
			fountain_view=view
			continue
		var size:Vector3=Library.SIZE[key]
		boundary(at+Vector3.UP*.6,Vector3(size.x*.89,1.2,size.z*.88))
	Library.place(self,"barrow",Vector3(-3.85,0,-6.78)).rotation.y=-.67
	Library.place(self,"garden_barrel",Vector3(-7.12,0,-5.27))
	Library.place(self,"garden_barrel",Vector3(-7.23,0,-5.96)).scale=Vector3.ONE*.86
