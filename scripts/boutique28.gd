extends "res://scripts/craft28.gd"
const AWNING:=[10,15,17]
const MARKS:=[
	[Vector2(97,54),Vector2(271,53),Vector2(443,51),Vector2(617,52),Vector2(96,285),Vector2(271,283),Vector2(443,285),Vector2(621,295)],
	[Vector2(99,54),Vector2(273,52),Vector2(444,53),Vector2(621,54),Vector2(98,283),Vector2(275,281),Vector2(445,276),Vector2(621,290)],
	[Vector2(95,54),Vector2(271,53),Vector2(443,53),Vector2(617,53),Vector2(96,286),Vector2(271,284),Vector2(443,284),Vector2(618,289)]]
var dye:Color
var flavour:int

func bottle(r:int,k:int)->void:
	var c:=Color(Color(TONES[r][k]),.66)
	var zero:=Vector3.ZERO
	var pale:=Color(1.,.945,.794,.85)
	if k==7:
		var col:=Color([Color("ec75a4"),Color("15c6c3"),Color("2559af")][r],.66)
		turned(zero,[0.,0.,.29,0.,.34,.04,.47,.21,.49,.39,.455,.54,.34,.70,.17,.77,.154,.89,0.,.89],col,Vector3.ZERO,18)
		for j in 10:
			var dir:=Vector3(cos(.6283*j),0,sin(.6283*j))
			var rib:=PackedVector3Array()
			for i in 10:
				var a:=-.94+.248*i
				rib.append(dir*(.49*cos(a))+Vector3.UP*(.401+sin(a)*.405))
			cord(rib,.017,GOLD if r else col.lightened(.47),4)
		for y in [.082,.817,.91]:disk(Vector3.UP*y,.322 if y<.1 else .185,.059,GOLD)
		if r:
			turned(Vector3.UP*.92,[.081,0.,.142,.109,.024,.293,0.,.309],GOLD,Vector3.ZERO,8)
			flare(Vector3(.0,.444,.499),.168,pale)
		else:
			disk(Vector3.UP*.997,.108,.103,GOLD)
			bar(Vector3.UP*.986,Vector3(.32,.986,0),.044,GOLD)
			shape("round",Vector3(.405,.955,0),Vector3(.264,.21,.214),col)
			ribbon(Vector3(.0,.748,.224),.193,ROSE)
		return
	if r==1 and k==5:
		for i in 10:
			var t:=TAU*i/10.
			var dir:=Vector3(cos(t),0,sin(t))
			bar(dir*.32,Vector3.UP*(1.12+.135*cos(i*4.))+dir*.386,.209,Color("683421").lightened(.055*(i%3)))
		disk(Vector3.UP*.549,.467,.104,BUTTER)
		ribbon(Vector3(0,.553,.455),.276,MAPLE)
		return
	if r==1 and k==4:
		turned(zero,[0.,.0,.29,.0,.335,.04,.455,1.08,.44,1.14,0.,1.14],c)
		for y in [.077,1.09]:disk(Vector3.UP*y,.356 if y<1. else .477,.055,pale)
		bar(Vector3.UP*1.04,Vector3(.397,1.627,0),.075,CORAL)
		disk(Vector3(-.278,1.14,.186),.207,.083,SUN,FACE)
		disk(Vector3(-.278,1.14,.238),.159,.022,BUTTER,FACE)
		return
	if r==2 and k==6:
		turned(zero,[0.,0.,.283,0.,.324,.063,.366,.807,.376,.9,.331,.914,0.,.914],c)
		disk(Vector3.UP*.907,.383,.058,GOLD)
		disk(Vector3.UP*.941,.338,.013,Color("993923"))
		var bow:=PackedVector3Array()
		for j in 11:
			var t:=-1.882+j*.375
			bow.append(Vector3(.406+cos(t)*.245,.509+sin(t)*.287,0))
		cord(bow,.062,GOLD)
		flare(Vector3(.0,.421,.357),.168,pale)
		return
	var corners:=6 if k==6 and not r else 14
	if corners==6:
		turned(zero,[0.,0.,.36,0.,.509,.188,.512,.697,.31,.873,.31,1.,0.,1.],c,Vector3.ZERO,6)
	else:
		turned(zero,[0.,0.,.367,0.,.42,.033,.462,.137,.468,.553,.438,.671,.324,.789,.322,.873,0.,.886],c,Vector3.ZERO,14)
	var y:=.99 if corners==6 else .875
	if k==4 or (k==5 and r!=1):
		turned(Vector3.UP*y,[.45,-.173,.414,-.046,.367,.037,.315,.06,0.,.066],pale,Vector3.ZERO,12)
		for i in 10:
			var a:=i*TAU/10
			shape("petal",Vector3(.409*cos(a),y-.157,.409*sin(a)),Vector3(.218,.131,.207),pale if i%2 else c.lightened(.43))
		disk(Vector3.UP*(y-.025),.418,.043,CARAMEL)
		ribbon(Vector3(0,y-.048,.456),.158,c)
	else:
		disk(Vector3.UP*y,.364,.103,GOLD,Vector3.ZERO,corners)
		disk(Vector3.UP*(y-.122),.334,.043,BUTTER)
	shape("round",Vector3(-.309,.441,.344),Vector3(.059,.275,.04),c.lightened(.66))
	disk(Vector3(.0,.36,.46),.217,.04,pale,FACE,10)
	flare(Vector3(.0,.36,.49),.138,c.darkened(.16))

