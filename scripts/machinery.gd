extends Node3D
## The regional ledger is authoritative. Tool models, sprayed water and belt
## loads are disposable views. Each inventory transfer commits exactly once.
const Folio=preload("res://scripts/folio.gd")
const Art=preload("res://scripts/machine_art.gd")
const District=preload("res://scripts/district_art.gd")
const CAPACITY:=32
const Conveyor=preload("res://scripts/conveyor.gd")
const TRUNK:=Conveyor.TRUNK
const BELT_SPEED:=8.6
const INLET_OFFSET:={"mill":.14,"jam":-.14,"kettle":-.49,"perfume":0.}
const MACHINES:=["mower","tractor","sprinklers","mill","jam","kettle","perfume","freight"]
const LINES:=["mill","jam","kettle","perfume"]
const NAMES:={"mower":"Газонокосилка","tractor":"Трактор с прицепом","sprinklers":"Разбрызгиватели","mill":"Флорист","jam":"Кухня","kettle":"Медоварня","perfume":"Парфюмерная","freight":"Фура"}
const PRICES:={"mower":85,"tractor":310,"sprinklers":145,"mill":175,"jam":210,"kettle":355,"perfume":490}
const HAUL_COST:=[160,390,690]
var game
var m
var c
var p
var state:Dictionary={}
var active:=""
var rider:Node3D
var implement:Node3D
var trailer:Node3D
var coupling:MeshInstance3D
var hands:Array=[]
var wheels:Array=[]
var blades:Array=[]
var crates:Array=[]
var rail:MeshInstance3D
var packages:Array=[]
var lane_routes:Dictionary={}
var parcels:Node3D
var sprayers:Array=[]
var seen_beds:={}
var cargo_rack:Node3D
var freight_rank:=-1
var next_splash:=0.
var spray_time:=0.
var paint_phase:=0.
var last_hint:=""
var parked:={}

func setup(g)->void:
	game=g
	m=g.market
	p=g.player
	c=m.campaign
	name="Machinery"
	g.add_child(self)
	var day:Dictionary=m.daylife.state
	if not day.get("motor") is Dictionary:day["motor"]={}
	state=day.motor
	state.merge({"purchases":{},"off":{},"load":[],"driving":"","freight":0,"shipping":false})
	if not state.purchases is Dictionary:state.purchases={}
	if not state.off is Dictionary:state.off={}
	if not state.load is Array:state.load=[]
	state.load=state.load.filter(func(v):return v is int and v>=0 and v<8).slice(0,CAPACITY)
	state.freight=clampi(state.freight,0,3) if state.freight is int else 0
	if state.load.is_empty():state.shipping=false
	parcels=Node3D.new()
	add_child(parcels)
	refresh_tracks()
	refresh_freight()
	if state.driving in ["tractor","mower"] and owned(state.driving):
		activate(state.driving)
	else:
		state.driving=""
		refresh_parking()

func refresh_parking()->void:
	# The static display with the raised handles and coupled floral trailer
	# gives way to the rig with working axles as soon as the farmer mounts.
	for id in ["tractor","mower"]:
		if not owned(id):continue
		if not parked.has(id):
			var tractor:bool=id=="tractor"
			var at:=Vector3(-5.62,.023,-10.193) if tractor else Vector3(-4.054,.023,-8.698)
			var body:=Folio.place(self,12,0 if tractor else 1,2.81 if tractor else 1.029,at,-.167 if tractor else .184)
			body.name="Parked"+id.capitalize()
			parked[id]=body
		parked[id].visible=active!=id

func owned(id:String)->bool:
	return state.has("purchases") and bool(state.purchases.get(id,false))
func enabled(id:String)->bool:
	return owned(id) and not state.off.get(id,false)
func unlocked(id:String)->bool:
	if id in ["mower","sprinklers"]:return c.level>=1 or c.free
	if id in ["tractor","freight"]:return m.freight_open()
	return id in LINES and m.workshop_built(id)
