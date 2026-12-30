extends "res://scripts/heirloom.gd"
## Small destinations share construction pieces, never farm coordinates or collision.
const SOIL:=["#a6bd62","#83b861","#75b488","#ebbe79","#385f62"]
const PAINT:=["#9c7bc8","#d76044","#427f91","#3bafab","#9760bd"]
const COROLLA:=[["#b378fb","#7763d5","#eed5fc"],["#ff4b57","#ffab2d","#ff81bd"],["#fff8dd","#6370e1","#ff999c"],["#fa5077","#fff2b0","#ffa04a"],["#8efbed","#fa89de","#bcb2ff"]]
static var routes:={}
static func get_piece(tag:String,r:int,n:=0)->Mesh:
	var id:=tag+str(r)+"-"+str(n)
	if not routes.has(id):
		var a=load("res://scripts/route_art.gd").new()
		match tag:
			"base":a.field(r)
			"crop":a.floral(r,n)
			"roof":a.landmark(r)
			"tree":a.silhouette(r,n)
			"sails":a.sails()
			"jet":a.spring(r)
			"stump":a.lantern(r)
			"boat":a.pier(r)
			"spark":a.orb(Vector3.ZERO,.1,.13,.1,Color("#fff6a3"))
		routes[id]=a.finish()
	return routes[id]
# Shared anchors prevent a rotated bed and its harvest spots from diverging.
static func bed_point(r:int,j:int)->Vector3:
	var x:float=[4.81,4.35,4.78,4.76,4.97][r]
	var z:float=[3.78,4.,4.18,3.98,3.75][r]
	if r==2:x+=.46 if j%2==0 else -.36
	if r==4:z+=.69 if j%2==0 else -.28
	return Vector3(x*(-1. if j%2==0 else 1.),0.,z*(-1. if j<2 else 1.))
static func tilt(r:int,j:int)->float:
	return [0.09,0.,.20,0.,.34][r]*(-1. if j in [1,2] else 1.)
static func plant_point(r:int,j:int,i:int)->Vector3:
	return bed_point(r,j)+Vector3((i%3-1)*1.58,0.,(i/3-.5)*1.85).rotated(Vector3.UP,tilt(r,j))

