extends "res://scripts/ranch_art.gd"
## Open-front rooms use the original deck and its service counter. The
## viewport changes only the visible assembly, never the navigation body.
const TAILOR:=Color("#487e6b")
const BARK:=Color("#744232")
const TILE:=Color("#ead3a5")
const CERAMIC:=Color("#64a7b3")
const LINEN:=Color("#ffefd6")
const ROSE:=Color("#bd526a")
const PAINT:=[Color("#bd526a"),Color("#518873"),Color("#835498")]
const THREAD:=[Color("#cf5974"),Color("#f9bd45"),Color("#79bfc2"),Color("#628c65"),Color("#d6895e"),Color("#8063aa")]
static var baked:={}
const WorkshopFolio=preload("res://scripts/folio.gd")

static func furnish(room:MeshInstance3D,key:int)->MeshInstance3D:
	# Leave the service counter, order crates and working forecourt intact.
	var station:=WorkshopFolio.place(room,25,key-6,2.52,Vector3(0,.158,-.932))
	station.scale=Vector3(1.,.77,1.14)
	return station

static func asset_for(key:int,window:bool)->Mesh:
	var hash_id:=key+20*int(window)
	if not baked.has(hash_id):
		var builder=load("res://scripts/shop_rooms.gd").new()
		if window:builder.panels(key)
		else:builder.cutaway(key)
		baked[hash_id]=builder.finish()
	return baked[hash_id]

func panels(key:int)->void:
	var common:=key<6
	var width:=1.18 if common else (1.096 if key==11 else .989)
	var height:=1.44 if common else 1.25
	var z:=1.84 if common else (.16 if key==11 else .605)
	for side in [-1,1]:
		for x in [-1,1]:
			for y in [-1,1]:
				var w:=.432 if common else .529
				soft(Vector3(side*width+x*(.25 if common else .30),height+.245*y,z),w,.41,.018,.012,Color("#ffe099") if y==1 else Color("#ffb957"))
		var pos:=Vector3(side*(2.08 if common else (2.26 if key==11 else 2.04)),height,0 if common else -.97)
		for a in [-1.,1.]:
			shape("box",pos+Vector3.BACK*(.257*a),Vector3(.022,.79 if common else .705,.41),Color("#ffcf77"))

func cutaway(key:int)->void:
	var village:=key<6
	var paint:Color=PAINT[key-2] if village else Color(COLORS[key-6])
	var back:=-1.60 if village else -1.92
	var front:=1.67 if village else (-.03 if key==11 else .43)
	var floor_y:=.24 if village else .14
	var center:=Vector3(0,floor_y,(front+back)*.5)
	var depth:=front-back
	if village:
		soft(Vector3(0,.12,0),4.18,.24,3.54,.12,BARK)
		soft(Vector3(0,.10,1.98),1.37,.19,.52,.06,WOOD)
	else:shop(key-6,true)
	for j in 9:
		var col:=TILE if j%2==1 else TILE.darkened(.052)
		shape("box",center+Vector3(0,.005,(j-4)*depth/9.),Vector3(3.84,.026,depth/9.-.009),col)
	soft(Vector3(0,floor_y+.95,back),4.06,1.90,.17,.053,LINEN)
	soft(Vector3(0,floor_y+1.91,back),4.11,.119,.226,.03,BARK)
	soft(Vector3(0,floor_y+.31,back+.081),3.88,.62,.084,.013,paint)
	for side in [-1,1]:
		var brim:=center+Vector3(1.927*side,.247,0)
		soft(brim,.183,.494,depth,.043,paint)
		soft(brim+Vector3.UP*.26,.222,.122,depth+.07,.04,BARK)
		soft(Vector3(1.93*side,floor_y+.99,back),.191,1.98,.24,.051,BARK)
		if village:soft(Vector3(side*1.308,.45,front),1.30,.411,.19,.04,paint)
	# Ribbed hanging brass lamps at both ends of a polished shelf.
	for i in 2:
		var peg:=Vector3(-1.5+3.*i,floor_y+1.86,back+.47)
		rod(peg+Vector3.FORWARD*.44,peg,.055,BARK)
		rod(peg,peg+Vector3.DOWN*.25,.04,INK)
		orb(peg+Vector3.DOWN*.33,.354,.201,.354,GOLD)
		orb(peg+Vector3.DOWN*.412,.201,.195,.207,LINEN)
	if not village:return
	var shelf:=Vector3(0,floor_y+1.13,back+.19)
	soft(shelf,3.52,.109,.412,.03,BARK)
	for i in 7:
		var p:=shelf+Vector3((i-3)*.417,.058,0)
		if key==3:spool(p,i,.72)
		elif key==4:bucket(p,i,.59)
		else:product([0,2,3,7,9,10,6,0,8,9,10,3][key],p,.68)
	var rug:=center+Vector3(0,.025,.80)
	soft(rug,1.54,.024,1.33,.16,paint)
	for i in [-1,1]:
		soft(rug+Vector3.RIGHT*i*.634+Vector3.UP*.013,.04,.021,1.19,.015,LINEN)
	match key:
		2:tea_room(back,floor_y)
		3:tailors(back,floor_y)
		4:florist(back,floor_y)


