extends "res://scripts/heirloom.gd"
## Miniatures for the spring pavilion. Furniture is built in room coordinates
## and can also stand on its own. Each rigid arrangement shares one draw call.
const Roof=preload("res://scripts/eaves26.gd")
const Twig=preload("res://scripts/orchard28.gd")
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
static var lacquer:ShaderMaterial
var sprigs:=Twig.new()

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

func footbridge()->void:
	# Arching treads and rails follow the same parabola.
	for j in range(-9,10):
		var x:=j*.192
		var h:=.324+.514*(1.-pow(j/9.,2.))
		var turn:=Vector3(0,0,-.061*j)
		soft(Vector3(x,h,0),.193,.139,1.623,.031,Color("#cd6244").lightened(.05*(j%2)),turn)
		for s in [-1,1]:
			shape("box",Vector3(x,h-.087,s*.779),Vector3(.228,.177,.129),MULBERRY,turn)
			for k in 2:
				shape("box",Vector3(x,h+.197+k*.409,s*.752),Vector3(.228,.072+k*.054,.121),LACQUER,turn)
			if j%3==0:
				shape("post",Vector3(x,h+.344,s*.752),Vector3(.134,.868,.134),LACQUER)
				orb(Vector3(x,h+.798,s*.752),.157,.195,.157,BRASS)
				for k in [0,1]:shape("post",Vector3(x,h+.086+k*.617,s*.752),Vector3(.17,.067,.17),BRASS)
	orb(Vector3.ZERO,4.389,.135,3.892,LAGOON)
	for i in 23:
		var vec:=Twig.axis(i*TAU/23.)
		var p:=vec*Vector3(2.137,.0,1.884)
		orb(p,.671,.386+.209*sin(i),.48,Color("#997b60").lightened(.08*sin(i)),Vector3(.1,-TAU*i/23.,.28))
		if absf(vec.x)>.592 and absf(vec.z)>.401:
			bouquet(p+Vector3.UP*.117,.558,PLUM.lightened(.18),3)
		elif i%3==0:
			orb(p*.81+Vector3.UP*.061,.421,.036,.331,TEA)
			sprigs.spray(p*.81+Vector3.UP*.107,Vector3.UP,.186,BLOSSOM)
	for j in 2:
		var p:=Vector3(-.571+j*1.214,.073,1.231-.19*j)
		orb(p,.475,.073,.152,Color("#f87b3c"))
		puff(p+Vector3(.116,.016,0),.093,.071,.165,PALE)
		puff(p-Vector3.RIGHT*.238,.162,.046,.197,PALE,Vector3(0,.558,0))

func bower()->void:
	var last:=Vector3.ZERO
	for i in 17:
		var a:=PI*i/16.
		var p:=Vector3(-1.361*cos(a),1.571+.987*sin(a),0)
		if i>0:
			rod(last,p,.181,CEDAR)
			rod(last+Vector3.BACK*.079,p+Vector3.BACK*.079,.058,BRASS)
		last=p
		if i%2==0:bouquet(p,.41,BLOSSOM if i%4==0 else PINK,3)
	for s in [-1,1]:
		shape("post",Vector3(s*1.361,.796,0),Vector3(.187,1.594,.187),CEDAR)
		for j in 4:
			shape("post",Vector3(s*1.361,.16+j*.438,0),Vector3(.211,.077,.211),BRASS)
			rod(Vector3(s*1.361,.423+j*.218,0),Vector3(s*1.361,.423+j*.218,-.69),.087,WOOD)
		bouquet(Vector3(s*1.33,.102,.107),.49,PINK,4)
		shape("post",Vector3(s*1.361,.478,-.69),Vector3(.121,.952,.121),WOOD)
	rod(Vector3(-1.21,2.095,0),Vector3(1.21,2.095,0),.092,CHESTNUT)
	for i in range(-1,2):lantern(Vector3(i*.679,1.716,0),.244)
	soft(Vector3(.655,.396,-.505),1.248,.092,.402,.041,WOOD)
	for s in [-1,1]:soft(Vector3(.655+.452*s,.196,-.505),.157,.387,.316,.04,CHESTNUT)
	for j in 4:orb(Vector3(.15*sin(j*3.71),.038,(j-1.5)*.417),.736,.081,.423,Color("#cba481").lightened(.044*j))

