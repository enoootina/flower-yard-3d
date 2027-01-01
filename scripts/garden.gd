extends Node3D
const District=preload("res://scripts/district_art.gd")
const Models = preload("res://scripts/procedural_meshes.gd")
const Farmer = preload("res://scripts/farmer.gd")
const Bush = preload("res://scripts/bush.gd")
const Controls = preload("res://scripts/controls.gd")
const Library = preload("res://scripts/model_library.gd")
const Market = preload("res://scripts/market.gd")
var edition=preload("res://scripts/edition16.gd").new()
var first17=preload("res://scripts/first17.gd").new()
var market:=Market.new()
var fair:=preload("res://scripts/fairground.gd").new()
var book:=preload("res://scripts/field_guide.gd").new()
var valley:=preload("res://scripts/valley.gd").new()
var voyage:=preload("res://scripts/voyage.gd").new()
var machines:=preload("res://scripts/machinery.gd").new()
var estate:=preload("res://scripts/retreat.gd").new()
var paving:MeshInstance3D
var land:=Countryside.new()
var truck:Node3D
var hive:Node3D
var spray:MultiMeshInstance3D
var upper_jets:Array[Node3D]=[]
var fountain_view:Node3D
var sun:=DirectionalLight3D.new()
var fill:=DirectionalLight3D.new()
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
var showers:=Node3D.new()
var wildlife:=preload("res://scripts/wildlife.gd").new()
var climate:=preload("res://scripts/farm_climate.gd").new()
var town_life:=preload("res://scripts/town_life.gd").new()
var guide_time:=0.
var effects:=preload("res://scripts/field_effects.gd").new()
var pause_menu:=preload("res://scripts/game_pause.gd").new()
var porch27:=preload("res://scripts/porch27.gd").new()
var panorama:=preload("res://scripts/panorama.gd").new()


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
	if machines.is_inside_tree():machines.fit_plant(bush)
	bush.cleared.connect(market.pest_reward)
	bush.plucked.connect(effects.scatter)

func plant_rows(tier:int)->void:
	while planted_rows<tier:
		var start:Vector2=PLANTING_ROWS[planted_rows]
		for k in 3:
			var sector:=maxi(ROW_SECTORS[planted_rows],1 if k==2 else 0)
			plant_bush(k,Vector3(start.x+k*1.42,0,start.y),sector)
		planted_rows+=1

var expansion=preload("res://scripts/expansion15.gd").new()
var living15=preload("res://scripts/living15.gd").new()

func _ready() -> void:
	# Initialise the region before constructing roofs, seasonal trees and fences.
	if persist_trade:
		var region_save:=ConfigFile.new()
		if region_save.load(trade_save_path)==OK:set_meta("yard_region",region_save.get_value("atlas","region",0))
	call_deferred("apply_quality")
	make_light()
	add_child(land)
	paving=MeshInstance3D.new()
	paving.name="GardenFlagstones"
	paving.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(paving)
	for limits in [[Countryside.FARM.position.y,Countryside.TRUCK_Z-Countryside.GATE_HALF],[Countryside.TRUCK_Z+Countryside.GATE_HALF,Countryside.FARM.end.y]]:
		boundary(Vector3(Countryside.FARM.position.x,.75,(limits[0]+limits[1])*.5),Vector3(.32,1.5,limits[1]-limits[0]))
	var farm:=Countryside.FARM
	boundary(Vector3(farm.end.x,.75,farm.get_center().y),Vector3(.3,1.5,farm.size.y))
	boundary(Vector3(farm.get_center().x,.75,farm.position.y),Vector3(farm.size.x,1.5,.32))
	for side in [[farm.position.x,-1.7],[1.7,Countryside.Roads.GATES[1]-1.7],[Countryside.Roads.GATES[1]+1.7,farm.end.x]]:
		boundary(Vector3((side[0]+side[1])*.5,.75,farm.end.y),Vector3(side[1]-side[0],1.5,.28))
	for k in 3:
		bud_meshes.append(preload("res://scripts/corolla27.gd").garden(k,true))
		bloom_meshes.append(preload("res://scripts/corolla27.gd").garden(k,false))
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
	make_showers()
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
	estate.setup(self)
	wildlife.setup(self)
	effects.setup(self)
	town_life.setup(self)
	machines.setup(self)
	climate.setup(self)
	porch27.setup(self)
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
	voyage.setup(self)
	fair.setup(self)
	book.setup(self)
	valley.setup(self)
	panorama.setup(self)
	pause_menu.setup(self)
	expansion.setup(self)
	living15.setup(self)
	edition.setup(self)
	first17.setup(self)
	get_viewport().size_changed.connect(valley.editor.frame)
	get_viewport().size_changed.connect(fit_window,CONNECT_DEFERRED)
	if get_tree().current_scene==self and DisplayServer.get_name()!="headless":
		cover_first_draw()

