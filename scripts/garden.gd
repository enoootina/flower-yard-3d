extends Node3D
const District=preload("res://scripts/district_art.gd")
const Models = preload("res://scripts/procedural_meshes.gd")
const Farmer = preload("res://scripts/farmer.gd")
const Bush = preload("res://scripts/bush.gd")
const Controls = preload("res://scripts/controls.gd")
const Library = preload("res://scripts/model_library.gd")
const Market = preload("res://scripts/market.gd")
var market:=Market.new()
var paving:MeshInstance3D
var land:=Countryside.new()
var truck:Node3D
var hive:Node3D
var spray:MultiMeshInstance3D
var upper_jets:Array[Node3D]=[]
var fountain_view:Node3D
var sun:=DirectionalLight3D.new()
var footprints:Array[Rect2]=[]
var persist_trade:=true
var trade_save_path:=Market.SAVE
const Countryside = preload("res://scripts/countryside.gd")
const YAW := 28.0
const PITCH := 45.0
var player := Farmer.new()
var controls := Controls.new()
var camera := Camera3D.new()
var bushes: Array[Bush]=[]
const NORMAL_CAMERA_SIZE:=18.0
var target_camera_size:=NORMAL_CAMERA_SIZE
var overview:=false
var focus := Vector3.ZERO

var bud_meshes:Array[Mesh]=[]
var bloom_meshes:Array[Mesh]=[]
const PLANTING_ROWS:=[Vector2(-5.65,-.15),Vector2(-1.94,.04),Vector2(3.05,-.27),Vector2(8.55,-7.42),Vector2(13.0,-.52)]
const ROW_SECTORS:=[0,0,1,3,4]
var planted_rows:=0
var guide:=Node3D.new()
var guide_pin:MeshInstance3D
var route_marks:Array[MeshInstance3D]=[]
var route_cache:=PackedVector3Array()
var route_start:=Vector3.INF
var route_end:=Vector3.INF
var guide_clock:=0.
var guide_time:=0.


func plant_bush(kind:int,at:Vector3,sector:int,angle:=0.)->void:
	at=Market.expanded_position(at)
	var court:=Market.facility_at("fountain")+Vector3.FORWARD*1.15
	if Vector2(at.x-court.x,at.z-court.z).length()<2.70:
		at.z=lerpf(-10.60,-10.0,fposmod(at.x,.99))
	if not Market.clear_for_bush(at):
		push_error("Planting overlaps a workshop: "+str(at))
		return
	var bush:=Bush.new()
	add_child(bush)
	bush.position=at
	bush.rotation.y=angle+.13*sin(at.x*2.7+at.z)
	bush.set_meta("sector",sector)
	bush.plant(kind,bud_meshes[kind],bloom_meshes[kind])
	bush.regional_crop(District.region_of(self))
	bushes.append(bush)
	bush.cleared.connect(market.pest_reward)

func plant_rows(tier:int)->void:
	while planted_rows<tier:
		var start:Vector2=PLANTING_ROWS[planted_rows]
		for k in 3:
			var sector:=maxi(ROW_SECTORS[planted_rows],1 if k==2 else 0)
			plant_bush(k,Vector3(start.x+k*1.42,0,start.y),sector)
		planted_rows+=1

