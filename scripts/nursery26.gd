extends RefCounted
## Cut-flower nursery. All ornamental geometry is stamped into the same
## indexed vertex arrays as its parent, with no scene nodes per ornament.
const STONE:=Color("#daa88b")
const WOOD:=Color("#a45731")
const OAK:=Color("#d88a46")
const DARK:=Color("#613521")
const RIM:=Color("#d27b44")
const BRASS:=Color("#efae46")
const CREAM:=Color("#ffe9bd")
const SAGE:=Color("#517466")
const SLATE:=Color("#146269")
const TO_FACE:=Vector3(PI/2.,0,0)

# Surface from eave to crest, shared vertices across each shingle. Its
# half-round water channel and the rolled lip have independent normals.
# The barn has a closer camera than the town roofs. Model the rounded
# nose, barrel and return as a continuous strip, with a darker underlap.
static func glazed_course(a,frame:Transform3D,length:float,width:float,tone:Color)->void:
	var start:int=a.verts.size()
	var crown:=minf(width*.208,length*.15)
	var base:=frame.basis
	for i in 6:
		var u:float=[0.,.162,.778,.958,1.008,1.014][i]
		var y:float=[-.32,-.11,.398,.535,.382,-.671][i]
		var nx:float=[-.14,-.132,-.09,.064,.779,3.8][i]
		var shade:float=[.37,.14,.012,.0,.135,.62][i]
		for j in 8:
			var v:float=[-.5,-.457,-.309,-.123,.067,.298,.458,.5][j]
			var rise:float=[-.373,.119,.436,.559,.533,.392,.11,-.373][j]
			var nz:float=[-3.85,-.71,-.263,-.05,.069,.271,.672,3.45][j]
			var point:=Vector3(length*u,crown*(y+rise),width*v)
			var col:=tone.lerp(Color("#081b23"),shade)
			if j==0 or j==7:col=col.darkened(.48)
			elif j==2 or j==4:col=col.lightened(.041)
			a.verts.append(frame*point)
			a.normals.append((base*Vector3(nx,1.,nz)).normalized())
			a.colors.append(col)
			if i and j:
				var p:=start+8*i+j
				a.indices.append_array(PackedInt32Array([p-9,p-1,p,p-9,p,p-8]))

static func tile(a,frame:Transform3D,length:float,width:float,tone:Color)->void:
	var start:int=a.verts.size()
	var radius:=minf(width*.23,length*.24)
	var base:=frame.basis
	for i in 5:
		var u:float=[0.,.26,.91,1.,1.][i]
		var y:float=[.01,.22,.54,.39,-.63][i]
		var turn:float=[-.10,-.1,.07,.63,1.42][i]
		for j in 7:
			var v:float=[-.5,-.445,-.23,.09,.295,.46,.5][j]
			var rise:float=[-.28,.06,.36,.25,.49,.30,-.24][j]
			var roll:float=[-.94,-.41,.03,.02,.0,.53,.98][j]
			var normal:Vector3=(base*Vector3(turn,1.,roll)).normalized()
			var point:=Vector3(length*u,(y+rise)*radius,width*v)
			var col:=tone.lerp(Color("#192235"),[.34,.08,0.,.08,.40][i])
			if j==0 or j==6:col=col.darkened(.17)
			elif j==4:col=col.lightened(.064)
			a.verts.append(frame*point)
			a.normals.append(normal)
			a.colors.append(col)
			if i and j:
				var p:=start+7*i+j
				a.indices.append_array(PackedInt32Array([p-8,p-1,p,p-8,p,p-7]))

