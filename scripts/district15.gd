extends RefCounted
## Only the neighbourhood the player is visiting exists in the scene tree.
## Coordinates given to the map and pathfinder are local to that neighbourhood.
const Art=preload("res://scripts/district15_art.gd")
const Folio=preload("res://scripts/folio.gd")
const Fleet=preload("res://scripts/district15_fleet.gd")
const Wildlife=preload("res://scripts/ranch_art.gd")
const Garden=preload("res://scripts/hanami_art.gd")
const Person=preload("res://scripts/character_visual.gd")
const ORIGIN:=Vector3(354.,0,282.)
const BOUNDS:=Rect2(-26,-20,52,40)
const ZONES:=["Солнечные сады","Луговая слобода","Курорт у озера","Торговый квартал","Железнодорожный узел","Гавань и аэропорт","Дворцовый парк"]
const SITES:=[[8,9,10,11,22],[12,13,17,19],[14,15,20,21],[16,18,30,33],[23,24,25],[26,27,29],[28,31,32,34]]
const LOCATIONS:=[
	[Vector2(0,-10),Vector2(-16,-9),Vector2(16,-10),Vector2(-9,8),Vector2(9,8)],
	[Vector2(-13,-10),Vector2(10,-10),Vector2(-9,8),Vector2(12,8)],
	[Vector2(-12,-8),Vector2(11,-8),Vector2(-9,8),Vector2(11,8)],
	[Vector2(-13,-10),Vector2(10,-10),Vector2(-9,8),Vector2(11,8)],
	[Vector2(-15,-8),Vector2(0,-8),Vector2(15,-8)],
	[Vector2(-13,-8),Vector2(12,-8),Vector2(1,7)],
	[Vector2(0,-11),Vector2(-16,-10),Vector2(-9,8),Vector2(13,8)]]
const ROAD_SECONDS:=8.5
var active:=false
var riding:=false
var zone:=-1
var g
var x:
	get:return g.expansion
var tile:Node3D
var return_at:=Vector3.ZERO
var world_time:=0.
var entrances:={}
var blocked:Array[Rect2]=[]
var grid:=AStarGrid2D.new()
var path:=PackedVector2Array()
var target:=-1
var actor_nodes:=[]
var dynamic:=[]
var features:=[]
var near_ring:Node3D
var pool:ShaderMaterial
var near_id:=-1
var refresh_time:=0.
var selection:=0
var ride_to:=-1
var ride_clock:=0.
var car_x:=0.
var steering:=0.
var car:Node3D
var cargo:=[]
var boxes:=0
var previous_level:=-1
var art_stamp:=[]
var show_clock:=0.
var notice:=""
var before_ride:=true
var road_mode:=0
var cutaways:=[]

func setup(game)->void:
	g=game

func region(level:int)->int:
	for i in SITES.size():
		if level in SITES[i]:return i
	return -1

func local()->Vector3:return g.player.position-ORIGIN

func map_points()->Array:
	var result:=[]
	if not active or riding:return result
	for n in SITES[zone]:
		result.append({"level":n,"at":entrances[n],"open":x.unlocked(n),"title":x.title(n)})
	return result

func site_position(n:int)->Vector3:
	var z:=region(n)
	if z<0:return Vector3.ZERO
	var p:Vector2=LOCATIONS[z][SITES[z].find(n)]
	return Vector3(p.x,0,p.y)

func enter(level:int)->void:
	var next:=region(level)
	if next<0 or g.valley.portable.waiting:return
	if g.estate.inside:g.estate.leave()
	g.market.region_menu.close()
	g.controls.release()
	g.book.reset_view()
	g.book.orbit=0.
	if not active:
		g.machines.dismount()
		g.market.daylife.towing=false
		g.market.daylife.watch=null
		if g.market.daylife.departure_time>0:g.market.daylife.clear_departure()
		return_at=g.player.position
		before_ride=g.player.look.visible
		g.controls.pad_title=""
		g.controls.sleep_point=null
		g.controls.depot_near=false
		g.guide.hide()
		for n in g.route_marks:n.hide()
	active=true
	var fresh:=riding or zone!=next or needs_rebuild()
	riding=false
	g.player.look.visible=before_ride
	g.player.motion_input=Vector2.ZERO
	g.player.velocity=Vector3.ZERO
	if fresh:
		reset()
		zone=next
		load_tile()
	path.clear()
	target=-1
	previous_level=level
	g.player.position=ORIGIN+entrances[level]+Vector3(0,0,.53)
	g.player.look.rotation.y=PI
	near_id=level
	show_clock=0.
	notice=""
	g.focus=g.player.position+Vector3(0,.92,-1.62)
	g.camera.size=normal_size()
	g.position_camera()
	mark()
	move_features(0.)
	x.away_changed()
	g.market.save_game()

