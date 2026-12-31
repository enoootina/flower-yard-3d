extends "res://scripts/procedural_meshes.gd"
## Miniatures for the production district. All rigid details in one vertex-coloured
## mesh per building. The moving parts share resources between matching scenes.
const OAK:=Color("#ce8243")
const MAPLE:=Color("#f6b967")
const BUTTER:=Color("#ffdd96")
const BRASS:=Color("#eda12f")
const SUN:=Color("#ffcd40")
const CARAMEL:=Color("#b96024")
const COPPER:=Color("#c86533")
const IVORY:=Color("#fff0cd")
const INK:=Color("#5b3524")
const ROSE:=Color("#fa5683")
const CORAL:=Color("#ea404f")
const BLUE:=Color("#287672")
const IRIS:=Color("#a665c3")
const MOSS:=Color("#719940")
const MINT:=Color("#97be62")
const ICE:=Color("#eafaff")
const STEEL:=Color("#9fb8bb")
const FACE:=Vector3(PI/2.,0,0)
static var library:Dictionary={}
static var smooth_box:Array=[]
var region:=0
var timber:=OAK
var lacquer:=BLUE
var cream:=IVORY

# Rounded cuboids use a precomputed bevel cage. Adjacent faces share normals
# along edges so the enamel highlight wraps around the entire board.
static func prepare_box()->void:
	if not smooth_box.is_empty():return
	var points:=PackedVector3Array()
	var dirs:=PackedVector3Array()
	var faces:=PackedInt32Array()
	for axis in 3:
		for side in [-1,1]:
			var normal:=Vector3.ZERO
			normal[axis]=side
			var edge:=Vector3.ZERO
			edge[(axis+1)%3]=1.
			var along:=normal.cross(edge)
			var start:=points.size()
			for i in 4:
				for j in 4:
					points.append(normal+edge*(-1. if i<2 else 1.)+along*(-1. if j<2 else 1.))
					dirs.append((normal+edge*(-1. if i==0 else (1. if i==3 else 0.))+along*(-1. if j==0 else (1. if j==3 else 0.))).normalized())
					if j<3 and i<3:
						var k:=start+i*4+j
						faces.append_array(PackedInt32Array([k,k+1,k+4,k+4,k+1,k+5]))
	smooth_box=[points,dirs,faces]

func soft(p:Vector3,size:Vector3,color:Color,radius:=.05,angles:=Vector3.ZERO)->void:
	prepare_box()
	var r:=minf(radius,minf(size.x,minf(size.y,size.z))*.46)
	var half:=size*.5-Vector3.ONE*r
	var turn:=Basis.from_euler(angles)
	var start:=verts.size()
	for i in smooth_box[0].size():
		var n:Vector3=smooth_box[1][i]
		var point:Vector3=smooth_box[0][i]
		verts.append(p+turn*(half*point+n*r))
		normals.append(turn*n)
		colors.append(color.lightened(.045) if point.y>0 else color.darkened(.13))
	for idx in smooth_box[2]:indices.append(start+idx)

# Each pair of radii creates a ring on the profile. No sphere is necessary
# for turned copper, glass jars or their stepped brass fittings.
func turned(p:Vector3,profile:Array,color:Color,angles:=Vector3.ZERO,sides:=16)->void:
	var turn:=Basis.from_euler(angles)
	var start:=verts.size()
	var rings:=profile.size()/2
	for j in rings:
		var low:=maxi(j-1,0)*2
		var high:=mini(j+1,rings-1)*2
		var dr:float=profile[high]-profile[low]
		var dy:float=profile[high+1]-profile[low+1]
		var c:=color.lerp(color.darkened(.17),1.-float(j)/(rings-1))
		for k in sides:
			var a:=k*TAU/sides
			var radial:=Vector3(cos(a),0,sin(a))
			verts.append(p+turn*(radial*float(profile[2*j])+Vector3.UP*float(profile[2*j+1])))
			normals.append(turn*(radial*dy-Vector3.UP*dr).normalized())
			colors.append(c)
			if j>0:
				var previous:=start+(j-1)*sides
				var a0:=previous+k
				var b0:=previous+(k+1)%sides
				indices.append_array(PackedInt32Array([a0,b0,a0+sides,b0,b0+sides,a0+sides]))

func disk(p:Vector3,r:float,h:float,col:Color,angle:=Vector3.ZERO,segments:=14)->void:
	var b:=minf(h*.25,r*.16)
	turned(p,[0.,-h*.5,r-b,-h*.5,r,-h*.5+b,r,h*.5-b,r-b,h*.5,0.,h*.5],col,angle,segments)

func bar(a:Vector3,b:Vector3,width:float,col:Color)->void:
	var delta:=b-a
	var dir:=delta.normalized()
	var axis:=Vector3.UP.cross(dir)
	var rot:=Basis.IDENTITY
	if axis.length_squared()>.00001:rot=Basis(axis.normalized(),Vector3.UP.angle_to(dir))
	shape("post",(a+b)*.5,Vector3(width,delta.length()+.006,width),col,rot.get_euler())