static func front_joinery(a,centre:Vector3,frame:Basis,span:float,tilt:Vector3)->void:
	var wood:=Color("#9c502d")
	# The gable has a recessed dark fillet beneath the honey-coloured verge.
	a.soft(centre-frame.y*.073,Vector3(span+.039,.178,.163),wood,.029,tilt)
	for y in [-.129,-.03]:
		a.shape("box",centre+frame.y*y+Vector3.BACK*.083,Vector3(span,.029,.018),OAK,tilt)
	for j in 3:
		a.shape("box",centre+frame.y*(.021*j-.101)+Vector3.BACK*.083,Vector3(span-.032,.008,.009),wood.lightened(.047+.038*j),tilt)
	var edge:=centre+frame.x*(span*.488)-frame.y*.076+Vector3.BACK*.094
	a.shape("post",edge,Vector3(.059,.021,.059),BRASS,TO_FACE)

static func roof(a,pos:Vector3,width:float,depth:float,pitch:float,tone:Color,main:bool)->void:
	var snowy:bool=a.region==2
	var rows:=4 if main else 3
	var cols:=8 if main else maxi(3,roundi(depth/.278))
	var span:=width*.5/cos(pitch)
	var glaze:=Color("#cba266") if a.region==1 and main else tone
	for s in [-1,1]:
		var tilt:=Vector3(0,0,-pitch*s)
		var rot:=Basis.from_euler(tilt)
		var frame:=Basis(rot.x*s,rot.y,Vector3.BACK*s)
		var centre:=pos+frame.x*span*.5
		a.soft(centre-frame.y*.025,Vector3(span,.106,depth),glaze.darkened(.43),.033,tilt)
		var lip:float=depth*.5
		for i in rows:
			for j in cols:
				var at:=pos+frame*Vector3(i*span/rows,.091 if main else .073,depth*((float(j)+.5)/cols-.5))
				var dye:=glaze.lightened(.037*((j*7+i*13)%4))
				if snowy:dye=Color("#d3eaf2").lightened(.05*((j+i)%3))
				if main:glazed_course(a,Transform3D(frame,at),span/rows*1.047,depth/cols,dye)
				else:tile(a,Transform3D(frame,at),span/rows*1.07,depth/cols,dye)
		for edge in [-1,1]:
			var p:Vector3=centre+Vector3.BACK*edge*(lip-.045)
			if main and edge==1:
				front_joinery(a,p,frame,span,tilt)
				continue
			a.soft(p-frame.y*.102,Vector3(span+.06,.164,.125),WOOD,.042,tilt)
			a.soft(p-frame.y*.086+Vector3.BACK*.056*edge,Vector3(span+.021,.072,.036),OAK,.014,tilt)
		var gutter:=pos+frame.x*span-frame.y*.042
		a.bar(gutter-Vector3.BACK*(lip+.035),gutter+Vector3.BACK*(lip+.035),.101,RIM)
		if main:
			var elbow:=gutter+Vector3.BACK*(lip+.04)
			a.shape("post",elbow,Vector3(.134,.049,.134),RIM,TO_FACE)
			a.shape("post",elbow+Vector3.BACK*.027,Vector3(.093,.016,.093),DARK,TO_FACE)
			for z in [-.82,.81]:
				a.shape("post",gutter+Vector3.BACK*z,Vector3(.126,.072,.126),BRASS,TO_FACE)
			if snowy:
				for i in 4:
					var v:=centre+frame.x*(.112*i+.201)+Vector3.BACK*lip
					a.turned(v,[.005,-.197-.091*(i%2),.052,0.,0.,.01],a.ICE,Vector3.ZERO,7)
	var ridge:=pos+Vector3.UP*(.146 if main else .13)
	a.bar(ridge-Vector3.BACK*(depth*.5+.086),ridge+Vector3.BACK*(depth*.5+.092),.171 if main else .131,RIM)
	for edge in [-1,1]:
		a.shape("round",ridge+Vector3.BACK*(depth*.5+.09)*edge,Vector3.ONE*(.169 if main else .126),RIM.lightened(.109))

	if main:
		for z in [-.85,-.37,.11,.59,.97]:
			a.shape("post",ridge+Vector3.BACK*z,Vector3(.182,.031,.182),RIM.lightened(.125),TO_FACE)
		var pin:=ridge+Vector3.BACK*(depth*.5+.157)
		a.shape("post",pin,Vector3(.15,.038,.15),RIM.lightened(.12),TO_FACE)
		a.shape("post",pin+Vector3.BACK*.023,Vector3(.109,.015,.109),WOOD,TO_FACE)
		a.shape("petal",pin+Vector3.BACK*.031,Vector3(.047,.047,.022),BRASS)

