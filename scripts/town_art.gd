extends "res://scripts/atelier.gd"
## Permanent extensions and temporary builders' kit. The operating table, till
## and customer slots stay in the same place when the shell is upgraded.
const Kiosks=preload("res://scripts/heirloom.gd")
const TILES:=Color("#1a6561")
const BRICK:=Color("#c25839")
const AQUA:=Color("#71bec2")
const PARCHMENT:=Color("#ffdd9c")
static var town_parts:Dictionary={}
var trim:=BLUE
var tile:=TILES

func part(id:String,district:int,stage:int=0)->Mesh:
	var key:="%s_%d_%d"%[id,district,stage]
	if town_parts.has(key):return town_parts[key]
	region=district
	timber=[OAK,Color("#da8556"),Color("#bd6c54")][region]
	cream=[IVORY,Color("#fff0c7"),ICE][region]
	match id:
		"scaffold":scaffold()
		"cart":cart()
		"load":boards()
		"helmet":helmet()
		"hammer":hammer()
		"sparks":sparks()
		"wheel":wheel()
		_:
			if id.begins_with("open"):
				var k:=int(id.substr(4))
				trim=Color(Kiosks.PALETTES[region][k])
				tile=trim.darkened(.24).lerp(TILES,.18)
				counter_back(stage,k)
			else:
				trim={"mill":MOSS,"jam":CORAL,"perfume":IRIS,"hive":Color("#84a039"),"kettle":Color("#dc7732"),"coffee":BLUE}[id]
				if region==1:trim=trim.lerp(Color("#42ab95"),.29)
				if region==2:trim=trim.lerp(Color("#7098ad"),.24)
				tile=trim.darkened(.19).lerp(TILES,.22)
				workshop_back(id,stage)
	town_parts[key]=finish()
	return town_parts[key]

func pane(p:Vector3,w:float,h:float)->void:
	soft(p,Vector3(w,h,.10),INK,.07)
	soft(p+Vector3.BACK*.05,Vector3(w-.076,h-.07,.06),AQUA.lightened(.18),.055)
	shape("box",p+Vector3.BACK*.09,Vector3(.048,h-.048,.042),cream)
	shape("box",p+Vector3(0,.05,.09),Vector3(w-.06,.04,.044),cream)
	soft(p+Vector3(0,-h*.5,.02),Vector3(w+.065,.079,.173),MAPLE)
	shape("box",p+Vector3(w*.18,h*.21,.086),Vector3(w*.21,.032,.01),ICE,Vector3(0,0,.53))

func pot(p:Vector3,f:float,color:Color)->void:
	turned(p,[0.,0.,.11*f,0.,.16*f,.236*f,.16*f,.26*f,0.,.26*f],BRICK,Vector3.ZERO,10)
	disk(p+Vector3.UP*.243*f,.178*f,.062*f,cream)
	herb(p+Vector3.UP*.323*f,f*.88)
	flare(p+Vector3(.06,.436,.06)*f,.117*f,color)

func pennant(p:Vector3,c:Color)->void:
	bar(p,p+Vector3.UP*.596,.034,BRASS)
	shape("round",p+Vector3.UP*.60,Vector3.ONE*.103,SUN)
	var a:=p+Vector3.UP*.55
	var b:=p+Vector3.UP*.28
	var tip:=p+Vector3(.48,.44,.03)
	triangle(a,b,tip,c)
	triangle(a,tip,b,c)
	disk(p+Vector3(.136,.422,.024),.057,.029,PARCHMENT,FACE,10)

func pendant(p:Vector3)->void:
	bar(p,p+Vector3.DOWN*.206,.033,BRASS)
	disk(p+Vector3.DOWN*.196,.13,.083,INK)
	shape("round",p+Vector3.DOWN*.298,Vector3(.215,.284,.215),Color("#ffe072"))
	disk(p+Vector3.DOWN*.414,.084,.063,BRASS)