func table(at:Vector3,w:float,d:float,dye:Color)->Vector3:
	soft(at+Vector3.UP*.308,w-.12,.616,d-.12,.065,dye)
	soft(at+Vector3.UP*.637,w,.103,d,.052,LINEN)
	for i in [-1,1]:
		soft(at+Vector3(i*w*.322,.438,d*.5-.057),.114,.061,.05,.024,GOLD)
	return at+Vector3.UP*.69

func tea_room(z:float,y:float)->void:
	var deck:=table(Vector3(-.2,y,z+.59),2.71,.766,ROSE)
	# Espresso machine, pastry stand and a brass bell.
	soft(deck+Vector3(-.75,.181,0),.686,.358,.44,.066,MARINE)
	soft(deck+Vector3(-.75,.32,.196),.611,.122,.252,.04,BARK)
	for i in 2:
		shape("post",deck+Vector3(-.85+i*.215,.092,.294),Vector3(.124,.164,.124),FUR)
	shape("post",deck+Vector3(.30,.109,0),Vector3(.10,.22,.11),WOOD)
	shape("post",deck+Vector3(.30,.22,0),Vector3(.74,.054,.74),FUR)
	product(8,deck+Vector3(.30,.25,0),1.1)
	orb(deck+Vector3(1.,.092,0),.21,.19,.22,GOLD)
	for side in [-1,1]:
		var at:=Vector3(1.188*side,y,.41*side+.31)
		shape("post",at+Vector3.UP*.35,Vector3(.145,.664,.145),BARK)
		shape("post",at+Vector3.UP*.68,Vector3(.935,.096,.935),WOOD)
		orb(at+Vector3.UP*.73,.773,.038,.773,FUR)
		product(10 if side==1 else 8,at+Vector3.UP*.753,.87)
		for j in [-1,1]:
			if at.z<0 and j<0:continue
			var chair:=at+Vector3(0,.207,j*.592)
			shape("post",chair,Vector3(.205,.416,.205),BARK)
			orb(chair+Vector3.UP*.223,.503,.163,.451,ROSE)

func spool(p:Vector3,i:int,s:float)->void:
	for h in [.044,.443]:shape("post",p+Vector3.UP*h*s,Vector3(.332,.081,.332)*s,BARK)
	shape("post",p+Vector3.UP*.243*s,Vector3(.29,.343,.29)*s,THREAD[i%6])

func tailors(z:float,y:float)->void:
	var desk:=table(Vector3(-.795,y,z+.996),1.9,.945,TAILOR)
	# Cast iron sewing machine with an open throat, pulley and needle.
	soft(desk+Vector3.UP*.063,1.14,.127,.53,.06,INK)
	soft(desk+Vector3(.328,.316,0),.259,.637,.301,.073,INK)
	soft(desk+Vector3(0,.562,0),.911,.231,.32,.068,INK)
	rod(desk+Vector3(-.343,.149,0),desk+Vector3(-.343,.61,0),.041,GOLD)
	shape("post",desk+Vector3(.475,.494,0),Vector3(.444,.085,.444),WOOD,Vector3(0,0,PI*.5))
	soft(desk+Vector3(-.28,.129,.232),.465,.024,.645,.016,ROSE)
	for i in 3:spool(desk+Vector3(.764,0,.26-.25*i),i,.72)
	var stand:=Vector3(1.07,y,.12)
	shape("post",stand+Vector3.UP*.72,Vector3(.096,1.444,.096),BARK)
	orb(stand+Vector3.UP*.048,.59,.133,.59,WOOD)
	orb(stand+Vector3.UP*1.04,.614,.851,.371,ZINC)
	orb(stand+Vector3.UP*.721,.81,.432,.622,TAILOR)
	soft(stand+Vector3(0,.906,0),.638,.125,.451,.05,GOLD)
	orb(stand+Vector3.UP*1.49,.192,.197,.191,GOLD)
	for j in 4:
		var p:=Vector3(-1.32+j*.20,y+.225,1.03)
		shape("post",p,Vector3(.212,.66,.212),THREAD[j],Vector3(.2,.3,-.24))