func cost(id:String)->int:
	if id not in MACHINES or not unlocked(id):return -1
	if id=="freight":
		return c.challenge(HAUL_COST[state.freight]) if state.freight<3 else -1
	return -1 if owned(id) else c.challenge(PRICES[id])
func title(id:String)->String:
	if id=="freight" and c.region==1:return "Катер"
	if id in LINES:return [m.TYPES[3],m.TYPES[4],m.TYPES[5],m.TYPES[7]][LINES.find(id)]
	return NAMES.get(id,"")
func notice()->String:
	if active=="mower":return "Косилка  ·  "+("корзина полна" if p.bundles.size()>=p.CAPACITY else "сбор широкой полосой")
	if active=="tractor":
		var n:int=state.load.size()
		return ("Прицеп  ·  %d/%d  ·  "%[n,CAPACITY])+("на рейс" if state.shipping else ("полный" if n==CAPACITY else "сбор"))
	return ""
func status()->String:return notice()
func set_dirty()->void:
	m.dirty=true
	m.hud.queue_redraw()
func save()->void:
	set_dirty()
	m.save_game()
func at_farm()->bool:
	return game and not game.estate.inside and game.estate.chosen<0 and m.daylife.photo_time<=0.
func buy(id:String)->bool:
	if not at_farm():return false
	var due:=cost(id)
	if due<=0 or m.money<due:return false
	m.change_money(-due)
	if id=="freight":
		state.freight+=1
		if m.truck_pause<=0:m.freight_clock+=5.
		refresh_freight()
	else:
		state.purchases[id]=true
		if id in LINES:refresh_tracks()
		if id in ["tractor","mower"]:refresh_parking()
		if id=="sprinklers":next_splash=0.
	m.audio.cue("craft")
	c.announce(title(id)+(" · уровень "+str(state.freight+1) if id=="freight" else " · готово"))
	save()
	return true
func toggle(id:String)->bool:
	if not at_farm() or not owned(id) or (id not in LINES and id!="sprinklers"):return false
	state.off[id]=enabled(id)
	if id=="sprinklers":
		next_splash=0.
		if not enabled(id):
			for pair in sprayers:pair.nozzle.hide()
	save()
	return true
func freight_value(base:int)->int:
	return base+roundi(base*.2*int(state.get("freight",0)))
func extra_time()->float:return 5.*int(state.get("freight",0))
func rate(id:String)->float:return 1.2 if enabled(id) and id in LINES else 1.
func refresh_freight()->void:
	if state.freight==0 or not m.freight_open():return
	var vessel:Node3D=m.boat if c.region==1 else game.truck
	if not is_instance_valid(vessel):return
	if is_instance_valid(cargo_rack) and freight_rank==state.freight and cargo_rack.get_parent()==vessel:return
	if is_instance_valid(cargo_rack):cargo_rack.queue_free()
	cargo_rack=Art.instance(vessel,Art.model("boat" if c.region==1 else "truck"))
	freight_rank=state.freight
	for i in range(1,freight_rank):
		var side:=1. if i==1 else -1.
		Art.instance(cargo_rack,Art.model("light"),Vector3(-.43,1.435,side*.374) if c.region==1 else Vector3(-.847,1.222,.435+1.109*side))

# The trailer is a separate inventory. Stored goods never use the basket's slots.
func drive(id:String)->bool:
	if id not in ["","tractor","mower"] or not at_farm():return false
	if id!="" and not owned(id):return false
	activate(id)
	save()
	return true
func dismount()->void:
	if active=="":return
	activate("")
	set_dirty()
