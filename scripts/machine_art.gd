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
static var paints:={}

static func equipment_paint(cart:bool)->ShaderMaterial:
	if not paints.has(cart):
		var paint:=ShaderMaterial.new()
		paint.shader=preload("res://shaders/equipment.gdshader")
		paint.set_shader_parameter("atlas",preload("res://scripts/folio.gd").ink(12).get_shader_parameter("atlas"))
		paint.set_shader_parameter("cart",cart)
		paints[cart]=paint
	return paints[cart]

static func model(id:String)->Mesh:
	if not parts.has(id):
		var a=load("res://scripts/machine_art.gd").new()
		match id:
			"tractor":a.tractor_body()
			"trailer":a.trailer_body()
			"mower":a.mower_head()
			"wheel":a.wheel_body()
			"rotor":a.mower_spokes()
			"sprinkler":a.sprinkler_base()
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

# Diameter one, rolls around local X. The tyre has contrasting chevrons,
# a cream rim on both sides, a brass boss and six recessed bolts.
func wheel_body()->void:
	axle(0,0,0,.946,.379,RUBBER)
	for i in 12:
		var theta:=TAU*i/12.
		for side in [-1,1]:
			var p:=Vector3(side*.096,cos(theta)*.47,sin(theta)*.47)
			shape("box",p,Vector3(.199,.06,.114),TREAD if i%2 else RUBBER.lightened(.061),Vector3(theta,0,0))
	axle(0,0,0,.645,.397,PALE)
	axle(0,0,0,.532,.412,RIM)
	axle(0,0,0,.342,.421,PISTON)
	axle(0,0,0,.205,.486,RIM)
	for i in 6:
		var a:=i*TAU/6.
		axle(0,cos(a)*.187,sin(a)*.187,.064,.43,IRON)

func tractor_body()->void:
	soft(Vector3(0,.387,.236),.907,.20,1.732,.064,IRON)
	soft(Vector3(0,.54,.093),.885,.194,1.167,.067,ENAMEL)
	# Body and bonnet.
	soft(Vector3(0,.742,.718),.87,.609,.897,.112,ENAMEL)
	soft(Vector3(0,1.045,.703),.9,.132,.93,.066,ENAMEL.lightened(.112))
	soft(Vector3(0,.799,1.174),.632,.39,.066,.05,IRON)
	for i in 6:
		shape("box",Vector3(-.237+i*.094,.807,1.213),Vector3(.026,.309,.023),PISTON)
	soft(Vector3(0,.44,1.237),1.109,.145,.16,.053,PALE)
	soft(Vector3(0,.44,1.326),.412,.123,.032,.012,CHERRY)
	rosette(0,Vector3(0,1.026,1.189),.26)
	for i in 5:soft(Vector3(0,.651+.078*i,1.243),.537,.021,.036,.009,RIM)
	# Seat, tow bar and hinged mudguards.
	soft(Vector3(0,.876,-.54),.622,.523,.104,.047,DARK,Vector3(-.167,0,0))
	soft(Vector3(0,.685,-.191),.72,.23,.69,.067,Color("#795242"))
	soft(Vector3(0,.40,-.712),.19,.133,.45,.041,IRON)
	orb(Vector3(0,.42,-.899),.193,.17,.193,PISTON)
	for side in [-1,1]:
		soft(Vector3(.555*side,.929,-.225),.391,.12,.805,.059,ENAMEL)
		soft(Vector3(.555*side,.74,-.628),.365,.443,.096,.041,ENAMEL)
		soft(Vector3(.55*side,.835,-.684),.229,.114,.05,.024,CHERRY)
		soft(Vector3(.452*side,.912,.713),.048,.077,.723,.017,PALE)
		soft(Vector3(.55*side,.36,.226),.273,.094,.355,.033,PISTON)
		orb(Vector3(.37*side,.925,1.163),.21,.208,.15,RIM)
		orb(Vector3(.37*side,.925,1.211),.176,.176,.105,PALE)
	# Exhaust stack is off-centre so the driver's face stays clear.
	var pipe:=Vector3(.331,1.012,.794)
	rod(pipe,pipe+Vector3.UP*.481,.093,IRON)
	rod(pipe+Vector3.UP*.154,pipe+Vector3.UP*.391,.133,PISTON)
	rod(pipe+Vector3.UP*.479,pipe+Vector3(.0,.52,.109),.105,IRON)
	var centre:=Vector3(0,1.108,.091)
	rod(Vector3(0,.645,.287),centre,.055,IRON)
	for i in 12:
		var a:=i*TAU/12.
		var b:=(i+1)*TAU/12.
		var p:=centre+Vector3(.229*cos(a),.145*sin(a),.14*sin(a))
		var q:=centre+Vector3(.229*cos(b),.145*sin(b),.14*sin(b))
		rod(p,q,.045,RUBBER)
		if i%4==0:rod(p,centre,.032,IRON)
	orb(centre,.146,.094,.13,RIM)

