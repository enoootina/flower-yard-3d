extends "res://scripts/heirloom.gd"
## Miniatures for the spring garden, baked once per shape and colourway.
const LACQUER:=Color("#ce4033")
const INDIGO:=Color("#264b58")
const TEA:=Color("#74ac5d")
const SLATE:=Color("#808e89")
const MULBERRY:=Color("#763b36")
const BRASS:=Color("#ffb53b")
const VARIETIES:=["#ff8eae","#9271ed","#ec384e","#d54e9a","#648acd","#ff9240","#ffe052"]
static var library:={}
static func asset(id:String,v:=0)->Mesh:
	var key:=id+str(v)
	if not library.has(key):
		var a=load("res://scripts/hanami_art.gd").new()
		match id:
			"cherry":a.sakura(v)
			"torii":a.torii()
			"garden":a.ground()
			"pond":a.pond()
			"bridge":a.bridge()
			"home":a.home(v)
			"plant":a.cluster(v)
			"planter":a.planter()
			"furniture":a.furniture(v)
			"koi":a.koi(v)
			"lamp":a.lamp()
			"petals":a.drift()
		library[key]=a.finish()
	return library[key]

func puff(p:Vector3,w:float,h:float,d:float,tone:Color,turn:=Vector3.ZERO)->void:
	shape("petal",p,Vector3(w,h,d),tone,turn)

func sakura(v:int)->void:
	var bark:=Color("#733931")
	var base:=Vector3(0,1.3,0)
	rod(Vector3.DOWN*.06,base,.48,bark)
	rod(base,Vector3(-.25,2.54,.12),.34,bark.lightened(.05))
	for i in 6:
		var theta:=TAU*i/6.+v*.45
		var axis:=Vector3(cos(theta),0,sin(theta))
		rod(Vector3.UP*.38,axis*.51,.17,bark)
		var elbow:=base+axis*.78+Vector3.UP*(.20+i*.117)
		var tip:=base+axis*(1.28+.18*sin(i))+Vector3.UP*(.65+i*.171)
		rod(base,elbow,.21,bark)
		rod(elbow,tip,.126,bark.lightened(.1))
		for j in 9:
			var a:=float(j)*2.399
			var radius:=sqrt(j/9.)*.72
			var p:=tip+Vector3(cos(a)*radius,.14+.39*(1.-radius)+.13*sin(j*.8),sin(a)*radius)
			var col:=Color(["#f080a2","#fb92b0","#ffa8c4"][v]).lightened(.24*(1.-radius)+.05*sin(i))
			orb(p,.95,.77,1.02,col)
			for k in 3:
				var pos:=p+Vector3(.34*sin(k*2.+a),.32,.34*cos(k*2.+a))
				puff(pos,.25,.19,.27,col.lightened(.16+.075*k))
		for j in 10:
			var rad:=.75+.17*j
			puff(Vector3(cos(theta+j*.11)*rad,.017,sin(theta+j*.11)*rad),.092,.018,.064,Color("#ffc4d8"),Vector3(0,j,0))
	orb(Vector3(-.24,3.54,.12),1.81,1.08,1.79,Color("#ffb4c7"))
	for i in 16:puff(Vector3(-.24+.74*cos(i*2.39),3.82+.13*sin(i),.12+.69*sin(i*2.39)),.60,.53,.6,Color("#ffbed4").lightened(.16*sin(i)))
func drift()->void:
	for i in 16:
		var a:=2.399*i
		shape("petal",Vector3(cos(a)*.95,(i%7)*.34,sin(a)*.81),Vector3(.105,.029,.059),Color("#ffd5e4"),Vector3(.5*i,.8*i,0))

func torii()->void:
	for side in [-1,1]:
		var x:float=1.44*side
		rod(Vector3(x,.08,0),Vector3(x*.89,3.16,0),.246,LACQUER)
		shape("post",Vector3(x,.21,0),Vector3(.39,.46,.39),INDIGO)
		for y in [.49,2.73,3.04]:shape("post",Vector3(x*(1.-y*.034),y,0),Vector3(.29,.084,.29),BRASS)
		soft(Vector3(x*.89,2.97,0),.55,.14,.48,.04,MULBERRY)
	soft(Vector3(0,2.52,0),3.78,.19,.24,.05,LACQUER)
	soft(Vector3(0,3.07,0),4.21,.21,.38,.04,LACQUER)
	for j in range(-4,5):
		var a:=Vector3(j*.497,3.248+.014*j*j,0)
		soft(a,.54,.145,.54,.044,INDIGO,Vector3(0,0,.055*j))
	soft(Vector3(0,2.76,.112),.5,.65,.14,.038,BRASS)
	soft(Vector3(0,2.76,.18),.43,.57,.07,.032,INDIGO)
	flower_mark(Vector3(0,2.76,.223),.093,BRASS)
	for side in [-1,1]:
		rod(Vector3(side*1.72,2.45,0),Vector3(side*1.72,2.21,0),.024,MULBERRY)
		orb(Vector3(side*1.72,2.11,0),.32,.41,.32,Color("#ff7245"))
		shape("post",Vector3(side*1.72,1.91,0),Vector3(.20,.08,.20),BRASS)
