extends "res://scripts/district_art.gd"
## Shared lathed, rounded and embossed pieces. Each fixed assembly is one mesh.
const WOOD:=Color("#e4a35a")
const PALE:=Color("#ffefd0")
const DARK:=Color("#895036")
const GOLD:=Color("#ffa52f")
const LEAF:=Color("#599b44")
const MARINE:=Color("#237d77")
const PALETTES:=[
	["#ef5377","#8655be","#ef4539","#58ad80","#ca3043","#ffb322","#d97427","#ac70ce"],
	["#f59d23","#378976","#e0b530","#e26557","#f37e44","#93b745","#26b9ad","#9a57ad"],
	["#29705e","#d4404d","#b4578c","#42837c","#aa3852","#dc963b","#229494","#466bad"]]
static var collection:={}
static func piece(key:String,r:=0,k:=0,tier:=1)->Mesh:
	var id:="%s-%d-%d-%d"%[key,r,k,tier]
	if not collection.has(id):
		var a=load("res://scripts/heirloom.gd").new()
		match key:
			"base":a.counter(r,k,tier)
			"roof":a.canopy(r,k)
			"token":a.insignia(r,k)
			"bottle":a.preserve(r,k,Vector3.ZERO,1.)
			"bloom":a.rosette(k,Vector3.ZERO,1.,true)
			"delivery_truck":a.lorry(r)
			"well":a.well(r)
			"boat":a.launch_boat()
			"fountain":a.fountain(r)
			"fence":a.fence(r)
			"gate":a.fence(r,true)
			"oak":a.tree(k)
			"bench":a.bench(r)
		collection[id]=a.finish()
	return collection[id]

func orb(p:Vector3,w:float,h:float,d:float,c:Color,turn:=Vector3.ZERO)->void:
	shape("round",p,Vector3(w,h,d),c,turn)

# Three bands around a rounded rectangle. The lighter bevel catches the sun.
func soft(p:Vector3,w:float,h:float,d:float,bevel:float,c:Color,angle:=Vector3.ZERO)->void:
	var b:=minf(bevel,minf(w,d)*.455)
	var bevel_h:=minf(b,h*.33)
	var basis:=Basis.from_euler(angle)
	var points:Array[Vector3]=[]
	for corner in 4:
		var s:=1. if corner in [0,3] else -1.
		var t:=1. if corner in [0,1] else -1.
		for j in 3:
			var a:=PI*.5*(corner+j*.5)
			points.append(Vector3(s*(w*.5-b)+cos(a)*b,0,t*(d*.5-b)+sin(a)*b))
	var top:=p+basis.y*h*.5
	var bot:=p-basis.y*h*.5
	var inset_scale:=Vector3(1.-bevel_h*.88/w,1.,1.-bevel_h*.88/d)
	for i in points.size():
		var a:=points[i]
		var z:=points[(i+1)%points.size()]
		var t0:=top+basis*(a*inset_scale)
		var t1:=top+basis*(z*inset_scale)
		var a0:=top+basis*(a-Vector3.UP*bevel_h)
		var a1:=top+basis*(z-Vector3.UP*bevel_h)
		var b0:=bot+basis*(a+Vector3.UP*bevel_h)
		var b1:=bot+basis*(z+Vector3.UP*bevel_h)
		var e0:=bot+basis*(a*inset_scale)
		var e1:=bot+basis*(z*inset_scale)
		triangle(top,t0,t1,c.lightened(.08))
		triangle(bot,e1,e0,c.darkened(.15))
		quad(t0,a0,a1,t1,c.lightened(.045))
		quad(a0,b0,b1,a1,c)
		quad(b0,e0,e1,b1,c.darkened(.105))

func quad(a:Vector3,b:Vector3,c:Vector3,d:Vector3,paint:Color)->void:
	triangle(a,b,c,paint)
	triangle(a,c,d,paint)

func rod(p:Vector3,q:Vector3,d:float,c:Color)->void:
	var axis:=q-p
	shape("post",(p+q)*.5,Vector3(d,axis.length(),d),c,Quaternion(Vector3.UP,axis.normalized()).get_euler())

