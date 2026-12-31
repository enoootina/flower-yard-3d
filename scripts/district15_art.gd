extends "res://scripts/lakeside_art.gd"
## District land, work yards and shared studio models.
const SAGE:=Color("#68b880")
const NAVY:=Color("#294f70")
const FIRE:=Color("#dc5745")
const ROSE:=Color("#d34f84")
const LILAC:=Color("#9965c2")
const CARAMEL:=Color("#d99847")
const VANILLA:=Color("#fff0b4")
const TURQUOISE:=Color("#238b86")
const SUN:=Color("#ffbc3b")
const SKY:=Color("#78c8d6")
const STEEL:=Color("#627989")
const MOSS:=Color("#558447")
static var neighbourhood:={}
const DistrictFolio=preload("res://scripts/folio.gd")
# Catalogue references indexed by enterprise id. The speedboat is moored
# behind its own lighthouse and the freight train runs on the north track.
const PREMISES:={
	8:[20,0],9:[20,1],10:[20,2],11:[20,3],22:[20,4],
	12:[20,5],13:[20,6],17:[20,7],19:[20,8],
	14:[21,0],20:[21,2],21:[21,3],16:[21,4],18:[21,5],30:[21,6],33:[21,7],
	23:[22,0],24:[22,1],26:[22,3],27:[22,5],29:[22,6],
	28:[23,0],31:[23,1],32:[23,2],34:[23,3]
}

static func premises(n:int,step:int,width:float)->Mesh:
	if n==31 and step<2:return detail("plot" if step==1 else "field")
	if n==32 and step==0:return detail("field",0)
	if n==33 and step==0:return detail("plot")
	if n==15:return detail("lighthouse")
	if n==25:return detail("loading")
	var ref:Array=PREMISES[n]
	# Preserve the stages of the estate, flower gardens and trading network.
	if n==31:width*=.76+.06*(step-1)
	if n in [32,33]:width*=.64+.12*step
	if n in [12,17]:width*=.83
	return DistrictFolio.model(ref[0],ref[1],width)

static func detail(key:String,n:=0)->Mesh:
	if key=="hybrid":return DistrictFolio.model(28,n,.79)
	var tag:="%s-%d"%[key,n]
	if not neighbourhood.has(tag):
		var a=load("res://scripts/district15_art.gd").new()
		match key:
			"lighthouse":a.marina()
			"loading":a.gantry()
			"home":a.cottage(n)
			"duck":a.duck()
			"pad":a.threshold(n)
			"plot":a.construction()
			"ring":a.ring()
			"mast":a.mast()
			"gate":a.gate()
			"cog":a.gear_wheel()
			"spray":a.rain_bar()
			"fan":a.vent()
			"door":a.door()
			"field":a.empty_field()
			"signal":a.railway_signal()
			"manager":a.pennant(Vector3.ZERO,TURQUOISE,1.3)
		neighbourhood[tag]=a.finish()
		if key in ["home","lighthouse"]:Market26.glaze(neighbourhood[tag])
	return neighbourhood[tag]

func block(p:Vector3,w:float,h:float,d:float,tone:Color,turn:=Vector3.ZERO)->void:
	shape("box",p,Vector3(w,h,d),tone,turn)
func coin(p:Vector3,r:float,h:float,tone:Color)->void:
	shape("post",p,Vector3(r*2.,h,r*2.),tone)
func emblem(p:Vector3,r:float,h:float,tone:Color)->void:
	shape("post",p,Vector3(r*2.,h,r*2.),tone,Vector3(PI*.5,0,0))
func pennant(p:Vector3,tone:Color,h:float)->void:
	coin(p+Vector3.UP*h*.5,.047,h,DARK)
	orb(p+Vector3.UP*h,.164,.152,.164,SUN)
	block(p+Vector3(.34,h-.285,0),.7,.401,.067,tone)
	block(p+Vector3(.82,h-.306,.047),.367,.387,.058,tone.darkened(.07),Vector3(0,-.268,0))
	orb(p+Vector3(.376,h-.286,.04),.211,.222,.12,VANILLA)