func field(r:int)->void:
	var turf:=Color(SOIL[r])
	soft(Vector3(0,-.35,0),78,.66,78,.32,turf.darkened(.07))
	soft(Vector3(0,-.14,0),24.52,.28,21.04,1.3,turf)
	var walk:Color=[Color("#efcf9b"),Color("#e0c887"),Color("#d1c6a9"),Color("#ffdd9c"),Color("#64577a")][r]
	var rng:=RandomNumberGenerator.new()
	rng.seed=451+r
	for i in 185:
		var at:=Vector3(rng.randf_range(-11.82,11.82),0,rng.randf_range(-9.8,9.8))
		shape("petal",at,Vector3(.32+rng.randf()*.51,.027,.29+rng.randf()*.48),turf.lightened(.08*rng.randf()))
	for i in 25:
		soft(Vector3(.04*sin(i),.012,8.52-i*.61),1.85,.068,.59,.09,walk.lightened(rng.randf_range(0,.14)),Vector3(0,.03*sin(i),0))
	for sign_x in [-1,1]:
		for i in 15:
			soft(Vector3(sign_x*(1.26+i*.59),.014,.06+.155*sin(i*.7)),.56,.075,1.22,.11,walk.lightened(.12*sin(i)),Vector3(0,.1*sin(i),0))
	# Keep the beds apart even after rotation. Trim and stone edges are baked
	# with the base to avoid one draw call for every piece of ground.
	for j in 4:
		var center:=bed_point(r,j)+Vector3.UP*.04
		var rot:=tilt(r,j)
		var orientation:=Vector3.UP*rot
		soft(center,5.46,.145,3.98,.32,turf.darkened(.25),orientation)
		for k in 3:
			var start:=center+Vector3((k-1)*1.58,.057,0).rotated(Vector3.UP,rot)
			soft(start,1.4,.15,3.75,.28,Color("#a37555") if r!=4 else Color("#4c4562"),orientation)
		for s in [-1,1]:
			var plank:=center+Vector3(0,.094,1.94*s).rotated(Vector3.UP,rot)
			soft(plank,5.32,.19,.16,.056,walk.darkened(.17),orientation)
			for k in 5:shape("box",plank+Vector3((k-2)*1.21,.04,0).rotated(Vector3.UP,rot),Vector3(.14,.28,.21),walk.darkened(.32),orientation)
	for i in 23:
		var a:=i*TAU/23.
		var at:=Vector3(sin(a)*(21.93 if r==3 else 19.),-.32,cos(a)*15.9)
		orb(at,7.,1.4+sin(i)*.4,6.,turf.darkened(.1+.04*cos(i)))
		if r==2 and at.z<0:
			orb(at,6.,7.3+2.*sin(i),6.,Color("#91a4ab"))
			orb(at+Vector3.UP*(2.45+sin(i)),4.01,2.95,4.,Color("#fffcf2"))
	for i in 95:
		var flank:float=1. if i%2 else -1.
		var start:=Vector3(rng.randf_range(-12.,12.),.02,flank*rng.randf_range(9.,10.8))
		var turn:=rng.randf_range(-.7,.7)
		var petals:=Color(COROLLA[r][i%3])
		for j in [-1,1]:
			shape("petal",start+Vector3(j*.05,.15,0),Vector3(.117,.44,.081),turf.darkened(.25),Vector3(0,turn,.65*j))
		shape("petal",start+Vector3(.07,.31,.05),Vector3(.189,.15,.174),petals.lightened(.21))
	if r==1:
		for side in [-1,1]:
			soft(Vector3(side*13.72,.036,0.),3.04,.082,28.,.7,Color("#409eaf"))
			for j in 68:
				shape("petal",Vector3(side*(13.72+1.25*sin(j*2.7)),.087,-13.+j*.4),Vector3(.24,.023,.8),Color("#92eae1"))
			for i in 28:
				soft(Vector3(side*12.12,.06,-10.+i*.75),.24,.15,.73,.041,Color("#aa794d").lightened(.1*(i%2)))
				if not i%3:rod(Vector3(side*12.1,.04,-10.+i*.75),Vector3(side*12.1,.51,-10.+i*.75),.18,DARK)
			for i in 18:
				var p:=Vector3(side*15.05,.08,-10.+i)
				for k in [-1,1]:
					shape("petal",p+Vector3(.05*k,.24,0),Vector3(.16,.71,.12),Color("#69af77"),Vector3(.19,0,.22*k))
					shape("petal",p+Vector3(.18*k,.52,.06),Vector3(.12,.27,.12),Color("#bc7042"))
	elif r==3:
		soft(Vector3(-13.3,.014,0),3.7,.123,14.4,1.8,Color("#50c4c6"))
		for i in 27:shape("petal",Vector3(-13.3+1.43*sin(i),.083,6.42-i*.49),Vector3(.57,.028,.192),Color("#9ae9d9"))
		for lane in [12.77,16.85]:
			soft(Vector3(lane,.003,.85),2.11,.06,20.1,.42,Color("#d6a467"))
		for i in 12:
			var a:=PI*(i+.5)/12.
			for side in [-1,1]:shape("petal",Vector3(14.81+2.04*cos(a),.002,(10.45 if side>0 else -8.75)+side*2.04*sin(a)),Vector3(2.16,.061,2.1),Color("#d6a467"))
		for side in [-1,1]:
			for i in 41:shape("petal",Vector3(12.66+.48*side,.039,-11.6+.58*i),Vector3(.18,.014,.28),Color("#c99153"))
	elif r==4:
		for j in 30:
			var angle:=j*TAU/30.
			var p:=Vector3(11.42*sin(angle),.05,9.15*cos(angle))
			if absf(p.x)<9.:continue
			for i in 4:
				var h:=.28+.36*sin(i*.81)
				var off:=Vector3(cos(i*3),0,sin(i*3))*.67
				rod(p+off,p+off+Vector3.UP*h,.079,PALE)
				orb(p+off+Vector3.UP*h,.4,.29,.4,Color("#a388fe") if i%2 else Color("#53dad9"))
func floral(r:int,n:int)->void:
	var col:=Color(COROLLA[r][n])
	for i in (21 if r==0 else 13):
		var a:=i*2.39
		var point:=Vector3(.51*cos(a)*sqrt(i/15.),.09,.75*sin(a)*sqrt(i/15.))
		var top:=point+Vector3(.08*cos(i),.59+.19*sin(i*1.7),.05)
		rod(point,top,.045,Color("#449861"))
		for j in [-1,1]:
			shape("petal",point+Vector3(j*.11,.23,0),Vector3(.19,.46,.17),Color("#63b458"),Vector3(.19*i,0,j*.63))
		if r==0:
			for j in 5:shape("petal",top+Vector3(.032*cos(j*2.4),j*.074,.032*sin(j*2.4)),Vector3(.157-.009*j,.122,.16-.011*j),col.lightened(.07*j))
		elif r==1:
			for j in 4:
				var yaw:=PI*.5*j
				shape("petal",top+Vector3(.068*cos(yaw),.043,.068*sin(yaw)),Vector3(.122,.252,.165),col.lightened(.07*(j%2)),Vector3(0,-yaw,.19))
		else:
			for j in 6:
				var yaw:=j*PI/3
				shape("petal",top+Vector3(.104*cos(yaw),.032,.104*sin(yaw)),Vector3(.19,.135,.117),col.lightened(.04*j),Vector3(0,-yaw,.29))
			orb(top+Vector3.UP*.1,.14,.12,.14,GOLD)
