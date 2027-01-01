extends RefCounted
## Pure presentation. No changes to the saved quality preset, movement,
## collection, work schedules or the number of paying customers.
const Road=preload("res://scripts/living15_road.gd")
const Ride=preload("res://scripts/living15_ride.gd")
const Art=preload("res://scripts/heirloom.gd")
const Lake=preload("res://scripts/living15_water.gd")
const Village=preload("res://scripts/living15_cafe.gd")
var g
var road:Node3D
var lake:Node3D
var cafe:Node3D
var elapsed:=0.
var detail_clock:=0.
var faces:=[]
var last_place:=-9
var pressure:=0.
var surplus:=0.
var reduction:=0
var preset:=-1
var target:=-1
var quality:=1
var auto:=true
var measure:=false
var tractor:Node3D
var steer:=[]
var last_yaw:=0.
var steer_angle:=0.
var prints:MultiMeshInstance3D
var stamps:=[]
var previous:=Vector3.INF
var track_color:=-1

func setup(game)->void:
	g=game
	measure=DisplayServer.get_name()!="headless" and not g.has_meta("filming")
	sync_settings()

func sync_settings()->void:
	var adaptive:bool=g.expansion.data.get("adaptive",true) if "expansion" in g else true
	if auto!=adaptive or preset!=g.graphics_level() or target!=g.frame_limit():
		auto=adaptive
		preset=g.graphics_level()
		target=g.frame_limit()
		quality=preset
		if reduction>0:g.apply_quality()
		reduction=0
		pressure=0.
		surplus=0.

func sample(dt:float)->void:
	if not auto or preset==0 or dt<=0. or dt>.25:return
	# Average overload time and require a longer stable interval to recover.
	# Short stalls while changing areas or loading models are ignored.
	var frame:=dt*minf(60.,target)
	pressure=clampf(pressure+dt*(1. if frame>1.335 else -1.6),0.,4.)
	surplus=clampf(surplus+dt*(1. if frame<1.135 else -2.35),0.,10.)
	if pressure>=3. and reduction<2:
		reduction+=1
	elif surplus>=8. and reduction>0:
		reduction-=1
	else:return
	pressure=0.
	surplus=0.
	quality=maxi(0,preset-reduction)
	if reduction==0:
		g.apply_quality()
		return
	var screen:Viewport=g.get_viewport()
	screen.mesh_lod_threshold=1.36 if reduction==1 else 2.5
	screen.msaa_3d=Viewport.MSAA_2X if quality>=1 else Viewport.MSAA_DISABLED
	var scale:float=[.75,.9,1.,1.][quality]
	if OS.get_name()=="Android" and quality<2:
		var pixels:Vector2i=g.get_window().size
		var budget:=1000000. if quality==0 else 2100000.
		scale=clampf(sqrt(budget/float(maxi(1,pixels.x*pixels.y))),.52,scale)
	screen.scaling_3d_scale=scale
	g.land.grass_quality(quality)
	g.sun.shadow_enabled=quality>0
	g.sun.directional_shadow_max_distance=[25.,43.,58.,72.][quality]

const PropLod33=preload("res://scripts/cast_prop_lod.gd")

func visible_faces(place:int)->void:
	# Rebuild the visibility list without reopening a blink halfway
	# through or waking a worker on each distance update.
	var previous_faces:=faces
	# Build at most one new prop per visibility tick on a cold market.
	var compact_count:=PropLod33.compact.size()
	var managed:={}
	faces=[g.player.body]
	if place==-1:
		var close:Vector3=g.focus+g.book.drag_draw
		var radius:float=[6.,10.,14.,21.][quality]
		for group in [g.market.visitors,g.market.workers]:
			for actor in group:
				if not is_instance_valid(actor) or actor.is_queued_for_deletion():continue
				var skin=actor.skin
				managed[skin]=true
				if not skin.animator or not skin.animator.active or not actor.is_visible_in_tree():continue
				var threshold:=radius+(0. if skin.distant else 1.7)
				var distant:bool=g.overview or g.camera.size>31. or actor.position.distance_squared_to(close)>threshold*threshold
				skin.distance_detail(distant)
				if skin.role=="customer":PropLod33.update(skin,g.camera.size,quality,PropLod33.compact.size()==compact_count)
				if not distant or actor.rest=="sleep":faces.append(skin)
		for artisan in g.market.artisans.values():
			if is_instance_valid(artisan) and artisan.is_visible_in_tree():faces.append(artisan)
		if is_instance_valid(g.town_life.sitting):faces.append(g.town_life.sitting)
	elif place==0:
		for person in g.valley.village.people:faces.append(person.node)
	elif place in [3,4,5]:
		for visitor in g.valley.outlands.hosts:
			if is_instance_valid(visitor) and visitor.has_method("blink"):faces.append(visitor)
	# Other residents include companions, diners, spectators, couriers
	# and the visitors walking around town. Only animate faces in this
	# world and this camera. The gallery has its own SubViewport.
	if not g.overview and g.camera.size<=31.:
		for person in g.get_tree().get_nodes_in_group(&"human_faces29"):
			if managed.has(person) or faces.has(person) or person.distant:continue
			if person.get_viewport()!=g.get_viewport() or not g.is_ancestor_of(person):continue
			if not person.is_visible_in_tree() or not person.animator or not person.animator.active:continue
			if g.camera.is_position_in_frustum(person.global_position+Vector3.UP):faces.append(person)
	for face in previous_faces:
		if is_instance_valid(face) and not faces.has(face):
			if face.has_method("pause_face"):face.pause_face()
			else:face.blink(false)

