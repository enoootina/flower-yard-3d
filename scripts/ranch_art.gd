extends "res://scripts/heirloom.gd"
## Fixed scenery is baked once per species or recipe. Animals hinge their heads
## at the base of the neck and rotate opposite pairs of feet independently.
const Pelt27=preload("res://scripts/pelt27.gd")
const Eaves26=preload("res://scripts/eaves26.gd")
const INK:=Color("#453432")
const FUR:=Color("#fff5db")
const PEACH:=Color("#f49781")
const STRAW:=Color("#efbd53")
const BRICK:=Color("#ca6347")
const ZINC:=Color("#85bfbf")
const LAWN:=Color("#a3c957")
const COLORS:=["#ca5743","#238d7e","#df86a3","#eb9a3e","#6ca75a","#5796bd"]
const COAT:=["#fff6dd","#bb5025","#fbdfb3","#b66b36","#ae8874"]
const HIPS:=[.48,.29,.41,.42,.24]
const NECK:=[Vector3(0,.71,.43),Vector3(0,.53,.21),Vector3(0,.59,.37),Vector3(0,.69,.34),Vector3(0,.37,.22)]
static var ranch_meshes:={}
static func asset(key:String,k:=0,lv:=0)->Mesh:
	var id:="%s_%d_%d"%[key,k,lv]
	if not ranch_meshes.has(id):
		var a=load("res://scripts/ranch_art.gd").new()
		match key:
			"pen":a.pasture(k)
			"awning":a.shelter(k,lv)
			"body":a.animal_body(k)
			"head":a.animal_head(k)
			"feet":a.feet(k,lv)
			"forage":a.field()
			"crop":a.forage()
			"counter":a.shop(k)
			"tray":a.tray()
			"ready":a.ready_crate(k)
			"work":a.work(k)
			"lamp":a.glint()
			"feed":a.feed()
			"heart":a.heart()
		ranch_meshes[id]=a.finish()
		if key in ["body","head","feet"]:Pelt27.outfit(ranch_meshes[id],k,0 if key=="body" else 1)
		if key in ["awning","counter"]:Market26.glaze(ranch_meshes[id])
	return ranch_meshes[id]

# Continuous markings live on the hide. A calf can nod and a shepherd
# can walk around the pen without seeing a second shell cut the body.
func hide_oval(p:Vector3,size:Vector3,hue:Color,species:int,face:=false)->void:
	var radius:=size*.5
	var first:=verts.size()
	var sides:=28 if species==0 else 20
	var rows:=16 if species==0 else 12
	for i in range(rows+1):
		var angle:=lerpf(-1.568,1.568,float(i)/rows)
		var arc:=cos(angle)
		for j in sides:
			var t:=TAU*j/sides
			var n:=Vector3(cos(t)*arc,sin(angle),sin(t)*arc)
			var c:=hue
			var x:=absf(n.x)
			if species==0:
				if face:
					var d:=Vector2((x-.48)/.34,(n.y-.233)/.5)
					var m:=d.length()+.123*sin(14.*n.y)+.076*sin(19.*n.x)
					c=c.lerp(INK,(1.-smoothstep(.85,1.19,m))*smoothstep(.21,.56,n.z))
				else:
					var a:=Vector2((n.z+.53)/.372,(n.y-.29)/.734)
					var b:=Vector2((n.z-.292)/.302,(n.y-.481)/.699)
					var m:=minf(a.length(),b.length())+.108*sin(14.*n.z)+.094*sin(11.*n.y)
					c=c.lerp(INK,1.-smoothstep(.889,1.18,m))
			elif species==3:
				var clear:=smoothstep(.162,.239,-n.y+.102*cos(n.z*5.)) if not face else 1.-smoothstep(.068,.234,x)
				c=c.lerp(FUR,.85*clear)
			elif species==4:
				var clear:=1.-smoothstep(.11,.442,x) if face else smoothstep(.267,.537,n.z)
				c=c.lerp(FUR,.806*clear)
			verts.append(p+n*radius)
			normals.append((n/radius).normalized())
			colors.append(c.darkened(.097*(1.-n.y)))
		if i:join_hide(first+(i-1)*sides,sides)