func normal_size()->float:
	var sz:Vector2=g.get_viewport().get_visible_rect().size
	return g.edition.touch.zoom()*maxf(18.9 if not g.market.campaign.profile.wide_view else 23.8,minf(27.,9.85*sz.y/maxf(1.,sz.x)))

func leave()->void:
	if not active:return
	reset()
	active=false
	riding=false
	zone=-1
	previous_level=-1
	g.book.reset_view()
	g.book.orbit=0.
	g.controls.release()
	g.market.region_menu.close()
	g.player.position=return_at
	g.player.velocity=Vector3.ZERO
	g.player.motion_input=Vector2.ZERO
	g.player.look.visible=before_ride
	g.focus=g.player.position+Vector3(.05,.65,-1.15)
	g.camera.size=24. if g.market.campaign.profile.wide_view else 18.
	g.position_camera()
	g.market.refresh_status()
	x.away_changed()
	g.market.save_game()

func reset()->void:
	g.guide.hide()
	for arrow in g.route_marks:arrow.hide()
	actor_nodes.clear()
	dynamic.clear()
	features.clear()
	cutaways.clear()
	cargo.clear()
	entrances.clear()
	blocked.clear()
	art_stamp.clear()
	near_ring=null
	car=null
	pool=null
	path.clear()
	target=-1
	near_id=-1
	if is_instance_valid(tile):
		g.remove_child(tile)
		tile.queue_free()
	tile=null

func begin_tile()->void:
	tile=Node3D.new()
	tile.position=ORIGIN
	tile.name="District"
	g.add_child(tile)

func build_step(n:int)->int:
	if n<31 or n>33:return 0
	var group:Dictionary=x.economy.group
	if group.is_empty():return 0
	var r:int=g.market.campaign.region
	match n:
		31:return group.house
		32:return group.land[r]
		33:return group.stores[r]
	return 0

func stamp(n:int)->int:
	if not x.unlocked(n):return -1
	if n in [22,28]:return x.data.breed.size()
	var managed:bool=n==33 and x.economy.group.get("manager",[false,false,false])[g.market.campaign.region]
	return build_step(n)+(6 if managed else 0)

func needs_rebuild()->bool:
	if zone<0 or art_stamp.is_empty():return true
	for i in SITES[zone].size():
		if stamp(SITES[zone][i])!=art_stamp[i]:return true
	return false

func load_tile()->void:
	begin_tile()
	var season:int=g.climate.index()
	var base:=Art.new()
	base.land(zone,season,LOCATIONS[zone])
	var ground:=Art.instance(tile,base.finish())
	ground.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	g.edition.buildings.ground(ground,low_detail())
	var shore:=zone in [2,5]
	if shore:lake()
	if zone==4:rail()
	if zone==5:airstrip()
	for n in SITES[zone]:
		var unlocked:bool=x.unlocked(n)
		art_stamp.append(stamp(n))
		var at:=site_position(n)
		entrances[n]=at+Vector3.BACK*3.69
		add_site(n,at,unlocked)
	decorate(season)
	grid.region=Rect2i(-52,-40,105,81)
	grid.cell_size=Vector2(.5,.5)
	grid.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	grid.fill_solid_region(grid.region,false)
	for b in blocked:
		var start:=Vector2i(((b.position-Vector2.ONE*.55)*2.).ceil())
		var end:=Vector2i(((b.end+Vector2.ONE*.55)*2.).floor())
		grid.fill_solid_region(Rect2i(start,end-start+Vector2i.ONE).intersection(grid.region),true)
	near_ring=Art.instance(tile,Art.detail("ring"))
	near_ring.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	near_ring.hide()
	world_time=0.
	refresh_time=.4

func wall(at:Vector3,w:float,d:float)->void:
	blocked.append(Rect2(at.x-w*.5,at.z-d*.5,w,d))
	Art.wall(tile,at,w,d)