func activate(id:String)->void:
	if id==active:return
	for link in hands:
		link.ik.stop()
		link.ik.queue_free()
		link.tip.queue_free()
	hands.clear()
	wheels.clear()
	blades.clear()
	crates.clear()
	for root in [rider,implement,trailer,coupling]:
		if is_instance_valid(root):
			root.hide()
			root.queue_free()
	active=id
	state.driving=id
	p.driving=id
	refresh_parking()
	p.velocity=Vector3.ZERO
	p.body.position=Vector3.ZERO
	p.basket.position=p.BASKET_ORIGIN
	if id=="":return
	m.daylife.towing=false
	m.daylife.watch=null
	p.settle_time=0.
	p.reach_time=0.
	p.support_arm.stop()
	for arm in p.harvest_arms:arm.stop()
	var tractor:=id=="tractor"
	rider=Node3D.new()
	p.look.add_child(rider)
	implement=Art.instance(rider,Art.model(id))
	if tractor:
		p.body.position=Vector3(0,.35,-.20)
		p.basket.position=p.BASKET_ORIGIN+p.body.position
		trailer=Art.instance(self,Art.model("trailer"))
		trailer.rotation.y=p.look.rotation.y
		trailer.position=p.position-p.look.global_basis.z*2.08
		coupling=Art.instance(self,Art.model("link"))
		for i in 8:
			var crate:=Art.instance(trailer,Art.model("tote"),Vector3((i%2-.5)*.546,.518+.245*(i/4),(-.5+int(i/2)%2)*.608))
			var item:=Art.instance(crate,District.goods(game,0),Vector3.UP*.096)
			item.scale=Vector3.ONE*.86
			crates.append(crate)
		refresh_load()
	for side in [-1,1]:
		if tractor:
			wheel(rider,.614*side,-.23,.827)
			wheel(rider,.49*side,.845,.553)
			wheel(trailer,.661*side,.017,.527)
		else:
			wheel(rider,.751*side,.566,.41)
			wheel(rider,.747*side,1.08,.365)
			blades.append(Art.instance(implement,Art.model("rotor"),Vector3(.456*side,.477,.89)))
		var grip:=Marker3D.new()
		rider.add_child(grip)
		grip.position=Vector3(.226*side,1.107,.091) if tractor else Vector3(.298*side,.714,.276)
		var ik:=SkeletonIK3D.new()
		var suffix:="l" if side==1 else "r"
		ik.root_bone="upperarm."+suffix
		ik.tip_bone="hand."+suffix
		ik.override_tip_basis=false
		p.body.head_socket.get_parent().add_child(ik)
		ik.target_node=ik.get_path_to(grip)
		hands.append({"tip":grip,"ik":ik})
		ik.start()
	move_vehicle(0.)
func wheel(parent:Node3D,x:float,z:float,d:float)->void:
	var part:=Art.instance(parent,Art.model("wheel"),Vector3(x,d*.5,z))
	part.scale=Vector3.ONE*d
	wheels.append(part)
func move_vehicle(dt:float)->void:
	if active=="":return
	var ds:float=p.get_real_velocity().length()*dt
	paint_phase=fmod(paint_phase+ds*4.2,TAU)
	if not c.profile.calm:
		for w in wheels:w.rotation.x+=ds*2./w.scale.x
		for i in blades.size():blades[i].rotation.y+=dt*(8.+ds*73.)*(1 if i==0 else -1)
		implement.position.y=.006*sin(paint_phase)
	if active!="tractor":return
	# Follow the hitch, limiting articulation on a rapid U-turn. The coupling
	# remains connected even if a frame skips or the camera is repositioned.
	var tow:Vector3=p.position-p.look.global_basis.z*.895
	var to_axle:Vector3=tow-trailer.position
	var yaw:float=p.look.rotation.y
	var articulation:=wrapf(atan2(to_axle.x,to_axle.z)-yaw,-PI,PI)
	trailer.rotation.y=yaw+clampf(articulation,-.86,.86)
	trailer.position=tow-trailer.basis.z*1.22
	coupling.rotation.y=trailer.rotation.y
	coupling.position=trailer.position+Vector3.UP*.411+trailer.basis.z*.98
	coupling.scale.z=.27