static func chimney(a)->void:
	var p:=Vector3(.921,2.385,-.563)
	a.soft(p+Vector3.UP*.383,Vector3(.372,.866,.372),STONE,.022)
	for k in 6:
		for j in 2:
			var v:=p+Vector3.UP*(.077+k*.128)
			var side:float=2.*j-1.
			var size:=Vector3(.185,.116,.392)
			var at:=Vector3(side*.096,0,0)
			if k%2:size=Vector3(.392,.116,.185);at=Vector3(0,0,side*.096)
			a.soft(v+at,size,Color("#b65336").lightened(.059*((j+2*k)%3)),.012)
	a.soft(p+Vector3.UP*.704,Vector3(.427,.047,.427),DARK,.012)
	a.soft(p+Vector3.UP*.775,Vector3(.499,.116,.499),Color("#f9d1ac"),.022)
	a.soft(p+Vector3.UP*.92,Vector3(.285,.186,.285),WOOD,.027)
	a.soft(p+Vector3.UP*.987,Vector3(.36,.085,.36),RIM,.027)
	a.soft(p+Vector3.UP*1.031,Vector3(.208,.014,.208),DARK.darkened(.35),.006)

static func emblem(a,p:Vector3,r:float)->void:
	a.disk(p,r,.076,DARK,TO_FACE,22)
	a.disk(p+Vector3.BACK*.047,r*.96,.058,BRASS,TO_FACE,22)
	a.disk(p+Vector3.BACK*.082,r*.842,.048,Color("#524133"),TO_FACE,22)
	for i in 5:
		var theta:=i*TAU/5.+PI*.5
		var b:=Vector3(cos(theta),sin(theta),0.)
		a.shape("round",p+b*.468*r+Vector3.BACK*.117,Vector3(.681,.515,.322)*r,CREAM,Vector3(0,0,theta))
	a.shape("round",p+Vector3.BACK*.157,Vector3(.473,.473,.315)*r,BRASS)