func _ready() -> void:
	make_light()
	add_child(land)
	paving=Models.instance(self,Models.new().terrain())
	for limits in [[Countryside.FARM.position.y,Countryside.TRUCK_Z-Countryside.GATE_HALF],[Countryside.TRUCK_Z+Countryside.GATE_HALF,Countryside.FARM.end.y]]:
		boundary(Vector3(Countryside.FARM.position.x,.75,(limits[0]+limits[1])*.5),Vector3(.32,1.5,limits[1]-limits[0]))
	var farm:=Countryside.FARM
	boundary(Vector3(farm.end.x,.75,farm.get_center().y),Vector3(.3,1.5,farm.size.y))
	boundary(Vector3(farm.get_center().x,.75,farm.position.y),Vector3(farm.size.x,1.5,.32))
	for side in [[farm.position.x,-1.7],[1.7,farm.end.x]]:
		boundary(Vector3((side[0]+side[1])*.5,.75,farm.end.y),Vector3(side[1]-side[0],1.5,.28))
	for k in 3:
		bud_meshes.append(Models.new().bush_crown(k,true))
		bloom_meshes.append(Models.new().bush_crown(k,false))
		for row in 2:
			for col in 3:
				var at:=Vector3(-4.9+k*3.70+(col-1)*.98+row*.26,0,-.78-row*.76+.12*sin(k+col))
				plant_bush(k,at,1 if k==2 else 0,.36*(col+row))
	# Keep legacy crop indices stable when relocating the two eastern beds.
	for sector in [1,2,3]:
		for i in 6:
			var at:=Vector3(4.79+(i%2)*1.02,0,-3.82+floori(i/2.)*1.16)
			if sector==2:at=Vector3(-2.20+i*1.4,0,-7.46)
			if sector==3:
				var east:Vector2=[Vector2(8.35,-3.65),Vector2(9.78,-3.85),Vector2(11.25,-3.7),Vector2(12.7,-2.62),Vector2(12.36,-4.18),Vector2(12.65,-7.38)][i]
				at=Vector3(east.x,0,east.y)
			plant_bush(i%3,at,sector)
	build_yard()
	land.garden_walks(Market.DOCK,Market.WELL)
	add_child(player)
	player.position=Vector3(-7.65,0,1.12)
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
	focus=player.position+Vector3(.05,.65,-1.15)
	position_camera()
	var hud:=CanvasLayer.new()
	add_child(hud)
	hud.add_child(controls)
	controls.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(market)
	market.save_path=trade_save_path
	market.start(self,persist_trade)
	var marker:=Models.new()
	for side in [-1,1]:
		marker.shape("box",Vector3(.125*side,.17,0),Vector3(.17,.48,.16),Color("#43d6dc"),Vector3(0,0,-.63*side))
	marker.shape("post",Vector3.UP*.43,Vector3(.19,.32,.16),Color("#fff2b0"))
	add_child(guide)
	guide_pin=Models.instance(guide,marker.finish())
	guide_pin.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var trail:=Models.new()
	for side in [-1,1]:
		trail.shape("box",Vector3(.085*side,0,0),Vector3(.085,.028,.29),Color("#fff0a8"),Vector3(0,-.55*side,0))
	var arrow_mesh:=trail.finish()
	for i in 3:
		var step:=Models.instance(self,arrow_mesh)
		step.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		step.hide()
		route_marks.append(step)
	guide.hide()