func refresh_load()->void:
	for i in crates.size():
		var crate:MeshInstance3D=crates[i]
		var j:=4*i
		crate.visible=state.load.size()>j
		if crate.visible:crate.get_child(0).mesh=District.goods(game,state.load[j])
	m.hud.queue_redraw()
func room_for_order()->int:
	if not m.freight_open() or active!="tractor" or not m.daylife.near(m.DOCK):return 0
	var count:=0
	for k in 8:count+=possible(k)
	return maxi(0,mini(CAPACITY-state.load.size(),count))
func possible(k:int)->int:
	var n:int=m.freight_remaining(k)
	if not state.shipping:n-=state.load.count(k)
	return maxi(0,mini(n,c.available(k)))
func can_mark_load()->bool:
	if active!="tractor" or state.shipping or not m.freight_open() or not m.daylife.near(m.DOCK):return false
	for k in state.load:
		if m.freight_remaining(k)>0:return true
	return false
func pack_order()->bool:
	if not at_farm() or (room_for_order()<=0 and not can_mark_load()):return false
	for k in 8:
		var n:=mini(possible(k),CAPACITY-state.load.size())
		if n<=0:continue
		m.goods[k]-=n
		if k==7:m.daylife.move_jars(n,"store","tractor")
		for i in n:state.load.append(k)
	state.shipping=true
	refresh_load()
	save()
	return true
func cancel_order()->void:
	if active!="tractor" or not state.shipping:return
	state.shipping=false
	save()
func store_room()->int:
	var n:=0
	for k in 8:n+=mini(state.load.count(k),maxi(0,m.LIMIT[m.storage_tier]-m.goods[k]))
	return n
func empty_trailer()->bool:
	if not at_farm() or active!="tractor" or not m.daylife.near(m.DOCK):return false
	var before:int=state.load.size()
	for k in 8:
		var n:=mini(state.load.count(k),m.LIMIT[m.storage_tier]-m.goods[k])
		if n<=0:continue
		m.goods[k]+=n
		for i in n:state.load.erase(k)
		if k==7:m.daylife.move_jars(n,"tractor","store")
	if state.load.size()==before:return false
	if not on_manifest():state.shipping=false
	refresh_load()
	save()
	return true
func on_manifest()->bool:
	for k in state.load:
		if m.loaded[k]<m.freight_goal[k]:return true
	return false
func load_crop(b)->void:
	if b.age<b.REGROW or b.infested or not b.visible or m.protected_patch(b):return
	var pos:Vector3=b.position-p.position
	if active=="tractor":
		if state.shipping or pos.length_squared()>2.56 or state.load.size()>=CAPACITY:return
		state.load.append(b.kind)
		refresh_load()
		set_dirty()
	elif active=="mower":
		var arc:Vector3=pos-p.look.global_basis.z*.788
		if arc.length_squared()>4.5 or not p.collect(b.kind,b.global_position+Vector3.UP*.8):return
	else:return
	b.sweep_cut(p)
	m.daylife.harvest(b)
	p.harvested.emit(b.kind)
	b.cut()