func bucket(p:Vector3,i:int,s:float)->void:
	shape("post",p+Vector3.UP*.169*s,Vector3(.388,.336,.388)*s,CERAMIC)
	for j in 3:
		var at:=p+Vector3(.16*(j-1),.638+.075*sin(j*9.),.045*j)*s
		rod(p+Vector3.UP*.217*s,at,.036*s,LEAF)
		orb(at,.211*s,.20*s,.225*s,THREAD[(i+j)%6])
		orb(at+Vector3.UP*.082*s,.105*s,.071*s,.107*s,STRAW)

func florist(z:float,y:float)->void:
	var bench:=table(Vector3(0,y,z+.626),2.884,.832,Color("#8e639c"))
	for j in 4:bucket(bench+Vector3((j-1.5)*.686,0,0),j,.899)
	for side in [-1,1]:
		for j in 3:
			var at:=Vector3(side*1.36,y,j*.56)
			orb(at+Vector3.UP*.218,.506,.521,.52,MARINE)
			rod(at+Vector3.UP*.284,at+Vector3.UP*.91,.06,LEAF)
			rosette((j+int(side+1))%3,at+Vector3.UP*.982,.732)

func caddy(p:Vector3,i:int)->void:
	soft(p+Vector3.UP*.18,.278,.358,.223,.032,MARINE if i%2 else ROSE)
	soft(p+Vector3.UP*.36,.285,.054,.238,.02,GOLD)
	orb(p+Vector3(0,.18,.108),.13,.124,.019,LINEN)

func kitchen(i:int,hue:Color,z:float,y:float)->void:
	var at:=Vector3(-1.017,y,z+.866)
	var east:=table(Vector3(.678,y,z+.834),1.761,.852,hue.darkened(.076))
	for k in 2:product(i,east+Vector3(.353-.71*k,0,.011),1.09)
	match i:
		6,11:
			soft(at+Vector3.UP*.406,1.27,.815,1.03,.095,BRICK if i==6 else INK)
			soft(at+Vector3(0,.392,.512),.87,.557,.068,.07,INK if i==6 else CERAMIC)
			for j in 4:orb(at+Vector3(-.313+j*.20,.308,.565),.174,.198+.16*(j%2),.15,STRAW if j%2 else BERRY)
			if i==6:
				orb(at+Vector3.UP*.804,1.31,.739,1.07,BRICK)
				soft(at+Vector3(0,.166,.624),1.12,.133,.313,.046,BARK)
				product(6,at+Vector3(0,.248,.761),.9)
			else:
				shape("post",at+Vector3.UP*1.02,Vector3(.806,.397,.806),BARK)
				orb(at+Vector3.UP*1.23,.862,.145,.875,ZINC)
				orb(at+Vector3.UP*1.32,.161,.152,.168,INK)
		7,9:
			shape("post",at+Vector3.UP*.419,Vector3(1.112,.805,1.112),WOOD)
			for h in [.133,.604,.821]:
				shape("post",at+Vector3.UP*h,Vector3(1.133,.075,1.133),BARK)
			shape("post",at+Vector3.UP*.843,Vector3(1.016,.071,1.016),LINEN if i==7 else STRAW)
			rod(at+Vector3(.13,.617,0),at+Vector3(.451,1.377,0),.094,BARK)
			if i==9:
				for j in 4:spool(Vector3(-1.15+j*.534,y,.016),j,.82)
		8:
			for j in 3:
				var tier:=Vector3(1.141-.233*j,.302,1.141-.233*j)
				var p:=at+Vector3.UP*(.158+j*.309)
				shape("post",p,tier,LINEN if j!=1 else ROSE)
				for k in 9:
					orb(p+Vector3(cos(k*TAU/9.)*tier.x*.429,.15,sin(k*TAU/9.)*tier.x*.429),.123,.133,.119,BERRY if j%2==0 else FUR)
			product(9,at+Vector3.UP*.912,.86)
		10:
			var bench:=table(at,1.073,1.031,TAILOR)
			product(10,bench,1.54)
			for j in 4:caddy(Vector3(-.932+j*.415,y,.055),j)