func pipe(points:Array,w:float)->void:
	for i in range(1,points.size()):
		bar(points[i-1],points[i],w,BRASS)
		if i<points.size()-1:shape("round",points[i],Vector3.ONE*(w*1.04),BRASS)

func flare(p:Vector3,r:float,tone:Color)->void:
	for i in 5:
		var a:=TAU*i/5.
		shape("round",p+Vector3(sin(a),cos(a),0)*r*.58,Vector3(.82,1.,.60)*r,tone,Vector3(0,0,-a))
	shape("round",p+Vector3.BACK*r*.22,Vector3(.86,.86,.54)*r,SUN)

func herb(p:Vector3,f:float)->void:
	for i in 3:
		shape("round",p+Vector3(i-1,.8,0)*.10*f,Vector3(.16,.42,.10)*f,MOSS.lightened(.1*i),Vector3(-.25,0,(1.-i)*.88))

func ribbon(p:Vector3,r:float,col:Color)->void:
	for s in [-1,1]:
		shape("round",p+Vector3(s*.53,.08,0)*r,Vector3(1.,.78,.42)*r,col,Vector3(0,0,s*.27))
		shape("box",p+Vector3(s*.40,-.48,-.02)*r,Vector3(.35,.91,.14)*r,col.darkened(.08),Vector3(0,0,s*.56))
	shape("round",p+Vector3(0,.01,.16)*r,Vector3(.51,.56,.37)*r,col.lightened(.17))

func peony(p:Vector3,r:float,col:Color)->void:
	for i in 5:
		var a:=TAU*i/5.
		shape("round",p+Vector3(cos(a),0,sin(a))*.53*r,Vector3(1.,1.4,1.15)*r,col.lightened(.04*(i%3)),Vector3(.36,-a,0))
	shape("round",p+Vector3.UP*.38*r,Vector3(1.35,1.29,1.35)*r,col.lightened(.32))

func honeycomb(p:Vector3,r:float)->void:
	disk(p,r,.095,BRASS,FACE,6)
	disk(p+Vector3.BACK*.045,r*.93,.07,SUN,FACE,6)
	disk(p+Vector3.BACK*.078,r*.72,.012,Color("#d97813"),FACE,6)

func jar(p:Vector3,tone:Color,lid:bool)->void:
	turned(p,[.0,.0,.10,.0,.128,.03,.13,.18,.104,.225,.104,.242,.11,.25,.0,.25],tone,Vector3.ZERO,12)
	shape("round",p+Vector3(-.058,.132,.112),Vector3(.03,.113,.017),tone.lightened(.6))
	disk(p+Vector3.UP*.235,.119,.032,BUTTER)
	if lid:
		disk(p+Vector3.UP*.27,.128,.055,IVORY)
		for i in 6:
			var a:=TAU*i/6
			shape("round",p+Vector3(cos(a)*.11,.256,sin(a)*.11),Vector3(.078,.08,.063),CORAL if tone==CORAL and i%2 else IVORY)
		disk(p+Vector3.UP*.285,.115,.04,tone.lightened(.2))
		if tone!=Color("#f29a12"):
			for s in [-1,1]:
				shape("box",p+Vector3(.048*s,.307,0),Vector3(.037,.008,.174),cream)
				shape("box",p+Vector3(0,.307,.048*s),Vector3(.174,.008,.037),cream)

func bee(p:Vector3,f:float)->void:
	shape("round",p,Vector3(.23,.18,.19)*f,SUN)
	for s in [-1,1]:
		shape("round",p+Vector3(.043*s,0,0)*f,Vector3(.04,.18,.182)*f,INK)
		shape("round",p+Vector3(.025,.088,s*.065)*f,Vector3(.10,.15,.062)*f,IVORY,Vector3(s*.78,0,-.52))
		shape("round",p+Vector3(-.115,.019,.058*s)*f,Vector3(.032,.045,.032)*f,INK)
	shape("round",p+Vector3.LEFT*.086*f,Vector3(.144,.151,.152)*f,BRASS)