static func barn(a)->void:
	# Sills, split limestone courses, steps, plaster infill and arched doors.
	for i in 2:
		var d:=.166*i+.078
		for j in 5:
			var x:=(float(j)-2.)*.571
			a.soft(Vector3(x,d,.07),Vector3(.565,.16,1.69),STONE.lightened(.069*((i+j)%3)),.025)
	for i in 3:
		var h:=.312-.095*i
		for j in 3:
			var at:=Vector3((j-1)*.551,h*.5,.996+i*.236)
			a.soft(at,Vector3(.545,h,.262),STONE.lightened(.11+.058*((i+j)%3)),.019)
	a.soft(Vector3(0,1.167,-.769),Vector3(2.738,1.80,.131),WOOD.darkened(.29))
	for s in [-1,1]:
		a.soft(Vector3(1.295*s,1.121,-.015),Vector3(.231,1.68,1.67),CREAM,.035)
		for z in [-.739,.767]:
			a.soft(Vector3(1.298*s,1.115,z),Vector3(.281,1.77,.242),OAK,.036)
			a.soft(Vector3(1.298*s,1.142,z+.113),Vector3(.164,1.62,.043),WOOD,.019)
		a.soft(Vector3(1.414*s,1.083,-.05),Vector3(.102,.869,.811),WOOD)
		for j in 4:
			a.shape("box",Vector3(1.462*s,.905+(j%2)*.365,-.215+floori(j/2.)*.32),Vector3(.052,.31,.267),Color("#547d8a"))
		a.soft(Vector3(1.453*s,.631,-.05),Vector3(.196,.069,.891),OAK)
		a.bar(Vector3(1.271*s,1.756,.92),Vector3(1.42*s,1.756,1.052),.049,DARK)
		a.shape("round",Vector3(1.42*s,1.756,1.052),Vector3.ONE*.083,BRASS)
	# Existing stock animation is aligned to the two loading crates.
	# A single shelf receives Stock25's five inventory-backed samples.
	a.soft(Vector3(0,1.155,.0),Vector3(2.344,.102,1.231),OAK,.024)
	a.shape("box",Vector3(0,1.123,.616),Vector3(2.308,.028,.021),WOOD)
	a.shape("box",Vector3(0,1.188,.616),Vector3(2.308,.018,.023),OAK.lightened(.17))
	for s in [-1,1]:
		a.crate(Vector3(.589*s,.325,.593),.803)
		a.soft(Vector3(1.109*s,.71,.196),Vector3(.095,.809,.153),WOOD,.019)
		a.shape("petal",Vector3(1.073*s,1.156,.626),Vector3(.034,.034,.021),BRASS)
	# The little side bell swings from this fixed bronze arm.
	a.bar(Vector3(1.199,1.913,.851),Vector3(1.199,1.913,1.043),.038,DARK)
	a.shape("post",Vector3(1.199,1.927,1.043),Vector3(.069,.064,.069),BRASS)
	a.soft(Vector3(0,1.924,.777),Vector3(2.863,.157,.211),WOOD)
	a.soft(Vector3(0,1.947,.889),Vector3(2.832,.085,.044),OAK,.017)
	for d in [-1,1]:
		var z:=.793 if d==1 else -.791
		var l:=Vector3(-1.51,1.971,z)
		var r:=Vector3(1.51,1.971,z)
		var top:=Vector3(0,2.959,z)
		if d==1:a.triangle(l,top,r,CREAM)
		else:a.triangle(l,r,top,CREAM)
		for s in [-1,1]:
			a.soft(Vector3(.747*s,2.427,z+.031*d),Vector3(1.785,.172,.12),OAK,.03,Vector3(0,0,-.58*s))
			a.soft(Vector3(.57*s,2.155,z+.031*d),Vector3(.568,.105,.093),WOOD,.017,Vector3(0,0,.71*s))
	emblem(a,Vector3(0,2.423,.976),.311)
	# Oak jambs frame the loading bay. Recesses between the interior boards
	# and the bronze studs are part of the one static barn mesh.
	for i in 10:
		var col:=WOOD.lightened(.029*((i*7)%4))
		a.shape("box",Vector3((i-4.5)*.24,1.12,-.689),Vector3(.234,1.612,.048),col)
	for i in 8:
		a.shape("box",Vector3((i-3.5)*.292,.336,.054),Vector3(.289,.025,1.61),OAK.darkened(.068*(i%3)))
	for s in [-1,1]:
		a.soft(Vector3(s*1.163,1.098,.784),Vector3(.16,1.64,.148),WOOD,.018)
		a.shape("box",Vector3(s*1.119,1.08,.869),Vector3(.036,1.52,.025),OAK)
		a.soft(Vector3(s*.961,1.718,.713),Vector3(.498,.091,.11),OAK,.019,Vector3(0.,0.,-.724*s))
		a.soft(Vector3(s*.907,.157,1.232),Vector3(.147,.219,.823),STONE.lightened(.083),.031,Vector3(.256,0,0))
		a.shape("box",Vector3(s*1.393,2.097,.74),Vector3(.048,.25,.082),WOOD)
		a.shape("post",Vector3(s*1.353,1.935,.917),Vector3(.059,.045,.059),BRASS,TO_FACE)
	# The flower pots sit to the right of the loading stair, outside the
	# moving leaves. They do not occupy any of the live inventory planters.
	planter(a,Vector3(1.681,.018,1.221),1.,Color("#ffefd6"))
	planter(a,Vector3(2.086,.017,1.123),.59,Color("#f790a8"))
	# Single trained vine breaks the otherwise symmetrical frame.
	for j in 14:
		var p:=Vector3(-1.456-.093*sin(j*.661),.299+j*.119,.937+.043*sin(j*.541))
		if j>8:p.x-=.113
		for k in 3:
			var phase:=k*2.091+j*.986
			var axis:=Vector3(cos(phase),sin(phase),.34)
			a.shape("petal",p+axis*.112,Vector3(.239,.127,.072),Color("#48762e").lightened(.047*((7*j+k)%4)),Vector3(-.84,.23,phase))
		var sign_x:=1 if j%2==0 else -1
		a.shape("petal",p+Vector3(.063*sign_x,0,.009),Vector3(.244,.083,.162),Color("#629542").lightened(.062*(j%3)),Vector3(.83,.23,.47*sign_x))
		if j in [1,4,7,10,13]:
			for i in 5:
				var angle:=TAU*i/5.
				a.shape("petal",p+Vector3(.058*cos(angle),.058*sin(angle),.108),Vector3(.109,.087,.067),Color("#f6808a"),Vector3(0,0,angle))
			a.shape("petal",p+Vector3.BACK*.146,Vector3.ONE*.083,BRASS)