func join_hide(first:int,sides:int)->void:
	for j in sides:
		var a:=first+j
		var b:=first+(j+1)%sides
		indices.append_array(PackedInt32Array([a,b,a+sides,b,b+sides,a+sides]))

func antler(at:Vector3,side:float,goat:bool)->void:
	var first:=verts.size()
	for i in 12:
		var t:=i/11.
		var arc:=t*(1.9 if goat else 1.28)
		var p:=Vector3(.269*side*(1.-cos(arc)),.211*sin(arc),-.14*t)
		if not goat:p=Vector3(.113*side*sin(arc),.196*t,-.053*t)
		var d:=Vector3(.269*side*1.9*sin(arc),.211*1.9*cos(arc),-.14).normalized() if goat else Vector3(.116*side*cos(arc),.196,-.053).normalized()
		var right:=d.cross(Vector3.BACK).normalized()
		var along:=right.cross(d)
		var width:float=(.068 if goat else .07)*(1.-.973*pow(t,1.483))
		for j in 9:
			var a:=j*TAU/9.
			var n:=right*cos(a)+along*sin(a)
			verts.append(at+p+n*width)
			normals.append((n+d*t*.267).normalized())
			var shade:Color=DARK.lerp(INK,t) if goat else WOOD.lerp(FUR,.26+.74*t)
			colors.append(shade.darkened(.105 if i%2==1 else .018))
		if i:join_hide(first+(i-1)*9,9)

func animal_body(k:int,shade:=Color.WHITE,young:=false)->void:
	var coat:=shade if young else Color(COAT[k])
	var size:Vector3=[Vector3(.88,.81,1.31),Vector3(.54,.51,.64),Vector3(.91,.82,1.16),Vector3(.67,.67,1.03),Vector3(.57,.53,.79)][k]
	var p:Vector3=Vector3.UP*(HIPS[k]+.18)
	hide_oval(p,size,coat,k)
	match k:
		0:
			if not young:orb(p+Vector3(0,-.331,-.23),.44,.22,.46,PEACH)
			rod(p+Vector3(0,.14,-.57),p+Vector3(.11,-.23,-.68),.065,coat)
			orb(p+Vector3(.1,-.28,-.68),.13,.22,.12,INK)
		1:
			for i in 3:
				orb(p+Vector3(.106*(i-1),.115,-.25),.15,.42,.13,Color("#bf663b") if i!=1 else INK,Vector3(-.66,0,(1-i)*.32))
			for s in [-1,1]:
				orb(p+Vector3(.237*s,.026,0),.14,.28,.435,Color("#f4bc6e"),Vector3(.36,0,0))
				for i in 5:
					orb(Vector3(.248*s,.432+.022*i,.087-.071*i),.111,.176,.283,STRAW.lerp(coat,.156*i),Vector3(.517,0,0))
					orb(Vector3(.257*s,.503+.026*i,.072-.064*i),.118,.133,.188,WOOD,Vector3(.418,0,0))
		2:
			for i in 8:
				var a:=i*TAU/8.
				for j in 3:
					var f:=Vector3(.33*cos(a),.281*sin(a),.31*(j-1))
					orb(p+f,.41,.41,.38,(coat if young else FUR).darkened(.06*(j%2)))
					var tuft:=p+f+Vector3(.117*cos(a+.291),.114*sin(a+.291),.045)
					orb(tuft,.222,.242,.212,coat if young else FUR)
			orb(p+Vector3(0,.04,-.58),.24,.24,.24,FUR)
		3:
			orb(p+Vector3(.0,.11,.21),.55,.65,.59,coat)
			orb(p+Vector3(0,.23,-.48),.17,.397,.21,FUR,Vector3(-.84,0,0))
			orb(p+Vector3(.0,.271,-.074),.45,.125,.702,DARK)
		4:
			orb(p+Vector3(0,.082,-.345),.29,.29,.29,FUR)
			for side in [-1,1]:orb(p+Vector3(.182*side,-.08,-.14),.26,.372,.38,coat)