func rosette(k:int,p:Vector3,s:float,up:bool=false)->void:
	var face:=Basis(Vector3.RIGHT,0. if up else 1.08)
	for i in 5:
		var a:=i*TAU/5.+.28
		orb(p+face*Vector3(cos(a)*.24,-.05,sin(a)*.24)*s,.42*s,.10*s,.17*s,LEAF.lightened(.07*(i%3)),(face*Basis(Vector3.UP,-a)*Basis(Vector3.BACK,.18)).get_euler())
	Flora26.blossom(self,k,p,s*1.38,face,0.,true)

func hexagon(p:Vector3,r:float,h:float,dye:Color)->void:
	for i in 6:
		var a:=i*PI/3.+PI/6.
		var b:=a+PI/3.
		var q:=p+Vector3(cos(a)*r,sin(a)*r,0)
		var w:=p+Vector3(cos(b)*r,sin(b)*r,0)
		triangle(p,w,q,dye)
		quad(q,w,w+Vector3.FORWARD*h,q+Vector3.FORWARD*h,dye.darkened(.18))
		rod(q,w,r*.17,dye.lightened(.34))

func preserve(r:int,k:int,p:Vector3,s:float)->void:
	var c:=Color(PALETTES[r][k])
	if k==7:
		orb(p+Vector3.UP*.15*s,.36*s,.31*s,.25*s,c)
		orb(p+Vector3(.013,.18,.018)*s,.32*s,.29*s,.23*s,c.lightened(.24))
		shape("post",p+Vector3.UP*.319*s,Vector3(.132,.093,.132)*s,GOLD)
		orb(p+Vector3.UP*.38*s,.095*s,.081*s,.093*s,PALE)
		rod(p+Vector3.UP*.361*s,p+Vector3(.18,.36,0)*s,.026*s,GOLD)
		orb(p+Vector3(.19,.328,0)*s,.118*s,.095*s,.10*s,GOLD)
	elif r==1 and k==6:
		orb(p+Vector3.UP*.155*s,.38*s,.32*s,.36*s,DARK)
		orb(p+Vector3.UP*.237*s,.358*s,.19*s,.33*s,PALE)
		rod(p+Vector3.UP*.28*s,p+Vector3(-.14,.47,0)*s,.038*s,BERRY)
		orb(p+Vector3(.14,.28,0)*s,.18*s,.054*s,.086*s,PINE,Vector3(0,0,.4))
	elif r==1 and k==4:
		soft(p+Vector3.UP*.183*s,.30*s,.36*s,.26*s,.06*s,c)
		orb(p+Vector3.UP*.365*s,.33*s,.125*s,.27*s,PALE)
		rod(p+Vector3.UP*.39*s,p+Vector3(.135,.56,0)*s,.042*s,BERRY)
	elif (r==1 and k==5) or (r==2 and k==6):
		orb(p+Vector3.UP*.15*s,.29*s,.30*s,.25*s,c)
		shape("post",p+Vector3.UP*.29*s,Vector3(.14,.22,.14)*s,c)
		shape("post",p+Vector3.UP*.409*s,Vector3(.16,.063,.16)*s,DARK)
		orb(p+Vector3(0,.15,.12)*s,.17*s,.13*s,.052*s,PALE)
	else:
		soft(p+Vector3.UP*.144*s,.312*s,.27*s,.293*s,.087*s,c)
		shape("post",p+Vector3.UP*.268*s,Vector3(.29,.064,.29)*s,PALE)
		for j in (8 if k==4 else 0):
			var a:=j*TAU/8.
			orb(p+Vector3(cos(a)*.124,.258,sin(a)*.124)*s,.108*s,.08*s,.10*s,PALE)
		shape("post",p+Vector3.UP*.31*s,Vector3(.325,.06,.325)*s,DARK if k==6 else GOLD)
		orb(p+Vector3(.04,.136,.148)*s,.137*s,.123*s,.031*s,PALE)
	orb(p+Vector3(-.083,.174,.127)*s,.026*s,.088*s,.03*s,Color("#fff8cf"))