static func planter(a,point:Vector3,s:float,bloom:Color)->void:
	var rings:=[0.,0.,.144,0.,.177,.089,.218,.221,.191,.328,.171,.352,.224,.364,.226,.411,.182,.412,.178,.388,0.,.383]
	for j in rings.size():rings[j]*=s
	a.turned(point,rings,Color("#b75a32"),Vector3.ZERO,12)
	a.disk(point+Vector3.UP*.216*s,.221*s,.021*s,Color("#d48754"),Vector3.ZERO,12)
	a.disk(point+Vector3.UP*.389*s,.182*s,.023*s,DARK,Vector3.ZERO,10)
	for j in 10:
		var t:=TAU*j/10.
		var at:=point+Vector3(.154*cos(t),.443+.072*(j%2),.154*sin(t))*s
		a.shape("petal",at,Vector3(.291,.072,.126)*s,Color("#476f2f").lightened(.054*(j%3)),Vector3(0,-t,.338))
	for j in 5:
		var angle:=j*TAU/5.
		var at:=point+Vector3(.15*cos(angle),.534+.063*(j%2),.15*sin(angle))*s
		daisy(a,at,.111*s,bloom.darkened(.064*(j%2)))
	daisy(a,point+Vector3.UP*.663*s,.142*s,bloom)