func add_site(n:int,at:Vector3,opened:bool)->void:
	var open_plot:bool=n in [10,12,17,32,34]
	var span:=Vector2(7.5,4.98) if open_plot else Vector2(6.34,4.4)
	if n in [28,30,31,29,24]:span=Vector2(8.24,4.85)
	var art:=Art.premises(n,build_step(n),minf(span.x,7.17)) if opened else Art.detail("plot")
	var house:=Art.instance(tile,art,at)
	house.name="Site%d"%n
	# Fit the complete silhouette, including open doors and planters,
	# inside the walkable plot. The entrance at +3.69 always stays clear.
	if opened:
		var factor:=minf(1.,(span.y+.38)/maxf(.01,art.get_aabb().size.z))
		house.scale=Vector3.ONE*factor
	register_sight(house)
	wall(at,span.x,span.y)
	var stone:=Art.instance(tile,Art.detail("pad",int(opened)),entrances[n])
	stone.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Numbers on construction stakes, no floating title above the whole town.
	if not opened:
		var number:=Label3D.new()
		number.text="Ур. %d"%n if n<=30 else "После 30"
		number.font_size=50
		number.pixel_size=.008
		number.outline_size=4
		number.outline_modulate=Color("#643c28")
		number.modulate=Color("#fff5c3")
		house.add_child(number)
		number.position=Vector3(0,1.1,1.81)
		return
	g.edition.buildings.mount(house,n)
	g.edition.company.decorate(house,n)
	if n in [22,28]:
		for i in 6:
			if i in x.data.breed:
				var pos:=Vector3((1. if i%2 else -1.)*(1.14+.79*floorf(i*.5)),.045,2.51)
				Art.instance(house,Art.detail("hybrid",i),pos)
	if n in [8,11,13,19,23]:
		var p:=Vector3(-2.27,.03,1.92)
		Art.instance(house,Art.detail("mast"),p)
		var part:=Art.instance(house,Art.detail("fan" if n in [8,13,23] else "cog"),p+Vector3(0,1.52,.14))
		part.scale=Vector3.ONE*.62
		dynamic.append({"node":part,"motion":"fan","rate":.88 if n in [11,19] else 2.8})
	if n in [12,17]:
		for i in 3:
			var kind:=0 if n==12 else (4 if i==0 else 2)
			var pet:=Art.instance(house,Wildlife.asset("body",kind),Vector3(-1.62+i*1.62,.06,1.84+.19*(i%2)))
			pet.rotation.y=.7-i*.59
			pet.scale=Vector3.ONE*(.88 if n==12 else .7)
			for j in 2:
				var foot:=Art.instance(pet,Wildlife.asset("feet",kind,j))
				foot.position=Vector3.UP*Wildlife.HIPS[kind]
			var head:=Art.instance(pet,Wildlife.asset("head",kind),Wildlife.NECK[kind])
			dynamic.append({"node":head,"motion":"nod","rate":.8+i*.17})
	if n==9:
		Art.instance(house,Art.detail("mast"),Vector3(0,0,1.45))
		var spray:=Art.instance(house,Art.detail("spray"),Vector3(0,1.57,1.45))
		dynamic.append({"node":spray,"motion":"spray","rate":1.55})
	if n in [15,26]:
		var vessel:=Art.instance(house,Fleet.part("boat" if n==15 else "barge"),Vector3(-1.17,-.15,-4.95))
		vessel.rotation.y=-PI*.5
		dynamic.append({"node":vessel,"motion":"bob","rate":1.24})
	if n==33 and stamp(n)>=6:Art.instance(house,Art.detail("manager"),Vector3(-3.39,0.,1.98))
	if n in [20,21,28,30] or n==31 and build_step(31)>=2:
		Art.instance(house,Art.detail("gate"),Vector3(0,0,2.36))
		var doors:=[]
		for side in [-1,1]:
			var door:=Art.instance(house,Art.detail("door"),Vector3(side*.421,.50,2.36))
			doors.append(door)
		features.append({"base":at+Vector3.BACK*2.7,"panels":doors,"progress":0.})

func lake()->void:
	var water:=MeshInstance3D.new()
	var sheet:=PlaneMesh.new()
	sheet.size=Vector2(96,28)
	water.mesh=sheet
	tile.add_child(water)
	water.position=Vector3(0,-.088,-25.1)
	pool=ShaderMaterial.new()
	pool.shader=preload("res://shaders/mirror_pool.gdshader")
	pool.set_shader_parameter("wetness",.81)
	water.material_override=pool
	water.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	wall(Vector3(0,0,-15.58),55,9.23)
	var boat:=Art.instance(tile,Fleet.part("boat" if zone==2 else "ship"))
	boat.rotation.y=-PI*.5
	dynamic.append({"node":boat,"motion":"ferry","rate":2.09 if zone==2 else 1.65})
	for i in 4:
		var duck:=Art.instance(tile,Art.detail("duck"))
		dynamic.append({"node":duck,"motion":"swim","rate":float(i)})