func kettle()->void:
	var center:=Vector3(-.15,0,-.025)
	var metal:Color=[COPPER,Color("#469e9d"),Color("#c26342")][region]
	var syrup:Color=[Color("#f29a12"),Color("#f5b940"),Color("#d87832")][region]
	for x in [-.76,.10,.82]:
		soft(Vector3(x,.105,0),Vector3(.23,.21,.65),OAK)
	soft(Vector3(0,.24,0),Vector3(2.04,.18,1.04),timber,.085)
	soft(Vector3(0,.33,0),Vector3(2.06,.105,1.075),MAPLE)
	turned(center,[0.,.34,.40,.34,.45,.45,.47,.96,.45,1.17,.36,1.31,.0,1.31],metal)
	for y in [.47,.95,1.27]:
		var radius:=.432 if y>1.2 else .487
		disk(center+Vector3.UP*y,radius,.089,BRASS if y!=.95 else metal.lightened(.22))
		if y!=.95:
			for i in 6:
				var a:=i*PI/6.
				shape("round",center+Vector3(cos(a)*radius,y,sin(a)*radius),Vector3.ONE*.064,BUTTER)
	turned(center,[.415,1.30,.38,1.43,.30,1.53,.19,1.61,.0,1.64],SUN)
	disk(center+Vector3.UP*1.62,.142,.08,BRASS)
	bee(center+Vector3.UP*1.782,1.48)
	for i in 5:
		var az:=.14+i*.702
		var m:=center+Vector3(.373*cos(az),1.442,.373*sin(az))
		disk(m,.119,.034,Color("#ffc842"),Vector3(0,-az,-.904),6)
	var gauge:=center+Vector3(.05,1.103,.464)
	disk(gauge,.147,.10,BRASS,FACE)
	disk(gauge+Vector3.BACK*.055,.117,.018,IVORY,FACE)
	shape("box",gauge+Vector3(.036,.024,.072),Vector3(.118,.019,.021),CORAL,Vector3(0,0,.60))
	for i in 3:honeycomb(center+Vector3(.115+.118*i,.703+.09*(i%2),.405-.036*i),.078)
	soft(Vector3(-.824,.892,.177),Vector3(.176,1.036,.138),CARAMEL)
	for i in 3:honeycomb(Vector3(-.867+.146*(i%2),.617+.371*i,.243),.261)
	var knob:=center+Vector3(-.17,.69,.46)
	disk(knob,.146,.075,INK,FACE)
	for i in 3:shape("box",knob+Vector3.BACK*.046,Vector3(.24,.04,.055),BRASS,Vector3(0,0,i*PI/3.))
	pipe([Vector3(.20,1.17,.04),Vector3(.35,1.17,.05),Vector3(.46,1.33,.16),Vector3(.59,1.36,.27),Vector3(.70,1.32,.32),Vector3(.745,1.23,.33),Vector3(.745,1.15,.33)],.108)
	disk(Vector3(.745,1.16,.33),.086,.072,BRASS)
	disk(Vector3(.745,.44,.33),.225,.133,OAK)
	disk(Vector3(.745,.52,.33),.196,.036,BUTTER)
	jar(Vector3(.745,.54,.33),syrup,false)
	for i in 2:jar(Vector3(.53+.292*i,.39,-.23+.065*i),syrup,true)

func hive()->void:
	for x in [-.72,.72]:
		soft(Vector3(x,.11,0),Vector3(.2,.22,.66),timber)
	soft(Vector3(0,.24,0),Vector3(1.99,.19,.93),MAPLE,.085)
	for i in 2:
		var pos:=Vector3(-.423+i*.84,.32,.073-i*.15)
		var count:=3 if i==0 else 2
		var roof:Color=[MOSS,BLUE,Color("#bc4e4c")][region]
		for j in count:
			var row:=pos+Vector3.UP*(.15+.30*j)
			soft(row,Vector3(.736,.298,.69),[BRASS,SUN,cream][j],.048)
			soft(row+Vector3(0,-.035,.379),Vector3(.237,.06,.142),OAK)
			disk(row+Vector3(0,.039,.347),.060,.027,INK,FACE,10)
		var top:=pos+Vector3.UP*.30*count
		soft(top+Vector3.UP*.077,Vector3(.57,.154,.66),cream)
		for s in [-1,1]:
			var a:=Vector3(0,0,-.5*s)
			soft(top+Vector3(.203*s,.146,0),Vector3(.533,.143,.88),roof,.065,a)
			if region==2:soft(top+Vector3(.20*s,.226,0),Vector3(.59,.095,.899),ICE,.042,a)
		shape("round",top+Vector3.UP*.326,Vector3(.17,.18,.19),SUN)
		for s in [-1,1]:
			var fl:=pos+Vector3(.31*s,.085,.36)
			herb(fl,.58)
			flare(fl+Vector3(.014,.02,.082),.102,IVORY if region!=1 else ROSE)

func thermos(p:Vector3,col:Color)->void:
	turned(p,[.13,0.,.17,.12,.19,.32,.16,.35,0.,.35],STEEL)
	disk(p+Vector3.UP*.341,.204,.043,cream)
	for i in 3:
		var stem:=p+Vector3((i-1)*.142,.57+.14*(i%2),.113*sin(i*2.7))
		bar(p+Vector3.UP*.29,stem,.026,MOSS)
		herb(stem+Vector3.DOWN*.18,.72)
		if region==1:shape("round",stem,Vector3(.228,.289,.219),BRASS if col==ROSE else OAK,Vector3(0,0,-.39))
		elif region==2 and col==ROSE:
			herb(stem,.79)
			shape("round",stem+Vector3.BACK*.07,Vector3.ONE*.11,CORAL)
		else:peony(stem,.142 if col==ROSE else .119,col)