func refresh_guide()->void:
	var destination:=Vector3.INF
	var best:=INF
	var task:Vector3=market.demand_target()
	if task.is_finite():
		destination=task
		best=player.position.distance_squared_to(task)
	elif player.bundles.size()==Farmer.CAPACITY:
		for item in player.bundles:
			var kind:int=item.get_meta("kind")
			var site:=Vector3.INF
			if market.shops[kind].open and market.shops[kind].stock<market.display_capacity(kind):site=market.desk(kind)
			elif market.goods[kind]<market.LIMIT[market.storage_tier]:site=Market.DOCK
			var distance:=player.position.distance_squared_to(site)
			if distance<best:
				best=distance
				destination=site
	else:
		for bush in bushes:
			if market.protected_patch(bush) or not bush.visible or bush.infested or bush.age<bush.REGROW:continue
			var distance:=player.position.distance_squared_to(bush.position)
			if distance<best:
				best=distance
				destination=bush.position
	guide.visible=not has_meta("filming") and destination.is_finite() and best>2.1 and not overview and not controls.modal_open()
	if guide.visible:
		var high:=destination+Vector3.UP*1.28
		if camera.is_position_in_frustum(high):
			guide.position=high
			guide.rotation=Vector3(0,deg_to_rad(YAW),0)
		else:
			var toward:=player.position.direction_to(destination)
			guide.position=player.position+toward*1.35+Vector3.UP*.43
			guide.rotation=Vector3(-PI*.5,atan2(toward.x,toward.z),0)

	# Three ground arrows show the first turns around buildings. Cache until
	# the player moves a metre or switches destinations.
	var show_route:=guide.visible and task.is_finite() and best>9.
	var map:=market.routes.get_navigation_map()
	if show_route and NavigationServer3D.map_get_iteration_id(map)>0:
		if destination!=route_end or player.position.distance_squared_to(route_start)>1.:
			route_start=player.position
			route_end=destination
			route_cache=NavigationServer3D.map_get_path(map,route_start,route_end,true)
	else:
		route_cache.clear()
		route_end=Vector3.INF
	for i in route_marks.size():
		var marker:=route_marks[i]
		marker.hide()
		var distance:=1.15+.76*i
		var point:=player.position
		for j in range(1,route_cache.size()):
			var edge:=route_cache[j]-point
			var length:=edge.length()
			if length>distance:
				var forward:=edge/length
				marker.position=point+forward*distance+Vector3.UP*.11
				marker.rotation.y=atan2(forward.x,forward.z)
				marker.show()
				break
			distance-=length
			point=route_cache[j]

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
	env.ambient_light_color=Color("#b9d1da")
	env.ambient_light_energy=.31
	env.tonemap_mode=Environment.TONE_MAPPER_ACES
	env.tonemap_exposure=.83
	env.fog_enabled=true
	env.fog_light_color=Color("#f4cba3")
	env.fog_density=.0019
	env.fog_sky_affect=.46
	env.tonemap_white=4.0
	env.ssao_enabled=not OS.has_feature("mobile")
	env.ssao_radius=.88
	env.ssao_intensity=1.62
	env.ssao_detail=.35
	env.adjustment_enabled=true
	env.adjustment_saturation=1.025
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
	sun.directional_shadow_max_distance=58
	sun.shadow_blur=1.8
	add_child(sun)
	var fill:=DirectionalLight3D.new()
	fill.rotation_degrees=Vector3(-53,132,0)
	fill.light_color=Color("#beceda")
	fill.light_energy=.17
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
	var boom:=Vector3(0,sin(pitch),cos(pitch)).rotated(Vector3.UP,deg_to_rad(YAW))*(34.0 if overview else 19.0)
	camera.position=focus+boom
	camera.look_at(focus)

func _physics_process(dt: float) -> void:
	if market.region_menu and market.region_menu.modal.visible and market.region_menu.page in ["Настройки","Экспедиции","Новый сезон","С возвращением"]:
		player.motion_input=Vector2.ZERO
		return
	player.motion_input=controls.stick_value()
	for patch in bushes:
		if patch.visible:patch.advance(dt,player,not market.protected_patch(patch))
	market.tick(dt)
	guide_clock-=dt
	if guide_clock<=0:
		guide_clock=.16
		refresh_guide()
	guide_time+=dt
	guide_pin.position.y=.14*sin(guide_time*3.6)
	guide_pin.rotation.y=0.

func set_wide_view(wide:bool,instant:=false)->void:
	overview=wide and market.campaign.sector>=3 and market.campaign.profile.overview
	target_camera_size=NORMAL_CAMERA_SIZE/(.75 if wide else 1.)
	if instant:camera.size=target_camera_size

