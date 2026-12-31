extends "res://scripts/district15_art.gd"
# Static meshes are shared with the district background vehicles.
const PAINTS:=[0,4,5,6,1,2]
static var fleet:={}

static func part(key:String,n:=0)->Mesh:
	match key:
		"truck":return DistrictFolio.model(13,0,2.64)
		"haul":return DistrictFolio.model(13,PAINTS[clampi(n,0,5)],2.64)
		"boat":return DistrictFolio.model(21,1,3.54)
		"ship":return DistrictFolio.model(22,4,7.44)
		"barge":return DistrictFolio.model(22,8,5.51)
		"express":return DistrictFolio.model(22,2,8.55)
		"loader":return DistrictFolio.model(22,2,4.52)
		"plane":return DistrictFolio.model(22,7,6.11)
		"fly":return DistrictFolio.model(22,7,4.04)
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
	if n:body.rotation.y=-PI*.5 if n==2 else -.87
	if n==1:body.position.y=.163
	if n==0:
		# The painted nose points left, while the truck frame advances along -Z.
		body.rotation.y=-PI*.5
		body.scale=Vector3(1.,.72,1.31)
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
			body.rotation.y=-PI*.5-.038*s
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

func steamer(passengers:bool)->void:
	var length:=7.93 if passengers else 5.94
	slab(Vector3.UP*.66,length,2.311,.609,.77,NAVY,NAVY)
	slab(Vector3.UP*.772,length+.11,2.36,.129,.808,WOOD,FIRE)
	slab(Vector3.UP*.816,length-.17,2.173,.073,.697,WOOD,DAWN)
	var cabin:=0. if passengers else -1.757
	for j in (2 if passengers else 1):
		var at:=Vector3(cabin,1.219+.796*j,0)
		var width:=5.4-1.6*j if passengers else 1.53
		soft(at,width,.841,1.663,.159,PALE)
		soft(at+Vector3.UP*.44,width+.24,.125,1.92,.055,TURQUOISE)
		for s in [-1,1]:
			var count:=int(width/.598)
			for k in count:
				emblem(at+Vector3((k-(count-1)*.5)*.598,.053,s*.835),.176,.063,BRINE)
	for side in [-1,1]:
		for j in 6:
			var at:=Vector3((j-2.5)*.86,.54,side*1.168)
			emblem(at,.139,.071,PALE)
			emblem(at+Vector3(0,0,.05*side),.101,.061,IRON)
		if passengers:
			var top:=Vector3(side*.81,2.798,0)
			coin(top,.31,.932,FIRE)
			coin(top+Vector3.UP*.451,.344,.21,IRON)
			coin(top+Vector3.UP*.268,.311,.105,DAWN)
		else:
			for i in 3:
				var p:=Vector3(-.384+i*.969,1.174,side*.449)
				var tint:Color=PAINT[i+int(side>0)]
				soft(p,.907,.698,.844,.062,tint)
				for k in 3:block(p+Vector3(-.293+.294*k,.012,0),.032,.721,.871,tint.lightened(.18))
	pennant(Vector3(length*.412,.807,0),FIRE,1.51)

func boiler(p:Vector3,d:float,w:float,tint:Color)->void:
	shape("post",p,Vector3(d,w,d),tint,Vector3(0,0,PI*.5))