func flower_mark(p:Vector3,r:float,hue:Color)->void:
	for i in 5:
		var t:=TAU*i/5.
		puff(p+Vector3(sin(t),cos(t),0)*r,r*.94,r*1.46,r*.52,hue,Vector3(0,0,-t))
	puff(p,r*.8,r*.8,r*.61,BRASS)
func ground()->void:
	var rng:=RandomNumberGenerator.new()
	rng.seed=21038
	soft(Vector3(0,-.25,0),52.,.49,52.,.02,Color("#a3cd65"))
	for i in range(-13,21):
		var z:=i*.46
		if z>1.17 and z<4.2:continue
		for j in 3:
			var hue:=Color("#efd6aa").lightened(rng.randf_range(-.06,.08))
			soft(Vector3((j-1)*.52+sin(z*1.07)*.12,.021,z),.495,.07,.43,.09,hue,Vector3(0,.026*sin(i+j),0))
	for side in [-1,1]:
		for i in 10:
			var x:float=side*(.98+.49*i)
			orb(Vector3(x,.019,-1.7+.23*sin(x*1.6)),.53,.1,.76,Color("#f5d6a8"))
		for k in 9:
			var offset:=Vector3(side*8.,0,-8.+k*2.)
			for j in 6:
				var at:=offset+Vector3(.20*sin(j),0,.333*j)
				var h:=1.1+.53*sin(k*3.1+j*.68)
				shape("post",at+Vector3.UP*h*.5,Vector3(.168,h,.168),Color("#659748"))
				shape("post",at+Vector3.UP*h,Vector3(.17,.043,.17),Color("#efcf72"))
			soft(offset+Vector3(0,.62,.91),.22,.13,2.06,.03,MULBERRY)
	for i in 580:
		var x:=rng.randf_range(-12.,12.)
		var z:=rng.randf_range(-10.2,12.4)
		if absf(x)<1. or absf(z-2.7)<1.45 or absf(z+1.7)<.61:continue
		var p:=Vector3(x,.025,z)
		if i%4==0:
			puff(p,.14,.028,.11,Color("#ffd4e1"),Vector3(0,i,0))
		else:
			for k in 3:
				var a:=i+TAU*k/3.
				triangle(p+Vector3(-.052,0,.028),p+Vector3(sin(a)*.095,.177,cos(a)*.085),p+Vector3(.052,0,-.028),TEA.darkened(.13*(k%2)))
	for i in 19:
		var x:float=-9.+i
		orb(Vector3(x,.28,-8.6),1.49,.94,1.2,TEA.darkened(.12+.1*sin(i)))
		orb(Vector3(x,.18,8.7),1.39,.79,1.2,TEA)
func bridge()->void:
	for j in range(-8,9):
		var z:=j*.205
		var h:=.062+.295*(1.-pow(j/8.,2.))
		soft(Vector3(0,h,z),2.18,.096,.2,.031,Color("#cd7244").lightened(.05*(j%2)),Vector3(.045*j,0,0))
		for s in [-1,1]:
			soft(Vector3(s*1.03,h+.53,z),.105,.12,.225,.025,LACQUER,Vector3(.045*j,0,0))
			if j%4==0:
				shape("post",Vector3(s*1.03,h+.30,z),Vector3(.14,.74,.14),LACQUER)
				orb(Vector3(s*1.03,h+.72,z),.17,.23,.17,BRASS)