func canopy_point(x:float,t:float,v:float)->Vector3:
	var h:=2.658-.258*t*t-.036*sin(PI*t)
	var z:=-.475+.91*t
	if flavour==7:
		h+=.228*sqrt(maxf(.0,1.-pow(x/1.351,2)))*(1.-t*t)
	return Vector3(x,h+.027*sin(v*PI),z)

func pelmet()->void:
	var n:=8 if flavour!=7 else 10
	var w:=2.66/n
	for j in n:
		var tone:=Color(dye if j%2==0 or flavour==7 else (dye.lightened(.165) if (region==0 and flavour in [2,4,6]) or (region==2 and flavour in [1,4,7]) else IVORY),.83)
		var prev:=PackedVector3Array()
		var hem:=PackedVector3Array()
		for i in 9:
			var v:=i/8.
			var x:=-1.33+(j+v)*w
			var line:=PackedVector3Array()
			for k in 8:
				var t:=k/7.
				line.append(canopy_point(x,t,v))
			line.append(line[7]+Vector3(0,-.077-.125*sqrt(maxf(.0,1.-pow(2.*v-1.,2))),.011))
			hem.append(line[8])
			if i:
				for t in 8:
					var hue:=tone.lightened(.06*sin(v*PI)).darkened(.109 if t==7 else .0)
					triangle(prev[t],line[t],prev[t+1],hue)
					triangle(line[t],line[t+1],prev[t+1],hue)
			if not i or (i==8 and j==n-1):
				cord(line,.014 if flavour!=7 else .023,GOLD if flavour==7 else tone.lightened(.154))
			prev=line
		cord(hem,.016,GOLD if flavour in [7,2,6] else IVORY)
		if region==2 and j in [0,1,n-1]:
			shape("round",Vector3((j+.5)*w-1.33,2.417,.388),Vector3(.435,.134,.337),ICE,Vector3(.45,0,0))

func gable()->void:
	for i in range(-9,10):
		var x:=i*.141
		var h:=.271+.47*exp(-x*x*2.7)
		soft(Vector3(x,2.634+h*.5,-.436),Vector3(.149,h,.289),timber.lightened(.038*posmod(i,3)),.023)
	for j in 3:
		var arc:=PackedVector3Array()
		for i in range(-16,17):
			var x:=i*.081
			var h:=2.919+.464*exp(-x*x*2.7)+.035*pow(x/1.3,8)
			arc.append(Vector3(x,h+(.054 if j==2 else .0),-.416+j*.118))
		cord(arc,[.103,.073,.031][j], [timber.darkened(.273),timber,GOLD][j],8)
		if j==0 and region==2:
			for i in arc.size():arc[i]+=Vector3.UP*.095
			cord(arc,.081,ICE,8)
	for s in [-1,1]:
		var curl:=PackedVector3Array()
		for j in 19:
			var a:=j*.324
			var r:=.209-.009*j
			curl.append(Vector3(s*(.636-r*cos(a)),2.824+r*sin(a),-.205))
		cord(curl,.033,GOLD)
		shape("round",Vector3(1.225*s,3.073,-.372),Vector3.ONE*.175,GOLD)
	for z in [-.159,-.103,-.042]:
		disk(Vector3(0,2.995,z+.138),.495-(z+.16)*.51,.122,SHADE if z<-.14 else (GOLD if z<-.07 else INK),FACE,28)
	enamel(Vector3(0,2.995,.16),.398,MARKS[region][flavour],38.)
	shape("round",Vector3(0,3.53,.031),Vector3.ONE*.149,GOLD)