func transfer()->void:
	if active!="tractor" or state.load.is_empty() or m.hud.modal_open() or not at_farm():return
	var dock:bool=m.daylife.near(m.DOCK,1.39)
	var truck:bool=m.freight_open() and m.truck_pause<=0 and (m.daylife.near(m.loading_point(),1.44) or m.daylife.near(m.FREIGHT,1.44))
	var left:=4
	for k in 8:
		var count:=mini(left,state.load.count(k))
		if count<=0:continue
		var destination:=Vector3.INF
		var bin:=""
		var n:=0
		if truck:
			n=mini(count,m.freight_goal[k]-m.loaded[k])
			if n<=0:continue
			m.loaded[k]+=n
			destination=m.loading_point()
			bin="truck"
		elif dock and not state.shipping and not m.daylife.depot_lock:
			n=mini(count,m.LIMIT[m.storage_tier]-m.goods[k])
			if n<=0:continue
			m.goods[k]+=n
			destination=m.DOCK
			bin="store"
		elif not state.shipping and m.shops[k].open and (m.daylife.near(m.desk(k),1.25) or m.daylife.near(m.stall(k)+Vector3.BACK*1.12,1.25)) and m.stocks[k].restock_pause<=0. and m.shops[k].stock<m.display_capacity(k):
			n=1
			m.shops[k].stock+=1
			m.stocks[k].set_meta("arrival_origin",trailer.global_position+Vector3.UP)
			m.update_stock(k)
			bin="sell"
		elif not state.shipping and k<=1 and m.florist and m.daylife.near(m.MILL,1.1):
			n=mini(count,2-int(m.inputs[k]))
			if n<=0:continue
			m.inputs[k]+=n
			destination=m.MILL
		elif not state.shipping and k==2 and m.jam and m.daylife.near(m.KITCHEN,1.1):
			n=mini(count,3-m.jam_input)
			if n<=0:continue
			m.jam_input+=n
			destination=m.KITCHEN
		elif not state.shipping and k==(0 if c.recipe==0 else 2) and m.workshop_built("kettle") and m.daylife.near(m.workshop_location("kettle"),1.3):
			n=mini(count,m.LIMIT[m.storage_tier]-m.goods[k])
			if n<=0:continue
			m.goods[k]+=n
			destination=m.workshop_location("kettle")
		elif not state.shipping and k in [3,m.perfume_honey()] and m.workshop_built("perfume") and m.daylife.near(m.workshop_location("perfume"),1.3):
			n=mini(count,m.LIMIT[m.storage_tier]-m.goods[k])
			if n<=0:continue
			m.goods[k]+=n
			destination=m.workshop_location("perfume")
		if n<=0:continue
		for i in n:state.load.erase(k)
		if k==7:m.daylife.move_jars(n,"tractor",bin)
		left-=n
		if destination.is_finite() and not c.profile.calm:
			var bunch:=Art.instance(self,District.goods(game,k),trailer.global_position+Vector3.UP)
			var tween:=bunch.create_tween()
			tween.tween_property(bunch,"position",destination+Vector3.UP*.6,.27)
			tween.tween_callback(bunch.queue_free)
	# A porter may have completed the order while the player was driving.
	# Any unrelated crops left in the trailer can now be used normally.
	if state.shipping and not on_manifest():
		state.shipping=false
		set_dirty()
	if left<4:
		refresh_load()
		set_dirty()

# Both lanes share a trunk behind the workshops. Branches join the rear of
# each building. Stored goods move once in Market, so an interrupted animation
# cannot create or erase an order on save, pause, fast travel or app shutdown.
func branch(id:String)->Vector3:
	if id=="store":return Vector3(m.DOCK.x,.477,m.DOCK.z-2.21)
	var at:Vector3=m.workshop_location(id)
	# Shift each feed within its workshop so both lanes clear neighbouring beds.
	return Vector3(at.x+INLET_OFFSET[id],.477,at.z-1.42)
func fit_plant(bush)->void:
	# Leave the harvest target and its saved index in place. Only the
	# foliage at a feed entrance needs to fit between the two rails.
	var left:=1.6
	var right:=1.6
	var pos:Vector3=bush.position
	for id in lane_routes:
		var end:=branch(id)
		if pos.z<TRUNK or pos.z>end.z+.68:continue
		if pos.x>end.x:left=minf(left,pos.x-end.x)
		else:right=minf(right,end.x-pos.x)
	var shift:=clampf((right-left)*.5,-.23,.23)
	var space:=minf(left+shift,right-shift)
	bush.fit_border(clampf(space-.61,.36,1.),shift)