# A narrow roof facing the camera. Its open front keeps the trays readable.
func tiled(p:Vector3,w:float,d:float)->void:
	var angle:=.32
	var span:=w*.54
	for side in [-1,1]:
		var tilt:=Vector3(0,0,-angle*side)
		var middle:=p+Vector3(side*w*.25,-.083*w,0)
		soft(middle,Vector3(span,.109,d),tile.darkened(.20),.034,tilt)
		var n:=4 if d>.79 else 3
		for i in 3:
			for j in n:
				var fraction:=i/3.
				var pos:=p+Vector3(side*w*(.089+.175*i),.086-w*.17*(fraction+.166),d*((j+.5)/n-.5))
				var color:=ICE if region==2 else tile.lightened(.052*((i+j)%3))
				soft(pos,Vector3(span*.374,.112,d/n+.019),color,.054,tilt)
		soft(middle+Vector3(0,.007,d*.5+.023),Vector3(span+.09,.155,.112),cream,.043,tilt)
		soft(middle+Vector3(0,-.013,d*.5+.079),Vector3(span+.02,.057,.058),timber,.026,tilt)
	soft(p+Vector3(0,.118,0),Vector3(.174,.137,d+.08),BRASS,.058)

func flue(p:Vector3)->void:
	soft(p+Vector3.UP*.327,Vector3(.266,.665,.281),BRICK)
	for i in 3:
		soft(p+Vector3.UP*(.189+i*.148),Vector3(.274,.027,.29),PARCHMENT,.011)
	soft(p+Vector3.UP*.647,Vector3(.348,.143,.352),cream)
	soft(p+Vector3.UP*.721,Vector3(.21,.024,.22),INK)