func feet(k:int,pair:int)->void:
	var fur:=Color(COAT[k])
	var h:float=HIPS[k]-.066
	var w:float=[.17,.066,.136,.112,.12][k]
	for sign_x in [-1.,1.]:
		if k==1 and sign_x!=(1. if pair==0 else -1.):continue
		var front:float=sign_x if pair==0 else -sign_x
		var p:=Vector3(sign_x*[.226,.114,.216,.16,.133][k],0,front*[.37,0,.276,.29,.186][k])
		var first:=verts.size()
		var rows:=[[-1.058,.389],[-.91,.411],[-.755,.48],[-.59,.439],[-.323,.591],[-.151,.648],[.039,.693],[.28,.573],[.367,.176]]
		for i in rows.size():
			var row=rows[i]
			for j in 10:
				var a:=TAU*j/10.
				var n:=Vector3(cos(a),0,sin(a))
				var bend:float=h*(.042 if front<0 else -.029)*sin(row[0]*PI)
				verts.append(p+Vector3(0,h*row[0],bend)+n*w*row[1])
				normals.append((n+Vector3.UP*(.189 if i>5 else -.116)).normalized())
				var tone:Color=GOLD if k==1 else (fur.lerp(FUR,smoothstep(.35,.839,-row[0])) if k in [3,4] else fur)
				colors.append(tone.darkened(.114-.067*n.z))
			if i:join_hide(first+(i-1)*10,10)
		var base:=p+Vector3(0,-h,.028)
		if k==4:
			orb(base,.16,.128,.241,FUR)
			for j in 3:orb(base+Vector3((j-1)*.041,-.015,.082),.058,.082,.101,FUR)
		elif k==1:
			orb(base,.082,.071,.11,GOLD)
			for j in 3:orb(base+Vector3(.034*(j-1),-.013,.054),.031,.034,.125,GOLD,Vector3(0,.41*(j-1),0))
		else:
			orb(base,w*1.205,.133,w*1.337,INK)
			for s in [-1,1]:
				orb(base+Vector3(.224*s*w,-.016,.364*w),w*.664,.099,w*.792,INK.lightened(.084))