func casework(r:int,k:int)->void:
	region=r
	flavour=k
	dye=Color(TONES[r][k])
	timber=Color(Color(["ac592b","cb7c25","915038"][r]),.5)
	for j in 11:
		soft(Vector3((j-5)*.216,1.432,-.873),Vector3(.211,2.48,.113),timber.darkened(.19+.067*(j%3)),.016)
	for y in [.244,1.02,1.189,2.428]:
		soft(Vector3(0,y,-.304),Vector3(2.42,.131,.93 if y<1.2 else .65),timber.lightened(.128),.036)
		soft(Vector3(0,y+.021,-.058),Vector3(2.37,.029,.193),GOLD,.009)
	for s in [-1,1]:
		for z in [-.794,-.076]:
			var p:=Vector3(s*1.125,0,z)
			soft(p+Vector3.UP*1.421,Vector3(.187,2.52,.184),timber,.041)
			for y in [.26,.943,2.375,2.57]:
				soft(p+Vector3.UP*y,Vector3(.222,.074,.223),GOLD,.021)
		var x:float=s*1.172
		bar(Vector3(x,2.049,-.085),Vector3(x,2.475,.441),.085,timber)
		if s<0 or k==7:
			bar(Vector3(x,2.321,.376),Vector3(x,2.17,.376),.033,GOLD)
			lamp28(Vector3(x,1.966,.376),1.142)
		if s>0 or region:
			for j in 10:
				var p:=Vector3(x+s*(.038+.075*sin(j*1.24)),2.702-j*.106,.086+cos(j*.51)*.121)
				shape("petal",p,Vector3(.216,.331,.116),MOSS.darkened(.08*(j%4)),Vector3(.18,.16,s*(.63 if j%2==0 else -.49)))
				if j in [2,6]:flare(p+Vector3.BACK*.077,.138,IVORY if r!=1 else CORAL)
		if r==1:
			for j in 6:
				shape("round",Vector3(s*(.758+.055*j),2.95+.13*sin(j*.92),-.388+.115*j),Vector3(.958,.112,.274),MOSS.lightened(.038*j),Vector3(.24,.43,.393*s))
	soft(Vector3(0,2.587,-.645),Vector3(2.589,.137,.82),dye.darkened(.37),.049,Vector3(-.298,0,0))
	pelmet()
	gable()
	var goods=load("res://scripts/folio.gd")
	for i in 3:
		var p:=Vector3((i-1)*.612,1.254,-.217)
		if k<3:
			turned(p,[.143,0.,.176,.016,.211,.228,.239,.237,.239,.287,0.,.287],Color("c47035"),Vector3.ZERO,10)
			disk(p+Vector3.UP*.207,.219,.035,BUTTER,Vector3.ZERO,10)
			p.y+=.229
			if r==0:
				var flora=load("res://scripts/corolla27.gd")
				for j in 3:
					var v:=p+Vector3((j-1)*.153,.203+.068*(j%2),.098-.098*(j%2))
					bar(p,v,.023,MOSS)
					join(flora.bloom(k,.336 if k!=1 else .27),v,Basis(Vector3.RIGHT,1.146)*Basis(Vector3.BACK,(1-j)*.49))
					herb(p+Vector3((j-1)*.13,.027,0),.682)
				continue
		var part:Mesh=goods.model(26,r*8+k,.614 if k<4 else .501)
		var b:=part.get_aabb()
		var f:=minf(1.,(.94-(p.y-1.254))/b.size.y)
		join(part,p,Basis(Vector3.UP,.27*(1-i)).scaled(Vector3.ONE*f),k<4)