func cover_first_draw()->void:
	# The mobile renderer may show bone attachments before the first skin
	# buffer reaches the GPU. Keep a single opaque frame over the new scene.
	var layer:=CanvasLayer.new()
	layer.layer=70
	add_child(layer)
	var field:=ColorRect.new()
	field.color=Color("#134e43")
	field.mouse_filter=Control.MOUSE_FILTER_IGNORE
	layer.add_child(field)
	field.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	await RenderingServer.frame_post_draw
	if is_inside_tree() and is_instance_valid(layer):layer.queue_free()

func refresh_guide()->void:
	var destination:=Vector3.INF
	var best:=INF
	var task:Vector3=market.demand_target()
	if first17.pin().is_finite():task=first17.pin()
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
	guide.visible=not book.porch_arrived and market.daylife.departure_time<=0. and not has_meta("filming") and destination.is_finite() and best>(.17 if market.campaign.focus.is_finite() else 2.1) and not overview and not controls.modal_open()
	if guide.visible:
		var high:=destination+Vector3.UP*1.28
		if market.pads.has("gate") and destination.is_equal_approx(market.pads.gate.position) and camera.is_position_in_frustum(destination):
			# The enamel threshold already marks this exact stop.
			guide.hide()
		elif camera.is_position_in_frustum(high):
			guide.position=high
			guide.rotation=Vector3(0,player.camera_yaw,0)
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
	env.ambient_light_energy=.36
	env.tonemap_mode=Environment.TONE_MAPPER_ACES
	env.tonemap_exposure=.88
	env.fog_enabled=true
	env.fog_light_color=Color("#f4cba3")
	env.fog_density=.0019
	env.fog_sky_affect=.46
	env.tonemap_white=4.0
	env.ssao_enabled=RenderingServer.get_current_rendering_method()=="forward_plus" and not OS.has_feature("mobile")
	env.ssao_radius=.88
	env.ssao_intensity=1.62
	env.ssao_detail=.35
	env.adjustment_enabled=true
	env.adjustment_saturation=1.075
	env.adjustment_contrast=1.042
	env.glow_enabled=true
	env.glow_intensity=.48
	env.glow_hdr_threshold=.91
	var world:=WorldEnvironment.new()
	world.environment=env
	add_child(world)
	sun.rotation_degrees=Vector3(-35,-48,0)
	sun.light_color=Color("#ffdeb1")
	sun.light_energy=1.04
	sun.shadow_enabled=true
	sun.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.shadow_bias=.046
	sun.shadow_normal_bias=.85
	sun.shadow_opacity=.78
	sun.directional_shadow_max_distance=58
	sun.shadow_blur=1.8
	add_child(sun)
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
	# Ease down to the height of the facade when the player zooms in.
	# Normal, overview, indoor and district cameras keep their framing.
	var size_now:float=book.zoom_draw if book.zoom_draw>0. and not has_meta("filming") else camera.size
	var close:float=1.-smoothstep(8.06,14.01,size_now)
	if estate.inside or overview or valley.editor.active or expansion.world.active:close=0.
	var pitch:=deg_to_rad(lerpf(PITCH,24.5,close))
	var yaw:=deg_to_rad(lerpf(YAW,19.5,close))+book.orbit
	player.camera_yaw=yaw
	var radius:=64.0 if overview or valley.editor.active else maxf(19.,maxf(camera.size,book.zoom_draw)*.84)
	var boom:=Vector3(0,sin(pitch),cos(pitch)).rotated(Vector3.UP,yaw)*radius
	camera.position=focus+boom
	camera.look_at(focus)
	book.apply()
	if market and market.daylife.m and not market.daylife.awnings.is_empty():market.daylife.behind_shop()
	# Limit orthographic depth to the portion of the ground that can be seen.
	# Keep stable bands during pinch zoom so shadow texels do not crawl.
	var depth:=radius+camera.size*.5+12.
	camera.far=56. if depth<=56. else (96. if depth<=96. else maxf(176.,depth))