func land(z:int,season:int,layout:Array)->void:
	var random:=RandomNumberGenerator.new()
	random.seed=4159+z
	var shade:Color=[Color("#a6ce73"),Color("#8fc26a"),Color("#cba35f"),Color("#c2dfe4")][season]
	var grass:=shade.lerp([SAGE,LEAF,STONE,SKY,STEEL,SKY,MOSS][z],.18)
	var shore:=z in [2,5]
	var north:=-11.2 if shore else -23.
	var sides:=Color("#b58156")
	block(Vector3(0,-1.23,0),132.,1.62,104.,grass.darkened(.23))
	slab(Vector3(0,-.008,(22.-absf(north))*.5),56.,22.-north,.58,.86,grass,sides)
	# Dappled grass, blossom drifts and irregular stepping stones.
	for i in 178:
		var at:=Vector3(random.randf_range(-26.4,26.4),.004,random.randf_range(north+.6,20.8))
		if absf(at.z)<3.05 or (z==4 and at.z< -11.) or (z==5 and at.z>14.):continue
		if i%2==0:
			shape("petal",at,Vector3(.36+.34*sin(i*.88)*.5,.018,.17),grass.darkened(.08))
		for j in 3:
			var tip:=at+Vector3((j-1)*.172,.153+.087*(j%2),.066)
			var foot:=at+Vector3(.041*(j-1),0,0)
			var edge:=foot+Vector3(.099,0,-.041)
			var pigment:=grass.darkened(.257-.054*j)
			triangle(foot,tip,edge,pigment)
			triangle(foot,edge,tip,pigment)
			if i%6==0:
				shape("petal",at+Vector3(.142*(j-1),.109,.147),Vector3(.12,.066,.094),PALE if j%2 else SUN)
		if i%3==0:
			shape("petal",at+Vector3.UP*.16,Vector3(.147,.094,.147),DAWN if i%2 else ROSE)
	var sand:=Color("#e3be8c") if season!=3 else Color("#c4cbc6")
	# A road, generous promenades and crossings on either side of the square.
	slab(Vector3(0,.01,0),59.,5.63,.092,.52,sand,sides)
	slab(Vector3(0,.019,0),59.,3.54,.12,.43,Color("#9a7a5e") if z<3 else Color("#617882"),STEEL)
	for j in 38:
		var a:=1.52*(j-18.5)
		if absf(a)<2.1:continue
		block(Vector3(a,.029,0),.89,.014,.112,VANILLA)
	for side in [-1,1]:
		for i in 32:
			var u:float=(i-15.5)*1.8
			block(Vector3(u,.04,side*1.77),1.764,.068,.181,PALE if i%2 else sand.lightened(.226))
		for i in 6:block(Vector3(0,.032,(i-2.5)*.57),2.01,.021,.293,PALE)
		slab(Vector3(.037*side,.019,side*8.6),2.27,12.16,.071,.38,sand,sides)
		for j in 12:
			var x0:=2.34*(j-5.5)
			block(Vector3(x0,.03,side*13.47),2.267,.067,1.302,sand.lightened(.021*(j%3)))
	for at in layout:
		var outer:Vector2=at
		var b:=outer.y+3.69
		var pos:=Vector3(outer.x,.032,outer.y)
		slab(pos,8.94,5.86,.058,.61,grass.darkened(.093),sides)
		# Contact shades keep the base anchored even with real shadows off.
		slab(pos+Vector3(.131,.003,-.147),7.321,4.913,.016,.613,grass.darkened(.162),sides)
		slab(pos+Vector3(.063,.006,-.089),6.826,4.57,.013,.429,grass.darkened(.219),sides)
		slab(pos+Vector3(0,.011,2.39),8.43,1.22,.066,.23,sand,sides)
		if b<0:
			slab(Vector3(outer.x,.023,(b-2.4)*.5),2.03,-b-1.11,.05,.22,sand,sides)
		else:
			slab(Vector3(outer.x,.057,(b+13.28)*.5),1.99,13.28-b+1.16,.05,.2,sand,sides)
		for side in [-1,1]:
			var p:=pos+Vector3(3.128*side,.02,3.017)
			flowerbed(p,z,side)
			# Nested pale paving bands stop flush with each existing threshold.
			for j in 4:
				var ledge:=pos+Vector3((1.22+j*.811)*side,.029,2.911)
				block(ledge,.766,.032,.144,DAWN if j%2 else sand.lightened(.286))
		for s in [-1,1]:
			var joint:=pos+Vector3(3.798*s,-.017,0)
			shape("petal",joint,Vector3(1.038,.052,4.496),grass.darkened(.19))
	# Keep the northern line of the horizon clear for water and tracks.
	for side in [-1,1]:
		for j in 22:
			var along:float=-25.2+j*2.47
			if side<0 and shore:
				orb(Vector3(along,.045,-11.134),1.96,.417,.8,Color("#d5bc8d") if j%2 else Color("#99a6a6"))
				continue
			copse(Vector3(along,.0,side*(22.73+random.randf())),season,j)
		for j in 15:
			var z0:float=-20.+j*2.92
			if absf(z0)<3.6 or (shore and z0< -10.) or (z==4 and absf(z0+14.)<3.12) or (z==5 and z0>13.):continue
			copse(Vector3(side*(26.54+random.randf()),0,z0),season,j)
		for k in 8:
			shape("petal",Vector3(-36.+10.4*k,-1.3,side*(34.7 if not shore or side==1 else 45.)),Vector3(17.,10.+3.43*sin(k),18.),grass.darkened(.18))
		for j in 3:
			var u:float=side*(8.+j*7.)
			shape("petal",Vector3(u+.137,-.008,-3.04),Vector3(.777,.061,.633),grass.darkened(.236))
			if j!=2:shape("petal",Vector3(u+.137,-.008,3.16),Vector3(.777,.061,.633),grass.darkened(.236))
			light_post(Vector3(u,.02,-3.04))
			if j!=2:light_post(Vector3(u,.02,3.16))
	if shore:
		for i in 2:
			var dock:Vector2=layout[i]
			for j in 8:
				var p:=Vector3(dock.x,.091,-9.6-.318*j)
				block(p,5.9,.18,.302,WOOD.lightened(.064*(j%2)))
				if j%3==0:
					for side in [-1,1]:
						coin(p+Vector3(2.81*side,.04,0),.118,.75,DARK)
						coin(p+Vector3(2.81*side,.405,0),.144,.112,PALE)
	if z==4:
		slab(Vector3(0,.034,-14.5),58.,4.5,.17,.48,Color("#af9b8a"),sides)
		for k in 91:
			block(Vector3((k-45)*.82,.092,-14.5),.241,.111,2.08,DARK)
		for side in [-1,1]:
			block(Vector3(0,.137,-14.5+side*.71),76.,.131,.134,IRON)
			block(Vector3(0,.224,-14.5+side*.71),76.,.041,.182,Color("#bac9c6"))
			for k in 12:
				block(Vector3(side*(1.138+2.269*k),.119,-12.33),2.22,.195,.51,DAWN if k%2 else FIRE)
			railway_signal(Vector3(side*6,.01,-12.325))
	if z==5:
		slab(Vector3(0,.028,17.1),82.,5.22,.09,.38,Color("#667882"),IRON)
		for i in 29:
			block(Vector3((i-14)*2.65,.048,17.1),1.433,.026,.148,DAWN)
		for side in [-1,1]:
			block(Vector3(0,.055,17.1+side*2.48),76.,.026,.061,DAWN)
			for i in 28:
				orb(Vector3((i-14)*2.36,.134,17.1+side*2.84),.19,.176,.19,SUN)