func _process(dt: float) -> void:
	if spray and fountain_view.visible:
		spray.visible=market.campaign.fountain==3
		var burst:=float(market.campaign.celebration)
		var phase:=7.-burst
		spray.scale=Vector3(1.,.32+.68*smoothstep(.3,2.5,phase),1.) if burst>0. else Vector3.ONE
		for i in upper_jets.size():
			var jet:Node3D=upper_jets[i]
			var rise:=smoothstep(1.6+i*.8,2.6+i*.8,phase) if burst>0 else 1.
			jet.visible=spray.visible and rise>.01
			jet.scale=Vector3(.68-i*.22,(.89+i*.20)*maxf(.02,rise),.68-i*.22)
	var opening:bool=market.campaign.level==0 and market.campaign.sold[0]==0
	var target_focus:=player.position+(Vector3(.10,.65,.88) if opening else Vector3(.05,.65,-1.15))
	if opening:
		var yard_center:=Vector3(-8.1,.65,1.75)
		target_focus=target_focus.lerp(yard_center,.35*(1.-smoothstep(3.,7.,player.position.distance_to(yard_center))))
	var screen:=get_viewport().get_visible_rect().size
	target_focus+=player.velocity.limit_length(4.)*(.46 if screen.x/screen.y<.56 else .20)
	if is_instance_valid(market.daylife.watch):target_focus=market.daylife.watch.position+Vector3.UP*.8
	if overview:
		var east:float=market.campaign.EAST[market.campaign.sector]
		var span:=Vector3(east+14.,4.,30.)
		var viewport_size:=get_viewport().get_visible_rect().size
		var width:=camera.basis.x.abs().dot(span)
		var height:=camera.basis.y.abs().dot(span)
		target_camera_size=minf(78.,maxf(height*1.14,width*viewport_size.y/maxf(viewport_size.x,1.)*1.04))
		target_focus=Vector3((east-14.)*.5,2.,3.)
	if market.campaign.celebration>0:
		var t:=7.-float(market.campaign.celebration)
		var mix_amount:=smoothstep(0.,1.1,t)*(1.-smoothstep(5.5,7.,t))
		target_focus=target_focus.lerp(fountain_view.position+Vector3(0,1.,1.4),mix_amount)
		target_camera_size=lerpf(NORMAL_CAMERA_SIZE,23.,mix_amount)
	if market.campaign.celebration<=0 and not overview:target_camera_size=NORMAL_CAMERA_SIZE/(.75 if market.campaign.profile.wide_view else 1.)
	if market.daylife.photo_time>0:
		target_focus=fountain_view.position+Vector3.BACK*2.
		target_camera_size=17.
	if has_meta("filming"):target_camera_size=12.8
	camera.size=lerpf(camera.size,target_camera_size,1.-exp(-10.*dt))
	focus=focus.lerp(target_focus,1-exp(-5*dt))
	position_camera()

func build_yard() -> void:
	var scenery := {
		"warehouse":Market.DOCK+Vector3.FORWARD*1.61, "apiary_hive":Market.facility_at("hive")+Vector3(-.3,0,-.3),
		"well":Market.WELL,"fountain":Market.facility_at("fountain")+Vector3.FORWARD*1.15,
		"delivery_truck":Vector3(-13.49,0,Countryside.TRUCK_Z)}
	for key in scenery:
		var at:Vector3=scenery[key]
		var view:=Library.place(self,key,at)
		if key=="warehouse":view.add_to_group("yard_roof")
		if key=="delivery_truck":
			truck=view
			truck.rotation.y=PI/2
			continue
		if key=="apiary_hive":
			hive=view
			continue
		if key=="fountain":
			fountain_view=view
			spray=Market.Props.fountain_spray()
			view.add_child(spray)
			for i in 2:
				var tier:=Market.Props.fountain_spray()
				view.add_child(tier)
				tier.position.y=.38+i*.42
				upper_jets.append(tier)
			continue
		var size:Vector3=Library.SIZE[key]
		boundary(at+Vector3.UP*.6,Vector3(size.x*.89,1.2,size.z*.88))
	var porch:=Models.new()
	for i in 9:
		var cloth:=Color("#57a49b") if i%2==0 else Color("#ffdfaa")
		porch.shape("box",Vector3(-5.65+(i-4)*.27,1.40,-4.96),Vector3(.274,.085,.67),cloth,Vector3(.22,0,0))
		porch.shape("round",Vector3(-5.65+(i-4)*.27,1.26,-4.63),Vector3(.29,.22,.11),cloth)
	var barn_shift:=Market.DOCK-Vector3(-5.65,0,-4.51)
	Models.instance(self,porch.finish(),barn_shift)
	Library.place(self,"barrow",Vector3(-3.85,0,-6.78)+barn_shift).rotation.y=-.67
	Library.place(self,"garden_barrel",Vector3(-7.12,0,-5.27)+barn_shift)
	Library.place(self,"garden_barrel",Vector3(-7.23,0,-5.96)+barn_shift).scale=Vector3.ONE*.86

func mark_nectar_strip()->void:
	var plots:=bushes.duplicate()
	var hive:Vector3=Market.facility_at("hive")
	plots=plots.filter(func(b):return int(b.get_meta("sector",0))<=market.campaign.sector)
	plots.sort_custom(func(a,b):return a.position.distance_squared_to(hive)<b.position.distance_squared_to(hive))
	for b in bushes:b.set_meta("nectar",false)
	for i in mini(6,plots.size()):plots[i].set_meta("nectar",true)
