extends "res://scripts/lakeside_art.gd"
## Stamped geometry keeps each house, garden and pedestal a single surface.
const Farm=preload("res://scripts/ranch_art.gd")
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
func place(n:int)->void:
	match n:
		8:
			glasshouse()
			for i in 3:
				var p:=Vector3(.34*(i-1),.47,1.98)
				rod(p,p+Vector3.UP*(.79+.1*i),.063,MOSS)
				rosette(i,p+Vector3.UP*(.83+.1*i),.72)
		9:
			for i in 5:
				var p:=Vector3((i-2)*1.25,0,.68)
				slab(p+Vector3.UP*.185,1.096,2.77,.165,.075,DARK,WOOD)
				for k in 6:
					var f:=p+Vector3((k%2-.5)*.49,.304,(k/2-1)*.84)
					orb(f,.552,.445,.656,SAGE if i%2 else MOSS)
					if i%2==0:shape("petal",f+Vector3.UP*.224,Vector3(.29,.224,.32),FIRE)
			for side in [-1,1]:
				for back in [-1,1]:
					block(Vector3(side*.808,1.324,-1.23+back*.712),.172,2.59,.195,DARK)
			coin(Vector3(0,2.497,-1.23),1.378,.241,PALE)
			coin(Vector3(0,3.271,-1.23),1.251,1.59,TURQUOISE)
			for y in [2.78,3.84]:coin(Vector3(0,y,-1.23),1.29,.113,VANILLA)
			cone(Vector3(0,4.07,-1.23),1.386,.697,BRINE)
			orb(Vector3(0,3.31,.044),.651,.756,.116,SKY)
			rod(Vector3(0,1.331,-1.23),Vector3(0,.271,.61),.155,IRON)
			coin(Vector3(0,.91,.61),.081,1.52,IRON)
		10:
			for j in 3:
				var b:=Vector3((j-1)*2.28,0,-.806+.17*cos(j*2.35))
				coin(b+Vector3.UP*.97,.18,2.03,DARK)
				for k in 6:
					var a:=2.46*k
					var p:=b+Vector3(.621*sin(a),1.62+k*.241,.609*cos(a))
					orb(p,1.43,1.483,1.31,[SAGE,MOSS,LEAF][j].lightened(.056*k))
					for f in 2:
						var aim:=Vector3(.582*sin(a-f*.65),.23,.581*cos(a-f*.65))
						shape("petal",p+aim,Vector3(.328,.384,.318),FRUITS[j])
				crate(Vector3((j-1)*2.13,0,1.398),j)
		11:juice_bar()
		12,17:
			var farm:=Farm.new()
			farm.pasture(0 if n==12 else 4)
			farm.shelter(0 if n==12 else 4,2)
			verts=farm.verts
			normals=farm.normals
			colors=farm.colors
			indices=farm.indices
		13,19,23,27:factory(n)
		14,15:marina(n)
		16:auto_house()
		18:trading_hall()
		20,21,28,30,31:pavilion(n,5)
		22:
			glasshouse()
			for i in 2:
				var b:=Vector3(2.44*(i*2-1),0,-1.3)
				coin(b+Vector3.UP*2.05,.423,4.04,LILAC)
				coin(b+Vector3.UP*3.97,.493,.144,GOLD)
				orb(b+Vector3.UP*4.32,.834,.932,.831,Color("#df9dec"))
			rosette(1,Vector3(0,2.74,2.181),1.63)
			for j in 3:
				var p:=Vector3((j-1)*1.83,.47,1.12)
				rod(p,p+Vector3.UP*1.263,.084,LEAF)
				rosette(j,p+Vector3.UP*1.42,1.543)
		24:depot()
		25,26:gantry(n)
		29:tower()
		32:field(3)
		33:stores(3)
		34:
			for j in 3:
				var h:float=[1.11,1.673,.728][j]
				var p:=Vector3((j-1)*1.732,0,.41)
				soft(p+Vector3.UP*h*.5,1.67,h,1.583,.11,[TURQUOISE,ROSE,NAVY][j])
				soft(p+Vector3.UP*h,1.694,.133,1.606,.085,VANILLA)
				for k in [2,1,3][j]:
					block(p+Vector3((k+[.5,0.,-1.][j]-.97*(1-j if j<2 else 0))*.198,h*.504,.807),.139,h*.445,.083,PALE)
				coin(p+Vector3.UP*(h+.17),.352,.176,DARK)
				coin(p+Vector3.UP*(h+.422),.151,.438,GOLD)
				orb(p+Vector3.UP*(h+.857),.969,.819,.906,SUN)
				coin(p+Vector3.UP*(h+1.141),.513,.16,VANILLA)
				for side in [-1,1]:
					emblem(p+Vector3(.48*side,h+.962,0),.247,.121,GOLD)
					emblem(p+Vector3(.48*side,h+.962,.04),.13,.124,DAWN)
				pennant(p+Vector3(.44,.1,-1.36),[TURQUOISE,ROSE,NAVY][j],h+1.97)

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