func mill()->void:
	var sage:Color=[Color("#92b663"),Color("#44aaa7"),Color("#517878")][region]
	soft(Vector3(0,.505,0),Vector3(1.72,.84,.822),sage,.105)
	for s in [-1,1]:
		soft(Vector3(.789*s,.469,.404),Vector3(.145,.912,.125),sage.lightened(.18))
	soft(Vector3(0,.91,0),Vector3(1.912,.154,.98),BUTTER,.071)
	soft(Vector3(0,.157,.396),Vector3(1.54,.085,.082),sage.lightened(.19))
	# Stained cabinet panels, brass pulls and a striped, oiled worktop.
	for s in [-1,1]:
		var at:=Vector3(.353*s,.509,.422)
		soft(at,Vector3(.676,.57,.047),INK,.023)
		soft(at+Vector3.BACK*.019,Vector3(.636,.536,.053),OAK,.021)
		soft(at+Vector3.BACK*.042,Vector3(.519,.419,.038),sage.darkened(.096),.018)
		for j in 2:
			var pin:=at+Vector3(.181*s,.102*j-.051,.09)
			shape("petal",pin,Vector3(.096,.093,.083),BRASS)
		bar(at+Vector3(.181*s,.051,.098),at+Vector3(.181*s,-.051,.098),.039,MAPLE)
		shape("box",Vector3(.79*s,.805,.481),Vector3(.153,.061,.037),BRASS)
	for j in 9:
		shape("box",Vector3((j-4)*.201,.988,.122),Vector3(.197,.013,.645),MAPLE.lerp(BUTTER,.20+.156*(j%3)))
	ribbon(Vector3(0,.514,.513),.315,ROSE)
	soft(Vector3(0,1.262,-.416),Vector3(1.792,.617,.131),sage)
	soft(Vector3(0,1.34,-.359),Vector3(1.892,.12,.391),sage.lightened(.28))
	soft(Vector3(0,1.332,-.154),Vector3(1.861,.072,.054),OAK,.022)
	disk(Vector3(0,1.492,-.315),.151,.066,OAK,FACE)
	Nursery.daisy(self,Vector3(0,1.488,-.242),.13,IVORY)
	for s in [-1,1]:thermos(Vector3(.43*s,1.399,-.325),ROSE if s==-1 else IRIS)
	for j in 2:
		disk(Vector3(.629,1.021+j*.218,.128),.121,.063,MAPLE)
		var pivot:=Vector3(.34+.121*j,1.017,.322)
		disk(pivot,.084,.025,BRASS)
		disk(pivot+Vector3.UP*.014,.053,.025,BUTTER)
		bar(pivot,pivot+Vector3((1.-2.*j)*.176,.0,-.319),.032,STEEL)
	disk(Vector3(.629,1.124,.128),.103,.19,ROSE)

func wrap_bouquet()->void:
	turned(Vector3(.12,.0,.032),[.068,-.236,.066,-.15,.181,.22,.232,.36,.0,.36],BUTTER,Vector3(.1,0,1.39),12)
	for i in 3:
		var pos:=Vector3(-.308,.091*(i%2),.03+(1.-i)*.162)
		if region==1:shape("round",pos,Vector3(.252,.19,.19),SUN)
		else:peony(pos,.126,ROSE if region==0 else CORAL)
	ribbon(Vector3(.14,.152,.135),.124,ROSE)

func jam()->void:
	var enamel:Color=[Color("#d94146"),Color("#e57633"),Color("#a62d54")][region]
	var syrup:Color=[Color("#af1e40"),Color("#ffa924"),Color("#b02856")][region]
	for x in [-.60,.60]:
		soft(Vector3(x,.104,0),Vector3(.191,.20,.618),BRASS)
	soft(Vector3(0,.433,0),Vector3(1.59,.66,.80),enamel,.117)
	soft(Vector3(0,.178,0),Vector3(1.61,.108,.82),BUTTER)
	soft(Vector3(0,.776,0),Vector3(1.72,.142,.91),cream,.07)
	for i in 2:
		var col:=BUTTER if not i else INK
		var r:=.234-i*.059
		disk(Vector3(0,.373,.395+.021*i),r,.068,col,FACE)
		soft(Vector3(0,.319,.399+.024*i),Vector3(2*r,.171,.071),col)
	for x in [-.113,0.,.113]:
		shape("round",Vector3(x,.341,.456),Vector3(.087,.245-absf(x)*.53,.042),SUN if x==0. else CORAL)
	for s in [-1,1]:
		disk(Vector3(s*.416,.529,.412),.075,.088,BRASS,FACE)
	# Twin ceramic dials and copper seams on the preserving stove.
	for s in [-1,1]:
		var dial:=Vector3(s*.416,.529,.462)
		disk(dial,.058,.018,IVORY,FACE,10)
		shape("box",dial+Vector3.BACK*.015,Vector3(.017,.086,.016),INK,Vector3(0,0,.49*s))
		soft(Vector3(.664*s,.465,.397),Vector3(.068,.492,.048),COPPER,.021)
		for j in 2:
			shape("petal",Vector3(.664*s,.277+j*.369,.426),Vector3(.054,.054,.041),BRASS)
		for j in 3:
			soft(Vector3(s*.437,.307+j*.045,.409),Vector3(.189,.026,.023),INK,.011)
	soft(Vector3(0,.713,.411),Vector3(1.539,.048,.045),BRASS,.017)
	disk(Vector3.UP*.873,.404,.085,INK)
	disk(Vector3.UP*.925,.27,.078,BRASS)
	turned(Vector3.ZERO,[.23,.936,.35,.955,.416,1.022,.443,1.284,.455,1.318,.403,1.325,.395,1.221],COPPER)
	for s in [-1,1]:
		pipe([Vector3(s*.414,1.224,0),Vector3(s*.541,1.29,0),Vector3(s*.60,1.224,0),Vector3(s*.53,1.145,0),Vector3(s*.429,1.13,0)],.05)
	disk(Vector3.UP*1.295,.464,.067,BRASS)
	disk(Vector3.UP*1.319,.399,.041,syrup)
	for i in 8:
		var a:=i*TAU/8.
		shape("round",Vector3(.31*sin(a),1.335,.31*cos(a)),Vector3(.118,.095,.135),syrup.lightened(.13+.09*(i%2)))
	jar(Vector3(.63,.846,.24),syrup,true)
	jar(Vector3(.69,.846,-.14),syrup,true)
	var basket:=Vector3(-.649,.849,.076)
	turned(basket,[.104,0.,.157,.19,.175,.21,.17,.24,0.,.24],MAPLE)
	for y in [.071,.203]:
		disk(basket+Vector3.UP*y,.122+y*.31,.028,COPPER,Vector3.ZERO,10)
	for j in 5:
		shape("petal",basket+Vector3(.059*(j-2),.295,.067),Vector3(.128,.061,.221),MOSS.lightened(.038*j),Vector3(.417,.483*(j-2),0))
	for i in 7:
		shape("round",basket+Vector3(.095*sin(i),.25+.085*(i%2),.098*cos(i)),Vector3.ONE*.142,enamel.lightened(0.08*(i%3)))