func flowerbed(at:Vector3,k:int,side:int)->void:
	slab(at+Vector3.UP*.29,2.157,.849,.29,.135,BEAM,TERRA)
	for n in 4:
		var p:=at+Vector3((n-1.5)*.45,.42,.071*side)
		shape("petal",p,Vector3(.75,.565,.699),MOSS.lightened(.081*(n%2)))
		for j in 3:
			shape("petal",p+Vector3((j-1)*.172,.233,.15*cos(n+j)),Vector3(.277,.211,.263),[DAWN,ROSE,FIRE,LILAC,SUN][(k+j+n/2)%5])
func railway_signal(at:=Vector3.ZERO)->void:
	coin(at+Vector3.UP*1.33,.117,2.7,IRON)
	for i in 6:block(at+Vector3(0,.53+.31*i,0),.202,.153,.202,PALE)
	soft(at+Vector3.UP*2.62,.65,1.22,.51,.122,IRON)
	for j in 2:emblem(at+Vector3(0,2.41+j*.44,.278),.181,.119,FIRE if j==1 else SAGE)
func threshold(unlocked:int)->void:
	var tint:=TURQUOISE if unlocked else STEEL
	coin(Vector3.UP*.064,.874,.073,DARK)
	coin(Vector3.UP*.094,.8,.059,PALE)
	coin(Vector3.UP*.128,.73,.027,tint)
	if unlocked:
		for i in 5:
			var a:=i*TAU/5.0
			shape("petal",Vector3(.255*sin(a),.154,.255*cos(a)),Vector3(.261,.055,.386),DAWN,Vector3(0,a,0))
		coin(Vector3.UP*.163,.15,.036,SUN)
	else:
		block(Vector3.UP*.156,.51,.041,.37,DAWN)
		for i in 7:
			var a:=i*PI/6.
			block(Vector3(.17*cos(a),.151,-.12-.202*sin(a)),.088,.044,.12,DAWN)