func refresh_tracks()->void:
	var store:=branch("store")
	var stops:Array[Vector3]=[store]
	lane_routes.clear()
	for id in LINES:
		if not owned(id) or not m.workshop_built(id):continue
		var outlet:=branch(id)
		stops.append(outlet)
		lane_routes[id]=[Conveyor.lane_path(store,outlet,false),Conveyor.lane_path(store,outlet,true)]
	for bush in game.bushes:fit_plant(bush)
	if stops.size()==1:
		if rail:
			rail.hide()
			rail.queue_free()
			rail=null
		return
	var bed:=Conveyor.new().assemble(stops)
	if rail:rail.mesh=bed
	else:
		rail=Art.instance(self,bed)
		rail.name="Conveyor"
func occupies(v:Vector3)->bool:
	if not rail:return false
	var a:=branch("store")
	var last:=a.x
	if absf(v.x-a.x)<1.02 and v.z>=TRUNK-.88 and v.z<=a.z+.61:return true
	for id in LINES:
		if not owned(id):continue
		var p2:=branch(id)
		last=maxf(last,p2.x)
		if absf(v.x-p2.x)<1.02 and v.z>=TRUNK-.88 and v.z<=p2.z+.61:return true
	return v.x>=a.x-.85 and v.x<=last+.85 and absf(v.z-TRUNK)<1.04
func dispatch(id:String,k:int,back:=false)->void:
	if not enabled(id) or c.profile.calm or packages.size()>=24 or not lane_routes.has(id):return
	var lane:Dictionary=lane_routes[id][int(back)]
	var route:PackedVector3Array=lane.path
	var crate:=Art.instance(parcels,Art.model("tote"),route[0])
	crate.scale=Vector3.ONE*.79
	crate.rotation.y=lane.yaw[0]
	var product:=Art.instance(crate,District.goods(game,k),Vector3.UP*.11)
	product.scale=Vector3.ONE*.85
	var metres:float=lane.stops[-1]
	# A common linear speed keeps distant shipments from overtaking
	# crates already on the trunk. Space return trips at their merge.
	var slots:=PackedFloat32Array()
	for box in packages:
		if box.back!=back:
			var returning:Dictionary=lane if back else box.lane
			var outbound:Dictionary=box.lane if back else lane
			if not returning.has("cross_x") or returning.cross_x>=outbound.end_x:continue
			var through:float=outbound.start_at+returning.cross_x-outbound.start_x
			var diff:float=(through-returning.cross_at)/BELT_SPEED
			# Reserve a window in either direction, without delaying production.
			var cross_time:float=-box.elapsed+(diff if back else -diff)
			slots.append(cross_time-.07)
			slots.append(cross_time+.07)
			continue
		var time:float=-box.elapsed
		if back:time+=(box.lane.stops[-1]-metres)/BELT_SPEED
		slots.append(time)
	slots.sort()
	var stagger:=0.
	for slot in slots:
		if slot>stagger+.12:break
		stagger=maxf(stagger,slot+.12)
	crate.visible=stagger<=0.
	# Hold the original route through a live upgrade. These times only
	# animate the totes, the production and save ledger live in Market.
	packages.append({"id":id,"kind":k,"back":back,"node":crate,"route":route,"lane":lane,"elapsed":-stagger,"speed":BELT_SPEED})
func animate_belts(dt:float)->void:
	for i in range(packages.size()-1,-1,-1):
		var parcel:Dictionary=packages[i]
		var node:Node3D=parcel.node
		parcel.elapsed+=dt
		var dist:float=parcel.elapsed*parcel.speed
		var stops:PackedFloat32Array=parcel.lane.stops
		if c.profile.calm or dist>=stops[-1]:
			node.queue_free()
			packages.remove_at(i)
			continue
		if dist<0.:continue
		var path:PackedVector3Array=parcel.route
		var yaw:PackedFloat32Array=parcel.lane.yaw
		var j:=clampi(stops.bsearch(dist),1,stops.size()-1)
		var t:=(dist-stops[j-1])/(stops[j]-stops[j-1])
		node.position=path[j-1].lerp(path[j],t)
		node.rotation.y=lerpf(yaw[j-1],yaw[j],t)
		node.visible=true

