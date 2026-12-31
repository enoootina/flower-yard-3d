extends "res://scripts/heirloom.gd"
# Small components are batched by rigid body. Only wheels, blades, moving
# cargo and sprinkler heads need their own transforms at runtime.
const ENAMEL:=Color("#116b63")
const RIM:=Color("#f5b04d")
const RUBBER:=Color("#412d31")
const TREAD:=Color("#543f3d")
const IRON:=Color("#516172")
const PISTON:=Color("#bf7634")
const CHERRY:=Color("#de5541")
const WATER:=Color("#89e6ee")
const BED:=Color("#be7144")
static var parts:={}
static func model(id:String)->Mesh:
	if id in ["tractor","mower","trailer","wheel","sprinkler"]:
		return preload("res://scripts/motor28.gd").part(12,{"tractor":0,"mower":1,"trailer":6,"wheel":8,"sprinkler":3}[id],false)
	if not parts.has(id):
		var a=load("res://scripts/machine_art.gd").new()
		match id:
			"rotor":a.mower_spokes()
			"water":a.spray()
			"truck":a.truck_rack()
			"boat":a.boat_rack()
			"light":a.signal_lamp()
			"link":a.rod(Vector3.ZERO,Vector3.BACK,.092,IRON)
			"tote":a.boxed_goods()
		parts[id]=a.finish()
	return parts[id]

func axle(x:float,y:float,z:float,d:float,w:float,c:Color)->void:
	shape("post",Vector3(x,y,z),Vector3(d,w,d),c,Vector3(0,0,PI*.5))

func mower_spokes()->void:
	shape("post",Vector3.ZERO,Vector3(.45,.065,.45),DARK)
	for i in 3:
		var a:=i*TAU/3.
		soft(Vector3(.14*cos(a),.045,.14*sin(a)),.255,.056,.075,.016,PALE,Vector3(0,-a,0))
	shape("post",Vector3.UP*.073,Vector3(.144,.06,.144),RIM)

func spray()->void:
	for side in [-1,1]:
		rod(Vector3.ZERO,Vector3(.264*side,.093,0),.067,RIM)
		for j in 9:
			var t:=j/9.
			var p:=Vector3((.279+1.93*t)*side,.11+2.57*t-3.23*t*t,0)
			shape("petal",p,Vector3(.158,.083,.086),WATER if j%2==0 else PALE,Vector3(0,0,side*atan2(2.57-6.46*t,1.93)))

func truck_rack()->void:
	# Two longitudinal rails and tie-downs above the reinforced trailer roof.
	for side in [-1,1]:
		var x:float=.481*side
		soft(Vector3(x,1.821,.935),.057,.069,2.078,.022,RIM)
		for z in [-.069,.434,.935,1.436,1.939]:
			soft(Vector3(x,1.785,z),.075,.127,.067,.021,ENAMEL)
		soft(Vector3(0,1.789,.935+1.004*side),1.019,.087,.073,.02,RIM)

func boat_rack()->void:
	for s in [-1,1]:
		# Keep both feet on the deck, inside the chamfered stern.
		for x in [.235,1.173]:
			rod(Vector3(x,.506,.56*s),Vector3(x,.948,.56*s),.054,ENAMEL)
			soft(Vector3(x,.564,.56*s),.118,.046,.108,.019,ENAMEL)
		rod(Vector3(.235,.94,.56*s),Vector3(1.173,.94,.56*s),.064,RIM)
		soft(Vector3(-.495,1.408,.365*s),.664,.094,.141,.034,ENAMEL)

func signal_lamp()->void:
	shape("post",Vector3.UP*.044,Vector3(.253,.087,.253),IRON)
	shape("post",Vector3.UP*.142,Vector3(.205,.143,.205),CHERRY)
	orb(Vector3.UP*.215,.197,.09,.197,RIM)

func boxed_goods()->void:
	soft(Vector3(0,.054,0),.49,.108,.40,.034,WOOD)
	for side in [-1,1]:soft(Vector3(0,.125,side*.174),.49,.077,.049,.015,BED)
