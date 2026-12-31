extends "res://scripts/heirloom.gd"
## Assemblies for the five special trades. Meshes are shared across visits.
const HUE:=[Color("#9562ba"),Color("#c34936"),Color("#36799d"),Color("#259997"),Color("#865bbf")]
const METAL:=Color("#4f565e")
const WHEAT:=Color("#edbb57")
const MILK:=Color("#f9f0da")
const CAMEL:=Color("#d89c55")
const CREST:=[Color("#f85257"),Color("#4598ac"),Color("#8a5ba0")]
static var tools:={}
static func get_piece(tag:String,index:=0)->Mesh:
	var id:=tag+"-"+str(index)
	if not tools.has(id):
		var a=load("res://scripts/voyage_tools.gd").new()
		match tag:
			"pennant":a.pennant(index)
			"vine":a.vine()
			"grapes":a.grapes()
			"press":a.press()
			"wheel":a.wheel()
			"oil":a.oil()
			"lock":a.lock_gate()
			"bridge":a.crossing()
			"lever":a.lever(index)
			"freight":a.floral_load()
			"hay":a.hay()
			"fence":a.pen()
			"goat":a.goat(index)
			"goat_head":a.goat_head(index)
			"lift":a.gondola()
			"milk":a.milk()
			"tower":a.pylon()
			"irrigation":a.irrigation(index)
			"float":a.pointer()
			"camel":a.camel(index)
			"leg":a.leg()
			"shrine":a.shrine()
			"nest":a.nest()
			"fire":a.luminescence()
		tools[id]=a.finish()
	return tools[id]
func pennant(r:int)->void:
	rod(Vector3.ZERO,Vector3.UP*2.35,.072,DARK)
	orb(Vector3.UP*2.32,.154,.172,.158,GOLD)
	soft(Vector3(-.2,1.763,0),.38,.9,.085,.033,HUE[r])
	soft(Vector3(-.2,1.763,.071),.208,.208,.048,.03,PALE,Vector3(0,0,PI*.25))
	for s in [-1,1]:soft(Vector3(-.2,1.763+.34*s,.067),.38,.04,.05,.01,GOLD)
func vine()->void:
	soft(Vector3(0,.09,0),1.01,.176,4.32,.096,Color("#a57448"))
	for j in 3:
		var z:float=(j-1)*1.95
		rod(Vector3(0,.01,z),Vector3(0,1.78,z),.14,DARK)
		soft(Vector3(0,1.8,z),.2,.113,.2,.04,WOOD)
	for h in [.66,1.33]:
		rod(Vector3(0,h,-2.),Vector3(0,h,2.),.089,DARK)
	for j in 6:
		var z:float=(j-2.5)*.637
		rod(Vector3(.11,.12,z),Vector3(-.036,1.29,z+.24),.106,DARK)
		for k in 6:
			var a:=k*2.4+j*.65
			var at:=Vector3(.34*sin(a),1.34+.121*sin(2.4*j+k),z+.23*cos(a))
			shape("petal",at,Vector3(.71,.32,.52),Color("#468741").lightened(.068*(k%4)),Vector3(.28*sin(a),a,-.62*sin(a)))
func grapes()->void:
	for j in 6:
		var z:float=(j-2.5)*.637
		for side in [-1,1]:
			var pos:=Vector3(side*.417,.97+.09*cos(j*2.28),z)
			for k in 8:
				var p:=pos+Vector3(.118*sin(k*2.4),.178-.052*k,.14*cos(k*2.4))*(.96 if k<6 else .49)
				if k>=6:p.y-=.153
				shape("petal",p,Vector3(.236,.247,.245),Color("#62358e").lightened(.075*(k%3)))
			shape("petal",pos+Vector3(.034,.32,0),Vector3(.25,.33,.32),LEAF)
func press()->void:
	soft(Vector3(0,.145,0),1.8,.29,1.41,.138,DARK)
	for i in 12:
		var a:=TAU*i/12.
		soft(Vector3(.548*sin(a),.677,.548*cos(a)),.274,.752,.126,.024,WOOD.darkened(.133*(i%2)),Vector3(0,a,0))
	for level in [.391,.876]:
		shape("post",Vector3.UP*level,Vector3(1.23,.097,1.23),METAL)
	shape("post",Vector3.UP*1.043,Vector3(1.067,.1,1.067),HUE[0])
	shape("post",Vector3.UP*1.215,Vector3(1.065,.149,1.065),DARK)
	for i in 9:shape("post",Vector3.UP*(1.281+i*.107),Vector3(.18 if i%2 else .126,.113,.18 if i%2 else .126),METAL.lightened(.18*(i%2)))
	for s in [-1,1]:soft(Vector3(.786*s,1.074,0),.157,1.94,.188,.024,DARK)
	soft(Vector3(0,1.78,0),1.92,.291,.212,.04,WOOD)
	rod(Vector3(-.61,2.18,0),Vector3(.61,2.18,0),.104,COPPER)
	rod(Vector3(0,1.598,0),Vector3(.168,1.609,.782),.105,METAL)
	rod(Vector3(.39,.379,.337),Vector3(.709,.347,.97),.082,COPPER)
	shape("post",Vector3(.73,.172,1.05),Vector3(.445,.344,.445),DARK)
	shape("post",Vector3(.73,.34,1.05),Vector3(.334,.026,.338),WHEAT)