func perfume()->void:
	var skin:Color=[Color("#c881bc"),Color("#488f9f"),Color("#7374ae")][region]
	var silk:Color=[Color("#f5b5d5"),Color("#7bdddc"),Color("#b092e3")][region]
	var scent:Color=[Color("#ce6eca"),Color("#dba03d"),Color("#9664da")][region]
	soft(Vector3(.03,.468,0),Vector3(1.998,.74,.951),skin,.16)
	soft(Vector3(.03,.14,0),Vector3(2.02,.101,.967),BRASS,.073)
	for x in [-.82,.88]:soft(Vector3(x,.434,.47),Vector3(.114,.68,.068),silk)
	soft(Vector3(.03,.857,0),Vector3(2.143,.15,1.054),silk,.115)
	soft(Vector3(0,.468,.487),Vector3(.83,.477,.132),BRASS,.076)
	soft(Vector3(0,.468,.542),Vector3(.735,.386,.092),skin.darkened(.115))
	flare(Vector3(0,.477,.60),.145,cream)
	var pos:=Vector3(-.517,.925,-.024)
	disk(pos+Vector3.UP*.068,.398,.136,BRASS)
	disk(pos+Vector3.UP*.134,.325,.075,CARAMEL)
	shape("round",pos+Vector3.UP*.202,Vector3(.271,.252,.281),SUN)
	for x in [-.31,.31]:
		bar(pos+Vector3(x,0,0),pos+Vector3(x*.66,.404,0),.074,BRASS)
	disk(pos+Vector3.UP*.324,.335,.072,BRASS)
	turned(pos,[.02,.34,.243,.38,.354,.517,.388,.68,.382,.757,.334,.767,.0,.767],scent)
	disk(pos+Vector3.UP*.766,.376,.032,scent.lightened(.21))
	for i in 4:
		var a:=i*PI*.5
		shape("round",pos+Vector3(.22*cos(a),.795,.22*sin(a)),Vector3(.14,.049,.119),ROSE.lightened(.3))
	disk(pos+Vector3.UP*1.073,.176,.107,BRASS)
	disk(pos+Vector3.UP*1.17,.085,.112,BRASS)
	pipe([Vector3(-.517,2.095,-.024),Vector3(-.517,2.235,-.024),Vector3(-.431,2.28,-.030),Vector3(-.27,2.265,-.04),Vector3(.081,2.061,-.04),Vector3(.259,2.025,-.04),Vector3(.298,1.965,-.04),Vector3(.298,1.781,-.04)],.071)
	disk(Vector3(.298,1.78,-.04),.115,.103,BRASS)
	pos=Vector3(.298,.937,-.04)
	disk(pos+Vector3.UP*.07,.246,.14,BRASS)
	disk(pos+Vector3.UP*.26,.194,.24,scent)
	disk(pos+Vector3.UP*.38,.189,.026,scent.lightened(.24))
	for i in 2:
		var p:=Vector3(.738+.119*i,.93,-.149+.39*i)
		shape("round",p+Vector3.UP*.164,Vector3(.27,.307,.261),scent.darkened(.14*i))
		disk(p+Vector3.UP*.327,.093,.069,BRASS)
		disk(p+Vector3.UP*.402,.059,.085,SUN)
		shape("round",p+Vector3(.085,.438,0),Vector3(.159,.066,.088),BRASS)
		shape("round",p+Vector3(.168,.438,0),Vector3(.094,.106,.101),SUN)
	herb(Vector3(-.113,1.,.294),.717)
	flare(Vector3(-.102,1.075,.388),.129,ROSE)
	shape("round",Vector3(-.685,1.766,.316),Vector3(.083,.185,.049),Color("#ffe6ff"),Vector3(-.54,-.38,-.51))
	shape("round",Vector3(-.585,1.866,.271),Vector3.ONE*.065,IVORY)
	shape("round",Vector3(.413,1.357,.134),Vector3(.043,.211,.041),Color("#ffeaff"))
	turned(Vector3(.298,1.372,-.04),[.198,.0,.227,.006,.223,.022,.198,.022],Color("#edd3f9"))