func insignia(r:int,k:int)->void:
	if k<3:
		if r==0:rosette(k,Vector3.ZERO,1.52)
		else:
			orb(Vector3.ZERO,1.1,.88,.22,PALE)
			fruit(r,k,Vector3(0,-.36 if r==2 and k==0 else -.04,.21),2.33)
	elif k==3:
		for i in 3:
			var p:=Vector3((i-1)*.31,.10+.16*(i%2),.12)
			rod(Vector3(0,-.39,.06),p,.073,LEAF)
			if r==0:rosette(i,p,.84)
			else:fruit(r,i,p,1.62)
		for side in [-1,1]:orb(Vector3(.127*side,-.26,.15),.38,.22,.16,BERRY,Vector3(0,0,side*.4))
	elif k in [5,6] and r==0:
		for i in 3:hexagon(Vector3((i-1)*.45,(.28 if i==1 else -.03),0),.283,.11,GOLD if k==5 else Color("#dc7130"))
		if k==6:rosette(2,Vector3(0,0,.16),1.08)
		else:
			orb(Vector3(0,0,.15),.59,.368,.31,Color("#643626"))
			for dx in [-.11,.1]:orb(Vector3(dx,.003,.16),.132,.398,.329,GOLD)
			for side in [-1,1]:orb(Vector3(.13*side,.226,.219),.17,.306,.102,PALE,Vector3(0,0,-.5*side))
	else:
		preserve(r,k,Vector3(0,-.405,0),2.52)

const Market26=preload("res://scripts/nursery26.gd")
func counter(r:int,k:int,lanes:int)->void:
	var c:=Color(PALETTES[r][k]).darkened(.171).lerp(MARINE,.148)
	if k==0 and r==0:c=Color("#286459")
	var wood:Color=[WOOD,Color("#de9254"),Color("#bb7053")][r]
	soft(Vector3(0,.17,0),2.78,.24,1.54,.125,wood)
	soft(Vector3(0,.50,0),2.67,.61,1.44,.115,c.darkened(.095))
	for i in 5:
		soft(Vector3((i-2)*.49,.50,.72),.47,.5,.065,.028,c.lightened(.045*(i%2)))
	for x in [-1.25,1.25]:
		soft(Vector3(x,.506,.74),.101,.55,.084,.023,wood)
	soft(Vector3(0,.815,0),2.89,.23,1.62,.105,wood)
	soft(Vector3(0,.946,0),2.90,.086,1.635,.041,PALE.lerp(wood,.48))
	soft(Vector3(-.27,1.0,.102),1.78,.075,.845,.035,wood.darkened(.34))
	soft(Vector3(-.27,1.094,-.095),1.795,.19,.317,.053,wood.darkened(.16))
	for edge in [-1,1]:
		soft(Vector3(-.27+edge*.937,1.104,.097),.073,.208,.87,.032,wood)
	for i in 3:
		soft(Vector3(-.27,1.+i*.052,.526),1.90,.052,.044,.014,wood.lightened(i*.085))
	Market26.side_garden(self,r,k)
	# Slatted wood and brass corner guards show even with an empty tray.
	for j in 8:
		shape("box",Vector3(-.27+(j-3.5)*.216,1.043,.288),Vector3(.206,.016,.421),wood.darkened(.22+.054*(j%3)))
	for s in [-1,1]:
		shape("box",Vector3(-.27+s*.887,1.081,.562),Vector3(.092,.187,.041),GOLD)
		for h in [.157,.822]:
			shape("box",Vector3(.77*s,h,.805 if h>.7 else .758),Vector3(1.11,.04,.034),DARK)
	# Keep till and parcel lane open on the right, even on the first tier.
	for lane in lanes:
		Market26.checkout(self,Vector3(1.,1.05,.26-.397*lane))
	for x in [-1.25,1.25]:
		for y in [.315,.686]:
			shape("petal",Vector3(x,y,.792),Vector3(.056,.056,.031),GOLD)
	shape("post",Vector3(0,.494,.781),Vector3(.358,.053,.358),DARK,Vector3(PI*.5,0,0))
	shape("post",Vector3(0,.494,.817),Vector3(.316,.038,.316),GOLD,Vector3(PI*.5,0,0))
	for j in 5:
		var t:=TAU*j/5.+PI*.5
		shape("petal",Vector3(cos(t)*.077,.494+sin(t)*.077,.851),Vector3(.133,.088,.054),PALE,Vector3(0,0,t))
	shape("petal",Vector3(0,.494,.88),Vector3(.092,.092,.057),Market26.RIM)
	for x in [-1.19,.40]:
		soft(Vector3(x,1.464,-.56),.129,1.095,.128,.045,wood)
		orb(Vector3(x,1.042,-.56),.187,.125,.18,GOLD)
	soft(Vector3(-.395,1.806,-.57),1.70,.127,.148,.055,DARK)