func counter_back(stage:int,k:int)->void:
	if stage==1:
		# The starter tray has a light garland on the frame, leaving the
		# harvest visible. The first paid level puts up a full fabric awning.
		for side in [-1,1]:
			var p:=Vector3(-.395+.795*side,2.,-.56)
			disk(p,.099,.085,BRASS)
			shape("round",p+Vector3.UP*.08,Vector3.ONE*.142,trim)
		for i in 7:
			var p:=Vector3(-.395+.217*(i-3),1.826,-.481)
			var color:Color=cream if i%2 else trim
			var a:=p-Vector3.RIGHT*.103
			var b:=p+Vector3.RIGHT*.103
			var point:=p+Vector3(0,-.209,.027)
			triangle(a,b,point,color)
			triangle(a,point,b,color)
		return
	# Two planted ends and a brass border are the first visible purchase.
	for s in [-1,1]:
		pot(Vector3(1.291*s,.987,.563),.83,ROSE if k%2==0 else SUN)
		soft(Vector3(s*1.29,.50,.813),Vector3(.124,.571,.096),BRASS)
	soft(Vector3(0,.344,.791),Vector3(2.50,.085,.081),cream,.025)
	ribbon(Vector3(0,.562,.832),.199,cream)
	if stage<3:return
	# Tie the rear posts together with glazed cabinetry, broad hinged shutters
	# and hanging lights. The right edge remains open beside the checkout.
	soft(Vector3(-.368,1.486,-.739),Vector3(1.93,1.12,.15),timber,.048)
	for i in 2:
		pane(Vector3(-.82+.89*i,1.501,-.607),.765,.812)
	for s in [-1,1]:
		var x:float=-.393+1.079*s
		soft(Vector3(x,1.50,-.426),Vector3(.146,1.122,.711),trim,.052)
		for y in range(3):shape("box",Vector3(x,1.244+.214*y,-.065),Vector3(.141,.094,.035),cream)
		soft(Vector3(x,2.067,-.339),Vector3(.178,.131,.97),MAPLE)
		pendant(Vector3(x,2.021,.096))
		# Sloping glazed end panels frame the stock without covering the lane.
		var e:=Vector3(x,1.173,.358)
		soft(e,Vector3(.095,.377,.619),AQUA,.024)
		soft(e+Vector3.UP*.184,Vector3(.129,.066,.703),cream,.025)
		for j in 3:
			shape("box",e+Vector3(.056*s,.016,(j-1)*.257),Vector3(.048,.337,.047),BRASS)
	if stage<4:return
	# Additional storey set well behind the old canopy, with lookouts either
	# side of the enamel emblem. This changes the silhouette from all angles.
	soft(Vector3(-.379,2.158,-.771),Vector3(2.16,.684,.448),trim.lightened(.14))
	for s in [-1,1]:
		pane(Vector3(-.382+.77*s,2.241,-.546),.46,.449)
		soft(Vector3(-.382+1.044*s,2.127,-.51),Vector3(.13,.722,.124),MAPLE)
	# A raised clerestory is visible from the path above the carved sign.
	soft(Vector3(-.38,2.642,-.721),Vector3(2.226,.558,.606),trim.darkened(.165))
	for i in 4:
		pane(Vector3(-1.164+.522*i,2.694,-.396),.424,.382)
	for s in [-1,1]:
		var sill:=Vector3(-.38+s*.824,2.523,-.281)
		soft(sill,Vector3(.622,.147,.219),cream,.037)
		for j in 3:
			var blossom:=sill+Vector3((j-1)*.167,.106,.009)
			shape("petal",blossom,Vector3(.246,.161,.192),MOSS)
			shape("petal",blossom+Vector3.UP*.063,Vector3(.124,.105,.115),ROSE if j%2 else SUN)
	if stage==4:
		soft(Vector3(-.369,2.994,-.745),Vector3(2.443,.181,.863),ICE if region==2 else tile,.084)
		soft(Vector3(-.369,2.935,-.328),Vector3(2.407,.102,.107),cream)
		return
	soft(Vector3(-.379,3.019,-.771),Vector3(1.399,.314,.421),trim)
	tiled(Vector3(-.382,3.331,-.782),2.441,1.094)
	pennant(Vector3(-.375,3.443,-.765),trim)
	flue(Vector3(-1.021,3.082,-.811))
	var badge:=Vector3(-.375,3.032,-.281)
	disk(badge,.242,.112,BRASS,FACE)
	disk(badge+Vector3.BACK*.077,.197,.073,trim,FACE)
	flare(badge+Vector3.BACK*.126,.149,cream)
	for s in [-1,1]:
		var edge:float=s*1.16-.38
		soft(Vector3(edge,1.965,-.732),Vector3(.204,.783,.201),cream)
		disk(Vector3(edge,2.394,-.733),.133,.116,BRASS)