func rail()->void:
	wall(Vector3(0,0,-16.),55,8.35)
	var train:=Art.instance(tile,Fleet.part("express"))
	train.rotation.y=-PI*.5
	dynamic.append({"node":train,"motion":"rail","rate":.68})

func airstrip()->void:
	wall(Vector3(0,0,17.42),55,6.41)
	var jet:=Art.instance(tile,Fleet.part("plane"))
	jet.rotation.y=-PI*.5
	dynamic.append({"node":jet,"motion":"fly","rate":1.})

func decorate(season:int)->void:
	if zone==6:
		# The exhibition faces the palace across the garden avenue.
		for j in 2:
			if not x.unlocked([28,34][j]):continue
			var at:=Vector3(10.+9.*j,0,-10.)
			var pavilion:=Folio.place(tile,23,4+j,5.73,at)
			register_sight(pavilion)
			wall(at,5.63,3.98)
	for side in [-1,1]:
		for k in 6:
			var x0:float=-20.+8.*k
			if zone==5 and side>0:continue
			if zone in [2,4,5] and side<0:continue
			var at:=Vector3(x0,0,(16.6+.84*sin(k))*side)
			var tree:=Art.instance(tile,Garden.asset("cherry",k%3) if zone==6 or season==0 and k%3==0 else Art.piece("oak",0,(k+zone)%4),at)
			tree.scale=Vector3.ONE*(.58+.04*(k%3))
			wall(at,.54,.54)
			register_sight(tree)
		for j in 3:
			var u:float=side*(8.+j*7.)
			wall(Vector3(u,0,-3.04),.19,.19)
			if j!=2:wall(Vector3(u,0,3.16),.19,.19)
		var accent:=Art.instance(tile,Art.piece("bench",0),Vector3(side*5.,0,-3.84))
		accent.rotation.y=.24*side
		wall(accent.position,2.,.84)
		if zone in [1,3]:
			var at:=Vector3(side*21.,0,9.)
			register_sight(Art.instance(tile,Art.detail("home",(zone+int(side>0))%6),at))
			wall(at,4.19,3.62)
	# Keep the main street empty of fixed obstacles, with two broad footpaths.
	var wagon:=Art.instance(tile,Fleet.part("haul",zone%6))
	wagon.scale=Vector3.ONE*.806
	wagon.rotation.y=-PI*.5
	Fleet.Motor.wheels(wagon,Fleet.PAINTS[zone%6])
	dynamic.append({"node":wagon,"motion":"avenue","rate":3.55})
	for i in (3 if low_detail() else 6):
		var body:=Person.new()
		tile.add_child(body)
		body.dress("customer",(i*5+zone)%12)
		var north:=i%2==0
		var place:=Vector3(-21.+fposmod(i*9.31,42.),0,-2.36 if north else 2.36)
		body.position=place
		var direction:=1. if north else -1.
		actor_nodes.append({"node":body,"step":direction,"speed":.85+.22*(i%3),"wait":0.,"family":i})
		if i==1:
			var child:=Person.new()
			tile.add_child(child)
			child.dress("customer",(i*5+zone+1)%12)
			child.scale*=.68
			child.position=place+Vector3(.38,0,.62)
			actor_nodes[-1]["child"]=child

func low_detail()->bool:
	return g.graphics_level()==0 or g.living15.quality==0

func register_sight(thing:MeshInstance3D)->void:
	var bounds:=thing.transform*thing.get_aabb()
	if bounds.size.y<1.53:return
	cutaways.append({"node":thing,"bounds":bounds,"cut":0.})