static func greenhouse(a)->void:
	# The glazing protects the three inventory planters on the east wall.
	for j in 4:
		var z:=-.851+.565*j
		if j<3:a.soft(Vector3(1.812,.129,z+.2825),Vector3(.792,.235,.556),STONE.lightened(.07*(j%3)),.023)
		a.soft(Vector3(2.194,1.035,z),Vector3(.055,1.585,.056),SAGE,.009)
		a.bar(Vector3(1.492,2.07,z),Vector3(2.194,1.84,z),.061,SAGE)
	for y in [.261,.899,1.84]:
		a.soft(Vector3(2.194,y,0),Vector3(.073,.073,1.792),SAGE,.013)
		for s in [-1,1]:
			a.soft(Vector3(1.832,y,.848*s),Vector3(.755,.065,.059),SAGE,.011)
	for x in [1.507,1.826]:
		for s in [-1,1]:
			a.soft(Vector3(x,1.131,s*.848),Vector3(.049,1.77,.042),SAGE,.009)
	a.soft(Vector3(1.859,1.956,-.006),Vector3(.046,.063,1.762),SAGE,.013)
	# Fine brass fillets catch the light along the glazing bars.
	for j in 4:
		var z:=-.851+.565*j
		a.shape("box",Vector3(2.224,1.035,z),Vector3(.011,1.576,.014),Color("#b79860"))
		a.shape("box",Vector3(1.843,1.988,z),Vector3(.751,.019,.017),Color("#a1af86"),Vector3(0,0,-.317))
	for j in 3:
		a.soft(Vector3(2.203,.109,(j-1)*.564),Vector3(.033,.174,.548),STONE.lightened(.071*(j%2)),.012)
	for s in [-1,1]:
		a.bar(Vector3(1.488,2.077,s*.858),Vector3(2.204,1.847,s*.858),.071,SAGE)
		a.shape("box",Vector3(1.831,.536,.852*s),Vector3(.737,.031,.034),SAGE)
	for j in 3:
		var p:=Vector3(1.805,.257,(j-1)*.551)
		a.turned(p,[0.,0.,.157,0.,.213,.247,.233,.251,.235,.309,0.,.316],Color("#bb5d39"),Vector3.ZERO,12)
		a.disk(p+Vector3.UP*.287,.237,.035,RIM,Vector3.ZERO,12)
		a.disk(p+Vector3.UP*.316,.211,.024,DARK,Vector3.ZERO,12)
		a.herb(p+Vector3.UP*.389,.88)
		for i in 6:
			var angle:=TAU*i/6.
			a.shape("petal",p+Vector3(.158*cos(angle),.422,.158*sin(angle)),Vector3(.149,.079,.261),Color("#679441").darkened(.115*(i%3)),Vector3(-.69,.5*PI-angle,0))

static func lamp(a)->void:
	a.turned(Vector3.ZERO,[0.,-.19,.096,-.149,.123,-.115,.143,.137,.139,.149,0.,.156],Color("#fff5bb"),Vector3.ZERO,8)
	for i in 4:
		var t:=TAU*i/4.+.39
		var axis:=Vector3(cos(t),0,sin(t))
		a.bar(axis*.131+Vector3.UP*.132,axis*.114-Vector3.UP*.138,.021,DARK)
	a.turned(Vector3.ZERO,[.0,.102,.164,.101,.161,.14,.044,.204,.041,.242,.0,.243],DARK,Vector3.ZERO,8)
	a.disk(Vector3.UP*.141,.166,.024,RIM,Vector3.ZERO,8)
	a.disk(Vector3.DOWN*.133,.134,.043,DARK,Vector3.ZERO,8)
	a.disk(Vector3.DOWN*.164,.087,.045,BRASS,Vector3.ZERO,8)
	a.disk(Vector3.UP*.1,.164,.013,OAK,Vector3.ZERO,8)
	a.shape("petal",Vector3.DOWN*.207,Vector3(.081,.096,.081),RIM)
	a.shape("post",Vector3.UP*.224,Vector3(.089,.043,.089),BRASS)
	for j in 4:
		var theta:=TAU*j/4.+.39
		var point:=Vector3(cos(theta),0,sin(theta))
		a.bar(point*.154+Vector3.UP*.137,point*.039+Vector3.UP*.211,.019,RIM)

static var rain:ShaderMaterial
static func glaze(mesh:Mesh)->void:
	if rain==null:
		rain=ShaderMaterial.new()
		rain.shader=preload("res://shaders/slate26.gdshader")
	mesh.surface_set_material(0,rain)

static func panes(a)->void:
	var v:=Vector3(2.19,1.84,.846)
	var left:=Vector3(1.5,2.07,.846)
	var bottom:=Vector3(2.19,.25,.846)
	var depth:=Vector3.FORWARD*1.692
	var blue:=Color("#99c4dd")
	a.triangle(left,v+depth,v,blue)
	a.triangle(left,left+depth,v+depth,blue)
	a.triangle(bottom,v+depth,v,blue)
	a.triangle(bottom,bottom+depth,v+depth,blue)
	for d in [Vector3.ZERO,depth]:
		var inner:=left-Vector3.UP*1.82
		a.triangle(inner+d,left+d,v+d,blue)
		a.triangle(inner+d,v+d,bottom+d,blue)

