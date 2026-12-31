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
	if slot>=5:
		if slot==6:join(petals.decorate(26,3,.573))
		elif slot==9:
			lamp28(Vector3.UP*.24,1.27)
			herb(Vector3.ZERO,.72)
		else:bottle([0,0,2,1][slot-5],6 if slot==7 else 7)
		return
	var town=load("res://scripts/quays28.gd").new()
	town.place([31,8,21,28,17][slot])
	join(town.finish())