func workshop_back(id:String,stage:int)->void:
	var w:float={"mill":1.943,"jam":1.718,"hive":2.24,"kettle":2.124,"perfume":2.104,"coffee":1.162}[id]
	var h:float={"mill":2.11,"jam":1.87,"hive":1.78,"kettle":1.94,"perfume":2.29,"coffee":1.77}[id]
	var behind:float=-.79 if id=="hive" else (-.452 if id=="coffee" else -.634)
	var deck:=Vector3(0,.088,behind*.12)
	soft(deck,Vector3(w+.175,.113,absf(behind)*1.99),MAPLE,.053)
	soft(deck+Vector3(0,.06,0),Vector3(w+.134,.083,absf(behind)*1.96),trim,.031)
	var b:=Vector3(w*.5,.239,behind*.26)
	var accent:Color=SUN if id in ["hive","kettle"] else ROSE
	# The side material rack is separate from the belt in front.
	soft(b,Vector3(.44,.286,.578),timber)
	soft(b+Vector3.UP*.158,Vector3(.477,.068,.601),cream,.029)
	if id in ["jam","kettle"]:
		jar(b+Vector3(.025,.205,.112),CORAL if id=="jam" else Color("#f29a12"),true)
		jar(b+Vector3(-.04,.205,-.139),Color("#ff9941"),false)
	elif id=="coffee":
		disk(b+Vector3.UP*.231,.14,.129,BRASS)
		for i in 3:disk(b+Vector3.UP*(.332+i*.041),.13,.052,IVORY)
	else:
		pot(b+Vector3.UP*.192,.98,accent)
	if stage<3:return
	for s in [-1,1]:
		var p:=Vector3(s*(w*.5-.064),0,behind)
		soft(p+Vector3.UP*h*.5,Vector3(.121,h,.127),timber)
		soft(p+Vector3.UP*.359,Vector3(.175,.532,.175),trim)
		disk(p+Vector3.UP*h,.107,.099,BRASS)
		shape("round",p+Vector3.UP*(h+.139),Vector3.ONE*.197,cream)
	soft(Vector3(0,h-.077,behind),Vector3(w,.152,.162),timber,.039)
	# Outriggers and a scalloped awning sit above the moving equipment.
	for i in 7:
		var col:=trim if i%2==0 else cream
		var point:=Vector3((i-3)*w*.15,h+.026,behind+.229)
		shape("box",point,Vector3(w*.15,.093,.531),col,Vector3(.224,0,0))
		shape("petal",point+Vector3(0,-.076,.248),Vector3(w*.164,.166,.11),col)
	for i in 5:
		var x:float=w*(i-2)/6.
		var cord:=Vector3(x,h-.122,behind+.096)
		var tone:Color=trim if i%2 else cream
		var left:=cord+Vector3.LEFT*w*.071
		var right:=cord+Vector3.RIGHT*w*.071
		var tip:=cord+Vector3.DOWN*(.141+.05*(i%2))
		triangle(left,tip,right,tone)
		triangle(left,right,tip,tone)
	if stage<4:return
	soft(Vector3(0,h*.48,behind-.105),Vector3(w-.096,h*.93,.146),cream)
	for s in [-1,1]:
		pane(Vector3(s*w*.221,h*.592,behind-.023),w*.34,h*.43)
		soft(Vector3(s*w*.442,h*.423,behind-.013),Vector3(.056,h*.831,.058),trim)
	var rim:=Vector3(0,h+.053,behind-.044)
	soft(rim+Vector3.UP*.19,Vector3(w+.014,.493,.528),trim,.051)
	for s in [-1,1]:
		pane(rim+Vector3(w*.267*s,.237,.28),w*.381,.374)
	if stage==4:
		soft(rim+Vector3.UP*.497,Vector3(w+.193,.184,.733),tile,.078)
		soft(rim+Vector3(0,.439,.352),Vector3(w+.178,.076,.057),cream,.021)
		return
	rim.y+=.537
	soft(rim,Vector3(w*.785,.251,.435),trim)
	tiled(rim+Vector3.UP*.282,w+.29,.879)
	var emblem:=rim+Vector3(.074,.028,.308)
	match id:
		"jam","coffee":
			flue(rim+Vector3(-.267*w,.138,-.08))
			if id=="jam":ribbon(emblem,.162,BRASS)
			else:disk(emblem,.139,.089,BRASS,FACE)
		"hive","kettle":
			honeycomb(emblem,.191)
			bee(rim+Vector3(.16,.612,-.02),1.51)
			# The honey works have a copper vessel, the apiary a straw skep.
			var urn:=rim+Vector3(-.331*w,.144,-.031)
			if id=="kettle":
				disk(urn+Vector3.UP*.183,.231,.479,COPPER)
				for y in [.131,.419]:disk(urn+Vector3.UP*y,.244,.056,BRASS)
				shape("round",urn+Vector3.UP*.442,Vector3(.443,.302,.44),SUN)
				disk(urn+Vector3.UP*.609,.065,.108,INK)
			else:
				for i in 5:disk(urn+Vector3.UP*(.108+.089*i),.256-.009*i*i,.122,SUN if i%2==0 else BRASS)
				disk(urn+Vector3(0,.183,.245),.067,.065,INK,FACE)
		"mill","perfume":
			herb(rim+Vector3(.01,.451,0),.75)
			peony(rim+Vector3(.01,.667,0),.211,ROSE if id=="mill" else IRIS)
			flare(emblem,.162,IVORY)
	soft(Vector3(.5*w+.047,h*.812,behind+.184),Vector3(.119,.096,.611),BRASS,.028)
	pendant(Vector3(.5*w+.047,h*.799,behind+.396))

