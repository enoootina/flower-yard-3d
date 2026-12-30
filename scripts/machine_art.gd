extends "res://scripts/heirloom.gd"
# Small components are batched by rigid body. Only wheels, blades, moving
# cargo and sprinkler heads need their own transforms at runtime.
const ENAMEL:=Color("#1c9390")
const RIM:=Color("#ffcd5e")
const RUBBER:=Color("#37394a")
const TREAD:=Color("#4f5161")
const IRON:=Color("#516172")
const PISTON:=Color("#b2c7ca")
const CHERRY:=Color("#de5541")
const WATER:=Color("#89e6ee")
const BED:=Color("#be7144")
static var parts:={}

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
	axle(0,0,0,.205,.486,IRON)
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
	rosette(0,Vector3(0,1.028,1.176),.19)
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
	for s in [-1,1]:
		for z in [-1.34,.182]:
			rod(Vector3(.712*s,.948,z),Vector3(.712*s,1.372,z),.081,ENAMEL)
		soft(Vector3(.712*s,1.286,-.579),.113,.159,1.718,.038,RIM)
		for j in 5:shape("box",Vector3(.771*s,1.288,-1.23+.324*j),Vector3(.014,.116,.147),PALE,Vector3(.3,0,0))
		soft(Vector3(.465*s,1.743,.814),.193,.125,.51,.053,ENAMEL)
	soft(Vector3(0,.521,1.68),.655,.098,.108,.026,RIM)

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

# A narrow pair of counter-running tracks. All crossbars share one surface.
func rail(a:Vector3,b:Vector3)->void:
	var delta:=b-a
	var span:=delta.length()
	if span<.01:return
	var axis:=delta/span
	var offset:=Vector3(-axis.z,0,axis.x)
	var yaw:=atan2(axis.x,axis.z)
	var mid:=(a+b)*.5
	var angle:=Vector3(0,yaw,0)
	soft(mid-Vector3.UP*.068,1.09,.176,span,.056,IRON,angle)
	for side in [-1,1]:
		shape("box",mid+offset*side*.521+Vector3.UP*.039,Vector3(.074,.141,span),ENAMEL,angle)
		for i in ceili(span/1.76):
			var base:Vector3=a+axis*(i+.48)*span/ceili(span/1.76)+offset*.43*side
			shape("box",base-Vector3.UP*.229,Vector3(.091,.462,.153),PISTON,angle)
			shape("box",base-Vector3.UP*.388,Vector3(.172,.127,.212),ENAMEL,angle)
	shape("box",mid+Vector3.UP*.043,Vector3(.038,.061,span),RIM,angle)
	var n:=ceili(span/.238)
	for i in n:
		var p:=a+axis*(i+.5)*span/n
		for side in [-1,1]:
			shape("box",p+offset*side*.265+Vector3.UP*.027,Vector3(.421,.054,.167),PISTON,angle)
			if i%4==1:
				shape("box",p+offset*side*.556+Vector3.UP*.043,Vector3(.056,.097,.118),RIM,angle)