# The tea service, the cushion and the miniature bonsai share their layout
# with the full-sized decorations in the player's room.
func arrange(n:int,p:Vector3,s:float,angle:=0.)->void:
	var start:=verts.size()
	var twig:=sprigs.verts.size()
	var pose:=Basis(Vector3.UP,angle)
	match n:
		5:
			furnishing(2)
			for j in 3:
				var pos:Vector3=[Vector3(-.281,.859,.067),Vector3(.219,1.086,-.076),Vector3(-.032,1.33,.07)][j]
				for i in 28:
					var v:=Twig.axis(i*2.39)
					var col:=PINE.lerp(TEA,.46+.32*sin(i))
					sprigs.bead(pos+v*.214+Vector3.UP*(.189+.052*sin(i*1.176)),Vector3(.112,.127,.126),col,5,2,Basis.IDENTITY,Twig.BLADE,col.lightened(.27))
		6:lantern(Vector3.UP*1.06,.512)
		7:
			furnishing(5)
			for j in 3:
				var pos:=Vector3(0,.18+j*.292,.409)
				shape("post",pos,Vector3(.153,.027,.153),BRASS,Vector3(.5*PI,0,0))
				orb(pos+Vector3.BACK*.047,.087,.089,.092,CHESTNUT)
				sprigs.spray(Vector3(.636,.241+.196*j,.231-.147*j),Vector3.RIGHT,.106,BLOSSOM)
			for side in [-1,1]:
				for back in [-1,1]:
					for dy in [.087,.949]:shape("box",Vector3(.594*side,dy,.31*back),Vector3(.104,.105,.118),BRASS)
		8:
			furnishing(0)
			for k in range(-2,3):
				sprigs.spray(Vector3(.224*k,.428,.506),Vector3.BACK,.056,PALE)
				var d:=Twig.axis(1.573+k*.481)
				sprigs.spray(Vector3(0,.74,-.08)+d*.233,d,.057,BLOSSOM if k%2 else PALE)
			for j in 10:
				var a:=j*PI/10.
				rod(Vector3(.207*cos(a),.821+.323*sin(a),-.08),Vector3(.207*cos(a+.31416),.821+.323*sin(a+.31416),-.08),.035,BRASS)
		9:
			furnishing(1)
			sprigs.blossom(0,Vector3.UP*.351,Basis.IDENTITY,.234,PINK)
			for j in 6:sprigs.blade(Vector3.UP*.341,j*1.046,.341,.072,.018,PINE,0,0)
			for x in [-1,1]:
				for z in [-1,1]:
					var anchor:=Vector3(.396*x,.221,.396*z)
					var corner:=Vector3(.474*x,.093,.474*z)
					rod(anchor,corner,.039,BRASS)
					shape("post",corner,Vector3(.055,.108,.055),BRASS)
		10:
			furnishing(4)
			for j in 5:sprigs.spray(Vector3((j-2)*.241,.542,.296+.131*sin(j)),Vector3.UP,.137,BLOSSOM.lightened(.18))
		11:furnishing(6)
		12:furnishing(8)
		13:furnishing(9)
	for k in range(start,verts.size()):
		verts[k]=p+pose*verts[k]*s
		normals[k]=pose*normals[k]
	for k in range(twig,sprigs.verts.size()):
		sprigs.verts[k]=p+pose*sprigs.verts[k]*s
		sprigs.normals[k]=pose*sprigs.normals[k]

func sleeping(p:Vector3,dog:bool)->void:
	var fur:=Color("#ae5432") if dog else Color("#f58938")
	orb(p+Vector3(.127,.219,.0),.916,.422,.585,fur)
	orb(p+Vector3(-.236,.237,.106),.482,.469,.443,fur)
	orb(p+Vector3(-.218,.183,.222),.344,.279,.279,PALE)
	for s in [-1,1]:
		orb(p+Vector3(-.227+.164*s,.389,.121),.18,.296,.14,fur.darkened(.24),Vector3(.0,.0,-.37*s))
		puff(p+Vector3(-.222+.107*s,.267,.339),.076,.021,.022,CHESTNUT)
		puff(p+Vector3(-.092+.147*s,.112,.29),.197,.114,.123,PALE)
	puff(p+Vector3(-.221,.199,.364),.076,.042,.044,CHESTNUT)
	sprigs.bough([p+Vector3(.454,.214,0),p+Vector3(.526,.206,.238),p+Vector3(.411,.184,.314),p+Vector3(.121,.192,.317)],[.079,.102,.094,.069],fur.lightened(.496))