func parks(slot:int)->void:
	var art=load("res://scripts/heirloom.gd")
	if slot==0:
		for s in [-1,1]:
			var p:=Vector3(1.141*s,0,0)
			soft(p+Vector3.UP*.796,Vector3(.326,1.58,.347),IVORY.darkened(.173),.049)
			for y in [.126,1.535]:
				soft(p+Vector3.UP*y,Vector3(.434,.231,.439),IVORY)
			var b:=Basis(Vector3.UP,s*.65)
			for j in 4:
				var pos:=p+b*Vector3(-s*(.299+j*.174),.709,0)
				soft(pos,Vector3(.167,1.244,.084),BLUE.darkened(.085*(j%3)),.021,b.get_euler())
			for h in [.161,1.242]:
				soft(p+b*Vector3(-.571*s,h,.071),Vector3(.71,.073,.064),MAPLE,.026,b.get_euler())
			bar(p+b*Vector3(-.216*s,.184,.076),p+b*Vector3(-.903*s,1.203,.076),.073,MAPLE)
			shape("round",p+b*Vector3(-.827*s,.61,.138),Vector3.ONE*.121,GOLD)
			lamp28(p+Vector3(-s*.36,1.701,.137),.912)
			bar(p+Vector3(-s*.36,1.913,.137),p+Vector3(-s*.36,2.185,.0),.035,GOLD)
			herb(p+Vector3(.29*s,.16,0),1.743)
			flare(p+Vector3(.251*s,.219,.182),.173,ROSE)
		for j in 2:
			var arc:=PackedVector3Array()
			for i in 37:
				var a:=PI*i/36.
				var p:=Vector3(cos(a)*(1.072+.151*j),1.604+(.889+.151*j)*sin(a),-.023*j)
				arc.append(p)
				if j:
					shape("petal",p+Vector3(.031*sin(i),.046*sin(i*2.),.051),Vector3(.233,.341,.29),MOSS.darkened(.084*(i%4)),Vector3(.0,0,a+.314))
					if i%3==1:flare(p+Vector3.BACK*.173,.126,[ROSE,IVORY,CORAL][(i/3)%3])
			cord(arc,.074,timber if j else SHADE,8)
		return
	if slot==8:
		join(art.piece("fence"),Vector3.ZERO,Basis(Vector3.UP,-PI/2))
		for j in 9:
			var p:=Vector3((j-4)*.224,.274,-.241)
			shape("round",p,Vector3(.483,.691+.176*sin(j),.529),MOSS.lightened(.053*(j%3)))
			if j%2:
				herb(p+Vector3(.0,-.17,.423),1.34)
				flare(p+Vector3(.0,.004,.473),.106,ROSE if j%3 else IVORY)
		return
	if slot in [2,3]:
		join(art.piece("fountain" if slot==2 else "bench"))
		var p:=Vector3(-1.12 if slot==3 else 1.24,0,.24)
		turned(p,[.141,0.,.208,.085,.217,.252,.166,.346,.228,.378,.218,.44,.0,.44],COPPER)
		disk(p+Vector3.UP*.357,.209,.029,GOLD)
		join(load("res://scripts/corolla27.gd").decorate(26,3,.54),p+Vector3.UP*.356)
		return
	if slot==4:
		var pole:=Vector3(-.244,0,0)
		turned(pole,[.206,0.,.209,.151,.137,.189,.115,.611,.066,.715,.055,2.13,.148,2.192,.143,2.266,.0,2.294],SHADE)
		for y in [.192,.621,1.927,2.134]:disk(pole+Vector3.UP*y,.138,.059,GOLD)
		var hook:=PackedVector3Array()
		for i in 20:
			var t:=i*.218
			hook.append(pole+Vector3(.442-.472*cos(t),2.185+.383*sin(t),0))
		cord(hook,.047,SHADE,8)
		lamp28(Vector3(.406,1.724,0),1.89)
		herb(pole+Vector3(.0,.155,.13),1.45)
		flare(pole+Vector3(.095,.264,.217),.121,ROSE)
		return
	if slot==7:
		for i in 4:
			for j in 3:
				slab(Vector3(.361*(j-1)+.09*(i%2),.083,.326*(i-1.5)),.349,.318,.08,.063,IVORY.darkened(.074*((i+j)%3)),CARAMEL)
		return
	if slot==5:
		for s in [-1,1]:
			soft(Vector3(.516*s,.828,0),Vector3(.12,1.651,.132),SHADE)
			soft(Vector3(.313*s,1.731,0),Vector3(.816,.129,.538),BLUE,.049,Vector3(0,0,-.303*s))
			herb(Vector3(.526*s,.077,.102),1.194)
		soft(Vector3(0,1.15,.011),Vector3(1.233,.934,.104),OAK)
		for i in 3:
			var p:=Vector3((i-1)*.349,1.188+.089*sin(i*3.93),.078)
			soft(p,Vector3(.306,.449,.039),IVORY,.02,Vector3(0,0,.112*cos(i*3.)))
			shape("round",p+Vector3(0,.177,.034),Vector3.ONE*.064,CORAL)
			flare(p+Vector3.BACK*.031,.083,[ROSE,MOSS,IRIS][i])
		flare(Vector3(0,1.756,.315),.164,SUN)
	else:
		soft(Vector3(0,.278,0),Vector3(1.25,.524,.762),SHADE)
		for j in 3:soft(Vector3(0,.125+j*.164,0),Vector3(1.276,.153,.804),OAK.darkened(.084*j),.02)
		for i in 11:
			var t:=i*PI/10.
			soft(Vector3(0,.533+.339*sin(t),.332*cos(t)),Vector3(1.245,.121,.131),OAK,.018,Vector3(-t,0,0))
		for s in [-1,1]:
			soft(Vector3(s*.47,.325,0),Vector3(.135,.61,.855),GOLD)
			var hoop:=PackedVector3Array()
			for i in 18:hoop.append(Vector3(s*.471,.543+.4*sin(i*PI/17.),.396*cos(i*PI/17.)))
			cord(hoop,.071,GOLD,8)
		disk(Vector3(0,.462,.442),.157,.068,GOLD,FACE,8)
		flare(Vector3(0,.462,.486),.092,CORAL)

