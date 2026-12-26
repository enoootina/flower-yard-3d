extends Node3D
const Models = preload("res://scripts/procedural_meshes.gd")
const Farmer = preload("res://scripts/farmer.gd")
const Bush = preload("res://scripts/bush.gd")
const Controls = preload("res://scripts/controls.gd")
const Library = preload("res://scripts/model_library.gd")
const Resident = preload("res://scripts/yard_resident.gd")
const Countryside = preload("res://scripts/countryside.gd")
const YAW := 28.0
const PITCH := 48.0
var player := Farmer.new()
var controls := Controls.new()
var camera := Camera3D.new()
var bushes: Array[Bush]=[]
var focus := Vector3.ZERO

func _ready() -> void:
	make_light()
	add_child(Countryside.new())
	Models.instance(self,Models.new().terrain())
	for axis in [-1,1]:
		boundary(Vector3(axis*8.01,.75,0),Vector3(.32,1.5,16.3))
		boundary(Vector3(0,.75,axis*7.85),Vector3(16.3,1.5,.32))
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
	full.position=Vector3(0,3.55,0)
	full.visible=false
	player.add_child(full)
	player.inventory_changed.connect(func(count: int):
		full.visible=count==Farmer.CAPACITY
		controls.set_count(count))
	add_child(camera)
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	camera.size=18.0
	camera.current=true
	focus=player.position+Vector3(.05,.45,-1.15)
	position_camera()
	var hud:=CanvasLayer.new()
	add_child(hud)
	hud.add_child(controls)
	controls.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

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
	var sun:=DirectionalLight3D.new()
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
		patch.advance(dt,player)

func _process(dt: float) -> void:
	focus=focus.lerp(player.position+Vector3(.05,.45,-1.15),1-exp(-5*dt))
	position_camera()

func build_yard() -> void:
	var scenery := {
		"warehouse":Vector3(-5.65,0,-6.12), "apiary_hive":Vector3(5.9,0,-5.95),
		"stall_base":Vector3(3.2,0,4.85), "well":Vector3(6.7,0,.1),
		"fountain":Vector3(-1.6,0,5.75), "delivery_truck":Vector3(-6.0,0,4.9)}
	for key in scenery:
		var at: Vector3=scenery[key]
		Library.place(self,key,at)
		var size: Vector3=Library.SIZE[key]
		boundary(at+Vector3.UP*.6,Vector3(size.x*.89,1.2,size.z*.88))
	Library.place(self,"barrow",Vector3(-3.52,0,-6.50)).rotation.y=-.67
	Library.place(self,"bushel",Vector3(4.95,0,4.76)).rotation.y=.22
	Library.place(self,"bushel",Vector3(5.43,0,4.94)).rotation.y=-.15
	Library.place(self,"garden_barrel",Vector3(-7.12,0,-5.27))
	Library.place(self,"garden_barrel",Vector3(-7.23,0,-5.96)).scale=Vector3.ONE*.86
	yard_signals(scenery.stall_base)
	resident("gatherer",[Vector3(-3.9,0,-4.75),Vector3(-.2,0,-4.75)],1.2)
	resident("porter",[Vector3(-6.8,0,-.55),Vector3(-6.8,0,2.95)],2.8)
	resident("seller",[Vector3(2.72,0,3.55),Vector3(3.78,0,3.55)],2.0)
	resident("customer",[Vector3(.32,0,6.35),Vector3(3.2,0,6.35)],.7)

func resident(role: String, stops: PackedVector3Array, delay: float) -> void:
	var npc:=Resident.new()
	add_child(npc)
	npc.setup(role,stops,delay)

func yard_signals(stall: Vector3) -> void:
	var bubble:=Sprite3D.new()
	bubble.texture=preload("res://art/peony_order.svg")
	bubble.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	bubble.pixel_size=.0076
	bubble.shaded=false
	bubble.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bubble.position=stall+Vector3(0,2.22,0)
	add_child(bubble)
	var bob:=bubble.create_tween().set_loops().set_trans(Tween.TRANS_SINE)
	bob.tween_property(bubble,"position:y",bubble.position.y+.09,1.25)
	bob.tween_property(bubble,"position:y",bubble.position.y,1.25)
	var glow:=ShaderMaterial.new()
	glow.shader=preload("res://shaders/build_plot.gdshader")
	for at in [Vector3(1.15,.016,-.20),Vector3(6.10,.016,5.32)]:
		var tile:=PlaneMesh.new()
		tile.size=Vector2(1.7,1.38)
		tile.material=glow
		var plot:=Models.instance(self,tile,at)
		plot.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