func pond()->void:
	soft(Vector3(0,.008,0),39.,.046,2.91,.02,Color("#48babc"))
	for s in [-1,1]:
		for i in range(-26,27):
			if abs(i)<3:continue
			var x:=i*.47
			var z:float=s*(1.42+.135*sin(i*.88))
			orb(Vector3(x,.044,z),.68,.22+.18*cos(i),.55,SLATE.lightened(.15*sin(i)))
			if i%2==0:
				orb(Vector3(x,.037,z*.70),.42,.022,.34,Color("#64a959"))
				if i%4==0:
					for k in 5:puff(Vector3(x+.09*cos(k*1.257),.11,z*.70+.09*sin(k*1.257)),.15,.16,.13,Color("#ffeff2"))
					puff(Vector3(x,.17,z*.7),.12,.08,.12,BRASS)
	for i in 32:
		var x:=8.*sin(i*4.137)
		if absf(x)>1.24:puff(Vector3(x,.034,cos(i*.9)*.81),.18+.46*absf(sin(i)),.008,.026,Color("#b9f1e7"))
func koi(v:int)->void:
	var col:=Color("#f88a3d") if v%2==0 else PALE
	orb(Vector3.ZERO,.56,.11,.21,col)
	orb(Vector3(.11,.026,0),.15,.09,.195,Color("#ff4f26") if v%2 else PALE)
	puff(Vector3(-.31,.003,.026),.27,.064,.186,col,Vector3(0,.45,0))
	for s in [-1,1]:puff(Vector3(.18,.04,s*.059),.04,.04,.04,INDIGO)
func home(level:int)->void:
	var tim:=MULBERRY
	soft(Vector3(0,.21,0),4.41,.4,2.93,.11,tim)
	for i in range(-8,9):soft(Vector3(i*.257,.441,0),.248,.092,2.99,.028,WOOD)
	soft(Vector3(0,1.22,-.3),3.76,1.57,1.91,.04,PALE)
	for s in [-1,1]:
		for z in [-1.25,.68,1.26]:
			soft(Vector3(s*1.92,1.26,z),.18,1.83,.18,.04,tim)
		soft(Vector3(s*1.03,1.28,.701),1.18,1.24,.088,.034,Color("#ffd598"))
		for i in 5:soft(Vector3(s*(.55+i*.24),1.28,.758),.031,1.24,.039,.01,tim)
		for i in 4:soft(Vector3(s*1.03,.684+.38*i,.76),1.19,.041,.045,.01,tim)
	soft(Vector3(0,1.16,.779),.81,1.47,.1,.032,LACQUER)
	for i in 6:soft(Vector3(-.35+i*.14,1.14,.851),.043,1.29,.047,.01,tim)
	for i in 3:soft(Vector3(0,.34-i*.112,1.57+i*.19),1.69,.105,.48,.047,WOOD)
	roof(Vector3(0,2.12,-.045),1.)
	if level>=2:
		for s in [-1,1]:
			soft(Vector3(s*1.53,.73,1.39),1.24,.09,.08,.02,LACQUER)
			for i in 5:soft(Vector3(s*(1.06+i*.22),.55,1.39),.057,.51,.06,.02,LACQUER)
			orb(Vector3(s*1.8,1.74,1.24),.32,.51,.32,Color("#ff734c"))
			shape("post",Vector3(s*1.8,1.99,1.24),Vector3(.2,.07,.2),INDIGO)
	if level>=3:
		for s in [-1,1]:
			soft(Vector3(s*1.53,.31,1.78),1.02,.52,.52,.07,INDIGO)
			for i in 3:rosette(i,Vector3(s*(1.24+i*.30),.64,1.78),.52,true)
	if level>=4:
		soft(Vector3(0,3.30,-.13),2.24,1.04,1.36,.06,PALE)
		for i in range(-3,4):
			soft(Vector3(i*.342,3.31,.58),.12,.96,.095,.023,tim)
		roof(Vector3(0,3.78,-.13),.71)
	if level>=5:
		soft(Vector3(0,2.37,1.53),1.21,.46,.14,.04,INDIGO)
		for j in [-1,0,1]:flower_mark(Vector3(j*.38,2.39,1.61),.106,BRASS)
		for s in [-1,1]:
			shape("post",Vector3(s*2.19,1.74,1.08),Vector3(.11,3.42,.11),MULBERRY)
			soft(Vector3(s*2.19,2.59,1.15),.53,1.31,.065,.022,LACQUER)
			flower_mark(Vector3(s*2.19,2.77,1.21),.151,PALE)
			orb(Vector3(s*2.19,3.51,1.08),.21,.24,.21,BRASS)