func animal_head(k:int,shade:=Color.WHITE,young:=false)->void:
	var coat:=shade if young else Color(COAT[k])
	var size:float=[.763,.393,.543,.499,.538][k]
	var at:=Vector3(0,size*.28,size*.25)
	hide_oval(at,Vector3(size,size*.91,size*.887),Color("#e4baa1") if k==2 else coat,k,true)
	if k==2:
		for j in 12:
			var angle:=j*TAU/12.
			var p:=at+Vector3(cos(angle)*.237,sin(angle)*.201,.047)
			orb(p,.167,.168,.192,FUR.darkened(.055*(j%3)))
	if k==3:
		orb(at+Vector3(0,-.11,-.15),.425,.56,.47,coat,Vector3(.41,0,0))
		orb(at+Vector3(0,-.21,.17),.148,.278,.159,FUR)
	if k in [0,2,3]:
		orb(at+Vector3(0,-.16*size,.36*size),size*.733,size*.41,size*.456,PEACH if k==0 else FUR if k==3 else Color('#d4a08b'))
		for s in [-1,1]:
			orb(at+Vector3(.146*s,-.144,.558)*size,.105*size,.077*size,.05*size,INK)
		if k==2:
			for i in 3:orb(at+Vector3(.143*(i-1),.205,.014),.219,.205,.28,FUR)
		for j in 5:
			var u:float=(j-2.)*.065
			orb(at+Vector3(u,.41,.159)*size,(.119+.007*j)*size,size*.228,size*.222,FUR.darkened(.062*(j%2)),Vector3(.26,.17,-.417+j*.149))
		var cord:=Vector3(0,-size*.074,.0)
		orb(cord,size*.854,.095,size*.781,BERRY if k==0 else MARINE)
		var chime:=Vector3(0,-size*.312,size*.536)
		rod(cord+Vector3.BACK*size*.225,chime,.045,DARK)
		rod(at+Vector3(0,-.183*size,.084*size),chime+Vector3.UP*.021,.065,BERRY if k==0 else MARINE)
		orb(chime,.155,.145,.136,GOLD)
		shape("post",chime+Vector3.DOWN*.039,Vector3(.171,.048,.161),STRAW)
		orb(chime+Vector3.DOWN*.075,.061,.048,.062,INK)
	if k==1:
		if not young:
			for i in 3:orb(at+Vector3(0,.171,.09*(i-1)),.114,.192,.139,BERRY)
		orb(at+Vector3(0,-.09,.135),.128,.168,.104,BERRY)
		orb(at+Vector3(0,-.018,.182),.175,.107,.194,GOLD)
	if k==4:
		for side in [-1,1]:orb(at+Vector3(.074*side,-.053,.188),.152,.152,.15,FUR)
		orb(at+Vector3(0,-.021,.26),.086,.064,.057,PEACH)
	for side in [-1.,1.]:
		if k!=1:
			var ear:=Vector3(.51*side,.203,0)*size
			var turn:=Vector3(0,0,-.25*side)
			if k==4:
				ear=Vector3(.11*side,.343,0)
				if not young:
					turn.z=2.752*side
					ear=Vector3(.275*side,.046,-.016)
				orb(at+ear,.158,.57,.154,coat,turn)
				orb(at+ear+Vector3.BACK*.035,.124,.48,.113,PEACH,turn)
			else:
				orb(at+ear,.43*size,.213*size,.22*size,INK if k<3 else coat,turn)
				orb(at+ear+Vector3.BACK*.055,.28*size,.132*size,.114*size,PEACH,turn)
		var eye:=at+Vector3(.201*side,.105,.369)*size
		orb(eye,.169*size,.20*size,.117*size,Color("#fff9eb"))
		orb(eye+Vector3(-.012*side,.011,.029)*size,.144*size,.18*size,.104*size,Color("#412128"))
		orb(eye+Vector3(-.019*side,.011,.058)*size,.104*size,.14*size,.076*size,Color("#221729"))
		orb(eye+Vector3(.008,.043,.095)*size,.045*size,.051*size,.033*size,FUR)
		orb(eye+Vector3(.013*side,.126,-.045)*size,size*.123,size*.028,size*.052,INK,Vector3(.0,side*.466,-.218*side))
		if k in [0,3] and not young:
			antler(at+Vector3(.277*side,.321,-.084)*size,side,k==3)

func pasture(k:int)->void:
	var tint:=Color(COLORS[k])
	soft(Vector3(0,.032,0),7.16,.063,5.02,.37,LAWN.lerp(tint,.09))
	for i in 15:
		var p:=Vector3(3.12*sin(i*8.01),.08,1.97*cos(i*7.7))
		for j in 3:shape("petal",p+Vector3(.075*(j-1),.03,0),Vector3(.05,.218,.048),LEAF,Vector3(0,0,.46*(1-j)))
		if i%2==0:shape("petal",p+Vector3.UP*.135,Vector3(.109,.095,.109),PALE)
	for side in [-1,1]:
		for i in 5:
			var p:=Vector3((i-2)*1.716,.458,side*2.39)
			soft(p,.16,.814,.16,.025,DARK)
			shape("box",p+Vector3.UP*.39,Vector3(.215,.096,.215),tint)
			if i==4:continue
			for y in [.29,.604]:
				var q:=Vector3(p.x+.858,y,p.z)
				shape("box",q,Vector3(1.686,.152,.094),PALE if i in [1,2] and side==1 else WOOD)
		for z in [-1.17,0,1.17]:
			shape("box",Vector3(3.43*side,.46,z),Vector3(.14,.81,.14),DARK)
		for y in [.29,.604]:shape("box",Vector3(3.43*side,y,0),Vector3(.10,.145,4.76),WOOD)
	soft(Vector3(-2.51,.262,1.75),1.25,.39,.69,.14,DARK)
	soft(Vector3(-2.51,.465,1.75),1.09,.03,.55,.13,Color("#69c8d6"))
	soft(Vector3(2.51,.262,1.75),1.25,.39,.69,.14,DARK)
	soft(Vector3(2.51,.463,1.75),1.08,.03,.53,.11,Color("#9d6c44"))
	soft(Vector3(0,.50,2.411),.9,.75,.115,.07,tint)
	product(k,Vector3(0,.29,2.51),1.083)

