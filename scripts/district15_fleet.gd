extends "res://scripts/district15_art.gd"
# Static meshes are shared with the district background vehicles.
const Wheels=preload("res://scripts/machine_art.gd")
static var fleet:={}

static func part(key:String,n:=0)->Mesh:
	var id:="%s-%d"%[key,n]
	if not fleet.has(id):
		var a=load("res://scripts/district15_fleet.gd").new()
		match key:
			"ship","barge":a.steamer(key=="ship")
			"boat":a.launch_boat()
			"express":a.locomotive(true)
			"loader":a.locomotive(false)
			"truck":a.pickup()
			"haul":a.pickup(n)
			"plane":a.aircraft(true)
			"fly":a.aircraft(false)
			"track":a.lane(n)
			"box":a.parcel()
			"prop":a.rotor()
			"arm":a.block(Vector3.ZERO,1.,.112,.21,STEEL)
			"fork":a.fork()
		fleet[id]=a.finish()
	return fleet[id]

static func build_car(parent:Node3D,n:int)->Node3D:
	var chassis:=Node3D.new()
	parent.add_child(chassis)
	var body:=instance(chassis,part(["truck","boat","loader","fly"][n]))
	if n:body.rotation.y=PI*.5
	if n==0:
		for side in [-1,1]:
			for end in [-1,1]:
				var wheel:=instance(chassis,Wheels.model("wheel"),Vector3(side*.729,.327,.87*end))
				wheel.scale=Vector3.ONE*.645
	if n==2:
		body.position.z=-1.52
		instance(chassis,part("arm"),Vector3(0,.565,1.04))
		instance(chassis,part("fork"),Vector3(0,.68,1.04))
	if n==3:
		instance(chassis,part("prop"),Vector3(0,.982,-1.772))
	return chassis

static func spin(car:Node3D,n:int,s:float,dt:float,t:float)->void:
	var body:Node3D=car.get_child(0)
	match n:
		0:
			body.position.y=.019*sin(21.*t)
			for i in range(1,5):
				var wheel:Node3D=car.get_child(i)
				wheel.rotation=Vector3(-t*19.,-.038*s if wheel.position.z<0 else 0.,0.)
		1:body.rotation.z=.042*sin(t*4.4)
		2:
			# The train stays on the rails. Only its loading fork moves sideways.
			body.position.x=-car.position.x
			var arm:Node3D=car.get_child(1)
			arm.scale.x=absf(car.position.x)+.31
			arm.position.x=body.position.x*.5
		3:car.get_child(1).rotate_z(dt*31.)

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

func pickup(paint:=0)->void:
	var enamel:Color=[FIRE,TURQUOISE,SUN,LILAC,NAVY,ROSE][paint]
	if paint>=1 and paint<=3:
		# Commercial trucks carry a headboard and a pair of tall rack rails.
		for s in [-1,1]:
			for t in [.37,1.33]:
				block(Vector3(.666*s,1.199,t),.087,.341,.096,IRON)
			soft(Vector3(.666*s,1.36,.845),.138,.108,1.18,.047,WOOD)
		block(Vector3(0,1.269,.278),1.35,.325,.093,enamel)
		for j in paint:coin(Vector3((j-.5*(paint-1))*.25,1.637,-.707),.078,.086,SUN)
	elif paint==4:
		for s in [-1,1]:
			block(Vector3(.214*s,.97,-1.167),.14,.026,.519,VANILLA)
			block(Vector3(.214*s,1.622,-.344),.14,.026,1.032,enamel)
	elif paint==5:
		for s in [-1,1]:
			soft(Vector3(.592*s,1.645,-.344),.107,.12,.868,.04,IRON)
			block(Vector3(.69*s,.616,-1.534),.095,.35,.095,IRON)
		for j in 4:orb(Vector3((j-1.5)*.24,1.678,-.619),.183,.178,.163,SUN)
		soft(Vector3(0,.692,-1.567),1.477,.116,.111,.04,STEEL)
	soft(Vector3(0,.435,0),1.46,.267,2.877,.114,IRON)
	soft(Vector3(0,.746,-.548),1.51,.436,1.86,.177,enamel)
	soft(Vector3(0,.723,-1.45),.804,.248,.111,.043,IRON)
	soft(Vector3(0,.493,-1.471),1.565,.14,.163,.052,PALE)
	soft(Vector3(0,1.188,-.344),1.366,.635,1.052,.168,BRINE)
	soft(Vector3(0,1.536,-.344),1.496,.165,1.212,.079,PALE)
	slab(Vector3(0,.713,.822),1.344,1.248,.19,.075,WOOD,DARK)
	for side in [-1,1]:
		for end in [-1,1]:
			block(Vector3(side*.621,1.197,-.343+.45*end),.123,.56,.11,enamel)
			soft(Vector3(side*.683,.705,end*.875),.377,.19,1.036,.084,enamel)
		soft(Vector3(side*.673,.872,.865),.136,.398,1.195,.044,enamel)
		soft(Vector3(side*.671,1.055,.851),.162,.097,1.215,.041,DAWN)
		soft(Vector3(.813*side,1.2,-.714),.277,.174,.134,.052,enamel)
		orb(Vector3(.529*side,.828,-1.448),.25,.25,.19,VANILLA)
		emblem(Vector3(.528*side,.702,1.462),.099,.076,SUN)
	soft(Vector3(0,.802,1.399),1.382,.407,.144,.044,enamel)
	soft(Vector3(0,.524,1.466),1.566,.139,.161,.041,PALE)
	block(Vector3(0,.759,1.48),.437,.14,.036,VANILLA)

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