func locomotive(express:bool)->void:
	for wagon in (4 if express else 2):
		var at:=Vector3(-wagon*(3.681 if express else 2.67),0,0)
		var width:=3.417 if express else (2.711 if wagon==0 else 2.293)
		var height:=.69 if express or wagon==0 else .498
		soft(at+Vector3.UP*height,width,.271,1.434,.088,FIRE)
		if wagon>0:block(at+Vector3(width*.54,.487,0),.884,.198,.22,IRON)
		for side in [-1,1]:
			for i in 3:
				var w:=at+Vector3((i-1)*width*.317,.462 if express else .336,.71*side)
				emblem(w,.311,.194,IRON)
				emblem(w+Vector3(.0,0,.101*side),.216,.066,PALE)
				emblem(w+Vector3(.0,0,.141*side),.146,.035,FIRE)
			block(at+Vector3(0,.426,.881*side),width*.71,.081,.062,STEEL)
		if wagon==0 or not express:continue
		var paint:Color=PAINT[wagon]
		soft(at+Vector3.UP*1.438,3.257,1.356,1.51,.138,paint)
		soft(at+Vector3.UP*2.174,3.526,.291,1.72,.121,DAWN)
		for i in 5:
			var window:=at+Vector3((i-2)*.604,1.671,0)
			block(window,.488,.613,1.534,DAWN)
			block(window,.398,.527,1.559,BRINE)
	var cab:=Vector3(-.84,1.402,0)
	soft(cab,1.146,1.429,1.514,.116,TURQUOISE)
	soft(cab+Vector3.UP*.721,1.379,.212,1.786,.094,IRON)
	soft(cab+Vector3.UP*.269,.817,.542,1.553,.074,DAWN)
	soft(cab+Vector3.UP*.269,.687,.431,1.594,.046,BRINE)
	boiler(Vector3(.512,1.19,0),1.113,1.883,NAVY)
	for i in 3:boiler(Vector3(.141+i*.579,1.19,0),1.144,.078,SUN)
	boiler(Vector3(1.462,1.19,0),.852,.101,IRON)
	boiler(Vector3(1.537,1.19,0),.345,.134,VANILLA)
	coin(Vector3(.946,1.99,0),.205,.784,IRON)
	coin(Vector3(.946,2.321,0),.293,.258,FIRE)
	coin(Vector3(.946,2.472,0),.335,.092,IRON)
	orb(Vector3(.157,1.786,0),.44,.423,.44,SUN)

func fork()->void:
	soft(Vector3.ZERO,1.223,.166,1.032,.043,SUN)
	for s in [-1,1]:
		block(Vector3(.527*s,.091,0),.119,.061,.874,IRON)
		for k in 3:block(Vector3(.527*s,.13,(k-1)*.239),.123,.02,.114,PALE)

func aircraft(static_prop:bool)->void:
	orb(Vector3(0,.961,0),3.907,.934,1.011,SUN)
	soft(Vector3(.2,.946,0),1.096,.195,4.582,.089,FIRE)
	soft(Vector3(-1.48,1.,0),.631,.107,1.81,.052,PALE)
	orb(Vector3(-1.52,1.387,0),.767,1.071,.139,FIRE,Vector3(0,0,.26))
	orb(Vector3(.487,1.376,0),1.037,.719,.865,BRINE)
	soft(Vector3(-.681,1.364,0),1.037,.091,.825,.041,WOOD)
	boiler(Vector3(1.529,.982,0),.674,.371,NAVY)
	boiler(Vector3(1.349,.982,0),.733,.103,PALE)
	orb(Vector3(1.894,.982,0),.417,.384,.384,FIRE)
	for s in [-1,1]:
		var leg:=Vector3(.53,.223,.519*s)
		rod(Vector3(.528,.921,.229*s),leg,.089,STEEL)
		emblem(leg,.218,.153,IRON)
		emblem(leg+Vector3(0,0,.069*s),.125,.075,PALE)
		soft(Vector3(.2,.954,1.954*s),1.104,.198,.211,.051,DAWN)
		orb(Vector3(.183,1.,2.247*s),.305,.164,.142,LEAF if s==1 else ROSE)
	rod(Vector3(-1.37,.959,0),Vector3(-1.485,.172,0),.073,STEEL)
	emblem(Vector3(-1.485,.127,0),.133,.148,IRON)
	if static_prop:
		soft(Vector3(1.772,.982,0),.061,1.686,.118,.028,STEEL,Vector3(.36,0,0))

func rotor()->void:
	soft(Vector3.ZERO,.134,1.68,.071,.032,IRON)
	for s in [-1,1]:soft(Vector3(0,s*.723,0),.14,.176,.086,.02,VANILLA)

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