func canopy(r:int,k:int)->void:
	Market26.shop_awning(self,r,k,Color(PALETTES[r][k]),false)

func lorry(r:int)->void:
	var paint:=MARINE if r!=2 else BERRY
	soft(Vector3(0,.39,0),1.38,.29,2.95,.11,paint.darkened(.36))
	soft(Vector3(0,.595,-.565),1.51,.27,1.88,.085,WOOD)
	for side in [-1,1]:
		for i in 2:soft(Vector3(.706*side,.811+.134*i,-.575),.098,.124,1.89,.034,WOOD.lightened(i*.12))
		for z in [-1.34,.182]:soft(Vector3(.715*side,.838,z),.106,.544,.094,.035,paint)
		for z in [-.94,.97]:
			var pos:=Vector3(.699*side,.318,z)
			shape("post",pos,Vector3(.622,.192,.622),Color("#3a3841"),Vector3(0,0,PI/2))
			shape("post",pos+Vector3.RIGHT*.08*side,Vector3(.381,.115,.381),PALE,Vector3(0,0,PI/2))
			orb(pos+Vector3.RIGHT*.134*side,.075,.22,.22,GOLD)
	soft(Vector3(0,.802,.932),1.48,.65,1.229,.128,paint)
	soft(Vector3(0,1.26,.782),1.322,.63,.89,.147,Color("#6295a0"))
	for side in [-1,1]:
		for z in [.428,1.133]:soft(Vector3(.62*side,1.33,z),.13,.53,.13,.048,PALE)
		orb(Vector3(.484*side,.864,1.545),.223,.232,.118,PALE)
	soft(Vector3(0,1.617,.77),1.459,.205,1.144,.097,PALE)
	soft(Vector3(0,.816,1.543),.669,.201,.085,.042,DARK)
	for i in 5:soft(Vector3(.125*(i-2),.82,1.593),.046,.155,.026,.008,GOLD)
	soft(Vector3(0,.522,1.549),1.412,.14,.203,.07,PALE)
	orb(Vector3(0,1.739,.762),.404,.183,.239,GOLD)

func launch_boat()->void:
	slab(Vector3(0,.38,0),3.12,1.36,.281,.47,MARINE,MARINE)
	slab(Vector3(0,.49,0),3.28,1.40,.12,.472,PALE,BERRY)
	slab(Vector3(0,.55,0),3.18,1.331,.075,.448,WOOD,PALE)
	soft(Vector3(-.506,.879,0),1.274,.724,.958,.128,PALE)
	soft(Vector3(-.506,1.086,0),1.295,.32,.972,.121,Color("#428798"))
	for side in [-1,1]:
		for i in 3:soft(Vector3(-1.+i*.495,1.101,.475*side),.085,.408,.075,.031,PALE)
		for j in 9:
			var a:=j*TAU/9.
			orb(Vector3(-.61+cos(a)*.194,.73+sin(a)*.194,.704*side),.17,.17,.126,PALE if j%3==0 else BERRY)
	soft(Vector3(-.506,1.312,0),1.481,.161,1.192,.076,MARINE)
	rod(Vector3(-.69,1.33,0),Vector3(-.69,1.965,0),.063,DARK)
	soft(Vector3(-.43,1.83,0),.52,.244,.065,.028,BERRY)
	orb(Vector3(-.69,1.99,0),.119,.119,.119,GOLD)