static var sprinkler_paint:ShaderMaterial
static func irrigator()->ShaderMaterial:
	if not sprinkler_paint:
		sprinkler_paint=ShaderMaterial.new()
		sprinkler_paint.shader=preload("res://shaders/irrigator.gdshader")
		sprinkler_paint.set_shader_parameter("atlas",Folio.ink(12).get_shader_parameter("atlas"))
	return sprinkler_paint

func irrigate()->void:
	for bed in game.bushes:
		if not bed.visible:continue
		if bed.age<bed.REGROW and not bed.watered:
			bed.water()
			m.dirty=true
		if seen_beds.has(bed):continue
		seen_beds[bed]=true
		var near:=false
		for pair in sprayers:
			if pair.stand.position.distance_to(bed.position)<2.57:
				near=true
				break
		if near:continue
		var stand:=Folio.place(self,12,3,1.018,bed.position+Vector3(.51,0,.446))
		stand.material_override=irrigator()
		var nozzle:=Art.instance(stand,Art.model("water"),Vector3.UP*.569)
		sprayers.append({"stand":stand,"nozzle":nozzle})
	spray_time=.92
func tick(dt:float)->void:
	if active!="" and not m.hud.modal_open():
		for b in game.bushes:load_crop(b)
	if not packages.is_empty():animate_belts(dt)
	if enabled("sprinklers"):
		next_splash-=dt
		if next_splash<=0.:
			next_splash=3.
			irrigate()
		if spray_time>0.:
			spray_time=maxf(0.,spray_time-dt)
			for pair in sprayers:
				pair.nozzle.visible=spray_time>0 and not c.profile.calm and c.weather!="Дождь" and pair.stand.position.distance_squared_to(p.position)<196.
				if pair.nozzle.visible:pair.nozzle.rotation.y=7.*spray_time+pair.stand.position.x
	if state.freight>0 and not is_instance_valid(cargo_rack):refresh_freight()
	if active!="" and notice()!=last_hint:
		last_hint=notice()
		m.hud.queue_redraw()

func button_text(id:String)->String:
	var label:=title(id)
	var purpose:=""
	match id:
		"mower":purpose="Собирает цветы широкой полосой в корзину"
		"tractor":purpose="Едет на 40% быстрее. В прицепе 32 места"
		"sprinklers":purpose="Полив каждые 3 с ускоряет рост в 1,5 раза"
		"freight":purpose="За уровень +5 с на погрузку и +20% к оплате"
		_:label="Конвейер   ·   "+label
	if not unlocked(id):
		var lock:="С уровня 2" if id in ["mower","sprinklers"] else ("Нужны поставки" if id in ["tractor","freight"] else "Нужна мастерская")
		return label+"   ·   "+lock+"\n"+purpose
	if owned(id):
		if id in ["mower","tractor"]:return label+("   ·   Сойти" if active==id else "   ·   Сесть за руль")+"\n"+purpose
		return label+("   ·   Выключить" if enabled(id) else "   ·   Включить")+("\n"+purpose if purpose!="" else "")
	if id=="freight":
		if state.freight>=3:return label+"   ·   4/4   ·   Максимум\n+15 с на погрузку и +60% к оплате"
		label+="   ·   %d → %d"%[state.freight+1,state.freight+2]
	var action:="Купить и сесть" if id in ["mower","tractor"] else ("Улучшить" if id=="freight" else "Купить")
	var amount:=cost(id)
	if amount>m.money:action="%d монет   ·   Не хватает %d"%[amount,amount-m.money]
	else:action+=" за %d монет"%amount
	return label+"   ·   "+action+("\n"+purpose if purpose!="" else "")