func glass()->void:
	turned(Vector3(-.517,.925,-.024),[.222,.326,.298,.387,.389,.516,.421,.661,.412,.785,.374,.875,.289,.968,.114,1.073],Color("#ffddfb"))
	turned(Vector3(.298,.925,-.04),[.209,.151,.222,.541,.204,.656,.077,.805],Color("#ffeaff"))

func coffee()->void:
	var espresso:Color=[BLUE,Color("#cf7449"),Color("#873357")][region]
	soft(Vector3(0,.378,0),Vector3(.921,.689,.72),timber,.078)
	soft(Vector3(0,.714,0),Vector3(1.028,.105,.799),MAPLE)
	soft(Vector3(0,.413,.382),Vector3(.715,.405,.074),espresso)
	soft(Vector3(0,1.059,-.15),Vector3(.778,.566,.365),espresso,.088)
	soft(Vector3(0,1.382,-.041),Vector3(.861,.23,.602),espresso.lightened(.154),.091)
	disk(Vector3(0,1.227,.129),.114,.105,BRASS)
	disk(Vector3(0,1.382,.263),.08,.031,cream,FACE)
	disk(Vector3(0,1.382,.29),.032,.039,CORAL,FACE)
	for s in [-1,1]:disk(Vector3(s*.254,1.387,.26),.049,.029,SUN,FACE)
	disk(Vector3(0,.793,.129),.224,.043,cream)
	turned(Vector3(0,.814,.129),[.091,.0,.128,.018,.148,.194,.124,.201,.0,.201],IVORY)
	disk(Vector3(0,1.019,.129),.124,.016,INK)
	shape("round",Vector3(.147,.943,.129),Vector3(.10,.095,.044),IVORY)
	for s in [-1,1]:
		shape("round",Vector3(.082*s,.41,.437),Vector3(.126,.229,.08),BUTTER,Vector3(0,0,-.7))
	for i in 3:
		disk(Vector3(.25,1.522+.054*i,-.023),.104,.064,cream)

func crate(p:Vector3,w:float)->void:
	shape("box",p+Vector3.UP*w*.335,Vector3(.94,.65,.83)*w,INK)
	for j in 3:
		shape("box",p+Vector3.UP*w*(.15+.202*j),Vector3(1.,.185,.879)*w,OAK.lightened(.057*j))
	for s in [-1,1]:
		shape("box",p+Vector3(s*.422,.34,.45)*w,Vector3(.101,.696,.066)*w,MAPLE)
	for side in [-1,1]:
		shape("box",p+Vector3(0,.655,.414*side)*w,Vector3(1.01,.108,.071)*w,MAPLE)
		shape("box",p+Vector3(.466*side,.655,0)*w,Vector3(.071,.108,.911)*w,MAPLE)
	shape("box",p+Vector3.UP*.65*w,Vector3(.916,.018,.81)*w,INK)
	if w>.7:
		for s in [-1,1]:
			for j in 3:
				shape("petal",p+Vector3(s*.422,.15+.202*j,.487)*w,Vector3(.04,.04,.021)*w,BRASS)
			shape("box",p+Vector3(s*.233,.635,.454)*w,Vector3(.039,.054,.03)*w,BRASS)
		shape("box",p+Vector3(0,.541,.448)*w,Vector3(.239,.054,.023)*w,INK)

const Nursery=preload("res://scripts/nursery26.gd")

func barn()->void:
	Nursery.barn(self)
	Nursery.greenhouse(self)

func doors(s:float)->void:
	# Both faces are seen as the hinged leaves swing past 90 degrees.
	var paint:=lacquer.darkened(.22)
	var brace:=Color("#ce935a") if region!=2 else Color("#bd9064")
	for i in 5:
		soft(Vector3(-s*(.071+.139*i),0,0),Vector3(.138,1.51,.086),paint.lightened(.038*((i*7)%3)),.012)
	for j in [-1,1]:
		soft(Vector3(-s*.352,j*.698,0),Vector3(.725,.118,.181),paint.lightened(.085),.02)
		soft(Vector3(-s*(.352+j*.289),0,0),Vector3(.102,1.39,.182),paint.lightened(.064),.016)
		shape("post",Vector3(-s*.016,j*.49,.0),Vector3(.064,.168,.064),BRASS)
		for face in [-1,1]:
			var tint:=brace.darkened(.093 if j<0 else 0.)
			var offset:float=face*(.066+.011*j)
			shape("box",Vector3(-s*.352,0,offset),Vector3(.069,1.36,.021),tint,Vector3(0,0,j*.366))
			for x in [.067,.643]:
				shape("petal",Vector3(-s*x,j*.698,.096*face),Vector3(.051,.051,.028),BRASS)
			shape("box",Vector3(-s*.075,j*.49,.092*face),Vector3(.134,.063,.021),BRASS)
			shape("petal",Vector3(-s*.111,j*.49,.103*face),Vector3(.023,.023,.013),INK)
	for face in [-1,1]:
		shape("petal",Vector3(-s*.352,0,.088*face),Vector3(.039,.039,.023),BRASS)
		shape("box",Vector3(-s*.647,0,.096*face),Vector3(.056,.123,.022),BRASS)
		shape("petal",Vector3(-s*.647,.016,.121*face),Vector3(.068,.068,.064),MAPLE)