func factory(n:int)->void:
	var tone:Color={13:BRINE,19:FIRE,23:TURQUOISE,27:NAVY}[n]
	soft(Vector3(0,.193,0),6.49,.356,4.417,.12,DARK)
	soft(Vector3(0,1.491,0),6.23,2.472,4.019,.096,VANILLA)
	block(Vector3(0,2.477,0),6.294,.245,4.104,tone)
	pitched(Vector3(0,2.91,0),6.91,4.74,1.251,tone)
	Eaves26.plinth(self,Vector3(0,.204,2.195),6.436,11,.272)
	for s in [-1,1]:
		Eaves26.sconce(self,Vector3(s*.911,1.944,2.212),1.29)
		block(Vector3(s*2.993,1.523,2.017),.13,2.275,.152,DARK)
		block(Vector3(s*2.993,.577,2.063),.179,.262,.194,GOLD)
	for side in [-1,1]:
		window(Vector3(1.877*side,1.47,2.023),1.31,1.294,DARK)
		block(Vector3(side*3.12,1.52,0),.1,1.36,2.443,SKY)
		for j in 4:block(Vector3(side*3.18,1.52,(j-1.5)*.761),.142,1.55,.085,PALE)
	soft(Vector3(0,1.313,2.041),1.528,2.11,.183,.092,DARK)
	for j in 5:block(Vector3(0,.564+j*.322,2.146),1.392,.285,.054,WOOD.lightened(.073*(j%2)))
	if n==13:
		for side in [-1,1]:
			var p:=Vector3(side*2.542,0,-1.222)
			coin(p+Vector3.UP*2.245,.624,4.382,Color("#c1d9e3"))
			orb(p+Vector3.UP*4.441,1.262,.69,1.198,PALE)
			for y in [3.891,4.334]:coin(p+Vector3.UP*y,.651,.152,BRINE)
		coin(Vector3(-2.586,.84,2.142),.423,1.176,PALE)
		coin(Vector3(-2.586,1.416,2.142),.285,.327,STEEL)
	elif n==19:
		block(Vector3(2.036,3.957,-.86),.79,1.694,.859,TERRA)
		block(Vector3(2.036,4.812,-.86),.953,.247,.968,VANILLA)
		awning15(Vector3(0,2.462,2.521),4.97,FIRE)
		for side in [-1,1]:
			var p:=Vector3(1.943*side,.0,2.27)
			block(p+Vector3.UP*.52,1.684,.91,.694,TERRA)
			for i in 3:
				var q:=p+Vector3((i-1)*.432,1.041,.039)
				orb(q,.409,.391,.75,SUN,Vector3(-.311,0,0))
				for k in 3:block(q+Vector3(0,.173+.039*k,.087*(1-k)),.266,.034,.051,DAWN,Vector3(-.21,.38,0))
	elif n==23:
		for i in 6:
			var p:=Vector3(-2.373+.46*(i%3),.38+.718*(i/3),2.29)
			block(p,.431,.71,.764,WOOD)
			block(p,.717,.08,.777,DARK)
		rod(Vector3(-2.513,2.,-.577),Vector3(-2.513,5.48,-.577),.452,IRON)
		coin(Vector3(-2.513,5.49,-.577),.309,.27,FIRE)
	else:
		for i in 5:
			pennant(Vector3((i-2)*1.271,4.113,0),[FIRE,SUN,TURQUOISE,ROSE,NAVY][i],1.113)
		emblem(Vector3(0,2.866,2.515),.729,.147,SKY)
		for i in 3:
			var a:=2.45*i
			shape("petal",Vector3(.36*sin(a),2.866+.41*cos(a),2.624),Vector3(.469,.312,.062),SAGE,Vector3(0,0,a))