func shelter(k:int,lv:int)->void:
	var tint:=Color(COLORS[k]).lightened(lv*.043)
	var anchor:=Vector3(-1.83,.07,-1.62)
	for side in [-1,1]:
		for back in [-1,1]:
			shape("box",anchor+Vector3(1.11*side,.665,.57*back),Vector3(.135,1.33,.135),DARK)
	Eaves26.roof(self,anchor+Vector3.UP*1.201,1.562,2.714,.579,tint,true)
	shape("box",anchor+Vector3(0,.61,-.58),Vector3(2.23,1.19,.10),WOOD)
	for j in lv:
		orb(anchor+Vector3((j-.5*(lv-1))*.363,1.38,.67),.243,.245,.173,GOLD)
	for i in lv+1:
		var p:=Vector3(2.84-(i%2)*.74,.35+(i/2)*.535,-1.79)
		soft(p,.725,.515,.831,.091,STRAW)
		for side in [-1,1]:soft(p+Vector3.RIGHT*.171*side,.062,.54,.832,.015,WOOD)
	if lv>=2:soft(anchor+Vector3(0,.164,0),2.021,.211,1.01,.082,STRAW)
	if lv==3:
		for side in [-1,1]:soft(anchor+Vector3(1.097*side,.933,0),.075,.394,1.054,.015,tint)
func field()->void:
	soft(Vector3(0,.062,0),7.2,.113,4.9,.4,Color("#c59762"))
	for i in 6:
		soft(Vector3((i-2.5)*1.105,.121,0),.927,.143,4.37,.19,Color("#a0714d"))
func forage()->void:
	for row in 6:
		for i in 7:
			var p:=Vector3((row-2.5)*1.105+.071*sin(i*4.+row),.171,(i-3)*.581)
			for j in 3:
				var q:=p+Vector3(.196*(j-1),0,.072*cos(row+i))
				var hue:=STRAW.lightened(.082*((j+row+i)%3))
				shape("petal",q+Vector3.UP*.315,Vector3(.321,.734+.162*sin(i+row),.501),hue,Vector3(0,0,.32*(1-j)))
				shape("petal",q+Vector3(.129,.134,.069),Vector3(.157,.585,.408),LEAF,Vector3(0,0,-.57))
func feed()->void:
	for i in 6:
		orb(Vector3(2.23+(i%3)*.27,.477,1.645+.213*floori(i/3.)),.43,.272,.344,LAWN)
func heart()->void:
	for side in [-1,1]:
		orb(Vector3(.082*side,0,0),.204,.311,.097,Color("#ff436c"),Vector3(0,0,-.63*side))

