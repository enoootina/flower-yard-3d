extends "res://scripts/heirloom.gd"
const MINT:=Color("#68b6a2")
const RUBY:=Color("#db6251")
const SAFFRON:=Color("#efbd57")
const BEAM:=Color("#90543a")
const DAWN:=Color("#fff0c8")
const ROOF:=[Color("#ce6048"),Color("#51889c"),Color("#bb5867"),Color("#648e59"),Color("#865d98"),Color("#d68937")]
const BANK:=-6.55
const CROSS:=[-3.15,5.6]
static func ground(parent:Node3D,zone:int,season:int)->void:
	var art=load("res://scripts/riverside.gd").new()
	art.terrain_valley(zone,season)
	instance(parent,art.finish())
static func wall(parent:Node3D,pos:Vector3,w:float,d:float)->void:
	var n:=StaticBody3D.new()
	var col:=CollisionShape3D.new()
	col.shape=BoxShape3D.new()
	col.shape.size=Vector3(w,2.4,d)
	n.add_child(col)
	parent.add_child(n)
	n.position=pos+Vector3.UP
func terrain_valley(zone:int,season:int)->void:
	var tint:Color=[Color("#a4cc70"),Color("#9ec866"),Color("#d7b85b"),Color("#e2f2f7")][season]
	var sand:=Color("#e8d598") if season!=3 else Color("#bcdae3")
	var rng:=RandomNumberGenerator.new()
	rng.seed=1234+zone
	shape("box",Vector3(0,-.59,0),Vector3(86,.65,72),tint.darkened(.17))
	if zone!=0:soft(Vector3(0,-.17,0),33,.33,25,.45,tint)
	else:
		for side in [-1,1]:
			var span:float=11.27 if side<0 else 24.36
			var x:float=BANK+side*(1.68+span*.5)
			soft(Vector3(x,-.25,0),span,.49,29,.20,tint)
			for i in 40:
				var p:=Vector3(BANK+side*1.77,-.018,-14.1+i*.72)
				orb(p,.45,.32,.88,Color("#aebba4") if i%2 else Color("#ccbe97"))
				if i%4==0 and absf(p.z-5.6)>1.8 and absf(p.z+3.15)>1.8:
					for k in 4:rod(p,p+Vector3(-side*.147,.43+k*.151,k*.079-.14),.075,Color("#74a351"))
		for z in CROSS:
			for i in 11:
				var t:float=(i-5)/5.
				soft(Vector3(BANK+t*2.08,.04+.08*(1.-t*t),z),.401,.12,2.74,.046,WOOD.lightened(.04*(i%3)))
			for s in [-1,1]:
				for i in 5:
					var at:=Vector3(BANK-2.03+i*1.015,.38,z+s*1.31)
					soft(at,.17,.76,.17,.03,BEAM)
					orb(at+Vector3.UP*.43,.21,.23,.21,SAFFRON)
				soft(Vector3(BANK,.69,z+s*1.31),4.48,.14,.12,.04,RUBY)
			soft(Vector3(6.65,.004,z),22.73,.023,1.76,.18,sand)
			soft(Vector3(-13.64,.004,z),10.15,.023,1.76,.18,sand)
		soft(Vector3(1.13,.004,1.72),2.32,.024,18.19,.25,sand)
		soft(Vector3(5.15,.012,-1.56),6.26,.048,5.28,.6,Color("#ebcd91"))
	for i in 184:
		var x:=rng.randf_range(-15.9,15.9)
		var z:=rng.randf_range(-11.98,11.98)
		if zone==0 and (absf(x-BANK)<2.1 or absf(z+3.15)<1 or absf(z-5.6)<1 or absf(x-1.13)<1.26):continue
		if absf(x)<14 and absf(z)<10.3 and i%3:continue
		var p:=Vector3(x,.01,z)
		for j in 3:
			shape("box",p+Vector3(.1*j,.08,0),Vector3(.043,.16+(j%2)*.09,.043),tint.darkened(.19),Vector3(.2,.3,.49*(1-j)))
		if i%3==0:orb(p+Vector3.UP*.17,.157,.16,.157,DAWN if i%2 else Color("#f38c98"))
	for side in [-1,1]:
		for i in 26:
			var p:=Vector3(-20.+1.68*i,.03,side*((14.74 if zone==0 else 12.67)+rng.randf_range(0,1.12)))
			if zone==0 and absf(p.x-BANK)<2.:continue
			copse(p,season,i)
		for i in 16:copse(Vector3(side*((20.35 if zone==0 else 17.23)+rng.randf()),0,-12.+i*1.6),season,i)
		for i in 7:orb(Vector3(-22.+i*7.4,-1.5,side*21.6),14.,8.+2.*sin(i),14.,tint.darkened(.07))
func copse(p:Vector3,season:int,i:int)->void:
	var h:=1.52+.42*sin(i*.86)
	var c:Color=[Color("#669e55"),Color("#559345"),Color("#d98732"),Color("#6a9897")][season]
	if i%3==0:c=c.lightened(.18)
	shape("post",p+Vector3.UP*.73,Vector3(.29,1.84,.29),BEAM)
	orb(p+Vector3.UP*h,1.93,2.3,1.96,c)
	orb(p+Vector3(-.32,h+.59,-.14),1.63,1.72,1.68,Color("#fffefa") if season==3 else c.lightened(.17))