func marina(n:int)->void:
	soft(Vector3(0,.185,0),6.181,.312,4.151,.11,WOOD)
	for j in 15:block(Vector3((j-7)*.4,.347,0),.372,.077,4.089,WOOD.lightened(.058*(j%3)))
	for s in [-1,1]:
		for t in [-1,1]:
			var p:=Vector3(s*2.819,0,t*1.878)
			coin(p+Vector3.UP*.51,.141,.976,BEAM)
			coin(p+Vector3.UP*.955,.171,.144,DAWN)
	var hut:=Vector3(-1.28,1.237,-.269)
	block(hut,2.664,1.981,2.591,SKY if n==14 else DAWN)
	pitched(hut+Vector3.UP*1.053,3.313,3.073,.82,TILES if n==14 else FIRE)
	window(hut+Vector3(0,.149,1.327),1.771,.775,DAWN)
	if n==14:
		for j in 4:
			var p:=Vector3(.411+j*.641,.522,-.43)
			rod(p,p+Vector3(.475,2.855+.51*sin(j),-1.31),.068,DARK)
			rod(p+Vector3(.475,2.855+.51*sin(j),-1.31),p+Vector3(.86,.06,-1.188),.021,VANILLA)
			orb(p+Vector3(.86,.116,-1.199),.17,.303,.164,FIRE)
		jetty_sign()
		crate(Vector3(1.632,.344,.828),1)
	else:
		var p:=Vector3(1.42,0,-.587)
		for j in 6:coin(p+Vector3.UP*(.704+j*.552),.895-j*.057,.551,FIRE if j%2 else PALE)
		coin(p+Vector3.UP*3.81,.811,.216,IRON)
		coin(p+Vector3.UP*4.241,.522,.781,SUN)
		cone(p+Vector3.UP*4.665,.868,.721,FIRE)
		for j in 6:
			var a:=TAU*j/6.
			rod(p+Vector3(.526*sin(a),3.91,.526*cos(a)),p+Vector3(.526*sin(a),4.634,.526*cos(a)),.068,IRON)

func depot()->void:
	soft(Vector3(0,.182,0),8.314,.311,4.42,.09,DARK)
	soft(Vector3(0,1.638,0),7.926,2.739,3.951,.144,STONE)
	for j in 6:
		window(Vector3((j-2.5)*1.246,1.599,2.038),.731,1.541,DAWN)
	pitched(Vector3(0,3.044,0),8.55,4.66,1.275,TURQUOISE)
	block(Vector3(0,2.419,2.184),2.276,4.436,.431,FIRE)
	pitched(Vector3(0,4.667,1.728),2.606,1.725,.565,NAVY)
	block(Vector3(0,1.247,2.391),1.559,2.116,.156,BRINE)
	block(Vector3(0,1.225,2.484),.104,2.11,.068,SUN)
	var p:=Vector3(0,3.536,2.446)
	emblem(p,.849,.182,GOLD)
	emblem(p+Vector3.BACK*.102,.726,.098,DAWN)
	for j in 12:
		var a:=TAU*j/12.
		block(p+Vector3(.603*sin(a),.603*cos(a),.17),.063,.118,.053,DARK,Vector3(0,0,-a))
	rod(p+Vector3.BACK*.201,p+Vector3(.385,.336,.201),.084,IRON)
	rod(p+Vector3.BACK*.209,p+Vector3(-.316,.177,.209),.078,IRON)
	for s in [-1,1]:
		var post:=Vector3(3.516*s,1.339,2.272)
		coin(post,.107,2.596,NAVY)
		soft(post+Vector3(-1.12*s,1.222,-.213),2.831,.174,1.095,.079,NAVY)

func gantry(n:int)->void:
	var c:=SUN if n==26 else FIRE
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
	if n==26:pennant(Vector3(-1.982,4.932,-.257),FIRE,1.118)
	else:
		for j in 4:
			block(Vector3(1.164+j*.396,4.019,1.255),.157,.875,.421,PALE,Vector3(0,0,-.302))
