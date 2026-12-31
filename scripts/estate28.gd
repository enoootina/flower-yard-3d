extends "res://scripts/boutique28.gd"
const Quay=preload("res://scripts/quays28.gd")
const Plant=preload("res://scripts/corolla27.gd")
const NAVY:=Color(.107,.284,.421,.66)
const JADE:=Color(.088,.353,.308,.67)
const OXBLOOD:=Color(.654,.155,.135,.62)
const LIME:=Color(.351,.584,.162)

func urn(p:Vector3,s:float,k:int)->void:
	var profile:=[.168,0.,.213,.045,.183,.192,.295,.324,.303,.504,.286,.606,.352,.644,.33,.711,.0,.711]
	for i in profile.size():profile[i]*=s
	turned(p,profile,COPPER.darkened(.115),Vector3.ZERO,10)
	for h in [.051,.584]:disk(p+Vector3.UP*h*s,(.308 if h>.1 else .231)*s,.045*s,GOLD,Vector3.ZERO,10)
	join(Plant.decorate(26,k,.966*s),p+Vector3.UP*.504*s)
	for j in 3:
		var a:=j*TAU/3.
		shape("petal",p+Vector3(.228*cos(a),.699,.261*sin(a))*s,Vector3(.281,.183,.46)*s,MOSS,Vector3(-.211,.585-a,.235))

func cupola(p:Vector3,r:float,h:float,col:Color)->void:
	var profile:=[1.09*r,0.,1.054*r,.158*h,.932*r,.433*h,.694*r,.713*h,.35*r,.911*h,.116*r,h,.0,h]
	turned(p,profile,col,Vector3.ZERO,20)
	disk(p,r*1.135,.121*r,GOLD,Vector3.ZERO,20)
	for i in 10:
		var d:=Vector3(cos(i*.6283),0,sin(i*.6283))
		var rib:=PackedVector3Array()
		for j in 6:rib.append(p+Vector3.UP*float(profile[2*j+1])+d*float(profile[2*j]))
		cord(rib,.032*r,GOLD,5)
	shape("round",p+Vector3.UP*(h+.164*r),Vector3(.263,.391,.263)*r,GOLD)

func glass_garden(exhibit:bool)->void:
	# Two courses of glass with a fully open centre aisle. Curved ribs
	# meet longitudinal mullions on both sides, including behind the door.
	var r:=1.578
	var length:=1.505 if not exhibit else 1.332
	var edge:=GOLD if exhibit else JADE
	soft(Vector3.UP*.131,Vector3(3.712,.263,length*2.087),IVORY,.083)
	for i in 5:
		var z:=length*(i*.5-1.)
		var arc:=PackedVector3Array()
		arc.append(Vector3(r,.228,z))
		for j in 17:
			var a:=PI*j/16.
			var xy:=Vector3(cos(a)*r,1.816+sin(a)*1.269,z)
			arc.append(xy)
			if not i and j%2==0:
				bar(xy,xy+Vector3.BACK*length*2.,.053,GOLD if exhibit else JADE)
		arc.append(Vector3(-r,.228,z))
		cord(arc,.059,edge,8)
		shape("round",Vector3(0,3.184,z),Vector3.ONE*.142,GOLD)
		if i<4 and not exhibit:
			for j in 16:
				var p0:=arc[j+1]
				var p1:=arc[j+2]
				var t:=Vector3.BACK*.5*length
				var tint:=Color(Color("75b8bd").lerp(Color("f0c5de"),.51*sin(.61*j+.442*i)+.443),.676)
				triangle(p0,p1,p0+t,tint)
				triangle(p1,p1+t,p0+t,tint)
	for s in [-1,1]:
		var x:float=r*s
		for h in [.393,1.019,1.815]:
			bar(Vector3(x,h,-length),Vector3(x,h,length),.079,edge)
		soft(Vector3(x,.382,0),Vector3(.142,.376,length*2.036),OAK)
		for j in 4:
			var p:=Vector3(1.158*s,.261,(j-1.5)*.443*length)
			urn(p,.781 if not exhibit else .656,j%3)
		var post:=Vector3(.801*s,1.132,length)
		soft(post,Vector3(.126,1.893,.141),OAK)
		soft(post+Vector3(0,.691,0),Vector3(.177,.149,.174),GOLD)
		lamp28(Vector3(1.396*s,1.737,length+.228),1.312)
		bar(Vector3(1.399*s,2.035,length+.228),Vector3(1.462*s,2.106,length),.048,SHADE)
		urn(Vector3(s*1.499,.031,length+.332),.81,int(s>0))
		for j in 3:
			var p:=Vector3(1.63*s,.717+j*.425,length-.15)
			herb(p,1.25)
			flare(p+Vector3.BACK*.154,.142,IVORY if j%2 else ROSE)
	var crest:=PackedVector3Array()
	for i in 15:
		var x:=(i-7)*.132
		crest.append(Vector3(x,2.001+.464*cos(x*1.808),length+.057))
	cord(crest,.091,OAK,9)
	disk(Vector3(0,2.523,length+.11),.379,.149,GOLD,FACE,22)
	disk(Vector3(0,2.523,length+.19),.312,.067,JADE,FACE,22)
	flare(Vector3(0,2.523,length+.25),.249,IVORY)
	if exhibit:
		for i in 3:
			var p:=Vector3(.716*(i-1),.264,.43)
			disk(p+Vector3.UP*.37,.257,.759,IVORY)
			disk(p+Vector3.UP*.749,.294,.096,GOLD)
			join(Plant.decorate(28,i,.744),p+Vector3.UP*.79)
	else:
		for s in [-1,1]:
			var turn:=Basis(Vector3.UP,s*.863)
			var p:=Vector3(.79*s,1.101,length)+turn*Vector3(-.362*s,0,0)
			soft(p,Vector3(.724,1.714,.122),JADE,.039,turn.get_euler())
			for h in [-1,1]:
				var diag:=turn*Basis(Vector3.BACK,h*.355)
				soft(p+turn.z*.081,Vector3(.058,1.758,.042),MAPLE,.016,diag.get_euler())