func fence(r:int,gate:=false)->void:
	var c:Color=[Color("#d0a578"),Color("#d89556"),Color("#54988b")][r]
	for i in 2:soft(Vector3(0,.28+.36*i,0),.14,.136,2.1,.035,c.darkened(.23))
	for i in 6:
		var z:=(i-2.5)*.35
		var h:=.79+.1*cos(i*TAU/5.)
		var stain:=c.darkened(.038*(i%3))
		shape("box",Vector3(.045,h*.5,z),Vector3(.152,h,.272),stain)
		for s in [-1,1]:
			var top:=Vector3(.045+s*.076,h+.104,z)
			var left:=Vector3(.045+s*.076,h,z-.136*s)
			var right:=Vector3(.045+s*.076,h,z+.136*s)
			triangle(right,top,left,stain)
			var a:=Vector3(-.031,h,z-.136*s)
			var b:=Vector3(.121,h,z-.136*s)
			var l:=Vector3(-.031,h+.104,z)
			var end_r:=Vector3(.121,h+.104,z)
			var paint:=SNOW if r==2 else stain.lightened(.174)
			if s>0:quad(a,b,end_r,l,paint)
			else:quad(l,end_r,b,a,paint)
		for y in [.28,.64]:
			shape("box",Vector3(.045,y,z),Vector3(.162,.037,.037),c.darkened(.44))
	if gate:rod(Vector3(.15,.16,-1.),Vector3(.15,.822,1.),.15,WOOD)

func bench(r:int)->void:
	var c:Color=[MARINE,COPPER,PINE][r]
	for side in [-1,1]:
		soft(Vector3(.6*side,.23,0),.145,.46,.54,.041,c)
		soft(Vector3(.6*side,.71,-.26),.12,.7,.095,.044,c)
	for i in 3:soft(Vector3(0,.473,(i-1)*.19),1.57,.087,.17,.037,WOOD)
	for i in 2:soft(Vector3(0,.811+i*.193,-.29),1.596,.163,.096,.041,WOOD)
func tree(k:int)->void:
	Flora26.tree(self,k)

func well(r:int)->void:
	var paint:Color=[MARINE,WOOD,PINE][r]
	shape("post",Vector3.UP*.343,Vector3(1.38,.612,1.38),Color("#c19873"))
	shape("post",Vector3.UP*.67,Vector3(1.218,.041,1.218),Color("#50b3bd"))
	for layer in 3:
		for i in 14:
			var a:=(i+.5*(layer%2))*TAU/14.
			soft(Vector3(cos(a)*.71,.136+layer*.26,.71*sin(a)),.26,.253,.316,.044,PALE.darkened(.073*(i%3)),Vector3(0,-a,0))
	for side in [-1,1]:
		soft(Vector3(.775*side,1.021,0),.176,2.05,.17,.05,WOOD)
		for i in 6:
			soft(Vector3(.515*side,2.02,.244*(i-2.5)),1.228,.154,.257,.061,SNOW if r==2 else paint.lightened(.055*(i%2)),Vector3(0,0,-.441*side))
	rod(Vector3(-.92,1.372,0),Vector3(.977,1.372,0),.164,DARK)
	rod(Vector3(0,1.372,0),Vector3(0,.823,0),.045,GOLD)
	shape("post",Vector3(.23,.951,.511),Vector3(.345,.339,.345),WOOD)
	shape("post",Vector3(.23,1.118,.511),Vector3(.369,.057,.369),MARINE)
	orb(Vector3(0,2.25,0),.28,.222,1.62,WOOD)

func fountain(r:int)->void:
	var water:Color=[Color("#50cfe0"),Color("#32cab7"),Color("#86cce2")][r]
	for i in 3:
		var width:float=[1.93,1.12,.637][i]
		var y:float=[.15,.62,1.057][i]
		shape("post",Vector3.UP*(y-.094),Vector3(width*.37,.42,width*.37),PALE)
		orb(Vector3.UP*y,width,.307,width,PALE)
		shape("post",Vector3.UP*(y+.107),Vector3(width,.085,width),GOLD)
		shape("post",Vector3.UP*(y+.152),Vector3(width*.922,.044,width*.922),water)
		for petal in 12:
			var a:=TAU*petal/12.
			orb(Vector3(cos(a)*width*.479,y+.084,sin(a)*width*.479),.149,.182,width*.269,PALE,Vector3(0,-a,0))
	rosette(0,Vector3.UP*1.275,.65,true)