func tower()->void:
	block(Vector3(-.589,1.008,0),5.92,1.988,3.814,VANILLA)
	for i in 4:window(Vector3(-2.861+i*1.44,.997,1.947),1.154,1.549,BRINE)
	soft(Vector3(-.598,2.051,0),6.313,.175,4.262,.081,SKY)
	var p:=Vector3(2.291,0,-.571)
	coin(p+Vector3.UP*1.917,.846,3.862,PALE)
	coin(p+Vector3.UP*3.819,1.307,.415,BRINE)
	coin(p+Vector3.UP*4.521,1.238,1.146,SKY)
	coin(p+Vector3.UP*5.106,1.381,.238,IRON)
	coin(p+Vector3.UP*5.31,1.122,.234,PALE)
	for i in 10:
		var a:=i*TAU/10.
		rod(p+Vector3(1.212*sin(a),3.942,1.212*cos(a)),p+Vector3(1.212*sin(a),5.163,1.212*cos(a)),.086,NAVY)
	coin(p+Vector3.UP*6.,.065,1.472,FIRE)
	orb(p+Vector3.UP*6.71,.222,.222,.222,SUN)
	for i in 2:
		var a:=Vector3(-2.827,2.289,.182)
		var h:=PI*i*.5+.52
		soft(a,2.178,.167,.296,.056,DAWN,Vector3(0,h,0))
	orb(Vector3(-2.827,2.314,.182),.337,.279,.296,FIRE)

func pavilion(n:int,grade:int)->void:
	var tint:Color={20:FIRE,21:NAVY,28:ROSE,30:TURQUOISE,31:NAVY}[n]
	var grand:=n in [28,30,31]
	var w:=8. if grand else 6.
	var floors:=3 if n==21 else (2 if grand else 1)
	var top:=2.78+(floors-1)*1.842
	if n==31 and grade<2:
		if grade==1:construction()
		else:field(0)
		return
	soft(Vector3(0,.248,0),w+.332,.431,4.298,.122,TERRA)
	soft(Vector3(0,top*.5,0),w,top,4.,.093,VANILLA)
	for floor_idx in floors:
		var y:=1.418+floor_idx*1.842
		if floor_idx>0:
			block(Vector3(0,y-.916,0),w+.14,.191,4.183,DAWN)
			window(Vector3(0,y,2.053),1.253,1.067,tint)
		for s in [-1,1]:
			for i in (2 if grand else 1):
				var u:float=(1.68+1.482*i) if grand else 1.905
				window(Vector3(u*s,y,2.037),1.067,1.233,tint)
			for i in 2:
				var p:=Vector3(s*(w*.5+.003),y,(i-.5)*1.964)
				block(p,.132,1.177,1.294,tint)
				block(p+Vector3.RIGHT*.07*s,.12,1.,1.134,SKY)
				block(p+Vector3.RIGHT*.101*s,.147,.076,1.194,DAWN)
				block(p+Vector3.RIGHT*.106*s,.113,1.121,.078,DAWN)
	for j in 3:block(Vector3(0,.235-.081*j,2.204+.216*j),2.392+.435*j,.148,.247,DAWN)
	block(Vector3(0,1.203,2.014),1.722,2.01,.087,NAVY)
	for side in [-1,1]:
		block(Vector3(.421*side,1.304,2.069),.772,1.777,.068,tint.darkened(.219))
		block(Vector3(.421*side,1.511,2.113),.611,.977,.034,BRINE)
		block(Vector3(.421*side,1.51,2.143),.051,.971,.037,VANILLA)
		block(Vector3(.421*side,1.464,2.143),.603,.051,.041,VANILLA)
		orb(Vector3(.121*side,1.019,2.168),.113,.113,.09,GOLD)
	if grand:Eaves26.seal(self,Vector3(0,2.507,2.151),.264,tint)
	pitched(Vector3(0,top+.176,0),w+.68,4.65,1.216,tint)
	if n in [20,21]:
		awning15(Vector3(0,2.529,2.33),5.606,tint)
		if n==20:
			for s in [-1,1]:
				var p:=Vector3(s*2.445,.058,2.578)
				coin(p+Vector3.UP*.401,.092,.818,DARK)
				coin(p+Vector3.UP*.805,.545,.149,PALE)
				coin(p+Vector3.UP*.898,.282,.051,DAWN)
				orb(p+Vector3.UP*.951,.419,.158,.361,ROSE)
		else:
			for s in [-1,1]:
				pennant(Vector3(2.492*s,5.749,1.466),FIRE,1.104)
				for j in 2:
					soft(Vector3(s*1.883,2.626+1.842*j,2.28),1.641,.141,.763,.042,DAWN)
					for i in 5:coin(Vector3(s*1.883+(i-2)*.349,2.955+1.842*j,2.562),.036,.689,IRON)
					block(Vector3(s*1.883,3.257+1.842*j,2.564),1.561,.078,.084,IRON)
	else:
		for s in [-1,1]:
			coin(Vector3(s*1.267,1.645,2.317),.144,2.771,PALE)
			for y in [.439,2.917]:coin(Vector3(s*1.267,y,2.317),.221,.196,GOLD)
		soft(Vector3(0,3.054,2.19),3.161,.207,1.242,.062,PALE)
		pitched(Vector3(0,3.167,2.365),3.282,1.257,.462,tint)
		if n==31 and grade>=3:
			for i in 4:
				block(Vector3(-2.569+i*1.745,5.441,1.201),1.626,.163,2.138,SKY,Vector3(.484,0,0))
		if n!=31 or grade>=4:
			var p:=Vector3(0,top+.497,-.273)
			coin(p+Vector3.UP*.645,1.212,1.417,PALE)
			coin(p+Vector3.UP*1.138,1.255,.477,SKY)
			coin(p+Vector3.UP*1.393,1.331,.154,GOLD)
			orb(p+Vector3.UP*1.551,2.595,2.157,2.595,tint)
			orb(p+Vector3.UP*2.706,.375,.385,.354,SUN)
			if n!=31 or grade>=5:pennant(p+Vector3.UP*2.722,ROSE if n!=28 else TURQUOISE,1.05)
		if n==28:
			for s in [-1,1]:
				var p:=Vector3(3.399*s,0,-.741)
				coin(p+Vector3.UP*2.848,.953,5.553,VANILLA)
				coin(p+Vector3.UP*5.389,1.086,.164,GOLD)
				cone(p+Vector3.UP*5.511,1.079,1.854,ROSE)
				orb(p+Vector3.UP*7.354,.28,.282,.279,SUN)
			rosette(0,Vector3(0,4.511,2.043),1.71)
		if n==30:
			for i in 5:
				coin(Vector3(-1.914+i*.934,5.592+.23*(1-i%2),1.728),.126,.942,SUN)
				orb(Vector3(-1.914+i*.934,6.108+.23*(1-i%2),1.728),.326,.31,.324,SUN)
		if n==31 and grade>=5:
			var p:=Vector3(3.04,.348,2.68)
			coin(p,.783,.418,PALE)
			coin(p+Vector3.UP*.221,.713,.081,SKY)
			coin(p+Vector3.UP*.622,.105,.706,PALE)
			coin(p+Vector3.UP*.887,.41,.183,DAWN)
			orb(p+Vector3.UP*1.121,.298,.487,.299,SKY)