func room(n:int)->void:
	soft(Vector3(0,.148,0),4.,.296,3.083,.076,CEDAR)
	for i in 12:
		var x:=(i-5.5)*.315
		shape("box",Vector3(x,.321,0),Vector3(.308,.072,2.856),WOOD.lightened(.039*(i%3)))
	for s in [-1,1]:
		shape("box",Vector3(1.921*s,.332,0),Vector3(.098,.112,3.069),CHESTNUT)
		shape("box",Vector3(0,.332,s*1.494),Vector3(3.802,.113,.087),CHESTNUT)
		for z in [-1.374,.086]:shape("box",Vector3(1.855*s,1.471,z),Vector3(.173,2.327,.195),CHESTNUT)
		if n!=1:
			panel(Vector3(1.871*s,1.428,-.663),1.445,2.129,false)
			panel(Vector3(1.331*s,1.428,-1.346),.974,2.124)
		else:
			balcony(Vector3(1.071*s,.361,-1.341),1.586,.473)
			lantern(Vector3(1.342*s,2.23,-.481),.251,false)
	if n!=1:
		soft(Vector3(0,1.429,-1.363),1.724,2.144,.137,.037,WOOD)
		lantern(Vector3(-1.578,2.049,-.229),.248,n==0)
	Roof.roof(self,Vector3(0,2.437,-.798),1.934,4.112,.858,INDIGO,true)
	gable(Vector3(0,2.399,.118),1.916,.891)
	var base:=Vector3.UP*.366
	match n:
		0:
			arrange(8,base+Vector3.BACK*.11,1.)
			arrange(5,base+Vector3(-1.144,0,-.604),.741)
			for i in 3:arrange(9,base+Vector3((i-1)*1.107,0,.982-.429*absf(i-1)),.776,(1-i)*.199)
			bloom_branch(Vector3(1.03,.451,-1.187),Vector3(-.689,1.531,.224),.211)
		1:
			arrange(11,base+Vector3(-.38,0,-.67),1.217)
			arrange(9,base+Vector3(0,0,.615),1.11)
			sleeping(Vector3(0,.78,.62),false)
			ceramic(Vector3(1.243,.357,-.46),.751,LAGOON)
			bloom_branch(Vector3(1.235,.99,-.454),Vector3(-.623,1.375,.054),.201)
			bloom_branch(Vector3(-1.66,1.66,-1.257),Vector3(1.109,.804,.032),.241)
			orb(Vector3(0,.059,1.391),4.013,.129,2.508,LAGOON)
			for j in 12:
				var a:=PI*j/11.
				var p:=Vector3(cos(a)*1.936,.164,1.363+sin(a)*1.19)
				orb(p,.562,.341,.446,Color("#827657").lightened(.061*(j%4)))
				if j%3==0:bouquet(p,.441,BLOSSOM,3)
		2:
			soft(Vector3(0,.814,-.496),3.238,.896,.934,.063,CHESTNUT)
			for j in range(-1,2):
				soft(Vector3(j*1.036,.791,.0),.949,.695,.086,.029,LAGOON)
				Roof.seal(self,Vector3(j*1.036,.793,.048),.216,BRASS)
				var p:=Vector3(j*1.03,1.25,-.471)
				ceramic(p,.613,INDIGO)
				bouquet(p+Vector3.UP*.523,.533,[PLUM,BLOSSOM,PALE][j+1],5)
		3:
			arrange(10,base+Vector3(-.599,0,-.043),1.096,-.13)
			arrange(7,base+Vector3(1.088,0,-.684),.832)
			arrange(6,base+Vector3(.421,.784,-.656),.412)
			sleeping(base+Vector3(1.004,0,.834),true)
		4:
			arrange(12,base+Vector3(.019,0,.167),1.362)
			arrange(13,base+Vector3(.924,0,-.991),1.07)
			arrange(7,base+Vector3(-.542,0,-.817),1.114)
			bloom_branch(Vector3(-.619,1.43,-.78),Vector3(.489,.956,.203),.186)
			arrange(9,base+Vector3(.077,0,1.057),.733)
	brush_pot(n)

func brush_pot(n:int)->void:
	if n in [0,2,4]:
		var p:=Vector3(1.406,.37,.657)
		ceramic(p,.526,INDIGO)
		bouquet(p+Vector3.UP*.457,.536,BLOSSOM if n!=2 else PALE,5)