func scaffold()->void:
	for s in [-1,1]:
		var p:=Vector3(s*1.19,0,-.551)
		for z in [0.,1.092]:
			bar(p+Vector3.BACK*z,p+Vector3(0,2.07,z),.087,Color("#e7ad6a"))
			for h in [.146,1.051,1.82]:
				disk(p+Vector3(0,h,z),.076,.105,BRASS)
		for i in 4:
			soft(p+Vector3(0,.349+i*.416,.546),Vector3(.118,.081,1.14),OAK,.023)
		bar(p+Vector3(0,.27,0),p+Vector3(0,1.755,1.092),.073,cream)
		bar(p+Vector3(0,.27,1.092),p+Vector3(0,1.755,0),.073,cream)
	for y in [.626,1.813]:
		soft(Vector3(0,y,-.55),Vector3(2.563,.115,.274),OAK,.046)
	soft(Vector3(0,.241,.668),Vector3(2.39,.175,.094),BRASS,.035)
	for i in 9:
		shape("box",Vector3((i-4)*.26,.24,.723),Vector3(.096,.168,.021),INK,Vector3(0,0,-.42))

func cart()->void:
	soft(Vector3(0,.363,0),Vector3(.761,.225,.811),BLUE)
	soft(Vector3(0,.513,0),Vector3(.803,.109,.842),MAPLE)
	for s in [-1,1]:
		bar(Vector3(s*.23,.219,.026),Vector3(.292*s,.777,.852),.066,BRASS)
	soft(Vector3(0,.811,.873),Vector3(.734,.101,.116),INK,.041)

func boards()->void:
	for i in 3:
		soft(Vector3((i-1)*.178,.061,0),Vector3(.162,.11,1.009),OAK.lightened(i*.092),.029)
	for s in [-1,1]:
		soft(Vector3(0,.104,s*.301),Vector3(.552,.057,.064),INK,.018)

func wheel()->void:
	disk(Vector3.ZERO,.228,.119,INK,Vector3(0,0,PI/2))
	for s in [-1,1]:
		disk(Vector3.RIGHT*s*.069,.17,.037,BRASS,Vector3(0,0,PI/2))
		for j in 3:
			shape("box",Vector3.RIGHT*s*.092,Vector3(.012,.036,.311),cream,Vector3(j*PI/3.,0,0))
		disk(Vector3.RIGHT*s*.1,.058,.039,INK,Vector3(0,0,PI/2))

func helmet()->void:
	turned(Vector3.ZERO,[.48,.57,.60,.644,.577,.824,.496,.953,.236,1.074,0.,1.084],Color("#ffaa19"))
	soft(Vector3(0,.648,.25),Vector3(1.133,.102,.971),BRASS,.047)
	soft(Vector3(0,1.003,0),Vector3(.154,.204,.613),SUN,.068)
	disk(Vector3(0,.827,.542),.111,.055,IVORY,FACE)
	shape("box",Vector3(0,.828,.581),Vector3(.136,.052,.025),CORAL)
	shape("box",Vector3(0,.828,.581),Vector3(.052,.136,.025),CORAL)

func hammer()->void:
	bar(Vector3.ZERO,Vector3.UP*.443,.064,INK)
	soft(Vector3(0,.409,0),Vector3(.331,.139,.156),STEEL,.045)
	soft(Vector3(-.171,.408,0),Vector3(.068,.192,.192),MAPLE,.031)

func sparks()->void:
	for i in 8:
		var a:=i*TAU/8.
		var pos:=Vector3(cos(a)*1.059,.44+.238*(i%2),sin(a)*.764)
		shape("round",pos,Vector3(.097,.284,.073),SUN)
		shape("round",pos,Vector3(.272,.091,.077),cream)