func roof()->void:
	Nursery.roof(self,Vector3(0,2.994,-.056),3.207,2.09,.564,Nursery.SLATE,true)
	Nursery.chimney(self)

func extension(tier:int)->void:
	# Hand cart, covered shipping annex, staged stock, roof clock and cupola.
	if tier>=1:
		var p:=Vector3(-1.805,.046,.362)
		for s in [-1,1]:
			disk(p+Vector3(.281*s,.156,0),.145,.086,INK,Vector3(0,0,PI/2))
			disk(p+Vector3(.291*s,.156,0),.068,.095,BRASS,Vector3(0,0,PI/2))
			bar(p+Vector3(.214*s,.163,-.305),p+Vector3(.214*s,.86,-.46),.065,BRASS)
		soft(p+Vector3.UP*.237,Vector3(.59,.104,.72),MAPLE)
		bar(p+Vector3(.214,.86,-.46),p+Vector3(-.214,.86,-.46),.068,BRASS)
		crate(p+Vector3.UP*.287,.496)
		if tier>=3:crate(p+Vector3.UP*.617,.366)
	if tier>=2:
		for z in [-.623,.876]:
			soft(Vector3(-2.187,.741,z),Vector3(.11,1.472,.121),MAPLE)
		for i in 3:
			soft(Vector3(-1.512-i*.307,1.857-i*.151,.105),Vector3(.421,.171,1.85),ICE if region==2 else lacquer.lightened(.04*(i%2)),.059,Vector3(0,0,.461))
		if tier>=3:
			crate(Vector3(-1.787,.082,-.39),.483)
			# Raised dispatch sign and striped canvas above the shipping bay.
			soft(Vector3(-1.816,1.474,.937),Vector3(.881,.22,.141),lacquer)
			for i in 5:
				var p:=Vector3(-2.164+i*.179,1.436,1.026)
				shape("box",p,Vector3(.183,.088,.348),IVORY if i%2 else lacquer,Vector3(.382,0,0))
				shape("petal",p+Vector3(0,-.081,.146),Vector3(.189,.169,.091),IVORY if i%2 else lacquer)
			soft(Vector3(-1.79,1.862,-.142),Vector3(.848,.452,.41),OAK)
			soft(Vector3(-1.79,2.104,-.142),Vector3(.963,.107,.52),cream)
			for i in 4:shape("box",Vector3(-2.055+i*.18,1.937,.077),Vector3(.133,.207,.055),BLUE)
	if tier>=4:
		soft(Vector3(0,2.969,-.329),Vector3(.754,.601,.754),cream)
		soft(Vector3(0,3.319,-.329),Vector3(.968,.16,.96),lacquer)
		shape("round",Vector3(0,3.38,-.329),Vector3(.788,.52,.788),lacquer)
		disk(Vector3(0,3.064,.07),.19,.053,BRASS,FACE)
		disk(Vector3(0,3.064,.107),.154,.019,IVORY,FACE)
		shape("box",Vector3(0,3.119,.123),Vector3(.021,.116,.01),INK)
		shape("box",Vector3(.048,3.064,.123),Vector3(.114,.021,.01),INK)
	if tier>=5:
		# A pair of glazed dormers and brass roof ridges flank the clock.
		for s in [-1,1]:
			var loft:=Vector3(.938*s,2.574,.086)
			soft(loft,Vector3(.721,.774,.922),timber)
			soft(loft+Vector3(0,.113,.461),Vector3(.586,.396,.075),lacquer.darkened(.29))
			for j in 3:shape("box",loft+Vector3((j-1)*.183,.113,.499),Vector3(.037,.391,.059),cream)
			soft(loft+Vector3(0,-.109,.534),Vector3(.673,.073,.15),BRASS)
			for d in [-1,1]:
				var tilt:=Vector3(0,0,-.457*d)
				soft(loft+Vector3(.196*d,.437,.048),Vector3(.569,.123,1.089),ICE if region==2 else lacquer,.056,tilt)
				soft(loft+Vector3(.196*d,.432,.589),Vector3(.574,.075,.069),cream,.034,tilt)
			disk(loft+Vector3.UP*.559,.072,.237,BRASS)
			shape("round",loft+Vector3.UP*.693,Vector3(.166,.174,.165),SUN)
		bar(Vector3(0,3.56,-.329),Vector3(0,4.145,-.329),.045,BRASS)
		soft(Vector3(.297,3.938,-.329),Vector3(.60,.299,.044),ROSE,.022)
		flare(Vector3(.292,3.946,-.288),.126,IVORY)

