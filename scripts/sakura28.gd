extends "res://scripts/heirloom.gd"
## Miniatures for the spring pavilion. Furniture is built in room coordinates
## and can also stand on its own. Each rigid arrangement shares one draw call.
const Roof=preload("res://scripts/eaves26.gd")
const Twig=preload("res://scripts/orchard28.gd")
const Flowers=preload("res://scripts/corolla27.gd")
const LACQUER:=Color("#ce4033")
const INDIGO:=Color("#184957")
const TEA:=Color("#74ac5d")
const MULBERRY:=Color("#733623")
const BRASS:=Color("#ffb53b")
const CHESTNUT:=Color("#74341f")
const CEDAR:=Color("#b55531")
const SILK:=Color("#ffefb0")
const LAGOON:=Color("#266566")
const GLASS:=Color("#ffd38b")
const ROSEWOOD:=Color("#af405a")
const CARMINE:=Color("#ef627b")
const AMBER:=Color("#ffd35d")
const BLOSSOM:=Color("#ff96bd")
const LAMP:=Color("#ffe081")
static var models:={}
static var lacquer:ShaderMaterial
var sprigs:=Twig.new()

static func model(sheet:int,slot:int,width:float)->Mesh:
	if sheet==18 and slot==3:return Flowers.model(sheet,slot,width)
	var key:=Vector3i(sheet,slot,roundi(width*4096.))
	if models.has(key):return models[key]
	var a=load("res://scripts/sakura28.gd").new()
	a.sprigs.quality=0
	if sheet==18:
		match slot:
			0,1,2:a.home(slot)
			4:a.footbridge()
			5:a.bower()
	elif slot<5:a.room(slot)
	else:a.arrange(slot,Vector3.ZERO,1.)
	var m:ArrayMesh=a.build(width)
	m.resource_name="Spring_%02d_%02d"%[sheet,slot]
	models[key]=m
	return m

func build(width:float)->ArrayMesh:
	var start:=verts.size()
	verts.append_array(sprigs.verts)
	normals.append_array(sprigs.normals)
	for col in sprigs.ink:colors.append(Color(col,1.))
	for k in sprigs.ids:indices.append(k+start)
	var low:=verts[0]
	var high:=low
	for p in verts:
		low=low.min(p)
		high=high.max(p)
	var center:=(low+high)*.5
	center.y=low.y
	var factor:=width/maxf(.001,maxf(high.x-low.x,high.z-low.z))
	verts=Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*factor),-center*factor)*verts
	var m:=finish()
	if not lacquer:
		lacquer=ShaderMaterial.new()
		lacquer.shader=preload("res://shaders/cedar28.gdshader")
	m.surface_set_material(0,lacquer)
	return m

func puff(p:Vector3,w:float,h:float,d:float,tone:Color,turn:=Vector3.ZERO)->void:
	shape("petal",p,Vector3(w,h,d),tone,turn)

func panel(p:Vector3,w:float,h:float,across:=true)->void:
	var q:=Vector3(1.,1.,.0) if across else Vector3(.0,1.,1.)
	var axis:=q-Vector3.UP
	var depth:=Vector3.ONE-q
	shape("box",p,q*Vector3(w,h,w)+depth*.062,GLASS)
	var count:=maxi(2,roundi(w/.29))
	for i in count+1:
		shape("box",p+axis*w*(float(i)/count-.5),q*Vector3(.034,h,.034)+depth*.115,CEDAR)
	for i in 5:shape("box",p+Vector3.UP*h*(i*.25-.50),q*Vector3(w,.044,w)+depth*.12,CHESTNUT)

func bouquet(p:Vector3,r:float,hue:Color,amount:int)->void:
	for i in 7:
		var a:=i*2.39
		sprigs.blade(p,a,r*(.75+.39*absf(sin(i))),r*.238,r*(.48+.38*sin(a*2.)),PINE.lerp(TEA,.50+.32*cos(i)),0,0)
	for i in amount:
		var angle:=i*2.4
		var point:=p+Vector3(cos(angle)*.49,.78-.121*i,sin(angle)*.49)*r
		if i==0:point=p+Vector3.UP*r
		sprigs.branch(p,point,.035*r,.02*r,TEA,4)
		sprigs.spray(point,Vector3(.36*cos(angle),1.,.761+sin(angle)*.58),.445*r,hue.lightened(i*.043))