func ring()->void:
	for i in 22:
		var a:=TAU*i/22.
		block(Vector3(sin(a),.088,cos(a)),.188,.056,.127,SUN if i%2 else VANILLA,Vector3(0,a,0))
func construction()->void:
	slab(Vector3.UP*.142,6.45,4.11,.16,.28,Color("#be965b"),DARK)
	for side in [-1,1]:
		for i in 3:
			var p:=Vector3(side*3.1,.55,-1.91+1.91*i)
			block(p,.155,1.13,.155,DARK)
			block(p+Vector3.UP*.476,.183,.196,.183,SUN)
		for y in [.47,.82]:
			block(Vector3(side*3.1,y,0),.111,.178,4.01,WOOD)
			block(Vector3(0,y,-1.91),6.23,.178,.111,WOOD)
		for h in 4:block(Vector3(1.46*side,.213+h*.12,-.14),2.139,.11,.73,WOOD.lightened(.046*h))
		for j in 4:coin(Vector3(side*(.4+j*.65),.23,1.35),.232,.189,TERRA)
	soft(Vector3(0,1.1,1.73),2.4,.74,.121,.071,BRINE)
	for side in [-1,1]:block(Vector3(.71*side,.591,1.59),.123,1.21,.147,DARK)
func vent()->void:
	orb(Vector3.ZERO,.357,.364,.35,SUN)
	for k in 4:
		var a:=k*PI*.5+.52
		orb(Vector3(.451*cos(a),.451*sin(a),0),.84,.277,.133,PALE,Vector3(0,0,a+.16))
func rain_bar()->void:
	for side in [-1,1]:
		rod(Vector3.ZERO,Vector3(.98*side,0,0),.074,IRON)
		for j in 4:
			for i in 9:
				var u:float=i/8.
				var p:=Vector3((1.06+1.162*u)*side,.11+sin(PI*u)*.46-1.54*u,(j-1.5)*u*.71)
				shape("petal",p,Vector3(.114,.129,.114),WIND.lightened(.185*(i%2)))
func mast()->void:
	coin(Vector3.UP*.096,.228,.192,NAVY)
	coin(Vector3.UP*.781,.067,1.52,STEEL)
	for h in [.219,1.374]:coin(Vector3.UP*h,.114,.092,SUN)
	orb(Vector3.UP*1.52,.224,.24,.235,BRINE)

# Sliding brass garden gates sit on their own threshold. Their height
# stays independent of the storey count and the shape of the front door.
func gate()->void:
	block(Vector3(0,.073,0),3.49,.14,.31,DARK)
	for side in [-1,1]:
		var p:=Vector3(1.59*side,0,0)
		coin(p+Vector3.UP*.57,.116,1.14,NAVY)
		coin(p+Vector3.UP*1.107,.159,.119,SUN)
		orb(p+Vector3.UP*1.267,.236,.253,.236,VANILLA)

func door()->void:
	for h in [-.27,.23]:block(Vector3.UP*h,.836,.062,.083,NAVY)
	for i in 5:
		var x:=(i-2)*.177
		var h:=.66+.11*cos(x*7.)
		coin(Vector3(x,0,0),.024,h,TURQUOISE)
		orb(Vector3(x,h*.5,0),.084,.11,.084,SUN)

func window(p:Vector3,w:float,h:float,frame:Color)->void:
	block(p,w+.131,h+.125,.141,frame)
	block(p+Vector3.BACK*.077,w,h,.129,BRINE)
	block(p+Vector3(0,.074,.143),w*.826,h*.648,.037,SKY)
	block(p+Vector3(0,.134,.167),w+.042,.064,.068,DAWN)
	block(p+Vector3.BACK*.162,.075,h+.05,.064,DAWN)
	block(p+Vector3(0,-h*.5-.043,.12),w+.315,.132,.292,frame)