func product(k:int,p:Vector3,s:float)->void:
	match k:
		0,3:
			shape("post",p+Vector3.UP*.163*s,Vector3(.229,.308,.229)*s,FUR)
			orb(p+Vector3.UP*.301*s,.235*s,.142*s,.231*s,FUR)
			shape("post",p+Vector3.UP*.359*s,Vector3(.128,.132,.128)*s,FUR)
			for y in [.13,.401]:
				shape("post",p+Vector3.UP*y*s,Vector3(.241 if y<.3 else .166,.084,.241 if y<.3 else .166)*s,BERRY if k==0 else MARINE)
		1:
			for i in 3:orb(p+Vector3((i-1)*.144,.156-.046*abs(i-1),0)*s,.191*s,.257*s,.191*s,FUR,Vector3(0,0,(1-i)*.54))
		2,4:
			for i in 5:orb(p+Vector3(.147*cos(i*TAU/5.),.17+.115*sin(i*TAU/5.),0)*s,.239*s,.216*s,.253*s,FUR if k==2 else Color("#ffcfb4"))
			soft(p+Vector3(0,.162,.13)*s,.128*s,.381*s,.047*s,.012*s,BERRY if k==2 else Color("#8779b8"))
		5:
			for i in 4:orb(p+Vector3((i-1.5)*.069,.18+sin(i)*.055,0)*s,.106*s,.38*s,.096*s,STRAW,Vector3(0,0,(1.5-i)*.19))
		6:
			orb(p+Vector3.UP*.142*s,.576*s,.31*s,.27*s,Color("#d4853d"))
			for j in 3:orb(p+Vector3((j-1)*.121,.208,.089)*s,.053*s,.131*s,.068*s,Color("#ffe09a"),Vector3(-.72,0,-.4))
		7:
			soft(p+Vector3.UP*.133*s,.455*s,.267*s,.291*s,.039*s,Color("#ffce39"))
			for i in 4:
				orb(p+Vector3((i-1.5)*.103,.079+(i%2)*.10,.141)*s,.078*s,.072*s,.013*s,COPPER)
		8:
			for i in 3:
				shape("post",p+Vector3.UP*(.06+i*.088)*s,Vector3(.433,.087,.433)*s,PEACH if i==1 else FUR)
			for i in 4:orb(p+Vector3(.138*cos(i*PI*.5),.315,.138*sin(i*PI*.5))*s,.114*s,.117*s,.117*s,BERRY)
		9:
			for i in 2:
				var b:=p+Vector3.RIGHT*(i-.5)*.162*s
				var h:float=(.267+i*.103)*s
				shape("post",b+Vector3.UP*h*.5,Vector3(.16*s,h,.16*s),FUR)
				rod(b+Vector3.UP*h,b+Vector3.UP*(h+.056*s),.021*s,INK)
				orb(b+Vector3.UP*(h+.081*s),.084*s,.141*s,.063*s,GOLD)
		10:
			orb(p+Vector3.UP*.141*s,.437*s,.31*s,.422*s,Color("#a3d664"))
			orb(p+Vector3.UP*.302*s,.266*s,.109*s,.261*s,LEAF)
			orb(p+Vector3.UP*.367*s,.076*s,.081*s,.076*s,PALE)
			rod(p+Vector3.RIGHT*.151*s+Vector3.UP*.123*s,p+Vector3(.318,.258,0)*s,.096*s,Color("#a3d664"))
			for j in 5:
				var a:float=1.2+j*.786
				var b:float=1.2+(j+1)*.786
				rod(p+Vector3(-.186+.116*cos(a),.155+.104*sin(a),0)*s,p+Vector3(-.186+.116*cos(b),.155+.104*sin(b),0)*s,.039*s,FUR)
		11:
			orb(p+Vector3.UP*.045*s,.604*s,.101*s,.492*s,FUR)
			orb(p+Vector3.UP*.13*s,.416*s,.226*s,.371*s,COPPER)
			for side in [-1,1]:
				orb(p+Vector3(.146*side,.22,.077)*s,.113*s,.12*s,.097*s,BERRY)
				orb(p+Vector3(.106*side,.23,-.047)*s,.141*s,.109*s,.215*s,LEAF)
func ready_crate(k:int)->void:
	soft(Vector3(0,.147,0),.824,.28,.548,.046,WOOD)
	for side in [-1.,1.]:soft(Vector3(0,.243,.272*side),.842,.096,.041,.013,DARK)
	product(k,Vector3.UP*.245,1.24)
func work(k:int)->void:
	var dye:=Color(COLORS[k])
	shape("post",Vector3.ZERO,Vector3(.53,.081,.53),GOLD,Vector3(PI*.5,0,0))
	for j in 8:
		var theta:=j*TAU/8.
		soft(Vector3(.317*cos(theta),.317*sin(theta),0),.17,.115,.083,.012,dye,Vector3(0,0,theta))
	orb(Vector3.BACK*.06,.286,.274,.14,FUR)
func glint()->void:
	for i in 4:
		var theta:=i*TAU/4.
		orb(Vector3(.131*cos(theta),.131*sin(theta),0),.297,.113,.085,Color("#fff5a2"),Vector3(0,0,theta))