func wheel()->void:
	for i in 12:
		var a:=TAU*i/12.
		var b:=TAU*(i+1)/12.
		var p:=Vector3(.44*cos(a),.44*sin(a),0)
		rod(p,Vector3(.44*cos(b),.44*sin(b),0),.088,COPPER)
		if i%2==0:rod(p,Vector3.ZERO,.05,DARK)
	orb(Vector3.ZERO,.186,.186,.19,GOLD)
	rod(Vector3(.44,0,0),Vector3(.44,0,.2),.098,METAL)
func oil()->void:
	soft(Vector3(0,.446,0),1.36,.903,.765,.068,DARK)
	for i in 5:soft(Vector3(0,.096+i*.176,.396),1.35,.163,.074,.022,WOOD)
	for i in 4:
		var p:=Vector3((i-1.5)*.312,.923,0)
		orb(p+Vector3.UP*.242,.25,.5,.257,HUE[0].darkened(.13))
		shape("post",p+Vector3.UP*.453,Vector3(.121,.251,.121),HUE[0])
		shape("post",p+Vector3.UP*.587,Vector3(.149,.079,.149),GOLD)
		soft(p+Vector3(0,.259,.126),.19,.209,.037,.017,PALE)
		shape("petal",p+Vector3(0,.256,.14),Vector3(.105,.155,.05),Color("#b980d4"))
func lock_gate()->void:
	for i in 5:
		soft(Vector3(0,.08+.202*i,0),3.12,.195,.179,.033,WOOD.darkened(.10*(i%2)))
	for j in 3:
		soft(Vector3(1.33*(j-1),.533,.09),.185,1.12,.16,.04,DARK)
		for y in [.21,.78]:orb(Vector3(1.33*(j-1),y,.161),.114,.114,.114,GOLD)
func lever(r:int)->void:
	soft(Vector3(0,.158,0),.762,.31,.582,.08,METAL)
	soft(Vector3(0,.55,0),.286,1.13,.278,.043,WOOD)
	if r==1:return
	for i in 8:
		var a:=i*PI*.25
		var b:=(i+1)*PI*.25
		var p:=Vector3(.386*sin(a),.844+.386*cos(a),.143)
		rod(p,Vector3(.386*sin(b),.844+.386*cos(b),.143),.093,HUE[r])
		if i%2==0:rod(p,Vector3(0,.844,.13),.046,PALE)
	orb(Vector3(0,.84,.13),.147,.14,.118,METAL)
func pointer()->void:
	rod(Vector3.ZERO,Vector3(0,.43,.031),.067,GOLD)
	orb(Vector3(0,.413,.041),.177,.172,.172,Color("#ed6258"))
func crossing()->void:
	for i in 12:
		var x:float=i*.392-2.16
		var y:float=.15+.41*cos(x*.675)
		soft(Vector3(x,y,0),.374,.157,1.845,.038,WOOD.darkened(.06*(i%2)))
		for s in [-1,1]:
			soft(Vector3(x,y+.67,.875*s),.42,.085,.084,.013,HUE[1],Vector3(0,0,-.249*sin(x*.655)))
			if i%3==0:rod(Vector3(x,y,.875*s),Vector3(x,y+.76,.875*s),.104,DARK)
func floral_load()->void:
	soft(Vector3.UP*.158,.81,.31,.825,.048,DARK)
	for i in 12:
		var p:=Vector3((i%3-1)*.233,.52+.061*sin(i),(.194*(i/3-1.5)))
		rod(p-Vector3.UP*.236,p,.04,LEAF)
		shape("petal",p,Vector3(.211,.288,.21),[Color("#ff4f5f"),PALE,GOLD][i%3])
func hay()->void:
	for j in 3:
		var center:=Vector3(0,.42+(.718 if j==2 else 0.),0 if j==2 else (j-.5)*.87)
		soft(center,1.44,.78,.85,.155,WHEAT.darkened(.065*j))
		for s in [-1,1]:soft(center+Vector3(s*.416,0,0),.072,.824,.892,.17,DARK)
		for i in 9:
			shape("petal",center+Vector3(.273*sin(i*1.96),.4,.267*cos(i)),Vector3(.286,.082,.043),PALE,Vector3(0,i*.7,.29*sin(i)))