func appliance(r:int,k:int)->void:
	var a=load("res://scripts/atelier.gd").new()
	var id:String=["mill","jam","hive","kettle","perfume","coffee"][k]
	join(a.bake(id,r))
	for i in colors.size():
		var c:=colors[i]
		if c.r>c.g*1.17 and c.g>c.b*1.3:c.a=.15 if c.r>.92 else .49
		elif c.b>c.r*1.16:c.a=.65
		colors[i]=c
	var stem=load("res://scripts/corolla27.gd")
	if k==0:
		for side in [-1,1]:
			soft(Vector3(side*.818,1.589,-.438),Vector3(.106,1.184,.121),SHADE)
			var p:=Vector3(side*.98,.0,.261)
			turned(p,[.0,.0,.151,0.,.193,.067,.219,.386,.168,.454,.204,.492,.0,.492],Color(.527,.332,.243,.5),Vector3.ZERO,10)
			join(stem.decorate(26,r*8+int(side>0),.514),p+Vector3.UP*.409)
		var beam:=PackedVector3Array()
		for j in 16:beam.append(Vector3((j-7.5)*.117,2.131+.126*sin(j*PI/15.),-.426))
		cord(beam,.092,timber,9)
		bar(Vector3(-.713,1.92,-.418),Vector3(.713,1.92,-.418),.039,GOLD)
		for j in 5:
			var p:=Vector3((j-2)*.186,1.927,-.418)
			disk(p,.121,.121,Color(TONES[r][j]),Vector3(0,0,PI*.5))
			soft(p+Vector3(0,-.13,.124),Vector3(.106,.231,.019),Color(TONES[r][j]))
		lamp28(Vector3(-.887,1.834,-.227),.932)
		bar(Vector3(-.887,2.054,-.227),Vector3(-.814,2.151,-.431),.036,GOLD)
		join(stem.decorate(26,r*8,.411),Vector3(-.776,2.143,-.382))
	elif k==1:
		for j in 5:
			soft(Vector3(.608,1.277+j*.168,-.303),Vector3(.38,.151,.312),Color("aa5032").lightened(.061*(j%2)),.017)
		soft(Vector3(.608,2.021,-.303),Vector3(.441,.13,.361),Color("854429"),.021)
		for i in 4:
			shape("petal",Vector3((i-1.5)*.107,.344,.453),Vector3(.094,.16+.063*sin(i),.07),GLOW)
		join(stem.decorate(26,r*8+2,.353),Vector3(-.61,.841,.096))
	elif k in [2,3,4]:
		for s in [-1,1]:
			var p:=Vector3(s*.911,.047,.516)
			herb(p,.871)
			flare(p+Vector3.UP*.079,.091,IVORY if k==2 else ROSE)
	elif k==5:
		for i in 2:
			var p:=Vector3(.57*(i-.5),0,.546)
			for j in 3:
				var dir:=Vector3(cos(TAU*j/3.),0,sin(TAU*j/3.))
				bar(p+dir*.177,p+dir*.12+Vector3.UP*.427,.041,OAK)
			disk(p+Vector3.UP*.414,.202,.048,GOLD)
			disk(p+Vector3.UP*.461,.195,.076,BLUE)

func showground(slot:int)->void:
	disk(Vector3.UP*.158,2.8,.294,OAK)
	disk(Vector3.UP*.311,2.79,.084,GOLD)
	if slot==5:
		turned(Vector3.ZERO,[.427,.3,.366,.519,.231,.769,.23,3.019,.431,3.168,0.,3.31],SHADE)
		for i in 12:
			var s:=TAU*i/12
			var axis:=Vector3(cos(s),0,sin(s))
			var p:=axis*1.954
			bar(p+Vector3.UP*.361,p+Vector3.UP*2.881,.058,GOLD)
			var v:=p+Vector3.UP*(.88+.261*cos(3*s))
			shape("round",v,Vector3(.711,.616,.613),IVORY if i%2 else ROSE)
			disk(v+Vector3.UP*.301,.277,.081,BLUE)
			var high:=Vector3(0,4.212,0)
			var left:=axis*2.898+Vector3.UP*2.844
			var right:=axis.rotated(Vector3.UP,-PI/6.)*2.898+Vector3.UP*2.844
			triangle(high,left,right,IVORY if i%2 else CORAL)
			bar(left,right,.174,GOLD)
			bar(left,high,.088,GOLD)
		shape("round",Vector3.UP*4.238,Vector3.ONE*.411,GOLD)
	else:
		disk(Vector3.UP*.722,1.04,.761,BLUE)
		for i in 6:
			var p:=Vector3(1.87*cos(i*PI/3.),.348,1.87*sin(i*PI/3.))
			disk(p+Vector3.UP*.238,.566,.476,IVORY)
			join(load("res://scripts/corolla27.gd").decorate(28,i,1.122),p+Vector3.UP*.457)
		join(load("res://scripts/corolla27.gd").decorate(28,1,1.787),Vector3.UP*1.071)