func silhouette(r:int,n:int)->void:
	var bark:=Color("#85553e")
	rod(Vector3.ZERO,Vector3.UP*2.64,.225,bark)
	if r==3:
		for i in 8:
			var a:=i*PI*.25
			var axis:=Vector3(cos(a),0,sin(a))
			shape("petal",axis*.68+Vector3.UP*2.51,Vector3(1.95,.36,.72),Color("#429359").lightened(.15*(i%2)),Vector3(0,-a,.2*sin(i)-.19))
		for i in 3:orb(Vector3(.13*cos(i*2.),2.14,.13*sin(i*2.)),.36,.41,.42,bark)
	elif r in [0,2]:
		for i in 5:
			var d:float=(1.03 if r==0 else 1.98)-i*.16
			orb(Vector3.UP*(1.24+i*.53),d,1.71,d,Color("#28745f").lightened(i*.035))
			if r==2:orb(Vector3.UP*(1.49+i*.53),d*.9,1.32,d*.89,PALE)
	else:
		var shade:=Color("#409669") if r==1 else Color("#465299")
		for i in 6:
			var p:=Vector3(.72*cos(i*2.4),2.16+.2*i,.66*sin(i*2.4))
			orb(p,1.75,1.63,1.79,shade.lightened(.08*(i%3)))
			if r==4:orb(p+Vector3(0,.03,.87),.12,.19,.16,Color("#6af8e6"))
func landmark(r:int)->void:
	var paint:=Color(PAINT[r])
	if r==1:
		for j in 6:
			var size:=2.8-.22*j
			shape("post",Vector3.UP*(.252+j*.49),Vector3(size,.5,size),PALE.darkened(.023*j))
		orb(Vector3.UP*3.12,2.46,1.48,2.46,paint)
		soft(Vector3(0,.68,1.32),.7,1.36,.2,.08,MARINE)
		for i in 12:
			var a:=i*TAU/12
			var turn:=Vector3(0,-a,0)
			var radial:=Vector3(cos(a),0,sin(a))
			if i!=3:soft(radial*1.35+Vector3.UP*.5,.15,.58,.34,.05,Color("#b25439"),turn)
			for y in [1.32,1.53]:
				soft(radial*1.39+Vector3.UP*y,.16,.097,.766,.03,WOOD,turn)
			rod(radial*1.37+Vector3.UP*1.31,radial*1.37+Vector3.UP*1.84,.09,DARK)
			if i%2==0:
				soft(radial*.98+Vector3.UP*2.43,.17,.48,.42,.04,DARK,turn)
				soft(radial*1.04+Vector3.UP*2.43,.1,.38,.32,.022,Color("#ffdc7f"),turn)
		orb(Vector3.UP*3.93,.185,.231,.185,GOLD)
		return
	if r==4:
		for i in 2:
			var at:=Vector3((i-.5)*2.1,0,0)
			rod(at,at+Vector3.UP*2.48,.46,DARK)
			for j in 4:orb(at+Vector3(.25*sin(j),2.25+.21*j,.3*cos(j)),1.6,1.25,1.73,paint.lightened(.08*j))
		rod(Vector3(-1.,2.,0),Vector3(1.,2.,0),.21,WOOD)
		for j in 5:orb(Vector3((j-2)*.4,1.76+.15*cos(j),0),.23,.33,.23,Color("#9dfff0"))
		for i in 13:
			var a:=PI*i/12
			var p:=Vector3(cos(a)*1.25,2.31+sin(a)*1.36,.55)
			orb(p,.44,.42,.32,Color("#5378a3"))
			orb(p+Vector3.BACK*.13,.18,.19,.13,Color("#b3ffcb"))
		for side in [-1,1]:
			for j in 5:
				orb(Vector3(1.05*side,.51+j*.28,.243),.16,.22,.11,Color("#9ce4f9"))
		return
	soft(Vector3.UP*1.14,3.35,2.3,2.34,.11,Color("#af7148") if r==2 else Color("#f8dea0"))
	soft(Vector3(0,.8,1.24),.83,1.57,.14,.04,paint)
	for side in [-1,1]:
		soft(Vector3(side*1.06,1.27,1.22),.73,.79,.18,.09,DARK)
		soft(Vector3(side*1.06,1.28,1.32),.6,.69,.08,.05,Color("#ffe779"))
		soft(Vector3(side*1.06,1.28,1.39),.063,.68,.05,.01,DARK)
		soft(Vector3(side*1.06,1.28,1.39),.65,.065,.05,.01,DARK)
		soft(Vector3(side*1.06,.819,1.4),.84,.25,.32,.06,WOOD)
		for j in range(-2,3):
			shape("petal",Vector3(side*1.06+j*.149,.986,1.411),Vector3(.17,.18,.19),Color(COROLLA[r][(j+2)%3]))
		if r==0:
			for x in [-1,1]:soft(Vector3(1.06*side+x*.441,1.3,1.27),.15,.84,.16,.043,paint.lightened(.15))
		elif r==2:
			for i in 9:
				rod(Vector3(side*1.664,i*.244+.19,-1.34),Vector3(side*1.664,i*.244+.19,1.28),.254,DARK.lightened(.14*(i%2)))
		if r!=3:
			for i in 11:
				soft(Vector3(side*.96,2.72,.29*(i-5)),2.32,.19,.3,.04,(Color("#fafcff") if r==2 else Color("#ce7353")).darkened(.045*(i%3)),Vector3(0,0,-side*.48))
	if r==3:
		soft(Vector3.UP*2.34,3.78,.27,2.61,.14,PALE)
		orb(Vector3.UP*2.39,2.3,2.38,2.3,paint)
		orb(Vector3.UP*3.66,.25,.38,.25,GOLD)
		for i in 13:
			soft(Vector3((i-6)*.25,1.91,1.654),.243,.127,.91,.022,paint.lightened(.04) if i%2 else PALE,Vector3(.25,0,0))
			orb(Vector3((i-6)*.25,1.706,2.068),.246,.244,.16,paint if i%2 else PALE)
		for sign_x in [-1,1]:rod(Vector3(sign_x*1.5,0,2.),Vector3(sign_x*1.5,1.78,2.),.089,DARK)
	else:
		rod(Vector3(0,3.255,-1.62),Vector3(0,3.255,1.62),.2,paint.darkened(.35))
		for y in [.11,.24]:soft(Vector3(0,y,1.62-y),1.15-y,.2,.84-y*1.7,.059,WOOD)
		for i in 8:
			soft(Vector3((i-3.5)*.443,2.23,1.414),.14,.32,.18,.018,PALE if r==2 else paint)
		soft(Vector3(1.24,2.96,-.24),.47,1.01,.5,.04,DARK)
		soft(Vector3(1.24,3.43,-.24),.59,.18,.56,.05,PALE)