func pen()->void:
	soft(Vector3(.31,.063,0),2.81,.12,5.83,.56,Color("#70ae57"))
	for s in [-1,1]:
		for z in [-2.7,2.7]:
			soft(Vector3(s,.58,z),.178,1.16,.183,.034,DARK)
			for y in [.37,.849]:
				soft(Vector3(0,y,z),2.1,.135,.141,.02,WOOD)
		for y in [.37,.849]:
			soft(Vector3(1.,y,1.354*s),.139,.144,2.73,.02,WOOD)
	for i in 18:
		shape("petal",Vector3(.529*cos(2.1*i),.138,2.38*sin(i)),Vector3(.094,.299,.057),LEAF,Vector3(0,0,.21*i))
func goat(n:int)->void:
	var wool:Color=[MILK,Color("#a26c41"),Color("#e2cab4")][n]
	orb(Vector3(0,.538,0),.517,.569,.842,wool)
	orb(Vector3(0,.66,.29),.423,.582,.331,wool)
	orb(Vector3(0,.694,-.38),.152,.184,.259,wool,Vector3(.861,0,0))
	for s in [-1,1]:
		for z in [-.246,.239]:
			rod(Vector3(.145*s,.09,z),Vector3(.145*s,.49,z),.102,wool.darkened(.197))
			soft(Vector3(.145*s,.11,z),.124,.137,.14,.036,METAL)
		orb(Vector3(.23*s,.562,-.096),.094,.271,.236,DARK if n!=1 else MILK)
func goat_head(n:int)->void:
	var wool:Color=[MILK,Color("#a26c41"),Color("#e2cab4")][n]
	orb(Vector3.UP*.188,.418,.439,.394,wool)
	orb(Vector3(0,.119,.171),.322,.233,.251,wool.darkened(.12))
	orb(Vector3(0,-.039,.176),.13,.253,.123,wool)
	orb(Vector3(0,.122,.29),.141,.088,.068,METAL)
	orb(Vector3(0,.025,-.03),.425,.099,.441,CREST[n])
	orb(Vector3(0,-.034,.112),.139,.159,.124,GOLD)
	for s in [-1,1]:
		orb(Vector3(.127*s,.248,.16),.078,.087,.077,METAL)
		rod(Vector3(.096*s,.361,-.02),Vector3(.161*s,.531,-.14),.08,DARK)
		shape("petal",Vector3(.221*s,.293,-.04),Vector3(.201,.099,.122),wool,Vector3(0,0,-.45*s))
func pylon()->void:
	for s in [-1,1]:
		rod(Vector3(s*.537,0,0),Vector3(s*.267,3.55,0),.136,METAL)
		for j in 3:rod(Vector3(.435*s,j+.12,0),Vector3(-.381*s,j+1.1,0),.068,METAL)
		soft(Vector3(s*.533,.14,0),.401,.291,.4,.063,METAL)
	soft(Vector3(0,3.45,0),1.46,.22,.415,.04,CREST[0])
	for side in [-1,1]:
		shape("post",Vector3(.281*side,3.486,.204),Vector3(.337,.262,.337),METAL,Vector3(.5*PI,0,0))
func gondola()->void:
	rod(Vector3.ZERO,Vector3.DOWN*.537,.086,METAL)
	orb(Vector3.ZERO,.21,.21,.24,METAL)
	for height in [-.476,-1.74]:
		soft(Vector3.UP*height,1.81,.231,1.21,.17,Color("#e43c4b"))
	soft(Vector3(0,-1.513,0),1.66,.35,1.06,.145,Color("#c43141"))
	soft(Vector3(0,-.953,-.487),1.62,.76,.116,.047,Color("#75c6d6"))
	for side in [-1,1]:
		soft(Vector3(.746*side,-.953,0),.142,.76,.942,.057,Color("#62b0c9"))
		for z in [-.474,.477]:soft(Vector3(.743*side,-.951,z),.093,.963,.103,.015,MILK)
	soft(Vector3(0,-1.307,.541),1.52,.083,.061,.013,PALE)
	orb(Vector3(0,-1.493,.541),.199,.204,.128,GOLD)
func milk()->void:
	for side in [-1,1]:
		var p:=Vector3(.258*side,0,.139)
		shape("post",p+Vector3.UP*.42,Vector3(.404,.79,.404),Color("#a9bbc6"))
		shape("post",p+Vector3.UP*.832,Vector3(.317,.167,.317),MILK)
		shape("post",p+Vector3.UP*.917,Vector3(.37,.073,.37),CREST[side+1])
		soft(p+Vector3(0,.514,.194),.193,.235,.051,.011,PALE)
		shape("petal",p+Vector3(0,.52,.227),Vector3(.105,.16,.046),HUE[2])