func cottage(n:int)->void:
	var col:Color=ROOF[n]
	var panel:=Color("#ffe7ba") if n%2==0 else Color("#f5d894")
	soft(Vector3(0,.12,0),4.18,.24,3.54,.12,BEAM)
	soft(Vector3(0,1.39,0),3.97,2.48,3.38,.13,panel)
	var architect=preload("res://scripts/eaves26.gd")
	architect.roof(self,Vector3(0,2.582,0),4.724,4.24,1.239,col)
	architect.plinth(self,Vector3(0,.176,1.761),4.06,9,.267)
	for side in [-1,1]:
		architect.sconce(self,Vector3(side*.53,1.544,1.945))
		for x in [-1.89,1.89]:soft(Vector3(x,1.33,side*1.651),.17,2.55,.18,.01,BEAM)
		var a:=Vector3(side*1.983,2.45,-1.88)
		var b:=Vector3(side*1.983,3.82,0)
		var u:=Vector3(side*1.983,2.45,1.88)
		triangle(a,b,u,panel)
		triangle(u,b,a,panel)
		soft(Vector3(side*1.995,1.65,0),.09,1.05,1.09,.036,BEAM)
		soft(Vector3(side*2.04,1.65,0),.061,.91,.94,.02,MINT)
		soft(Vector3(side*2.075,1.65,0),.065,1.04,.074,.02,DAWN)
		var x:float=side*1.18
		soft(Vector3(x,1.44,1.715),1.15,1.14,.12,.042,BEAM)
		for j in [-1,1]:soft(Vector3(x+j*.25,1.44,1.794),.45,.94,.08,.033,Color("#7ac4c3"))
		soft(Vector3(x,1.44,1.85),1.09,.092,.057,.024,DAWN)
		soft(Vector3(x,.83,1.89),1.12,.25,.37,.045,WOOD)
		for i in 5:
			var p:=Vector3(x-.43+i*.21,1.01,1.94)
			orb(p,.23,.21,.24,LEAF)
			orb(p+Vector3.UP*.114,.154,.147,.165,RUBY if i%2 else DAWN)
	if n<2:
		architect.seal(self,Vector3(0,2.146,1.751),.226,col)
		for s in [-1,1]:
			rod(Vector3(s*1.891,2.081,1.764),Vector3(s*1.466,2.509,1.779),.093,BEAM)
	soft(Vector3(-1.27,3.54,-.46),.50,1.41,.56,.05,Color("#bd7452"))
	soft(Vector3(-1.27,4.27,-.46),.68,.22,.71,.041,DAWN)
	soft(Vector3(0,1.,1.745),.88,1.79,.16,.067,col.darkened(.23))
	orb(Vector3(.265,1.02,1.86),.128,.128,.128,GOLD)
	soft(Vector3(0,.1,1.97),1.32,.19,.53,.04,WOOD)
	if n>=2:
		architect.valance(self,Vector3(0,2.081,1.632),4.226,.828,col,11)
		soft(Vector3(0,2.96,1.82),1.29,.89,.16,.14,BEAM)
		if n==2:
			soft(Vector3(0,2.93,1.93),.66,.41,.13,.06,DAWN)
			orb(Vector3(.31,2.98,1.96),.33,.33,.13,DAWN)
			orb(Vector3(0,3.13,1.96),.57,.11,.14,DARK)
		elif n==3:
			for j in [-1,1]:soft(Vector3(.271*j,3.05,1.96),.43,.22,.15,.035,MINT,Vector3(0,0,-.49*j))
			soft(Vector3(0,2.9,1.96),.51,.59,.14,.034,MINT)
		else:rosette(n%3,Vector3(0,2.99,2.01),.81)
func duck()->void:
	orb(Vector3.ZERO,.45,.36,.675,DAWN)
	orb(Vector3(0,.226,.255),.394,.416,.412,Color("#286959"))
	orb(Vector3(0,.16,.492),.22,.10,.208,GOLD)
	for side in [-1,1]:
		orb(Vector3(.169*side,.274,.32),.053,.054,.074,Color("#182a32"))
		orb(Vector3(.18*side,.063,-.045),.134,.25,.43,Color("#daba8c"))
func feature(id:int)->void:
	match id:
		0:soft(Vector3(0,.052,0),.99,.062,.99,.14,Color("#debe8c"))
		1:
			for s in [-1,1]:
				soft(Vector3(.41*s,.44,0),.14,.85,.155,.04,BEAM)
				soft(Vector3(.41*s,.885,0),.18,.12,.19,.034,DAWN)
			for y in [.31,.64]:soft(Vector3(0,y,0),1.,.165,.12,.026,WOOD)
		2:copse(Vector3.ZERO,0,2)
		3:
			soft(Vector3(0,.1,0),.9,.2,.9,.13,BEAM)
			for j in 4:rosette(j%3,Vector3((j%2-.5)*.39,.23,(j/2-.5)*.39),.52,true)