func furnishing(n:int)->void:
	match n:
		0: # Tea service on an oval lacquer table
			soft(Vector3.UP*.43,1.56,.14,1.01,.22,CHESTNUT)
			soft(Vector3.UP*.508,1.55,.032,.99,.21,BRASS)
			soft(Vector3.UP*.53,1.49,.035,.94,.2,LACQUER)
			for side in [-1,1]:
				for back in [-1,1]:rod(Vector3(side*.53,.04,back*.31),Vector3(side*.53,.41,back*.31),.125,CHESTNUT)
				var cup:=Vector3(side*.46,.566,.14)
				shape("post",cup,Vector3(.32,.048,.32),INDIGO)
				shape("post",cup+Vector3.UP*.092,Vector3(.199,.14,.199),PALE)
				shape("post",cup+Vector3.UP*.166,Vector3(.154,.015,.154),CHESTNUT)
			var pot:=Vector3(0,.74,-.08)
			orb(pot,.49,.43,.48,MARINE)
			orb(pot+Vector3.UP*.176,.32,.11,.32,PALE)
			orb(pot+Vector3.UP*.256,.085,.085,.085,BRASS)
			rod(pot+Vector3(.14,0,0),pot+Vector3(.35,.17,0),.128,MARINE)
			for i in 6:
				var a:=i*PI/6.
				var b:=(i+1)*PI/6.
				rod(pot+Vector3(-.14-.21*sin(a),.145*cos(a),0),pot+Vector3(-.14-.21*sin(b),.145*cos(b),0),.063,CHESTNUT)
		1: # Layered floor cushion
			soft(Vector3.UP*.097,.88,.17,.89,.16,ROSEWOOD)
			soft(Vector3.UP*.186,.91,.06,.91,.17,BRASS)
			soft(Vector3.UP*.265,.87,.13,.89,.16,CARMINE)
			orb(Vector3.UP*.338,.135,.06,.135,SILK)
		2: # Bonsai and a bronze pot
			soft(Vector3.UP*.137,.85,.267,.61,.12,MARINE)
			soft(Vector3.UP*.259,.89,.044,.65,.085,BRASS)
			soft(Vector3.UP*.282,.80,.026,.55,.084,TEA)
			var trunk:=Vector3(-.113,.671,0)
			rod(Vector3(.104,.25,0),trunk,.153,CHESTNUT)
			for i in 3:
				var branch:Vector3=[Vector3(-.281,.859,.067),Vector3(.219,1.086,-.076),Vector3(-.032,1.33,.07)][i]
				rod(trunk,branch,.111,CHESTNUT)
				for k in 6:
					var a:=k*2.39
					puff(branch+Vector3(.152*sin(a),.018*k,.112*cos(a)),.418,.27,.39,PINE.lightened(.045*k+.04*i))
		4: # Day bed with a rolled quilt
			soft(Vector3.UP*.13,1.61,.237,2.1,.09,CHESTNUT)
			soft(Vector3(0,.57,-.976),1.59,1.04,.17,.067,CEDAR)
			soft(Vector3.UP*.329,1.51,.19,1.99,.1,PALE)
			soft(Vector3(0,.447,.27),1.53,.145,1.434,.11,CARMINE)
			soft(Vector3(0,.53,-.344),1.55,.09,.221,.044,SILK)
			soft(Vector3(0,.53,-.747),1.073,.245,.452,.115,SILK)
			for j in 4:
				puff(Vector3((j-1.5)*.371,.526,.21),.296,.036,.185,GLASS,Vector3(0,.62,0))
		5: # Chest of flower seeds
			soft(Vector3.UP*.48,1.252,.94,.706,.067,CEDAR)
			soft(Vector3.UP*.999,1.334,.104,.732,.046,CHESTNUT)
			for i in 3:
				soft(Vector3(0,.18+i*.292,.352),1.143,.25,.063,.029,WOOD)


		6: # Low two-seat sofa
			soft(Vector3.UP*.243,1.792,.426,.962,.111,CHESTNUT)
			soft(Vector3(0,.65,-.374),1.86,.887,.234,.098,ROSEWOOD)
			for side in [-1,1]:
				soft(Vector3(.859*side,.499,0),.184,.65,.97,.074,ROSEWOOD)
				soft(Vector3(.384*side,.477,.094),.751,.29,.734,.123,CARMINE)
				soft(Vector3(.404*side,.816,-.136),.606,.521,.26,.11,SILK,Vector3(-.22,0,-.17*side))
		8: # Ikebana workbench
			for i in [-1,1]:
				for j in [-1,1]:rod(Vector3(.648*i,0,.313*j),Vector3(.648*i,.749,.313*j),.116,CHESTNUT)
			soft(Vector3.UP*.736,1.661,.138,.991,.062,WOOD)
			soft(Vector3(.234,.817,0),.823,.035,.71,.009,PALE)
			for i in 2:
				shape("post",Vector3(-.55,.943,(i-.5)*.368),Vector3(.24,.25,.24),MARINE)
				for j in 3:rod(Vector3(-.55,.966,(i-.5)*.368),Vector3(-.55+.103*(j-1),1.39,(i-.5)*.368),.047,CEDAR)
			rosette(0,Vector3(.29,.895,.036),.702,true)
		9: # Bamboo bookcase
			for side in [-1,1]:soft(Vector3(side*.61,.847,0),.131,1.688,.607,.035,CHESTNUT)
			for i in 4:
				soft(Vector3(0,i*.53+.109,0),1.35,.098,.641,.04,WOOD)
				if i<3:
					for k in 7:
						var height:=.26+.153*absf(sin(i*3.+k))
						var hue:Color=[LAGOON,LACQUER,ROSEWOOD,AMBER,INDIGO,TEA,PLUM][(k+i)%7]
						var p:=Vector3(-.453+k*.15,i*.53+.159+height*.5,.087)
						soft(p,.136,height,.361,.028,hue)
						soft(p+Vector3(0,height*.22,.187),.137,.031,.023,.009,SILK)