func irrigation(row:int)->void:
	var side:float=-1. if row==0 else 1.
	var aqua:=Color("#50e2dc")
	for j in [-1,1]:
		var p:=Vector3(j*4.76,.11,side*6.195)
		soft(p,5.9,.104,.184,.07,aqua)
		for k in 3:
			var center:=p+Vector3((k-1)*1.57,.069,-side*2.27)
			soft(center,1.32,.025,3.68,.22,Color("#684834"))
			soft(center+Vector3(.786,.042,0),.116,.061,4.41,.03,aqua)
			for i in 4:shape("petal",center+Vector3(.772,.087,.44*(i-1.6)),Vector3(.103,.058,.24),PALE)
	# Buried pipes pass below the main stone path.
	soft(Vector3(-8.79,.138,4.39*side),1.66,.114,.196,.059,aqua)
	soft(Vector3(-7.88,.141,5.29*side),.168,.112,1.97,.048,aqua)
	soft(Vector3(-7.626,.111,6.195*side),.575,.107,.194,.05,aqua)
func camel(n:int)->void:
	var hide:=CAMEL.lightened(.04*n)
	orb(Vector3(0,.992,0),.714,.711,1.475,hide)
	orb(Vector3(0,1.289,0),.569,.641,.623,hide)
	orb(Vector3(0,.996,-.715),.114,.391,.122,hide.darkened(.12))
	orb(Vector3(0,.834,-.748),.137,.142,.156,DARK)
	rod(Vector3(0,1.027,.486),Vector3(0,1.806,.884),.301,hide)
	orb(Vector3(0,1.884,.909),.381,.438,.413,hide)
	orb(Vector3(0,1.843,1.127),.331,.216,.318,hide.lightened(.214))
	orb(Vector3(0,1.464,0),.79,.318,.824,CREST[n])
	orb(Vector3(0,1.63,0),.497,.193,.387,WHEAT)
	for s in [-1,1]:
		orb(Vector3(.131*s,2.064,.806),.12,.229,.101,hide,Vector3(0,0,-.26*s))
		orb(Vector3(.166*s,1.94,.999),.069,.071,.072,METAL)
		soft(Vector3(.38*s,1.168,.013),.243,.525,.624,.086,CREST[n])
		soft(Vector3(.38*s,1.182,.013),.27,.086,.626,.093,PALE)
		orb(Vector3(.5*s,1.214,.014),.113,.134,.161,GOLD)
		rod(Vector3(.149*s,1.891,1.142),Vector3(.217*s,1.598,.459),.031,DARK)
func leg()->void:
	rod(Vector3.ZERO,Vector3.DOWN*.774,.134,CAMEL)
	orb(Vector3(0,-.411,.012),.166,.164,.16,CAMEL.darkened(.024))
	soft(Vector3(0,-.772,.029),.181,.19,.246,.05,DARK)
func shrine()->void:
	for i in 3:shape("post",Vector3.UP*(.16+.21*i),Vector3(1.68-.24*i,.276,1.68-.24*i),Color("#635882"))
	orb(Vector3.UP*1.536,.925,1.52,.925,Color("#92fcdd"))
	for i in 7:
		var a:=TAU*i/7.
		var p:=Vector3(cos(a),0,sin(a))*.591
		rod(p+Vector3.UP*.568,p*.71+Vector3.UP*2.219,.096,Color("#9a7abe"))
		orb(p+Vector3.UP*.735,.22,.217,.22,GOLD)
	shape("post",Vector3.UP*2.183,Vector3(1.34,.192,1.34),Color("#8857bc"))
	orb(Vector3.UP*2.289,.982,.571,.982,Color("#9269db"))
	orb(Vector3.UP*2.59,.204,.307,.204,GOLD)
func nest()->void:
	for i in 11:
		var a:=TAU*i/11.
		var p:=Vector3(cos(a),0,sin(a))*1.28
		orb(p,.322,.252,.36,Color("#785bb4"))
		if i%3==1:
			rod(p,p+Vector3.UP*.578,.068,PALE)
			orb(p+Vector3.UP*.59,.413,.362,.413,Color("#64dbc6"))
func luminescence()->void:
	rod(Vector3.ZERO,Vector3.UP*1.28,.054,Color("#77508e"))
	orb(Vector3.UP*1.35,.303,.419,.303,Color("#aff6bd"))
	shape("post",Vector3.UP*1.554,Vector3(.421,.087,.421),Color("#9163bc"))
	orb(Vector3.UP*1.682,.173,.196,.173,GOLD)