func voyage28(slot:int)->void:
	var petals=load("res://scripts/corolla27.gd")
	var tools=load("res://scripts/voyage_tools.gd")
	var scenery=load("res://scripts/route_art.gd")
	var slate:=Color(.107,.353,.418,.65)
	var pine:=Color(.322,.183,.124,.5)
	if slot>=5:
		match slot:
			5:
				turned(Vector3.ZERO,[.0,0.,.269,0.,.317,.036,.321,.731,.28,.893,.108,1.08,.104,1.334,0.,1.334],Color(.489,.288,.702,.65))
				for y in [.071,.864,1.167]:disk(Vector3.UP*y,.138 if y>1. else .319,.037,GOLD)
				disk(Vector3.UP*1.336,.117,.215,timber)
				ribbon(Vector3(0,1.117,.133),.162,BUTTER)
				for j in 9:
					shape("petal",Vector3(.048*sin(j*2.39),1.01-.047*j,.222+.019*j),Vector3(.07,.137,.084),IRIS.lightened(.053*(j%3)),Vector3(.0,.0,.357*sin(j*2.39)))
			6:
				for i in 7:
					var d:=Vector3(cos(i*2.4),0,sin(i*2.4))
					var p:=d*(.336 if i!=6 else .0)+Vector3.UP*(1.021+.147*cos(i*2.32))
					bar(-d*.137,p,.047,MOSS)
					shape("petal",d*.239+Vector3.UP*.719,Vector3(.168,.731,.156),MOSS.lightened(.057*(i%3)),Vector3(.0,-i*2.4,-.426))
					for j in 5:
						var a:=j*TAU/5.
						shape("round",p+Vector3(.094*cos(a),.136,.094*sin(a)),Vector3(.151,.364,.173),[ROSE,SUN,CORAL][i%3].lightened(.071*(j%3)),Vector3(0,-a,-.065))
				disk(Vector3.UP*.334,.132,.096,GOLD)
				ribbon(Vector3(0,.334,.15),.215,MAPLE)
			7:
				bottle(2,6)
				disk(Vector3.UP*.024,.595,.052,IVORY)
				disk(Vector3.UP*.052,.572,.018,GOLD)
			8:bottle(1,7)
			9:
				lamp28(Vector3.UP*.537,2.38)
				ribbon(Vector3(.0,.976,.274),.143,BLUE)
				herb(Vector3.ZERO,.72)
				var arch:=PackedVector3Array()
				for i in 20:
					var a:=TAU*i/19.
					arch.append(Vector3(.123*cos(a),1.237+.123*sin(a),0))
				cord(arch,.021,GOLD)
		return
	if slot==3:
		join(scenery.get_piece("roof",3))
		join(scenery.get_piece("tree",3,1),Vector3(-1.637,0,-.912))
		join(scenery.get_piece("jet",3),Vector3(0,0,1.618))
	elif slot==4:
		var arch:=PackedVector3Array()
		for j in 35:
			var a:=PI*j/34.
			var p:=Vector3(1.738*cos(a),2.957*sin(a),.137*sin(j))
			arch.append(p)
			shape("round",p+Vector3(.188*cos(a),.129,.148),Vector3(.562,.584,.327),MOSS.darkened(.138*(j%4)))
			if j%4==1:flare(p+Vector3.BACK*.343,.279,ICE if j%3 else IRIS)
			if j in [6,14,20,27]:
				bar(p,p+Vector3.DOWN*.447,.021,GOLD)
				lamp28(p+Vector3.DOWN*.701,1.041)
		cord(arch,.233,pine,9)
		for j in 7:slab(Vector3(.224*sin(2.3*j),.112-.009*j,.513*(j-2.)),1.37,.495,.116,.153,Color("8587af"),pine)
		join(tools.get_piece("shrine"),Vector3(0,0,-.91),Basis.from_scale(Vector3.ONE*.692))
	elif slot==1:
		turned(Vector3.ZERO,[1.221,.0,1.235,.712,.914,2.666,.911,2.841,0.,2.841],Color("c6783f"),Vector3.ZERO,12)
		for y in [.244,1.583,2.528]:disk(Vector3.UP*y,1.286-y*.092,.112,pine)
		turned(Vector3.ZERO,[1.139,2.842,1.134,2.95,.319,3.588,.0,3.609],CORAL,Vector3.ZERO,12)
		soft(Vector3(0,.639,1.171),Vector3(.726,1.236,.151),slate)
		for i in 4:
			var rot:=Basis(Vector3.BACK,.712+i*PI*.5)
			var p:=Vector3(0,2.637,1.334)
			for k in 2:
				bar(p+rot*Vector3(.368*k,.371,0),p+rot*Vector3(.368*k,2.178,0),.078,pine)
			for j in 9:
				var pos:=p+rot*Vector3(0,.594+j*.19,0)
				bar(pos,pos+rot.x*.368,.052,OAK)
				soft(pos+rot*Vector3(.185,.091,-.039),Vector3(.302,.143,.018),IVORY,.008,rot.get_euler())
			bar(p,p+rot.y*2.256,.112,pine)
		disk(Vector3(0,2.637,1.341),.223,.614,GOLD,FACE)
		for i in 7:join(petals.decorate(26,i%2,.465),Vector3((i-3)*.455,0,1.784-.143*absf(i-3)))
	else:
		var snow:=slot==2
		soft(Vector3(0,1.067,0),Vector3(3.21,2.136,1.939),Color("cc8057") if snow else IVORY)
		for side in [-1,1]:
			for i in 7:
				var p:=Vector3(side*.823,2.554,(i-3)*.361)
				soft(p,Vector3(2.165,.154,.354),ICE if snow else slate,.067,Vector3(0,0,-side*.553))
			soft(Vector3(side*1.496,1.012,.967),Vector3(.146,2.17,.179),pine)
			soft(Vector3(side*.95,1.171,.988),Vector3(.694,.967,.093),pine)
			for x in [-1,1]:
				for y in [-1,1]:soft(Vector3(side*.95+x*.145,1.171+y*.205,1.051),Vector3(.242,.376,.047),GLOW,.014)
			soft(Vector3(side*.951,.712,1.151),Vector3(.739,.277,.264),pine)
			join(petals.decorate(26,3,.531),Vector3(side*.951,.814,1.175))
			var peak:=Vector3(0,3.134,side*.954)
			triangle(peak,Vector3(-1.648*side,2.121,side*.954),Vector3(1.648*side,2.121,side*.954),OAK)
		soft(Vector3(0,.817,1.024),Vector3(.823,1.664,.172),pine)
		disk(Vector3(0,2.436,1.069),.265,.184,GOLD,FACE)
		flare(Vector3(0,2.436,1.175),.194,IVORY)
		if snow:
			bar(Vector3(-2.613,3.471,.515),Vector3(.033,2.874,.515),.033,pine)
			join(tools.get_piece("lift"),Vector3(-1.916,3.309,.515))
			join(petals.decorate(16,0,1.366),Vector3(1.616,0,.485))
		else:
			join(tools.get_piece("press"),Vector3(-1.277,0,1.914),Basis.from_scale(Vector3.ONE*.621))
			for j in 4:join(petals.decorate(26,1,.471),Vector3(.411+.381*j,0,1.597))

