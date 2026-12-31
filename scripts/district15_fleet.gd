extends "res://scripts/district15_art.gd"
# Static meshes are shared with the district background vehicles.
const Motor=preload("res://scripts/motor28.gd")
const PAINTS:=[0,4,5,6,1,2]
static var fleet:={}

static func part(key:String,n:=0)->Mesh:
	match key:
		"truck":return Motor.part(13,0,false,Color.TRANSPARENT,false)
		"haul":return Motor.part(13,PAINTS[clampi(n,0,5)],false,Color.TRANSPARENT,false)
		"boat":return Motor.part(21,1)
		"ship":return Motor.part(22,4)
		"barge":return Motor.part(22,8)
		"express":return Motor.part(22,2)
		"loader":return Motor.fitted(Motor.part(22,2),4.52,0.,true)
		"plane":return Motor.part(22,7)
		"fly":return Motor.fitted(Motor.part(22,7),4.04)
	var id:="%s-%d"%[key,n]
	if not fleet.has(id):
		var a=load("res://scripts/district15_fleet.gd").new()
		match key:
			"track":a.lane(n)
			"box":a.parcel()
			"arm":a.block(Vector3.ZERO,1.,.112,.21,STEEL)
			"fork":a.fork()
		fleet[id]=a.finish()
	return fleet[id]

static func build_car(parent:Node3D,n:int)->Node3D:
	var chassis:=Node3D.new()
	parent.add_child(chassis)
	var body:=instance(chassis,part(["truck","boat","loader","fly"][n]))
	body.rotation.y=PI
	if n==1:body.position.y=.163
	if n==0:
		body.scale=Vector3.ONE*.806
		Motor.wheels(body,0)
	if n==2:
		body.position=Vector3(0,.122,-1.52)
		instance(chassis,part("arm"),Vector3(0,.565,1.04))
		instance(chassis,part("fork"),Vector3(0,.68,1.04))
	return chassis

static func spin(car:Node3D,n:int,s:float,dt:float,t:float)->void:
	var body:Node3D=car.get_child(0)
	match n:
		0:
			# Suspension and lean use the steering signal of the original rig.
			body.position.y=.021+.019*sin(21.*t)
			body.rotation.y=PI-.038*s
			var prior:float=body.get_meta("last_motion",t)
			Motor.roll(body,maxf(0.,t-prior)*17.)
			body.set_meta("last_motion",t)
			body.rotation.x=.021*s+.006*sin(13.*t)
		1:body.rotation.z=.042*sin(t*4.4)
		2:
			# The train stays on the rails. Only its loading fork moves sideways.
			body.position.x=-car.position.x
			var arm:Node3D=car.get_child(1)
			arm.scale.x=absf(car.position.x)+.31
			arm.position.x=body.position.x*.5
		3:body.rotation.x=lerpf(body.rotation.x,-.075*minf(1.,car.position.y),minf(1.,dt*5.))

func parcel()->void:
	soft(Vector3.ZERO,.824,.66,.77,.081,GOLD)
	for side in [-1,1]:
		block(Vector3(0,side*.267,0),.88,.119,.828,PALE)
		block(Vector3(side*.247,0,0),.076,.692,.825,FIRE)
		block(Vector3(0,0,.387*side),.227,.247,.043,DAWN)
	for j in 5:
		var a:=TAU*j/5.
		orb(Vector3(.114*sin(a),.378,.114*cos(a)),.154,.124,.144,PALE)
	coin(Vector3.UP*.431,.081,.082,FIRE)

func fork()->void:
	soft(Vector3.ZERO,1.223,.166,1.032,.043,SUN)
	for s in [-1,1]:
		block(Vector3(.527*s,.091,0),.119,.061,.874,IRON)
		for k in 3:block(Vector3(.527*s,.13,(k-1)*.239),.123,.02,.114,PALE)

func lane(mode:int)->void:
	var grass:=Color("#a1ce6b")
	block(Vector3(0,-.631,0),100.,.995,112.,grass)
	var ground:Color=[Color("#768589"),Color("#47afb8"),Color("#bc9a71"),STEEL][mode]
	block(Vector3(0,-.136,0),10.32 if mode==1 else 8.53,.237,104.,ground)
	if mode==2:
		for k in 132:block(Vector3(0,.015,k*.716-47.),2.061,.071,.214,DARK)
	if mode==3:
		for k in 36:block(Vector3(0,.011,2.25*k-40.),.097,.03,1.243,PALE)
	for s in [-1,1]:
		var bank:=5.132 if mode==1 else 4.225
		if mode==2:
			block(Vector3(.71*s,.053,0),.134,.076,104.,IRON)
			block(Vector3(.71*s,.089,0),.051,.026,104.,DAWN)
		elif mode!=1:
			block(Vector3(3.783*s,.017,0),.114,.029,104.,PALE)
		for k in 25:
			var z:float=-42.+3.5*k
			var p:=Vector3((bank+2.454+1.414*sin(k*2.3))*s,-.163,z)
			if k%3:copse(p,1 if mode!=2 else 2,k)
			else:
				orb(p,1.903,1.468,1.74,LEAF)
				orb(p+Vector3(-.66,.25,.51),.954,1.322,1.172,SAGE)
			match mode:
				0:
					block(Vector3(1.149*s,.014,z),.083,.015,1.936,PALE)
					for i in 2:
						block(Vector3(bank*s,.04,z+i*1.75),.211,.169,1.704,DAWN if i else FIRE)
				1:
					orb(Vector3(bank*s,-.06,z),1.387,.953,2.153,STONE)
					for i in 3:
						var at:=Vector3((2.1+2.*sin(k+i*2.189))*s,.003,z+i*1.311)
						block(at,.289+.238*sin(k),.023,.053,WIND)
					if k%2==0:
						var buoy:=Vector3(3.906*s,.149,z)
						orb(buoy,.731,.512,.737,FIRE if s>0 else TURQUOISE)
						coin(buoy+Vector3.UP*.266,.152,.272,PALE)
				2:
					if k%5==1:railway_signal(Vector3(4.2*s,0,z))
					for j in 3:
						var at:=Vector3((3.541+.461*cos(k+j))*s,.016,z+j)
						shape("petal",at,Vector3(.387,.133,.576),STEEL)
				3:
					coin(Vector3(bank*s,.069,z),.093,.372,IRON)
					orb(Vector3(bank*s,.287,z),.242,.224,.239,VANILLA)
					if absf(absf(z)-27.)<1.8:
						for j in 6:block(Vector3((.339+j*.578)*s,.032,z),.336,.026,1.723,DAWN)