func shop(k:int,reveal:=false)->void:
	var dye:=Color(COLORS[k])
	var terrace:bool=k==5
	var front:float=.02 if terrace else .465
	var half:float=2.15 if terrace else 1.94
	soft(Vector3(0,.052,0),5.91,.104,4.93,.273,Color("#d79d67"))
	for i in 8:
		shape("box",Vector3(0,.107,.232+i*.307),Vector3(5.58,.01,.027),Color("#be8551"))
	if not reveal:storefront(k,dye,front,half)
	for side in [-1.,1.]:
		var bed:=Vector3(side*2.502,.283,-.457)
		soft(bed,.544,.399,2.161,.168,dye)
		for i in 4:
			orb(bed+Vector3(0,.315,.501*(i-1.5)),.619,.571,.673,LEAF.lightened(i*.043))
			orb(bed+Vector3(.171*side,.59,.501*(i-1.5)),.167,.17,.158,PEACH if i%2 else FUR)
	if terrace:
		for side in [-1.,1.]:
			var table:=Vector3(1.04*side,.112,1.41)
			shape("post",table+Vector3.UP*.357,Vector3(.177,.735,.176),DARK)
			shape("post",table+Vector3.UP*.71,Vector3(1.,.122,1.),WOOD)
			soft(table+Vector3.UP*.773,.675,.029,.677,.018,dye,Vector3(0,.699,0))
			shape("post",table+Vector3.UP*.825,Vector3(.522,.061,.524),FUR)
			orb(table+Vector3(.066,.896,-.325),.091,.23,.079,LEAF)
			orb(table+Vector3(.066,1.032,-.325),.182,.171,.143,PEACH)
	else:
		soft(Vector3(0,.488,1.382),3.291,.765,.733,.072,dye.darkened(.18))
		soft(Vector3(0,.901,1.39),3.462,.138,.839,.047,FUR)
		for i in 2:product(k+6,Vector3(-1.2+i*.682,.964,1.382),.92)
		for side in [-1,1]:
			shape("box",Vector3(side*1.498,1.238,1.25),Vector3(.09,1.277,.093),DARK)

func storefront(k:int,dye:Color,front:float,half:float)->void:
	soft(Vector3(0,1.029,-1.+front*.5),half*2.,1.893,2.+front,.086,Color("#f8dea0"))
	soft(Vector3(0,.28,-1.+front*.5),half*2.+.13,.377,2.1+front,.072,DARK)
	for side in [-1.,1.]:
		var x:float=side*half*.51
		soft(Vector3(x,1.25,front+.03),1.297,1.11,.162,.035,DARK)
		shape("box",Vector3(x,1.25,front+.102),Vector3(1.165,.953,.064),Color("#81cac5"))
		shape("box",Vector3(x,1.25,front+.15),Vector3(1.208,.062,.047),FUR)
		shape("box",Vector3(x,1.25,front+.15),Vector3(.056,1.,.04),FUR)
		shape("box",Vector3(side*half,1.014,front),Vector3(.16,1.822,.189),DARK)
		soft(Vector3(side*half,1.22,-.969),.107,.877,1.21,.035,DARK)
		soft(Vector3(side*half*1.024,1.22,-.969),.096,.734,1.061,.026,ZINC)
		shape("box",Vector3(side*half*1.05,1.22,-.969),Vector3(.05,.765,.068),PALE)
	soft(Vector3(0,.994,front+.113),.896,1.751,.141,.129,dye.darkened(.29))
	orb(Vector3(.278,.919,front+.202),.109,.112,.082,GOLD)
	# A shallow gable, its ridge cap, chimney and two tiers of glazed tiles.
	var pitch:float=[.41,.335,.484,.378,.3,.38][k]
	var ridge_z:float=-.971+.5*front
	var width:float=half*2.+.838
	var depth:float=(1.34+.5*front)/cos(pitch)
	Eaves26.roof(self,Vector3(0,2.033,ridge_z),width,depth*cos(pitch)*2.,sin(pitch)*depth,dye)
	Eaves26.plinth(self,Vector3(0,.284,front+.066),half*2.,9,.314)
	for side in [-1,1]:
		var apex:=Vector3(side*half,2.053+depth*sin(pitch),ridge_z)
		var rear:=Vector3(side*half,1.96,-2.)
		var edge:=Vector3(side*half,1.96,front)
		triangle(apex,rear,edge,PALE)
		triangle(apex,edge,rear,PALE)
		rod(apex,Vector3(side*half,1.89,ridge_z),.11,DARK)
		rod(rear,edge,.15,DARK)
	ornaments(k,dye,front,depth*sin(pitch),ridge_z)
	var chimney:=Vector3(-1.6,2.67,-1.66)
	soft(chimney,.438,1.035,.446,.048,BRICK)
	soft(chimney+Vector3.UP*.49,.531,.144,.554,.044,FUR)
	Eaves26.valance(self,Vector3(0,1.788,front+.052),4.251,.802,dye,11)
	for side in [-1,1]:Eaves26.sconce(self,Vector3(half*side,1.567,front+.244),.996)
	# Oversized sculpted shop sign.
	shape("post",Vector3(0,2.372,front+.41),Vector3(1.223,.169,1.223),FUR,Vector3(PI*.5,0,0))
	shape("post",Vector3(0,2.372,front+.534),Vector3(1.105,.126,1.105),dye.darkened(.37),Vector3(PI*.5,0,0))
	product(6+k,Vector3(0,2.147,front+.612),1.52)