func sightline(dt:float)->void:
	# Orthographic projection has parallel rays at every point on screen.
	var ray:Vector3=g.camera.global_basis.z*19.
	var start:=local()+Vector3.UP*.81
	for item in cutaways:
		var b:AABB=item.bounds
		var covered:bool=not g.has_meta("filming") and b.intersects_segment(start,start+ray)!=null
		if not covered and item.cut<=0.:continue
		var mesh:MeshInstance3D=item.node
		item.cut=move_toward(item.cut,.755 if covered else 0.,6.*dt)
		if item.cut>0.:
			if not mesh.material_override:
				var ink:=ShaderMaterial.new()
				ink.shader=preload("res://shaders/roof_cutaway.gdshader")
				ink.set_shader_parameter("painted",true)
				mesh.material_override=ink
			mesh.material_override.set_shader_parameter("cut",item.cut)
		else:mesh.material_override=null
		var facade:=mesh.get_node_or_null("Facade") as MeshInstance3D
		if facade:facade.material_override=mesh.material_override

func clamp_local(p:Vector3)->Vector3:
	return Vector3(clampf(p.x,-25.33,25.33),0.,clampf(p.z,-19.35,19.35))

func closest(p:Vector3)->int:
	var idx:=-1
	var dist:=INF
	for n in entrances:
		var d:=p.distance_squared_to(entrances[n])
		if d<dist:
			dist=d
			idx=n
	return idx

func reached()->int:
	if riding or not active:return -1
	var p:=local()
	var n:=closest(p)
	return n if n>=0 and p.distance_to(entrances[n])<2.1 else -1

func hint()->String:
	if not active:return ""
	if riding:return "Ящики %d/5 · Пропустить"%boxes
	if show_clock>0:return notice
	if target>=0 and not path.is_empty():return "Иду · Стоп"
	var n:=reached()
	if n>=0:return x.title(n) if x.unlocked(n) else ("С %d ур."%n if n<=30 else "После 30")
	return "К зданию"

func use()->void:
	if not active:return
	if riding:
		finish_ride(false)
		return
	show_clock=0.
	if target>=0 and not path.is_empty():
		stop_walking()
		return
	var n:=reached()
	if n>=0:x.open_site(n)
	else:aim(closest(local()))

func free_cell(at:Vector3)->Vector2i:
	var cell:=Vector2i((Vector2(at.x,at.z)*2.).round())
	if not grid.is_point_solid(cell):return cell
	var best:=cell
	var dist:=INF
	for i in range(-2,3):
		for j in range(-2,3):
			var q:=cell+Vector2i(i,j)
			if not grid.is_in_boundsv(q) or grid.is_point_solid(q):continue
			var how_far:=Vector2(q).distance_squared_to(Vector2(at.x,at.z)*2.)
			if how_far<dist:
				dist=how_far
				best=q
	return best

func aim(level:int)->void:
	if riding or not active or not entrances.has(level):return
	g.market.region_menu.close()
	g.controls.release()
	g.book.reset_view()
	plan(level)

func plan(level:int)->void:
	target=level
	show_clock=0.
	path=grid.get_point_path(free_cell(local()),free_cell(entrances[level]),true)
	if path.is_empty():stop_walking()

func stop_walking()->void:
	target=-1
	path.clear()
	g.player.motion_input=Vector2.ZERO
	mark()

func mark()->void:
	if not active or riding or not near_ring:return
	var goal:=target if target>=0 else near_id
	var visible:bool=goal>=0 and not g.controls.modal_open() and not g.has_meta("filming")
	near_ring.visible=visible
	g.guide.visible=visible and target>=0 and not path.is_empty()
	if visible:
		near_ring.position=entrances[goal]
		near_ring.rotation.y=world_time*.64
	if g.guide.visible:
		var d:=Vector3(path[0].x,0,path[0].y)-local()
		if d.length()<.22:d=entrances[goal]-local()
		g.guide.position=g.player.position+d.normalized()*1.34+Vector3.UP*.94
		g.guide.rotation.y=atan2(-d.x,-d.z)

func tick(dt:float)->void:
	if not active:return
	if g.controls.modal_open():
		g.player.motion_input=Vector2.ZERO
		return
	if riding:
		motor(dt)
		return
	var p:=clamp_local(local())
	g.player.position=ORIGIN+p
	show_clock=maxf(0.,show_clock-dt)
	near_id=reached()
	if target>=0:
		if g.controls.stick_value().length()>.065 or target==near_id:
			stop_walking()
		else:
			while not path.is_empty() and Vector2(p.x,p.z).distance_to(path[0])<.20:path.remove_at(0)
			if not path.is_empty():
				var d:=path[0]-Vector2(p.x,p.z)
				var speed:float=g.player.recalculate_player_speed()
				g.player.motion_input=d.normalized().rotated(g.player.camera_yaw)*minf(1.,d.length()/maxf(speed*dt,.001))
			else:stop_walking()
	refresh_time-=dt
	if refresh_time<=0:
		refresh_time=.45
		if needs_rebuild():
			reset()
			load_tile()
			near_id=reached()