func roof(at:Vector3,f:float)->void:
	for j in range(-10,11):
		var fringe:=pow(absf(j)/10.,3.)
		var center:=at+Vector3(j*.247*f,.26*fringe*f,0)
		for side in [-1,1]:
			var col:=INDIGO.lightened(.058 if j%2==0 else .015)
			soft(center+Vector3(0,.269,side*.80)*f,.28*f,.21*f,1.955*f,.068*f,col,Vector3(side*.384,0,0))
			soft(center+Vector3(0,-.15,side*1.63)*f,.28*f,.121*f,.18*f,.031*f,LACQUER)
	soft(at+Vector3.UP*.73*f,5.08*f,.207*f,.275*f,.06*f,INDIGO)
	for s in [-1,1]:orb(at+Vector3(2.48*s,.79,0)*f,.218*f,.38*f,.218*f,BRASS)
func cluster(v:int)->void:
	var color:=Color(VARIETIES[v])
	for i in 7:
		var p:=Vector3(cos(i*2.4)*.43,.40+.20*sin(i),sin(i*2.4)*.32)
		if i==6:p=Vector3.UP*.65
		rod(p*Vector3(1,0,1),p,.051,TEA)
		for k in 4:
			var a:=i+k*1.57
			puff(Vector3(p.x,.17,p.z)+Vector3(cos(a)*.13,0,sin(a)*.13),.49,.18,.24,TEA.darkened(.12*(i%3)),Vector3(0,-a,.39))
		for j in (2 if v>=3 else 1):
			for k in 6:
				var a:=TAU*k/6.+j*.46
				puff(p+Vector3(cos(a)*(.14-.055*j),.035+j*.061,sin(a)*(.14-.055*j)),.29-j*.068,.12,.18,color.lightened(.055*(k%2)+.18*j),Vector3(0,-a,.44))
		puff(p+Vector3.UP*.108,.149,.125,.149,BRASS)
func planter()->void:
	soft(Vector3(0,.161,0),1.79,.31,1.33,.12,MULBERRY)
	soft(Vector3(0,.29,0),1.87,.11,1.39,.048,WOOD)
	soft(Vector3(0,.35,0),1.68,.051,1.21,.022,Color("#64432f"))
	for i in 7:puff(Vector3(cos(i*2.4)*.64,.41,sin(i*2.4)*.45),.23,.104,.18,TEA)
func lamp()->void:
	soft(Vector3(0,.091,0),.57,.18,.54,.05,SLATE)
	shape("post",Vector3.UP*.46,Vector3(.179,.78,.179),SLATE)
	soft(Vector3.UP*.808,.52,.14,.49,.024,INDIGO)
	soft(Vector3.UP*1.064,.34,.476,.34,.027,Color("#ffc55c"))
	for x in [-1,1]:
		for z in [-1,1]:soft(Vector3(x*.175,1.076,z*.175),.068,.43,.068,.017,MULBERRY)
	soft(Vector3.UP*1.32,.62,.142,.62,.055,INDIGO)
	soft(Vector3.UP*1.435,.36,.15,.36,.045,INDIGO)
	orb(Vector3.UP*1.57,.17,.22,.17,BRASS)
func furniture(v:int)->void:
	match v:
		0:
			soft(Vector3.UP*.18,1.45,.36,.74,.11,WOOD)
			soft(Vector3.UP*.37,1.32,.063,.63,.03,MULBERRY)
			for i in 5:rosette(i%3,Vector3((i-2)*.24,.58,sin(i*3.8)*.16),.63,true)
		1:bench(0)
		2:
			rod(Vector3.ZERO,Vector3.UP*1.5,.118,MULBERRY)
			for i in 2:
				var side:=1.-i*2.
				soft(Vector3(0,1.21-i*.4,0),1.1,.35,.139,.034,WOOD)
				for s in [-1,1]:rod(Vector3(.1*side,1.21-i*.4+s*.095,.08),Vector3(.27*side,1.21-i*.4,.08),.041,PALE)
		3:lamp()
		4:
			for s in [-1,1]:
				rod(Vector3(1.02*s,0,0),Vector3(1.02*s,2.2,0),.118,LACQUER)
				orb(Vector3(s*1.02,2.24,0),.196,.196,.196,BRASS)
			for i in range(-4,5):rosette((i+4)%2,Vector3(i*.252,2.17-.027*i*i,0),.55)
		5:
			for i in 3:
				shape("post",Vector3((i-1)*.26,.45,0),Vector3(.087,.91,.086),INDIGO)
				orb(Vector3((i-1)*.26,1.+.21*(i%2),0),.35,.43,.35,Color("#ff8a46") if i!=1 else Color("#ffcf66"))