func cookhouse(slot:int)->void:
	var rooms=load("res://scripts/shop_rooms.gd").new()
	rooms.kitchen(slot+6,rooms.THREAD[slot],-1.6,.02)
	join(rooms.finish())
	var hue:=Color(Color(["9f542d","784428","b63f42","995e2c","205c52","994c22"][slot]),.485)
	var walnut:=Color(.463,.214,.117,.49)
	var oak:=Color(.798,.406,.171,.49)
	var right:=.919
	# Timber surround. A row of hooks and a panelled bench span the
	# service counter, with an appliance-specific display on the top rail.
	for x in [-1.512,-.128,1.495]:
		soft(Vector3(x,1.202,-1.272),Vector3(.128,2.426,.129),walnut,.028)
		for y in [.152,1.354,2.232]:soft(Vector3(x,y,-1.268),Vector3(.149,.079,.159),GOLD,.018)
		shape("round",Vector3(x,2.424,-1.272),Vector3.ONE*.142,GOLD)
	for i in 16:
		var x:=(i-7.5)*.191
		soft(Vector3(x,.779,-1.384),Vector3(.189,1.564,.09),oak.darkened(.19+.056*(i%3)),.016)
	for y in [1.435,2.266]:
		soft(Vector3(0,y,-1.206),Vector3(3.256,.131,.218),oak,.031)
		soft(Vector3(0,y+.024,-1.09),Vector3(3.262,.027,.019),GOLD,.006)
	soft(Vector3(.667,1.482,-1.03),Vector3(1.742,.098,.746),oak,.026)
	for i in 3:
		var p:=Vector3(.101+.569*i,.377,-.342)
		soft(p,Vector3(.542,.474,.083),walnut,.034)
		soft(p+Vector3.BACK*.029,Vector3(.467,.39,.066),hue,.029)
		disk(p+Vector3(0,.084,.085),.057,.058,GOLD,FACE,10)
		p=Vector3(.119+.53*i,1.542,-.961)
		match slot:
			0:
				turned(p,[.122,.0,.165,.058,.162,.312,.127,.369,.115,.484,.0,.484],IVORY.darkened(.053*i))
				disk(p+Vector3.UP*.39,.15,.046,CARAMEL)
				shape("round",p+Vector3.UP*.491,Vector3(.249,.082,.231),BUTTER)
			1:
				for j in (2 if i!=1 else 1):
					var pt:=p+Vector3.UP*(.108+.224*j)
					disk(pt,.235,.213,SUN if i else BUTTER)
					for h in 4:
						var a:=h*1.417
						shape("round",pt+Vector3(.222*cos(a),.04*cos(i+h),.222*sin(a)),Vector3.ONE*.064,Color("d4831f"))
			2:
				disk(p+Vector3.UP*.049,.239,.084,BUTTER)
				disk(p+Vector3.UP*.209,.212,.231,ROSE.lightened(.186*i))
				disk(p+Vector3.UP*.319,.217,.078,IVORY)
				for j in 5:shape("round",p+Vector3(.148*cos(j*1.257),.387,.148*sin(j*1.257)),Vector3.ONE*.083,ROSE if i==1 else CORAL)
			3:
				disk(p+Vector3.UP*.241,.119,.475,Color("ffb22f"))
				bar(p+Vector3.UP*.448,p+Vector3.UP*.52,.016,SHADE)
				shape("round",p+Vector3.UP*.571,Vector3(.064,.151,.064),GLOW)
			4:
				var item:Mesh=load("res://scripts/folio.gd").model(26,[4,5,6][i],.427)
				join(item,p,Basis.IDENTITY,false)
			5:
				disk(p+Vector3(0,.214,.176),.229,.115,Color(.803,.397,.242,.19),FACE)
				bar(p+Vector3(0,.414,.216),p+Vector3(0,.651,.214),.072,SHADE)
				shape("round",p+Vector3(0,.659,.21),Vector3.ONE*.084,GOLD)
	lamp28(Vector3(-1.412,1.882,-.929),1.31)
	bar(Vector3(-1.412,2.192,-.929),Vector3(-1.412,2.247,-1.225),.046,GOLD)
	for i in 6:
		var p:=Vector3(-1.413+i*.245,2.374+.072*sin(i),-1.115)
		herb(p,.873)
		if i%2:flare(p+Vector3.BACK*.084,.121,IVORY if i!=3 else ROSE)
	for i in 4:
		var p:=Vector3(-1.066+.213*i,2.192,-1.011)
		if slot==3:
			bar(p,p+Vector3.DOWN*.486,.033,IVORY)
			disk(p+Vector3.DOWN*.407,.063,.389,SUN)
		elif slot==5:
			shape("round",p+Vector3.DOWN*.168,Vector3(.145,.228,.106),[CORAL,SUN,MOSS,COPPER][i])
		else:
			bar(p,p+Vector3.DOWN*.312,.055,OAK)
			shape("round",p+Vector3.DOWN*.374,Vector3(.139,.199,.073),COPPER if i%2 else STEEL)
	if slot==0:
		for i in 6:
			soft(Vector3(-.571,1.134+i*.196,-1.012),Vector3(.513,.183,.377),COPPER.darkened(.043*(i%2)),.04)
		soft(Vector3(-.571,2.259,-1.012),Vector3(.615,.214,.478),COPPER,.047)
	elif slot==1:
		disk(Vector3(-1.078,1.213,-.726),.502,.076,OAK)
		bar(Vector3(-1.078,1.077,-.726),Vector3(-1.078,1.844,-.726),.144,GOLD)
		soft(Vector3(-1.078,1.666,-.726),Vector3(1.058,.096,.093),walnut)
	var apron:=Vector3(right,.503,-.236)
	soft(apron,Vector3(.413,.468,.043),IVORY,.02)
	for y in [.313,.352]:soft(Vector3(right,y,-.211),Vector3(.409,.019,.012),hue)
	flare(apron+Vector3.BACK*.042,.097,ROSE)