# Tensioned linen awnings. The rows fold around the front rod, then hang
# down in scallops. The points belong to the same mesh as the kiosk itself.
static func canvas(a,centre:Vector3,w:float,d:float,cloth:Color,cream:Color,n:int,curve:float)->void:
	var strip:=w/n
	for band in n:
		var col:=cloth if band%2==0 else cream
		var start:int=a.verts.size()
		for row in 7:
			var front:float=[0.,.26,.60,.915,1.,1.,.992][row]
			var elevation:float=[.17,.155,.105,.032,.006,-.03,-.08][row]
			var bend:float=[.05,.12,.19,.28,.66,1.48,1.66][row]
			for column in 7:
				var portion:=float(column)/6.
				var x:=strip*(portion+float(band))-w*.5
				var arch:=1.-minf(1.,absf(x*2./w))
				var fold:=sin(portion*PI)
				var h:=curve*arch+elevation
				if row<4:h+=fold*.012
				if row==6:h-=sqrt(maxf(0.,1.-pow(2.*portion-1.,2.)))*strip*.478
				var pos:=centre+Vector3(x,h,d*front)
				var nrm:=Vector3(.046*(portion-.5)+signf(x)*curve*.72*cos(bend),cos(bend),sin(bend))
				a.verts.append(pos)
				a.normals.append(nrm.normalized())
				a.colors.append(col.darkened(.165 if row==6 else .032*(1.-fold)).lightened(.047*fold))
				if row and column:
					var v:=start+row*7+column
					a.indices.append_array(PackedInt32Array([v-8,v-7,v,v-8,v,v-1]))
	# Underside and raking braces are visible while orbiting the camera.
	for side in [-1,1]:
		var edge:Vector3=centre+Vector3(side*w*.49,0,0)
		var pin:=edge+Vector3(0,.176,0)
		a.shape("post",pin,Vector3(.101,.154,.101),WOOD)
		a.shape("round",pin+Vector3.UP*.094,Vector3.ONE*.121,BRASS)
		var delta:=Vector3(0,-.17,d)
		a.shape("post",pin+delta*.5,Vector3(.052,delta.length(),.052),WOOD,Quaternion(Vector3.UP,delta.normalized()).get_euler())
		a.shape("box",centre+Vector3(side*w*.245,curve*.5+.047,d*.48),Vector3(w*.51,.056,d),cloth.darkened(.27),Vector3(.13/d,0,-side*curve*1.9/w))
	a.shape("box",centre+Vector3(0,.095,0),Vector3(w,.156,.095),OAK)
	for side in [-1,1]:
		a.shape("box",centre+Vector3(side*w*.249,.166+curve*.5,0),Vector3(w*.53,.081,.099),WOOD,Vector3(0,0,-side*curve*1.91/w))