func animate(dt:float)->void:
	if not active:return
	if riding:
		follow_car()
		return
	world_time+=dt
	var focus:Vector3=g.player.position+Vector3(0,.9,-1.57)
	var zoom:=normal_size()
	if g.has_meta("filming"):
		focus=g.get_meta("shot_focus",focus)
		zoom=g.get_meta("shot_size",zoom)
	g.camera.size=lerpf(g.camera.size,zoom,1.-exp(-10.*dt))
	g.focus=g.focus.lerp(focus,1.-exp(-8.*dt))
	g.position_camera()
	mark()
	move_people(dt)
	move_features(dt)
	sightline(dt)

func move_people(dt:float)->void:
	for ch in actor_nodes:
		var body=ch.node
		var d:float=g.player.position.distance_squared_to(body.global_position)
		var near:bool=d<625. or g.has_meta("filming")
		if body.visible!=near:
			body.visible=near
			body.animator.active=near
			if ch.has("child"):
				ch.child.visible=near
				ch.child.animator.active=near
		var before:float=body.position.x
		if ch.wait>0.:
			ch.wait-=dt
		else:
			body.position.x+=ch.step*ch.speed*dt
			if absf(body.position.x)>22.:
				body.position.x=22.*signf(body.position.x)
				ch.step=-ch.step
				ch.wait=1.5
		body.rotation.y=lerp_angle(body.rotation.y,ch.step*PI*.5,minf(1.,dt*6.))
		# Both walkers cover the same distance. The smaller child takes more steps.
		var pace:=absf(body.position.x-before)/(3.*maxf(dt,.00001))
		if near:body.locomotion(pace/body.scale.z)
		if ch.has("child"):
			ch.child.position=body.position+Vector3(.38,0,.62)
			ch.child.rotation.y=body.rotation.y
			if near:ch.child.locomotion(pace/ch.child.scale.z)

func move_features(dt:float)->void:
	var calm:bool=g.market.campaign.profile.calm
	var t:=world_time
	var p:=local()
	if pool:
		pool.set_shader_parameter("hero",g.player.position)
		pool.set_shader_parameter("water_time",0. if calm else t)
	for item in features:
		var opening:bool=p.distance_to(item.base)<2.33 or item.get("guest_at_door",false)
		item.progress=move_toward(item.progress,1. if opening else 0.,1. if calm else 2.4*dt)
		for j in 2:item.panels[j].position.x=(2*j-1)*(.421+item.progress*.71)
	for item in dynamic:
		var n:Node3D=item.node
		var rate:float=item.rate
		var phase:=0. if calm else t*rate
		match item.motion:
			"fan":n.rotation.z=phase
			"nod":n.rotation.x=-.14+.27*sin(phase)
			"spray":n.rotation.y=phase
			"bob":
				n.position.y=-.151+.042*sin(phase)
				n.rotation.z=.027*sin(phase)
			"ferry":
				n.position=Vector3(42.-fposmod(phase+39.,84.),-.16+.04*sin(phase*1.56),-17.35)
			"swim":
				var a:float=(.0 if calm else t*.31)-rate*.28
				n.position=Vector3(-3.+4.17*sin(a),-.061+.017*sin(a*8.),-12.31-1.11*cos(a))
				n.rotation.y=atan2(4.17*cos(a),1.11*sin(a))
			"rail":
				var span:=fposmod(phase,15.)
				var u:=smoothstep(1.45,13.55,span)
				n.position=Vector3(50.-fposmod(39.6+u*100.,100.),.223,-14.5)
			"fly":
				var cycle:=fposmod(phase,16.)
				var lift:=smoothstep(4.8,8.8,cycle)
				var rolling:=clampf((cycle-1.4)/9.,0.,1.)
				n.position=Vector3(14.-72.*rolling*rolling,.044+1.88*lift+7.82*lift*lift,17.11)
				n.rotation.x=-sin(lift*PI)*.21
				if cycle>11.:n.position=Vector3(54.-40.*smoothstep(11.,16.,cycle),.044,17.11)
			"avenue":
				var gap:=n.position.x-p.x
				var distance:float=item.get("distance",39.)
				if not calm and not (absf(p.z-.26)<1.17 and gap>0. and gap<2.8):
					distance+=rate*dt
					Fleet.Motor.roll(n,rate*dt/(.806*.378))
				item.distance=distance
				n.position=Vector3(41.-fposmod(distance,82.),.064,.26)
				n.visible=n.position.distance_to(p)>1.65