func trailer_body()->void:
	soft(Vector3(0,.328,0),1.261,.176,1.46,.079,ENAMEL.darkened(.24))
	soft(Vector3(0,.429,0),1.324,.129,1.455,.038,BED)
	for side in [-1,1]:
		for i in 2:
			soft(Vector3(.617*side,.535+.159*i,0),.089,.141,1.42,.022,WOOD.lightened(.16*i))
			soft(Vector3(0,.535+.159*i,.69*side),1.275,.141,.09,.024,WOOD.lightened(.16*i))
		for z in [-.645,0,.645]:
			soft(Vector3(.652*side,.625,z),.075,.464,.089,.023,ENAMEL)
			orb(Vector3(.695*side,.68,z),.052,.074,.074,PALE)
		soft(Vector3(.43*side,.54,-.751),.218,.108,.038,.015,CHERRY)
		rod(Vector3(.503*side,.38,.54),Vector3(0,.412,1.13),.089,IRON)
	soft(Vector3(0,.586,-.747),.424,.262,.064,.024,ENAMEL)
	rosette(0,Vector3(0,.57,-.8),.22)
	for side in [-1,1]:
		soft(Vector3(.622*side,.811,0),.108,.06,1.464,.018,RIM)
		for i in [-1,1]:
			orb(Vector3(.683*side,.545,.643*i),.061,.066,.059,RIM)

func mower_head()->void:
	# Two drums behind a blunt, slotted comb and the walk-behind grips.
	soft(Vector3(0,.274,.842),1.667,.213,.844,.104,ENAMEL.darkened(.21))
	soft(Vector3(0,.405,.864),1.49,.126,.742,.055,CHERRY)
	soft(Vector3(0,.575,.731),.533,.335,.483,.077,RIM)
	soft(Vector3(0,.750,.729),.451,.06,.374,.03,IRON)
	for i in 4:shape("box",Vector3(.093*(i-1.5),.786,.713),Vector3(.033,.023,.274),PISTON)
	for i in 14:
		shape("box",Vector3((i-6.5)*.117,.19,1.296),Vector3(.065,.092,.225),PALE,Vector3(.149,0,0))
	for side in [-1,1]:
		rod(Vector3(.414*side,.421,.601),Vector3(.307*side,.71,.276),.068,PISTON)
		rod(Vector3(.21*side,.714,.276),Vector3(.372*side,.714,.276),.084,IRON)
	soft(Vector3(0,.35,1.296),1.549,.091,.092,.029,RIM)
	for side in [-1,1]:
		soft(Vector3(side*.695,.47,.843),.13,.207,.773,.059,CHERRY)
		rosette(0,Vector3(side*.695,.483,1.241),.205)
	soft(Vector3(0,.672,.35),.549,.078,.099,.037,ENAMEL)
	rosette(0,Vector3(0,.672,.419),.19)

func mower_spokes()->void:
	shape("post",Vector3.ZERO,Vector3(.45,.065,.45),DARK)
	for i in 3:
		var a:=i*TAU/3.
		soft(Vector3(.14*cos(a),.045,.14*sin(a)),.255,.056,.075,.016,PALE,Vector3(0,-a,0))
	shape("post",Vector3.UP*.073,Vector3(.144,.06,.144),RIM)

func sprinkler_base()->void:
	shape("post",Vector3.UP*.091,Vector3(.372,.158,.372),ENAMEL)
	shape("post",Vector3.UP*.441,Vector3(.099,.683,.099),PISTON)
	shape("post",Vector3.UP*.743,Vector3(.217,.158,.217),RIM)
	orb(Vector3.UP*.828,.262,.187,.262,ENAMEL)

func spray()->void:
	for side in [-1,1]:
		rod(Vector3.ZERO,Vector3(.264*side,.093,0),.067,RIM)
		for j in 9:
			var t:=j/9.
			var p:=Vector3((.279+1.93*t)*side,.11+2.57*t-3.23*t*t,0)
			shape("petal",p,Vector3(.158,.083,.086),WATER if j%2==0 else PALE,Vector3(0,0,side*atan2(2.57-6.46*t,1.93)))

func truck_rack()->void:
	# Two brass stanchions on the loading deck. Each additional freight
	# rank installs one of the beacons at the ends of the top rail.
	for z in [-.674,1.544]:
		soft(Vector3(-.847,.796,z),.082,.854,.094,.021,ENAMEL)
		soft(Vector3(-.847,1.173,z),.197,.097,.192,.029,RIM)
		for y in [.523,.923]:
			soft(Vector3(-.847,y,z),.121,.08,.113,.021,PALE)
	soft(Vector3(-.89,.455,.435),.092,.106,2.238,.026,RIM)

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