func drive(dt:float,lights:bool,calm:bool)->void:
	var machines=g.machines
	var riding:bool=machines.active=="tractor" and is_instance_valid(machines.rider)
	if riding:
		var yaw:float=g.player.look.rotation.y
		if not is_instance_valid(tractor) or tractor!=machines.rider:
			tractor=machines.rider
			Ride.lamps(tractor,.366,.865,1.289)
			steer.clear()
			last_yaw=yaw
			steer_angle=0.
			for wheel in machines.wheels:
				if wheel.position.z<.8:continue
				var axis:=Node3D.new()
				tractor.add_child(axis)
				axis.position=wheel.position
				wheel.reparent(axis,false)
				wheel.position=Vector3.ZERO
				steer.append(axis)
		tractor.get_node("Headlamps").visible=lights
		var turn:=clampf(angle_difference(last_yaw,yaw)*.173/maxf(.001,dt),-.52,.52)
		steer_angle=0. if calm else lerpf(steer_angle,turn,1.-exp(-dt*11.))
		last_yaw=yaw
		for axis in steer:axis.rotation.y=atan(tan(steer_angle)/(1.-axis.position.x*.66*tan(steer_angle)))
	var vehicle:Node3D=null
	if riding:vehicle=tractor
	elif g.market.daylife.towing:vehicle=g.market.daylife.cart
	tracks(dt,vehicle,.589 if riding else .47,calm or quality==0)

func tracks(dt:float,vehicle:Node3D,width:float,disabled:bool)->void:
	var mark:bool=is_instance_valid(vehicle) and not disabled
	if disabled:
		stamps.clear()
		previous=Vector3.INF
	if not mark and stamps.is_empty():
		if prints:prints.hide()
		previous=Vector3.INF
		return
	if not prints:
		prints=MultiMeshInstance3D.new()
		g.add_child(prints)
		prints.name="WheelTracks"
		prints.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		prints.multimesh=MultiMesh.new()
		prints.multimesh.transform_format=MultiMesh.TRANSFORM_3D
		prints.multimesh.instance_count=48
	prints.show()
	var r:int=g.market.campaign.region
	if track_color!=r:
		var ink:Color=[Color("#ae894e"),Color("#c79b61"),Color("#92b5c3")][r]
		var a:=Art.new()
		for s in [-1,1]:
			for j in [-1,1]:
				a.shape("box",Vector3(s+j*.068,0,0),Vector3(.158,.006,.071),ink,Vector3(0,j*.48,0))
		prints.multimesh.mesh=a.finish()
		track_color=r
	if mark:
		var at:=Vector3(vehicle.global_position.x,.079,vehicle.global_position.z)
		var dist:=at.distance_to(previous)
		if dist>.173:
			if dist<1.8:stamps.append([at,vehicle.global_rotation.y,width,1.])
			previous=at
	else:previous=Vector3.INF
	while stamps.size()>48:stamps.pop_front()
	for i in range(stamps.size()-1,-1,-1):
		var row:Array=stamps[i]
		row[3]-=dt*.47
		if row[3]<=0.:
			stamps.remove_at(i)
			continue
	for i in stamps.size():
		var row:Array=stamps[i]
		var axis:=Basis(Vector3.UP,row[1])*Basis.from_scale(Vector3(row[2],1.,smoothstep(0.,.61,row[3])))
		prints.multimesh.set_instance_transform(i,Transform3D(axis,row[0]))
	prints.multimesh.visible_instance_count=stamps.size()

func tick(dt:float)->void:
	if not g:return
	elapsed+=dt
	var c=g.market.campaign
	var calm:bool=c.profile.calm
	var place:int=g.valley.zone if g.estate.inside else -1
	if g.estate.inside and place==-1:place=-2
	if "expansion" in g and g.expansion.world.active:place=-3
	if measure and not g.has_meta("filming") and not g.get_tree().paused:sample(dt)
	detail_clock-=dt
	if detail_clock<=0. or place!=last_place:
		sync_settings()
		visible_faces(place)
		detail_clock=.24
		last_place=place
	for face in faces:
		if is_instance_valid(face):
			if face.has_method("play_face"):face.play_face(dt,calm)
			else:
				var phase:=float(face.get_instance_id()%349)*.01
				face.blink(not calm and fposmod(elapsed+phase,3.8+.41*sin(phase))<.122)
	var farm:=place==-1
	var in_view:bool=farm and (g.focus.z+g.book.drag_draw.z< -15.+g.camera.size*1.12 or g.overview)
	if in_view:
		if not road:
			road=Road.new()
			g.add_child(road)
			road.build(c.region)
		if not road.visible:
			road.show()
			road.process_mode=Node.PROCESS_MODE_INHERIT
		road.update(dt,g,quality,c.evening(),calm)
	elif road and road.visible:
		road.hide()
		road.process_mode=Node.PROCESS_MODE_DISABLED
	if farm:
		drive(dt,c.evening() or c.weather=="Дождь",calm)
	elif prints and prints.visible:tracks(dt,null,.47,true)
	if place==4 and not g.valley.editor.active:
		if not lake:
			lake=Lake.new()
			g.valley.map.add_child(lake)
			lake.build()
		lake.show()
		lake.update(dt,g,quality,calm)
	elif lake:lake.hide()
	if place==0 and not g.valley.editor.active:
		if not cafe:
			cafe=Village.new()
			g.valley.map.add_child(cafe)
			cafe.build()
		if not cafe.visible:
			cafe.show()
			cafe.process_mode=Node.PROCESS_MODE_INHERIT
		cafe.update(dt,g,quality,calm)
	elif cafe and cafe.visible:
		cafe.hide()
		cafe.process_mode=Node.PROCESS_MODE_DISABLED