func ceramic(p:Vector3,r:float,hue:Color)->void:
	shape("post",p+Vector3.UP*.172*r,Vector3(.81,.184,.81)*r,CHESTNUT)
	orb(p+Vector3.UP*.476*r,1.12*r,.882*r,1.12*r,hue)
	shape("post",p+Vector3.UP*.757*r,Vector3(1.03,.095,1.03)*r,BRASS)
	shape("post",p+Vector3.UP*.844*r,Vector3(.947,.128,.947)*r,hue)
	shape("post",p+Vector3.UP*.912*r,Vector3(.864,.018,.864)*r,CHESTNUT)

func lantern(p:Vector3,r:float,red:=true)->void:
	var hue:=Color("#fc5723") if red else LAMP
	orb(p,r*1.98,r*1.912,r*1.98,hue)
	for s in [-1,1]:
		shape("post",p+Vector3.UP*r*s*.892,Vector3(.98,.132,.98)*r,CHESTNUT)
		shape("post",p+Vector3.UP*r*s*.964,Vector3(.765,.091,.765)*r,BRASS)
	for i in range(-2,3):
		var rad:=r*(1.97-.078*i*i)
		shape("post",p+Vector3.UP*r*.255*i,Vector3(rad,.05*r,rad),hue.lightened(.36))
	for i in 5:
		var a:=TAU*i/5.
		sprigs.spray(p+Twig.axis(a)*r*.958,Twig.axis(a),.324*r,SILK)
	rod(p+Vector3.UP*r*.973,p+Vector3.UP*r*1.47,.085*r,BRASS)
	orb(p-Vector3.UP*r*1.119,.32*r,.32*r,.32*r,BRASS)
	shape("post",p-Vector3.UP*r*1.62,Vector3(.221,.853,.221)*r,ROSEWOOD if red else BRASS)

func bloom_branch(p:Vector3,travel:Vector3,r:float)->void:
	var anchor:=p
	for i in 7:
		var point:=p+travel*((i+1.)/7.)+Vector3(sin(i*.98)*r*.37,.39*cos(i*1.88)*r,r*.28*sin(i*1.7))
		sprigs.branch(anchor,point,.167*r,.116*r,CHESTNUT,5)
		anchor=point
		for j in 3:
			var tip:=point+Vector3(sin(j*2.4+i),cos(j*2.4+i),.47+.19*j)*r*.88
			sprigs.branch(point,tip,.06*r,.041*r,CEDAR,4)
			var hue:=BLOSSOM.lightened(.16*j+.167*sin(i*2.56))
			sprigs.spray(tip,Vector3(.65*sin(j*2.4+i),.51+.6*cos(j*2.4+i),1.),r*(.58+.18*sin(i+j)),hue)
			sprigs.bead(tip-Vector3.UP*r*.456,Vector3.ONE*r*.211,hue.darkened(.138),4,2)

func balcony(p:Vector3,w:float,h:float)->void:
	for k in 2:
		soft(p+Vector3.UP*h*(.27+k*.712),w,.077,.089,.021,LACQUER)
	for j in 7:
		var pos:=p+Vector3.RIGHT*w*(j/6.-.5)
		if j in [0,6]:
			shape("post",pos+Vector3.UP*h*.61,Vector3(.093,h*1.22,.093),LACQUER)
			orb(pos+Vector3.UP*h*1.267,.118,.145,.118,BRASS)
		else:shape("box",pos+Vector3.UP*h*.5,Vector3(.047,h,.047),LACQUER)