func _physics_process(dt: float) -> void:
	if market.region_menu and market.region_menu.modal.visible and market.region_menu.page in ["Настройки","Экспедиции","Новый сезон","С возвращением"]:
		player.motion_input=Vector2.ZERO
		return
	player.motion_input=controls.stick_value()
	if valley.kit.photo:
		player.motion_input=Vector2.ZERO
		return
	# Start the local day before the first transaction, including away shifts.
	estate.sync_calendar()
	if market.campaign.guild.active():market.campaign.guild.state.elapsed+=dt
	expansion.tick(dt)
	edition.tick(dt)
	first17.tick(dt)
	valley.passive(dt)
	if expansion.world.active or valley.zone>=0:estate.timers(dt)
	if expansion.world.active:
		market.growth.tick(dt)
		expansion.world.tick(dt)
		return
	if valley.zone>=0:
		valley.tick(dt)
		return
	if voyage.active:
		voyage.tick(dt)
		return
	estate.tick(dt)
	if estate.inside or estate.chosen>=0:
		machines.dismount()
		market.growth.tick(dt)
		return
	if market.daylife.departure_time>0. and player.motion_input.length_squared()>.04:
		market.daylife.clear_departure()
	machines.tick(dt)
	for patch in bushes:
		if patch.visible:patch.advance(dt,player,not market.campaign.porch_light and machines.active=="" and not market.protected_patch(patch))
	market.tick(dt)
	effects.tick(dt)
	fair.tick(dt)
	guide_clock-=dt
	if guide_clock<=0:
		guide_clock=.16
		refresh_guide()
	guide_time+=dt
	guide_pin.position.y=.14*sin(guide_time*3.6)
	guide_pin.rotation.y=0.

func graphics_level()->int:
	var prefs:Dictionary=market.campaign.profile
	if prefs.get("battery",false):return 0
	if prefs.get("ultra",false):return 3
	return clampi(int(prefs.get("detail",1)),0,2)

func frame_limit()->int:
	var prefs:Dictionary=market.campaign.profile
	if prefs.get("battery",false):return 30
	var cap:=int(prefs.get("fps",60))
	return cap if cap in [30,60,90,120] else 60

func apply_quality()->void:
	var prefs:Dictionary=market.campaign.profile
	var quality:=graphics_level()
	var limit:=frame_limit()
	if not has_meta("filming") and DisplayServer.get_name()!="headless":Engine.max_fps=limit
	var viewport:=get_viewport()
	viewport.scaling_3d_scale=.64 if prefs.get("battery",false) else [.75,.9,1.,1.][quality]
	viewport.msaa_3d=[Viewport.MSAA_DISABLED,Viewport.MSAA_2X,Viewport.MSAA_4X,Viewport.MSAA_4X][quality]
	land.grass_quality(quality)
	sun.shadow_enabled=quality>0
	sun.directional_shadow_max_distance=[25.,43.,58.,72.][quality]
	sun.shadow_blur=1.45 if quality<2 else 1.8
	viewport.mesh_lod_threshold=.55 if quality==3 else (2.5 if quality==0 else 1.)
	fit_window()