func harvest_sample(sku:int)->void:
	# A compact sample rather than a full sheaf for each of the small bins.
	if region==1:
		var fruit:Color=[Color("#ffac39"),Color("#985636"),Color("#ee9844")][sku]
		shape("round",Vector3.ZERO,Vector3(.273,.311,.278),fruit,Vector3(.074,0,.217))
		herb(Vector3.UP*.123,.488)
	elif region==2 and sku==0:
		turned(Vector3(0,-.096,0),[0.,0.,.15,.02,.094,.11,.129,.116,.067,.219,.093,.234,.0,.377],BLUE,Vector3.ZERO,7)
		turned(Vector3(0,-.096,0),[.069,.26,.0,.392],ICE,Vector3.ZERO,7)
	elif region==2 and sku==1:
		herb(Vector3.DOWN*.06,.623)
		for j in 3:shape("round",Vector3(.071*(j-1),.061*(j%2),.062),Vector3.ONE*.122,CORAL)
	elif region==0:
		# Tilt the layered corollas towards the door. Their origin sits
		# just inside the crate rim, leaving room for the lifted lip.
		var frame:=Basis(Vector3.RIGHT,.54)
		for j in 5:
			var angle:=j*TAU/5.+.14
			Flora26.leaf(self,Vector3.DOWN*.036,angle,.181,.054,.072,Color("#4b9233").lightened(.067*(j%3)))
		Flora26.blossom(self,sku,Vector3.UP*.014,.527 if sku==0 else .58,frame,.144,true)
	else:
		peony(Vector3.ZERO,.152,ICE)

func drawers()->void:
	# Two lateral trays flank a single working belt; the centre stays clear
	# for the moving item, inputs on the left and finished stock on the right.
	for s in [-1,1]:
		var x:float=.77*s
		soft(Vector3(x,.253,0),Vector3(.442,.483,.395),timber,.061)
		soft(Vector3(x,.432,0),Vector3(.619,.094,.515),MAPLE,.036)
		for edge in [-1,1]:
			soft(Vector3(x+edge*.291,.485,0),Vector3(.046,.125,.51),BRASS if s==1 else BUTTER,.019)
		soft(Vector3(x,.499,.239),Vector3(.575,.109,.053),BRASS if s==1 else OAK,.02)

func region_trim(id:String)->void:
	var spot:Vector3={"mill":Vector3(-.69,.75,.49),"jam":Vector3(.61,.65,.412),"kettle":Vector3(-.75,.52,.33),"perfume":Vector3(.67,.709,.49),"barn":Vector3(-1.,1.88,.874),"coffee":Vector3(-.276,1.015,.057),"hive":Vector3(.34,1.12,.315)}[id]
	if region==1:
		herb(spot,.9)
		flare(spot+Vector3.BACK*.077,.138,Color("#fe7b54"))
	elif region==2:
		herb(spot,.82)
		for j in 3:shape("round",spot+Vector3(.077*(j-1),.072*(j%2),.081),Vector3.ONE*.097,CORAL)
		for s in [-1,1]:
			if id in ["jam","mill","kettle","perfume"]:
				var y:=.988 if id=="mill" else (.942 if id=="perfume" else (.852 if id=="jam" else .401))
				for i in 3:shape("round",Vector3((.60+i*.082)*s,y,-.365),Vector3(.245,.12+.03*i,.24),ICE)

func bake(id:String,biome:int,stage:=0)->Mesh:
	var key:="%s-%d-%d"%[id,biome,stage]
	if library.has(key):return library[key]
	region=biome
	timber=[OAK,Color("#b77542"),Color("#98543c")][region]
	lacquer=[BLUE,Color("#259da4"),Color("#2a6070")][region]
	cream=[IVORY,BUTTER,ICE][region]
	match id:
		"barn":barn()
		"sample":harvest_sample(stage)
		"roof":roof()
		"extension":extension(stage)
		"left":doors(-1.)
		"right":doors(1.)
		"kettle":kettle()
		"hive":hive()
		"bee":bee(Vector3.ZERO,1.)
		"mill":mill()
		"wrap":wrap_bouquet()
		"jam":jam()
		"perfume":perfume()
		"coffee":coffee()
		"glass":glass()
		"drawers":drawers()
		"wand":
			bar(Vector3(.0,-.078,0),Vector3(.285,.489,.119),.061,OAK)
			shape("round",Vector3(.04,0,.03),Vector3(.167,.248,.094),MAPLE,Vector3(.192,0,-.482))
			shape("round",Vector3(.292,.50,.124),Vector3.ONE*.083,MAPLE)
		"steam":
			for i in 3:shape("round",Vector3(.057*sin(i*3.),.081*i,-.039*i),Vector3(.146,.137,.135),IVORY)
		"drop":
			var tone:Color=SUN if stage==0 else (Color("#eeac32") if region==1 else IRIS)
			shape("round",Vector3.ZERO,Vector3(.093,.125,.094),tone)
			shape("round",Vector3(.0,.051,.0),Vector3(.061,.108,.059),tone)
			shape("round",Vector3(-.016,.005,.041),Vector3(.019,.046,.014),IVORY)
	if id in ["mill","jam","kettle","perfume","coffee","hive","barn"]:region_trim(id)
	var mesh:=finish()
	if id=="roof":Nursery.glaze(mesh)
	library[key]=mesh
	return mesh