static func shop_awning(a,r:int,k:int,color:Color,small:bool)->void:
	var cloth:=Color("#d95846") if r==0 and k==0 else color
	var base:=Vector3(-.39,1.931,-.766) if small else Vector3(-.166,1.983,-.84)
	var span:=1.995 if small else 2.718
	var depth:=.615 if small else .923
	var rise:=.121 if small else .217
	if r==1:cloth=cloth.lerp(Color("#edb04c"),.157)
	canvas(a,base,span,depth,cloth,CREAM if r!=2 else Color("#e6f4f4"),7 if small else 9,rise)
	# Vines curl around the two outer ends of the awning, leaving the
	# central sign and shopkeeper visible at the normal camera angle.
	for side in [-1,1]:
		var edge:=base+Vector3(side*(span*.5-.072),-.04 if small else .078,depth+(.019 if small else -.129))
		for j in 6:
			var p:=edge+Vector3(side*(.049*sin(j*1.53)-.061*j),.037*j-.065*sin(j*.76),.018)
			a.shape("petal",p,Vector3(.197,.096,.131),Color("#43814d").lightened(.059*(j%3)),Vector3(-.457,0,side*(.67 if j%2 else -.65)))
			if j==1 or j==4:daisy(a,p+Vector3.BACK*.057,.091,CREAM if j==1 else cloth.lightened(.28))
	if r==2:
		for i in 7:
			var x:=span*(i-3)*.14
			a.shape("round",base+Vector3(x,.174+rise*(1.-absf(x)*2./span),depth*.422),Vector3(span*.201,.153,depth*1.067),Color("#dcedff"),Vector3(.18,0,0))
	if not small:
		for side in [-1,1]:
			var p:=base+Vector3(side*span*.476,.142,0.)
			a.shape("post",p-Vector3.UP*.522,Vector3(.09,1.205,.09),WOOD)
			a.shape("post",p-Vector3.UP*.213,Vector3(.128,.065,.128),BRASS)

static func checkout(a,p:Vector3)->void:
	# Hand-cranked register with a curved brass cover and two rows of keys.
	a.soft(p,.429,.117,.354,.032,DARK)
	a.soft(p+Vector3.UP*.066,.422,.044,.351,.019,BRASS)
	a.shape("post",p+Vector3(0,.145,-.057),Vector3(.249,.363,.249),RIM,Vector3(0,0,PI*.5))
	a.shape("box",p+Vector3(0,.139,.054),Vector3(.37,.072,.191),WOOD,Vector3(.239,0,0))
	a.shape("box",p+Vector3(0,.266,-.068),Vector3(.299,.149,.108),BRASS)
	a.shape("box",p+Vector3(0,.273,-.01),Vector3(.244,.085,.025),Color("#264c41"))
	for i in 5:
		a.shape("petal",p+Vector3((i-2)*.059,.175,.1),Vector3(.043,.029,.047),CREAM)
	a.shape("petal",p+Vector3(0,-.004,.193),Vector3(.071,.041,.046),BRASS)

# Painted wildflowers grow out of the side pot and trail along the awning.
# The separate sales tray is never used for these permanent decorations.
static func daisy(a,p:Vector3,r:float,c:Color)->void:
	var face:=Basis(Vector3.RIGHT,-.65)
	for j in 5:
		var t:=TAU*j/5.
		var rot:=face*Basis(Vector3.BACK,t)
		a.shape("petal",p+rot.x*.54*r,Vector3(.98,.68,.44)*r,c.lightened(.065*(j%3)),rot.get_euler())
	a.shape("petal",p+face.z*.21*r,Vector3(.79,.79,.53)*r,BRASS,face.get_euler())

static func side_garden(a,r:int,k:int)->void:
	var pot:=Vector3(-1.342,1.005,-.083)
	var blossom:Color=[Color("#ff8395"),Color("#ffe093"),Color("#dd91aa")][r]
	if k%2:blossom=Color("#b28cf6")
	a.shape("post",pot+Vector3.UP*.123,Vector3(.243,.256,.243),RIM)
	a.shape("post",pot+Vector3.UP*.231,Vector3(.299,.087,.299),OAK)
	a.shape("post",pot+Vector3.UP*.272,Vector3(.236,.027,.236),DARK)
	for j in 7:
		var t:=j*TAU/7.
		var axis:=Vector3(cos(t),0,sin(t))
		a.shape("petal",pot+axis*.127+Vector3.UP*.319,Vector3(.292,.113,.124),Color("#367346").lightened(.068*(j%3)),Vector3(0,-t,.332))
	for j in 3:
		var x:=(j-1)*.119
		daisy(a,pot+Vector3(x,.395+.085*(j%2),.089*cos(j*2.5)),.122 if j==1 else .098,CREAM if j==2 else blossom)