func make_showers()->void:
	add_child(showers)
	showers.hide()
	var stone:=preload("res://scripts/heirloom.gd").new()
	var sky:=Color("#80b8c5")
	stone.orb(Vector3.ZERO,1.47,.012,.741,sky)
	stone.orb(Vector3(.403,0,.108),.841,.015,.673,sky.lightened(.03))
	stone.orb(Vector3(-.461,.006,.029),.277,.009,.071,Color("#d7eef6"))
	var surface:=stone.finish()
	var ring:=TorusMesh.new()
	ring.inner_radius=.275
	ring.outer_radius=.302
	ring.rings=18
	ring.ring_segments=4
	var mat:=StandardMaterial3D.new()
	mat.albedo_color=Color("#d0effc")
	mat.roughness=.18
	ring.material=mat
	for i in 12:
		var patch:=Models.instance(showers,surface,Vector3(-10.68+3.1*i,.071,2.1+fposmod(i*1.78,1.68)))
		patch.rotation.y=.27*sin(i*2.35)
		patch.scale=Vector3.ONE*(.64+.35*absf(sin(i)))
		patch.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var ripple:=Models.instance(patch,ring,Vector3(.18,.012,0))
		ripple.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func set_wide_view(wide:bool,instant:=false)->void:
	overview=wide and market.campaign.sector>=3 and market.campaign.profile.overview
	target_camera_size=NORMAL_CAMERA_SIZE/(.75 if wide else 1.)
	if instant:
		camera.size=target_camera_size
		market.sync_visible_actors()

var signs25=preload("res://scripts/signs25.gd").new()
func _process(dt: float) -> void:
	living15.tick(dt)
	book.tick_camera(dt)
	if expansion.world.active:
		expansion.world.animate(dt)
		return
	panorama.draw_world(dt)
	if estate.inside:
		if valley.zone>=0:valley.animate(dt)
		elif voyage.active:voyage.animate(dt)
		else:estate.animate(dt)
		return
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
	if is_instance_valid(market.growth.preview) and not market.campaign.profile.calm:
		target_focus=market.growth.preview.position+Vector3.UP*.96
	if overview:
		var east:float=market.campaign.EAST[market.campaign.sector]
		var span:=Vector3(east+14.,4.,39.5)
		var viewport_size:=get_viewport().get_visible_rect().size
		var width:=camera.basis.x.abs().dot(span)
		var height:=camera.basis.y.abs().dot(span)
		target_camera_size=maxf(height*1.14,width*viewport_size.y/maxf(viewport_size.x,1.)*1.04)
		target_focus=Vector3((east-12.69)*.5,2.,3.51)
	if market.campaign.celebration>0:
		var t:=7.-float(market.campaign.celebration)
		var mix_amount:=smoothstep(0.,1.1,t)*(1.-smoothstep(5.5,7.,t))
		target_focus=target_focus.lerp(fountain_view.position+Vector3(0,1.,1.4),mix_amount)
		target_camera_size=lerpf(NORMAL_CAMERA_SIZE,23.,mix_amount)
	if market.campaign.celebration<=0 and not overview:target_camera_size=NORMAL_CAMERA_SIZE/(.75 if market.campaign.profile.wide_view else 1.)
	if market.daylife.photo_time>0:
		target_focus=fountain_view.position+Vector3.BACK*2.
		target_camera_size=17.
	if has_meta("filming"):
		target_camera_size=get_meta("shot_size",12.8)
		if has_meta("shot_focus"):target_focus=get_meta("shot_focus")
	if market.daylife.departure_time>0. and not market.campaign.profile.calm:
		var remaining:float=market.daylife.departure_time
		var amount:=smoothstep(0.,.78,remaining)*smoothstep(0.,.65,6.-remaining)
		var train_size:=clampf(9.55*screen.y/maxf(1.,screen.x),10.7,24.)
		target_focus=target_focus.lerp(Vector3(-5.65,.78,20.35),amount)
		target_camera_size=lerpf(target_camera_size,train_size,amount)
	if edition.ready and not overview and not has_meta("filming") and not estate.inside and not valley.editor.active and not voyage.active and market.campaign.celebration<=0.:
		target_camera_size*=edition.touch.zoom()
	camera.size=lerpf(camera.size,target_camera_size,1.-exp(-10.*dt))
	focus=focus.lerp(target_focus,1-exp(-5*dt))
	position_camera()
	market.sync_visible_actors()
	market.fit_fixed_signs()
	# Refresh the ticket before culling so a turn of the camera or a change
	# of destination can bring a hidden label back on the very next frame.
	if market.truck_sign and market.freight_open():
		market.truck_sign.visible=true
		market.truck_sign.get_meta("board").visible=true
	market.fit_manifest()
	signs25.display(self)
	if book.porch_arrived:
		market.depot_plate.hide()
		market.depot_plate.lettering.hide()
		market.treasury.signboard.hide()
		market.treasury.signboard.lettering.hide()
		climate.sign_text.hide()