func pitched(p:Vector3,w:float,d:float,h:float,paint:Color)->void:
	Eaves26.roof(self,p,w,d,h,paint)
	for side in [-1,1]:
		var a:=p+Vector3(side*(w*.5-.261),-.161,-d*.5)
		var b:=p+Vector3(side*(w*.5-.261),h-.063,0)
		var c:=p+Vector3(side*(w*.5-.261),-.161,d*.5)
		triangle(a,b,c,PALE)
		triangle(c,b,a,PALE)
		block(p+Vector3(0,-.11,side*d*.5),w,.176,.173,VANILLA)

func awning15(at:Vector3,w:float,tone:Color)->void:
	Eaves26.valance(self,at+Vector3(0,-.139,-.532),w,1.052,tone,11)

func marina()->void:
	soft(Vector3(0,.185,0),6.181,.312,4.151,.11,WOOD)
	for j in 15:block(Vector3((j-7)*.4,.347,0),.372,.077,4.089,WOOD.lightened(.058*(j%3)))
	for s in [-1,1]:
		for t in [-1,1]:
			var p:=Vector3(s*2.819,0,t*1.878)
			coin(p+Vector3.UP*.51,.141,.976,BEAM)
			coin(p+Vector3.UP*.955,.171,.144,DAWN)
	var hut:=Vector3(-1.28,1.237,-.269)
	block(hut,2.664,1.981,2.591,DAWN)
	pitched(hut+Vector3.UP*1.053,3.313,3.073,.82,FIRE)
	window(hut+Vector3(0,.149,1.327),1.771,.775,DAWN)
	var p:=Vector3(1.42,0,-.587)
	for j in 6:coin(p+Vector3.UP*(.704+j*.552),.895-j*.057,.551,FIRE if j%2 else PALE)
	coin(p+Vector3.UP*3.81,.811,.216,IRON)
	coin(p+Vector3.UP*4.241,.522,.781,SUN)
	cone(p+Vector3.UP*4.665,.868,.721,FIRE)
	for j in 6:
		var a:=TAU*j/6.
		rod(p+Vector3(.526*sin(a),3.91,.526*cos(a)),p+Vector3(.526*sin(a),4.634,.526*cos(a)),.068,IRON)

func gantry()->void:
	var c:=FIRE
	for s in [-1,1]:
		var p:=Vector3(2.568*s,0,-.714)
		for j in 2:
			block(p+Vector3(0,1.817,j*1.925),.225,3.624,.252,c)
			block(p+Vector3(0,.248,j*1.925),.664,.421,.699,IRON)
		for j in 3:
			rod(p+Vector3(0,.257+j,0),p+Vector3(0,1.257+j,1.938),.145,c)
			rod(p+Vector3(0,1.257+j,0),p+Vector3(0,.257+j,1.938),.145,c)
		soft(Vector3(0,3.531,s*1.027+.252),6.388,.444,.541,.052,c)
	soft(Vector3(-1.844,4.024,-.174),1.712,1.711,1.632,.122,c)
	soft(Vector3(-1.842,4.26,-.176),1.752,.684,1.712,.136,BRINE)
	block(Vector3(-1.842,4.925,-.176),1.858,.114,1.869,PALE)
	for j in 4:
		var p:=Vector3(1.531*(j%2-.64),.499+1.008*(j/2),1.147)
		var paint:Color=[FIRE,BRINE,TURQUOISE,SUN][j]
		soft(p,1.483,.99,1.249,.063,paint)
		for f in 6:block(p+Vector3((f-2.5)*.214,0,.638),.069,.906,.133,paint.darkened(.139))
	for s in [-1,1]:rod(Vector3(.387+s*.221,3.281,-.648),Vector3(.387+s*.221,2.026,-.648),.045,IRON)
	soft(Vector3(.387,1.933,-.648),.863,.472,.413,.058,SUN)
	for j in 4:
		block(Vector3(1.164+j*.396,4.019,1.255),.157,.875,.421,PALE,Vector3(0,0,-.302))

func empty_field()->void:
	for i in 3:
		var p:=Vector3(2.36*(i-1),.124,0)
		slab(p,2.136,4.52,.118,.074,DARK,TERRA)
		for j in 4:
			block(p+Vector3((j-1.5)*.51,.059,.0),.392,.083,4.016,Color("#af7141"))
		rod(p+Vector3(0,0,2.11),p+Vector3(0,.903,2.11),.112,DARK)
		block(p+Vector3(0,.85,2.11),.872,.438,.116,DARK)
		orb(p+Vector3(0,.867,2.213),.272,.257,.152,VANILLA)