func village(slot:int)->void:
	var a:=Quay.new()
	var river:=slot in [0,4]
	var green:=Color("8cae58") if not river else Color(.253,.673,.78,.681)
	disk(Vector3.UP*.088,3.61,.189,CARAMEL,Vector3.ZERO,18)
	disk(Vector3.UP*.19,3.56,.111,green,Vector3.ZERO,18)
	if slot==3:
		a.place(10)
		join(a.finish(),Vector3.UP*.271,Basis.from_scale(Vector3.ONE*.816))
		for i in 4:urn(Vector3((i-1.5)*1.113,.226,2.118-.126*absf(i-1.5)),.726,i%3)
		return
	if slot==4:
		a.marina(15)
		join(a.finish(),Vector3(.414,.23,-.832),Basis.from_scale(Vector3.ONE*.452))
		var boat=load("res://scripts/motor28.gd")
		join(boat.model(21,1,2.934),Vector3(-.541,.269,1.674))
		return
	for i in 2:
		var home:=Quay.new()
		var z:float=-.872+.438*i
		home.place([[20,14],[12,17],[19,13],[10,10],[14,15],[18,21]][slot][i])
		var house:=home.finish()
		var span:=2.98/house.get_aabb().size.x
		join(house,Vector3((i-.5)*3.04,.264,z),Basis(Vector3.UP,(.5-i)*.671).scaled(Vector3.ONE*span))
	if slot==0:
		join(load("res://scripts/sakura28.gd").model(18,4,3.129),Vector3(0,.255,1.691))
	else:
		for j in 5:
			var p:=Vector3((j-2)*1.061,.246,2.486-.197*absf(j-2))
			if j==2:continue
			urn(p,.743,j%3)
		lamp28(Vector3(-1.424,1.654,1.946),1.443)
		bar(Vector3(-1.424,.247,1.946),Vector3(-1.424,1.487,1.946),.118,SHADE)

func town(n:int)->void:
	var a:=Quay.new()
	a.place(n)
	join(a.finish())
	var extent:=AABB(verts[0],Vector3.ZERO)
	for v in verts:extent=extent.expand(v)
	var w:=extent.size.x
	var z:=extent.end.z
	if n in [28,30,31,20,21,24,19,13,23,11,16]:
		var grand:=n in [28,30,31]
		# Night-blue enamel roof and amber window lights.
		for i in colors.size():
			var c:=colors[i]
			if grand and c.r>c.g*1.42 and c.b>c.g*1.21:
				colors[i]=NAVY.lightened(.164*clampf((verts[i].y-4.58)/2.74,.0,1.))
			elif grand and c.b>c.r*1.46 and c.g>c.r*1.23:
				colors[i]=GLOW if verts[i].y<4.481 else NAVY
			elif c.r>c.g*1.13 and c.g>c.b*1.55:c.a=.49;colors[i]=c
		for s in [-1,1]:
			var x:float=(.307 if grand else .351)*w*s
			urn(Vector3(x,.034,z-.194),.89 if grand else .678,0 if s>0 else 1)
			if grand:
				for j in 3:
					var pt:=Vector3((3.753-1.341*j)*s,0,2.055)
					turned(pt,[.268,.252,.263,.485,.171,.712,.141,4.27,.232,4.372,.247,4.516,.0,4.516],IVORY)
					for y in [.603,4.236]:disk(pt+Vector3.UP*y,.206,.11,GOLD)
				for j in 6:
					var p:=Vector3(s*(1.553+.321*j),2.483+.141*cos(j*1.42),2.389)
					herb(p,1.262)
					flare(p+Vector3.BACK*.127,.163,IVORY if j%3 else ROSE)
				lamp28(Vector3(s*1.241,1.966,2.643),1.771)
				bar(Vector3(s*1.241,2.411,2.643),Vector3(s*1.241,2.455,2.064),.078,SHADE)
		if n==28:
			for s in [-1,1]:
				cupola(Vector3(3.399*s,5.51,-.741),1.117,1.856,NAVY)
			cupola(Vector3(0,6.51,-.273),1.393,1.624,NAVY)
			for i in 3:soft(Vector3(0,.318-.081*i,2.204+.216*i),Vector3(1.627,.045,.226),OXBLOOD,.017)
	if n==10:
		for s in [-1,1]:
			bar(Vector3(1.696+.223*s,0,.371),Vector3(2.284+.223*s,2.82,-.111),.108,OAK)
		for i in 7:
			var p:=Vector3(1.746+.079*i,.297+.362*i,.346-.061*i)
			bar(p-Vector3.RIGHT*.223,p+Vector3.RIGHT*.223,.078,MAPLE)
	if n==34:
		for i in 7:
			var p:=Vector3((i-3)*.827,2.972-.225*absf(i-3),.208)
			flare(p+Vector3.BACK*.159,.186,IVORY if i%2 else ROSE)