func tray()->void:
	shape("post",Vector3.ZERO,Vector3(.606,.061,.543),ZINC)
	product(11,Vector3.UP*.042,.72)

func ornaments(k:int,dye:Color,front:float,rise:float,z:float)->void:
	var ridge:=Vector3(0,2.21+rise,z)
	match k:
		0:
			# Baker's hood, small clay flue and raised seams.
			for i in 8:
				var p:=ridge+Vector3((i-3.5)*.546,0,0)
				rod(p,p+Vector3(0,-rise,1.55),.057,Color("#f99672"))
			var at:=Vector3(1.43,2.49,-1.378)
			shape("post",at,Vector3(.501,.676,.501),BRICK)
			cone(at+Vector3.UP*.327,.373,.385,DARK)
		1:
			# Creamery cupola with four windows and a pitched copper cap.
			soft(ridge,.951,.38,.812,.054,FUR)
			for side in [-1,1]:
				for y in [-1,1]:
					shape("box",ridge+Vector3(.279*side,.35,.258*y),Vector3(.091,.664,.094),DARK)
			orb(ridge+Vector3.UP*.34,.279,.382,.279,STRAW)
			cone(ridge+Vector3.UP*.61,.662,.446,dye)
			orb(ridge+Vector3.UP*1.07,.145,.154,.148,GOLD)
		2:
			# Piped sugar and cherries on the patisserie.
			for i in 14:
				var p:=ridge+Vector3((i-6.5)*.33,.038,0)
				orb(p,.465,.26,.467,FUR)
				if i%3==2:orb(p+Vector3.UP*.157,.216,.204,.228,BERRY)
		3:
			for side in [-1,1]:
				var p:=Vector3(side*1.82,1.376,front+.836)
				rod(p+Vector3.UP*.5,p,.048,DARK)
				shape("post",p,Vector3(.304,.431,.304),GOLD)
				for s in [-1,1]:shape("post",p+Vector3.UP*.207*s,Vector3(.345,.061,.345),DARK)
		4:
			# Tiered roof and swept-up ends above the tea garden.
			soft(ridge+Vector3.UP*.109,2.62,.369,.939,.113,PALE)
			for side in [-1,1]:
				soft(ridge+Vector3(0,.353,.324*side),3.12,.148,.821,.044,dye.darkened(.155),Vector3(.353*side,0,0))
				soft(ridge+Vector3(1.825*side,.369,0),.688,.159,1.348,.078,dye,Vector3(0,0,.307*side))
		5:
			var start:=Vector3(-1.856,2.358,front+.678)
			for j in 11:
				var p:=start+Vector3(.368*j,.084*cos(PI*j/5.),0.)
				if j<10 and j not in [3,4,5,6]:rod(p,start+Vector3(.368*(j+1),.084*cos(PI*(j+1)/5.),0),.029,DARK)
				if abs(j-5)>1:orb(p+Vector3.DOWN*.072,.158,.213,.156,STRAW if j%2==0 else PEACH)
			for side in [-1,1]:
				var x:=Vector3(side*1.852,2.422,front+.675)
				rod(x,x+Vector3(0,-.383,-.586),.064,DARK)