func sails()->void:
	for i in 4:
		var a:=i*PI*.5
		rod(Vector3.ZERO,Vector3(1.86*cos(a),1.86*sin(a),0),.1,DARK)
		soft(Vector3(1.19*cos(a),1.19*sin(a),0),1.23,.36,.075,.035,PALE,Vector3(0,0,a))
		for j in 4:
			var p:=Vector3(cos(a),sin(a),0)*(j*.28+.73)
			soft(p+Vector3(0,0,.065),.05,.38,.04,.01,WOOD,Vector3(0,0,a))
	orb(Vector3(0,0,.06),.4,.4,.35,GOLD)
func spring(r:int)->void:
	var hue:=Color(PAINT[r])
	shape("post",Vector3.UP*.26,Vector3(1.64,.55,1.64),PALE)
	shape("post",Vector3.UP*.55,Vector3(1.45,.07,1.45),Color("#4acdda"))
	for i in 12:
		var a:=TAU*i/12.
		soft(Vector3(.78*cos(a),.62,.78*sin(a)),.3,.19,.45,.05,hue,Vector3(0,-a,0))
	orb(Vector3.UP*.86,.31,.74,.31,Color("#adf9ff"))
func lantern(r:int)->void:
	rod(Vector3.ZERO,Vector3.UP*1.18,.084,DARK)
	soft(Vector3.UP*1.19,.39,.45,.38,.056,Color("#ffe692"))
	soft(Vector3.UP*1.46,.49,.107,.49,.032,Color(PAINT[r]))
func pier(r:int)->void:
	var paint:=Color(PAINT[r])
	soft(Vector3.UP*.47,1.6,.87,.82,.086,WOOD)
	for x in [-.71,.71]:rod(Vector3(x,.46,0),Vector3(x,1.9,0),.088,DARK)
	for i in 9:soft(Vector3((i-4)*.22,1.91,0),.213,.21,1.16,.045,paint if i%2 else PALE)
	for i in 3:preserve(0,4,Vector3((i-1)*.34,.95,0),.54)