func field(count:int)->void:
	for i in 3:
		var p:=Vector3(2.36*(i-1),.124,0)
		slab(p,2.136,4.52,.118,.074,DARK,TERRA)
		for j in 4:
			block(p+Vector3((j-1.5)*.51,.059,.0),.392,.083,4.016,Color("#af7141"))
			for k in 6:
				var a:=p+Vector3((j-1.5)*.51,.203,(k-2.5)*.613)
				if i<count:
					shape("petal",a,Vector3(.537,.457,.65),MOSS.lightened(.052*k))
					for b in 3:
						shape("petal",a+Vector3(.138*(b-1),.227,.091*sin(b)),Vector3(.244,.242,.193),[SUN,FIRE,LILAC][i])
		var key:=TURQUOISE if i<count else DARK
		rod(p+Vector3(0,0,2.11),p+Vector3(0,.903,2.11),.112,DARK)
		block(p+Vector3(0,.85,2.11),.872,.438,.116,key)
		orb(p+Vector3(0,.867,2.213),.272,.257,.152,VANILLA)

func stores(count:int)->void:
	if count<=0:
		construction()
		return
	for i in count:
		var p:=Vector3(2.354*(i-(count-1)*.5),0,0)
		var tint:Color=[FIRE,TURQUOISE,LILAC][i]
		block(p+Vector3.UP*.188,2.307,.364,3.622,DARK)
		block(p+Vector3.UP*1.603,2.266,2.728,3.33,PALE)
		window(p+Vector3(0,1.471,1.691),1.637,1.646,tint)
		awning15(p+Vector3(0,2.47,1.749),2.318,tint)
		pitched(p+Vector3.UP*3.052,2.364,3.572,.783,tint)
		for j in 2:
			orb(p+Vector3((j-.5)*.73,.659,2.006),.879,.614,.735,MOSS)
			rosette(i,p+Vector3((j-.5)*.73,.886,2.137),.49)


# A collectible cultivar displayed in matching planters outside the laboratory
# and the palace. Pots sit inside existing beds, away from the door and path.