func build_yard() -> void:
	var scenery := {
		"warehouse":Market.DOCK+Vector3.FORWARD*1.61, "apiary_hive":Market.facility_at("hive")+Vector3(-.3,0,-.3),
		"well":Market.WELL,"fountain":Market.facility_at("fountain")+Vector3.FORWARD*1.15,
		"delivery_truck":Vector3(-13.49,0,Countryside.TRUCK_Z)}
	for key in scenery:
		var at:Vector3=scenery[key]
		# The region is loaded after collision layout. Keep the barn footprint
		# here and attach its custom exterior and the hive after restore.
		if key=="warehouse":
			var bounds:Vector3=Library.SIZE[key]
			boundary(at+Vector3.UP*.6,Vector3(bounds.x*.89,1.2,bounds.z*.88))
			continue
		if key=="apiary_hive":
			hive=Node3D.new()
			add_child(hive)
			hive.position=at
			continue
		var view:=Library.place(self,key,at)
		if key=="delivery_truck":
			truck=view
			truck.rotation.y=PI/2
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

func mark_nectar_strip()->void:
	var plots:=bushes.duplicate()
	var hive:Vector3=Market.facility_at("hive")
	plots=plots.filter(func(b):return int(b.get_meta("sector",0))<=market.campaign.sector)
	plots.sort_custom(func(a,b):return a.position.distance_squared_to(hive)<b.position.distance_squared_to(hive))
	for b in bushes:b.set_meta("nectar",false)
	for i in mini(6,plots.size()):plots[i].set_meta("nectar",true)

# Keep labels crisp on foldables. Scale only the 3D buffer, leaving the 2D
# interface at native resolution. High detail stays at the requested scale.
func fit_window()->void:
	if not is_inside_tree() or get_viewport()!=get_window():return
	var window:=get_window()
	var dims:=window.size
	if dims.x<=0 or dims.y<=0:return
	var target:=Vector2i(1770,1380) if dims.x>dims.y else Vector2i(1080,1920)
	var size_preference:=clampi(int(market.campaign.profile.get("ui15",1)),0,2)
	if size_preference==0:target=Vector2i(Vector2(target)*1.17)
	elif size_preference==2:target=Vector2i(1640,1250) if dims.x>dims.y else Vector2i(1024,1710)
	if window.content_scale_size!=target:window.content_scale_size=target
	if OS.get_name()=="Android":
		var detail:=graphics_level()
		if detail<2:
			var battery:bool=market.campaign.profile.get("battery",false)
			var budget:=730000. if battery else (1000000. if detail==0 else 2100000.)
			var ceiling:=.64 if battery else (.75 if detail==0 else .9)
			window.scaling_3d_scale=clampf(sqrt(budget/float(dims.x*dims.y)),.43 if battery else .52,ceiling)
		else:window.scaling_3d_scale=1.