func home(level:int)->void:
	var height:=2.552
	var side:=1.52 if level==0 else 1.961
	var tim:=MULBERRY
	soft(Vector3.UP*.217,side*2.21,.4,2.93,.11,tim)
	for i in range(-8,9):shape("box",Vector3(i*side*.129,.441,0),Vector3(side*.126,.092,2.99),WOOD.lightened(.036*(i%3)))
	panel(Vector3(0,1.469,-1.295),side*2.,1.964)
	for s in [-1,1]:
		panel(Vector3(s*side,1.469,-.195),2.146,1.964,false)
		for z in [-1.25,.84,1.26]:
			soft(Vector3(s*side,1.46,z),.172,2.03,.172,.037,tim)
			shape("box",Vector3(s*side,.61,z),Vector3(.201,.074,.201),BRASS)
		panel(Vector3(s*(side*.5+.423),1.469,.867),side-.854,1.947)
		for k in [0,1]:shape("box",Vector3(s*(.868+k*(side-.868)),1.471,.894),Vector3(.122,2.,.121),CHESTNUT)
		soft(Vector3(s*side,2.421,0),.193,.197,3.05,.03,tim)
		shape("box",Vector3(s*side,.65,0),Vector3(.153,.113,2.71),tim)
		lantern(Vector3(s*(side-.269),1.883,1.35),.264,level==0)
		if level>0:balcony(Vector3(s*1.472,.47,1.392),1.291,.482)
		shape("post",Vector3(s*side,.217,1.252),Vector3(.306,.446,.306),Color("#886658"))
		var pos:=Vector3(s*(side+.06),.016,1.698)
		ceramic(pos,.544,INDIGO if s<0 else CEDAR)
		bouquet(pos+Vector3.UP*.48,.583,BLOSSOM if s<0 else PALE,5)
	soft(Vector3(0,height-.15,1.29),side*2.116,.201,.172,.02,tim)
	for i in 3:
		soft(Vector3(0,.365-i*.125,1.476+i*.207),1.692,.121,.48,.034,WOOD if level<2 else Color("#bc947e"))
		shape("box",Vector3(0,.401-i*.125,1.714+i*.207),Vector3(1.688,.034,.032),PALE)
	arrange(8,Vector3(0,.489,.137),.761)
	arrange(9,Vector3(-.41,.481,.8),.548)
	if level==0:
		Roof.roof(self,Vector3(0,2.441,.012),3.485,3.935,.979,Color("#1a3e59"),true,.21)
		gable(Vector3(0,2.359,1.617),1.705,1.101)
		bloom_branch(Vector3(-1.894,2.031,1.547),Vector3(1.525,1.354,.18),.22)
	else:
		Roof.roof(self,Vector3(0,2.489,-.027),5.03,3.397,.681,INDIGO,false,.33)
		Roof.seal(self,Vector3(0,2.449,1.49),.256,LAGOON)
		bloom_branch(Vector3(-2.272,1.375,1.415),Vector3(.872,1.793,.164),.239)
		if level==1:
			panel(Vector3(2.511,1.207,.826),1.002,1.461)
			panel(Vector3(3.022,1.207,-.222),2.09,1.461,false)
			soft(Vector3(2.486,.245,-.234),1.099,.435,2.263,.08,INDIGO)
			for j in 6:
				shape("box",Vector3(2.48,2.29,-1.199+j*.427),Vector3(1.292,.063,.382),Color("#78c8bb"),Vector3(0,0,-.466))
				shape("box",Vector3(2.48,2.329,-1.403+j*.427),Vector3(1.303,.091,.054),tim,Vector3(0,0,-.466))
			bouquet(Vector3(2.561,.127,1.023),.605,BLOSSOM,4)
		else:
			soft(Vector3(0,3.228,-.13),3.135,1.205,1.917,.06,WOOD)
			panel(Vector3(0,3.473,.852),3.023,.861)
			for s in [-1,1]:
				panel(Vector3(1.58*s,3.473,-.13),1.909,.861,false)
				shape("box",Vector3(1.53*s,3.47,.859),Vector3(.155,1.244,.139),tim)
			soft(Vector3(0,2.871,1.011),3.576,.109,.46,.046,tim)
			balcony(Vector3(0,2.905,1.217),3.523,.397)
			Roof.roof(self,Vector3(0,3.887,-.119),4.058,2.878,.767,INDIGO,false,.318)
			bloom_branch(Vector3(1.787,3.137,1.219),Vector3(-1.109,1.065,.228),.188)

func gable(p:Vector3,w:float,h:float)->void:
	for i in range(-6,7):
		var dy:=h*(1.-absf(i)/7.)
		shape("box",p+Vector3(w*i/7.,dy*.5,0),Vector3(w*.148,dy,.136),WOOD.lightened(.034*(i%3)))
	shape("box",p+Vector3.BACK*.093,Vector3(w*2.039,.153,.177),CHESTNUT)
	Roof.seal(self,p+Vector3(0,h*.429,.132),h*.277,LAGOON)
