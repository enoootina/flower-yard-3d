extends Node3D
## Delivery traffic on the lane outside the north fence. Nothing here owns a
## collider, a navigation obstacle, a job or a place in a checkout queue.
const Art=preload("res://scripts/lakeside_art.gd")
const Human=preload("res://scripts/character_visual.gd")
const Ride=preload("res://scripts/living15_ride.gd")
const EARTH:=Color("#ce9966")
const CLAY:=Color("#ecbc7e")
const SEA:=Color("#198c83")
var vehicles:=[]
var bike:Node3D
var courier:Node3D
var rims:=[]
var pedals:=[]
var cranks:=[]
var clock:=0.
var previous_region:=-1
var floor_mesh:MeshInstance3D


func build(region:int)->void:
	name="CountryRoad"
	var ground:=Art.new()
	# The road runs into the coppice at either end.
	ground.soft(Vector3(12,-.12,-18.04),59.,.27,3.98,.63,EARTH)
	ground.soft(Vector3(12,-.085,-18.04),58.85,.244,3.71,.56,CLAY)
	for i in 4:
		var z:float=-16.72-i*.86
		ground.soft(Vector3(12,.037,z),58.15,.012,.27,.12,EARTH.lightened(.18))
	for i in 17:
		for side in [-1,1]:
			var p:=Vector3(-15.+i*3.35,.17,-18.04+side*2.08)
			ground.shape("post",p,Vector3(.126,.54,.126),Art.DARK)
			ground.shape("post",p+Vector3.UP*.243,Vector3(.137,.103,.137),Art.PALE)
	for i in 39:
		var p:=Vector3(-16.+i*1.46,.049,-18.04+.53*sin(i*2.4))
		ground.orb(p,.10+.13*absf(sin(i)),.012,.12,Color("#dca96b"))
	floor_mesh=Art.instance(self,ground.finish())
	floor_mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i in 2:
		var a:=Art.new()
		a.vehicle(i,1 if i else 0,false)
		if i==0:
			# Hand-tied flower crates strapped to a delivery car.
			a.soft(Vector3(0,1.763,-.24),1.155,.268,1.192,.053,Art.WOOD)
			for k in 6:
				var p:=Vector3(.344*(k%3-1),1.954,-.521+.51*floorf(k/3.))
				a.orb(p,.499,.342,.478,Art.LEAF)
				a.rosette(k%3,p+Vector3.UP*.154,.416,true)
			for s in [-1,1]:
				a.soft(Vector3(s*.341,1.751,-.24),.108,.344,1.214,.019,Art.DARK)
		var body:=Art.instance(self,a.finish())
		body.rotation.y=(.5-i)*PI
		body.scale=Vector3.ONE*.726
		var ride:=Ride.new()
		ride.attach(body,i)
		vehicles.append(ride)
	color_lane(region)

func color_lane(region:int)->void:
	if previous_region==region:return
	previous_region=region
	if region!=2:
		floor_mesh.material_override=null
		return
	var snow:=StandardMaterial3D.new()
	snow.albedo_color=Color("#b4ced8")
	floor_mesh.material_override=snow