func press(ui,id:String,price:int)->void:
	if price!=cost(id):return
	if owned(id):
		if id in ["tractor","mower"]:
			if drive("" if id==active else id):ui.close()
		elif toggle(id):ui.rebuild()
		return
	if buy(id):
		if id in ["mower","tractor"]:
			drive(id)
			ui.close()
		else:ui.rebuild()

func offer(ui,id:String)->void:
	var button:Button=ui.button(ui.body,button_text(id),press.bind(ui,id,cost(id)))
	button.name="Machine_"+id
	game.book.skin(button,{"mill":"bouquet","jam":"jam","perfume":"perfume","kettle":"honey","sprinklers":"flower","freight":"route"}.get(id,"tractor"),48)
	ui.task_readouts.append(func():
		var price:=cost(id)
		button.disabled=not unlocked(id) or (not owned(id) and (price<=0 or price>m.money))
		button.text=button_text(id))

# The same purchase is available beside a recipe and in the equipment list.
func lines_menu(ui,show_locked:=false)->void:
	var opened:=0
	for id in LINES:
		if not unlocked(id):continue
		if opened==0:
			ui.tip17("Конвейеры","Везут сырьё со склада и возвращают готовый товар. Мастерская работает на 20% быстрее.","route")
		opened+=1
		offer(ui,id)
	if opened==0 and show_locked:
		ui.tip17("Конвейеры","Постройте мастерскую. Тогда можно будет соединить её со складом и ускорить работу на 20%.","route")

func menu(ui)->void:
	ui.tip17("Урожай и полив","Управляйте машиной джойстиком. Чтобы снова идти пешком, нажмите «Сойти» в этом окне.","tractor")
	offer(ui,"mower")
	offer(ui,"sprinklers")
	offer(ui,"tractor")
	if owned("tractor"):
		var cargo:Label=ui.info("")
		ui.task_readouts.append(func():
			var items:=PackedStringArray()
			for k in 8:
				if state.load.has(k):items.append("%s × %d"%[m.TYPES[k],state.load.count(k)])
			cargo.text="Прицеп  ·  %d/%d"%[state.load.size(),CAPACITY]+("  ·  на рейс" if state.shipping else "")+("\n"+", ".join(items) if not items.is_empty() else ""))
		if active=="tractor":
			ui.info("Загрузите заказ у склада. В режиме доставки прицеп отдаёт товары только на рейс. При отмене товары остаются в прицепе.",22)
			var pack:Button=ui.button(ui.body,"",func():
				if pack_order():ui.close())
			var empty:Button=ui.button(ui.body,"Вернуть груз на склад",func():empty_trailer();ui.rebuild())
			ui.task_readouts.append(func():
				var n:=room_for_order()
				var already:=n<=0 and can_mark_load()
				pack.disabled=n<=0 and not already
				pack.text="Отправить груз из прицепа" if already else ("Загрузить на рейс · "+str(n)+" шт." if n>0 else ("Нет свободного груза" if m.daylife.near(m.DOCK) else "Загрузка у склада"))
				var room:=store_room()
				empty.disabled=not m.daylife.near(m.DOCK) or room<=0
				empty.text="Вернуть груз на склад" if state.load.is_empty() else ("Склад заполнен" if room==0 else "Вернуть на склад · %d из %d"%[room,state.load.size()]))
			if state.shipping:
				ui.button(ui.body,"Маршрут на погрузку",ui.mark.bind(m.loading_point()))
				ui.button(ui.body,"Отменить доставку",func():cancel_order();ui.rebuild())
			ui.button(ui.body,"Маршрут к складу",ui.mark.bind(m.DOCK))
	ui.info("Поставки",29)
	offer(ui,"freight")
	lines_menu(ui,true)