# Independent short drive between sites. The hero remains safely parked
# offscreen and returns only once a destination is selected.
func ride(level:int)->void:
	if not active or riding or region(level)<0 or not x.unlocked(level):return
	g.market.region_menu.close()
	g.controls.release()
	g.book.reset_view()
	g.book.orbit=0.
	reset()
	ride_to=level
	riding=true
	ride_clock=0.
	car_x=0.
	steering=0.
	boxes=0
	begin_tile()
	g.player.look.hide()
	g.player.motion_input=Vector2.ZERO
	g.player.velocity=Vector3.ZERO
	g.player.position=ORIGIN+Vector3(0,0,28)
	road_mode=1 if level in [14,15,26,27] and x.unlocked(15) else (2 if level in [24,25] and x.unlocked(25) else (3 if level==29 else 0))
	var track:=Art.instance(tile,Fleet.part("track",road_mode))
	track.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	car=g.edition.cargo.road_car(tile) if road_mode==0 else Fleet.build_car(tile,road_mode)
	car.position=local()
	if road_mode==1:car.position.y=-.255
	for i in 5:
		var packet:=Art.instance(tile,Fleet.part("box"),Vector3(2.29*(((i+level)%3)-1),.18,19.6-10.*i))
		cargo.append(packet)
	follow_car()
	x.away_changed()

func motor(dt:float)->void:
	var stick:Vector2=g.controls.stick_value()
	g.player.motion_input=Vector2.ZERO
	ride_clock=minf(ROAD_SECONDS,ride_clock+dt)
	var frac:=ride_clock/ROAD_SECONDS
	var old:=car_x
	if road_mode==2:
		if absf(stick.x)>.25:selection=1 if stick.x>0 else -1
		else:selection=0
		car_x=move_toward(car_x,selection*2.29,dt*6.8)
	else:car_x=clampf(car_x+stick.x*dt*6.6,-2.53,2.53)
	steering=lerpf(steering,(car_x-old)/maxf(.001,dt),1.-exp(-10.*dt))
	var y:=0.
	if road_mode==1:y=-.255+.045*sin(ride_clock*4.)
	if road_mode==3:y=smoothstep(.04,.31,frac)*(1.-smoothstep(.72,.97,frac))*1.41
	g.player.position=ORIGIN+Vector3(car_x,y,28.-56.*frac)
	car.position=local()
	car.rotation.y=clampf(-steering*.052,-.32,.32) if road_mode!=2 else 0.
	car.rotation.z=steering*(.036 if road_mode==3 else (.0 if road_mode==2 else .009))
	for i in cargo.size():
		var packet:Node3D=cargo[i]
		var d:float=car.position.z-packet.position.z
		if packet.get_parent()==car:continue
		packet.position.y=.27+maxf(y,0.)+.094*sin(ride_clock*4.+i)
		if absf(d)<.91 and absf(packet.position.x-car_x)<1.02:
			packet.reparent(car,false)
			packet.position=Vector3((boxes%2-.5)*.51,[1.154,1.038,.85,1.39][road_mode]+floori(boxes*.5)*.44,[.709,-1.13,1.04,.69][road_mode])
			packet.scale=Vector3.ONE*.57
			boxes+=1
			g.market.audio.cue("coin")
	Fleet.spin(car,road_mode,steering,dt,ride_clock)
	if ride_clock>=ROAD_SECONDS:finish_ride(true)

func follow_car()->void:
	# Facing due north makes horizontal stick movement screen-aligned.
	g.camera.size=16.95
	g.focus=ORIGIN+Vector3(car_x*.26,.45,car.position.z-2.27)
	g.camera.position=g.focus+Vector3(0,17.5,17.5)
	g.camera.look_at(g.focus)
	g.player.camera_yaw=0.

func finish_ride(completed:bool)->void:
	if not riding:return
	var reward:int=boxes*(g.edition.cargo.box_value() if road_mode==0 else 10) if completed else 0
	if reward>0:g.market.change_money(reward)
	enter(ride_to)
	if reward>0:
		notice="+%d монет"%reward
		show_clock=1.4