func bicycle()->void:
	bike=Node3D.new()
	bike.name="FlowerCourier"
	add_child(bike)
	# The frame and wicker basket have one silhouette. Keep genuine contact
	# points for both hands and the driven crank; slim spokes rotate with it.
	var frame:=preload("res://scripts/folio.gd").place(bike,13,3,1.77,Vector3.ZERO,PI*.5)
	frame.scale=Vector3(1.,.693,.26)
	var a:=Art.new()
	var stem:=Vector3(0,1.144,.415)
	for side in [-1,1]:
		var grip:=stem+Vector3(.242*side,.047,-.093)
		a.rod(stem,grip,.046,Art.PALE)
		a.rod(grip-Vector3.RIGHT*.054,grip+Vector3.RIGHT*.054,.073,Art.DARK)
	Art.instance(bike,a.finish())
	var rim:=Art.new()
	for i in 10:
		var spoke:=Vector3(0,0,.261).rotated(Vector3.RIGHT,TAU*i/10.)
		rim.rod(Vector3.ZERO,spoke,.012,Art.IRON)
		if i%5==0:rim.orb(spoke,.032,.054,.054,Art.GOLD)
	rim.orb(Vector3.ZERO,.21,.122,.122,Art.GOLD)
	var mesh:=rim.finish()
	for z in [-.552,.529]:rims.append(Art.instance(bike,mesh,Vector3(0,.307,z)))
	courier=Human.new()
	bike.add_child(courier)
	courier.dress("customer",4)
	courier.animator.pause()
	courier.position=Vector3(0,.248,-.087)
	courier.rotation.x=.175
	var rig:Skeleton3D=courier.head_socket.get_parent()
	for s in [-1,1]:
		var suffix:=".l" if s==1 else ".r"
		for limb in ["arm","leg"]:
			var arm:bool=limb=="arm"
			var tip:=Marker3D.new()
			bike.add_child(tip)
			if arm:tip.position=stem+Vector3(.242*s,.047,-.093)
			else:
				var crank:=Art.new()
				crank.rod(Vector3.ZERO,Vector3(-.121*s,0,0),.043,Art.IRON)
				crank.soft(Vector3(0,-.071,.041),.225,.039,.127,.013,Art.DARK)
				Art.instance(tip,crank.finish())
				pedals.append(tip)
				var link:=Art.new()
				link.rod(Vector3.ZERO,Vector3.UP,.037,Art.IRON)
				cranks.append(Art.instance(bike,link.finish()))
			var ik:=SkeletonIK3D.new()
			ik.root_bone="upper"+limb+suffix
			ik.tip_bone=("hand" if arm else "foot")+suffix
			ik.override_tip_basis=false
			rig.add_child(ik)
			ik.target_node=ik.get_path_to(tip)
			if not arm:
				ik.use_magnet=true
				ik.magnet=Vector3(.24*s,.54,.684)
			ik.start()
	bike.rotation.y=PI*.5

func update(dt:float,g,detail:int,dark:bool,calm:bool)->void:
	var c=g.market.campaign
	color_lane(c.region)
	if not calm:clock+=dt
	var wet:bool=c.weather=="Дождь" or c.region==2
	for i in 2:
		var ride=vehicles[i]
		var car:Node3D=ride.body
		car.visible=not calm and (i==0 or (detail>0 and not dark))
		if not car.visible:continue
		var x:float=fposmod(clock*(3.74 if i else 5.41)+14.+i*24.,56.84)-16.41
		car.position=Vector3(23.95-x if i else x,.043,-17.07-1.855*i)
		ride.update(dt,0.,wet or dark,calm)
	var cycling:=detail>0 and not calm and not wet and not dark
	if cycling and not bike:bicycle()
	if bike:
		bike.visible=cycling
		bike.process_mode=Node.PROCESS_MODE_INHERIT if cycling else Node.PROCESS_MODE_DISABLED
	if not cycling:return
	# Same speed as the flower car to keep a constant safe gap in this lane.
	bike.position=Vector3(fposmod(clock*5.41+4.,56.84)-16.41,.054,-17.118)
	pedal(clock)

func pedal(time:float)->void:
	bike.rotation.z=.049*sin(time*7.2)
	for rim in rims:rim.rotation.x=fposmod(time*5.41/.333,TAU)
	for i in 2:
		var phase:=time*7.2+i*PI
		pedals[i].position=Vector3(.173*(2*i-1),.491+.141*cos(phase),.141*sin(phase))
		var pivot:=Vector3(.082*(2*i-1),.420,.041)
		cranks[i].transform=Transform3D(Basis(Vector3.RIGHT,phase)*Basis.from_scale(Vector3(1.,.141,1.)),pivot)
