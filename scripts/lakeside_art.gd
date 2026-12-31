extends "res://scripts/riverside.gd"
## New district scenery uses one vertex-coloured mesh per rigid assembly.
const Eaves26=preload("res://scripts/eaves26.gd")
const BRINE:=Color("#236481")
const WIND:=Color("#8cd9d6")
const IRON:=Color("#34494e")
const TERRA:=Color("#c46b48")
const TILES:=Color("#437a76")
const STONE:=Color("#f0c47e")
const PAINT:=[Color("#d34c37"),Color("#258781"),Color("#f8af30"),Color("#395988"),Color("#cc6c95")]
const FRUITS:=[Color("#f95139"),Color("#ffce39"),Color("#ca2754")]
const PULP:=[Color("#629742"),Color("#77ae57"),Color("#659346")]
const WATER:=Color("#5fb0bb")

func coast(area:int,season:int)->void:
	var rng:=RandomNumberGenerator.new()
	rng.seed=562+area
	var tint:Color=[Color("#aed475"),Color("#98c366"),Color("#d5b358"),Color("#e2f2f7")][season]
	var sand:=Color("#ebd29c") if season!=3 else Color("#bcd9dc")
	shape("box",Vector3(0,-1.7,0),Vector3(132,1.8,100),tint.darkened(.1))
	soft(Vector3(0,-.394,0),46.,.77,35.,.75,tint)
	if area==4:
		soft(Vector3(-5.4,.001,-3.3),25.95,.024,19.58,.8,sand)
		soft(Vector3(-5.4,.018,-3.3),25.48,.018,19.16,.5,WATER)
		soft(Vector3(-5.4,.032,-3.3),24.98,.016,18.64,.42,BRINE)
		soft(Vector3(13.45,.004,9.12),10.,.026,1.84,.5,sand)
		soft(Vector3(9.26,.003,.5),1.71,.019,18.72,.4,sand)
		for z in [-6.6,3.8]:soft(Vector3(12.15,.004,z),6.2,.032,1.55,.14,sand)
		for i in 82:
			var side:=1 if i%2 else -1
			var x:float=-5.4+(side*12.69 if i<36 else rng.randf_range(-12.2,12.2))
			var z:float=-3.3+(side*9.39 if i>=36 else rng.randf_range(-9.1,9.1))
			if z>5. and (absf(x)<2.4 or absf(x+11.)<2.):continue
			var p:=Vector3(x,.08,z)
			orb(p,.5,.5,.42,Color("#c2b9a2") if i%2 else Color("#94ada6"))
			if i%4==0:
				for k in 5:rod(p,p+Vector3(.126*(k-2),.42+.45*rng.randf(),.09),.094,Color("#879336"))
			if i%3==0:
				var at:=Vector3(-5.4+(x+5.4)*.956,.09,-3.3+(z+3.3)*.934)
				orb(at,.7,.04,.68,LEAF)
				if i%6==0:rosette(0,at+Vector3.UP*.1,.38,true)
		for k in 2:
			var x:float=-11.*k
			for i in 10:soft(Vector3(x,.155,4.38+i*.32),2.6,.19,.3,.047,WOOD.lightened(.031*(i%3)))
			for sign_x in [-1,1]:
				for i in 3:
					var pole:=Vector3(x+sign_x*1.21,.34,4.5+1.35*i)
					shape("post",pole,Vector3(.22,.67,.22),DARK)
					shape("post",pole+Vector3.UP*.31,Vector3(.255,.10,.255),DAWN)
				for k2 in 2:rod(Vector3(x+sign_x*1.21,.55,4.5+1.35*k2),Vector3(x+sign_x*1.21,.55,5.85+1.35*k2),.05,DAWN)
			if k:
				soft(Vector3(-11.8,.58,5.37),.51,.64,.48,.12,BRINE)
				rod(Vector3(-11.8,.61,5.37),Vector3(-12.76,2.18,5.21),.056,BEAM)
				orb(Vector3(-12.76,2.18,5.21),.13,.14,.12,RUBY)
	else:
		var road:=sand if area==3 else Color("#ebc08e")
		for z in [-.9,8.35]:
			soft(Vector3(0,.01,z),35.,.038,1.79,.4,road)
			if area==5:
				for i in 22:soft(Vector3(i*1.61-16.85,.042,z),1.42,.042,1.4,.12,road.lightened(.10))
		for x in [-13.,0.,13.]:
			soft(Vector3(x,.026,3.53),1.92,.025,9.22,.18,road)
			if area==3:soft(Vector3(x,.027,-2.36),1.89,.025,3.21,.19,road)
			else:soft(Vector3(x,.027,-3.43),1.86,.026,5.04,.18,road)
		if area==5:
			for z in [-1.12,8.28]:
				for x in [-18.3,-7.,7.,18.3]:
					light_post(Vector3(x,0,z-1.42))
					for side in [-1,1]:
						var p:=Vector3(x+.58*side,.22,z-1.37)
						orb(p,.93,.62,.85,LEAF)
						rosette(1 if x<0 else 0,p+Vector3.UP*.31,.47,true)
		else:
			for x in [-6.4,6.4]:
				for i in 4:
					var p:=Vector3(x,.15,-11.+2.34*i)
					soft(p,.92,.19,2.19,.06,WOOD)
					for k in 6:
						var p2:=p+Vector3((k%2-.5)*.49,.18,(k/2-1)*.65)
						orb(p2,.47,.44,.55,LEAF)
						rosette(k%3,p2+Vector3.UP*.23,.49,true)
	for j in 145:
		var p:=Vector3(rng.randf_range(-21.,21.),0,rng.randf_range(-15.,15.))
		if absf(p.x)<19 and absf(p.z)<12.91:continue
		for i in 3:
			shape("box",p+Vector3(.09*i,.073,0),Vector3(.064,.2,.044),tint.darkened(.28),Vector3(.17,-.28,.6*(1-i)))
		if j%2==0:orb(p+Vector3.UP*.16,.16,.17,.19,DAWN if j%4 else Color("#ff807a"))
	for side in [-1,1]:
		for i in 26:copse(Vector3(-24.6+i*1.96,0,side*(16.93+rng.randf())),season,i)
		for i in 16:copse(Vector3(side*(22.93+rng.randf()),0,-15.08+i*2.),season,i)
		for i in 8:orb(Vector3(-30.+i*8.64,-1.4,26.9*side),18.,11.+2.43*sin(i),15.,tint.darkened(.17))

func light_post(p:Vector3)->void:
	shape("post",p+Vector3.UP*1.18,Vector3(.126,2.42,.126),IRON)
	shape("post",p+Vector3.UP*2.35,Vector3(.41,.54,.41),Color("#fff6a1"))
	shape("post",p+Vector3.UP*2.08,Vector3(.52,.095,.52),IRON)
	shape("post",p+Vector3.UP*2.64,Vector3(.56,.15,.56),IRON)
	orb(p+Vector3.UP*2.77,.16,.17,.16,GOLD)

func fruit_tree(kind:int,on_tree:bool)->void:
	if not on_tree:
		soft(Vector3(0,.073,0),2.84,.16,2.67,.76,Color("#c29c5d"))
		soft(Vector3(0,.129,0),2.53,.1,2.49,.75,Color("#97643e"))
		rod(Vector3.ZERO,Vector3.UP*1.86,.46,DARK)
		for j in 4:
			var ang:=TAU*.25*j
			var p:=Vector3(.743*cos(ang),1.93+.26*sin(j*4.),.64*sin(ang))
			rod(Vector3.UP*.71,p,.18,BEAM)
			orb(p,1.92,1.93,1.99,PULP[kind].lightened(.061*j))
		orb(Vector3.UP*2.58,2.44,2.16+kind*.14,2.23,PULP[kind].lightened(.21))
		for i in 6:
			var ang:=TAU*i/6
			orb(Vector3(cos(ang)*1.01,.22,sin(ang)*.92),.45,.35,.4,LEAF)
	else:
		for i in 22:
			var ang:=i*2.39
			var r:=1.52 if i%3!=0 else 1.04
			var p:=Vector3(cos(ang)*r,(1.59+.87*(i%3-1) if i%3!=0 else 3.08)+sin(i*4.77)*.28,sin(ang)*r)
			orchard_fruit(p,kind,1.)
func orchard_fruit(p:Vector3,kind:int,s:float)->void:
	var c:Color=FRUITS[kind]
	orb(p,.395*s,.38*s,.405*s,c)
	if kind==1:orb(p+Vector3.UP*.14*s,.28*s,.31*s,.28*s,c.lightened(.11))
	if kind==2:
		orb(p+Vector3(.235,-.05,0)*s,.283*s,.31*s,.278*s,c)
		rod(p+Vector3(.235,0,0)*s,p+Vector3.UP*.373*s,.034*s,DARK)
	rod(p,p+Vector3.UP*.37*s,.04*s,DARK)
	orb(p+Vector3(.122,.31,0)*s,.28*s,.12*s,.13*s,LEAF,Vector3(0,0,.33))
func crate(p:Vector3,kind:int)->void:
	for side in [-1,1]:
		soft(p+Vector3(.5*side,.245,0),.06,.49,.79,.023,BEAM)
		for i in 2:soft(p+Vector3(0,.143+.238*i,side*.4),1.04,.211,.066,.013,WOOD)
	for j in 6:orchard_fruit(p+Vector3(.324*(j%3-1),.47,.391*(j/3-.5)),kind,.84)

func juice_bar()->void:
	soft(Vector3(0,.096,0),5.87,.183,3.92,.22,BEAM)
	for x in [-2.57,2.57,-.41]:
		for z in [-1.58,1.58]:soft(Vector3(x,1.466,z),.163,2.88,.164,.02,BEAM)
	soft(Vector3(1.,1.43,-1.62),2.93,2.61,.14,.018,PALE)
	soft(Vector3(1.11,.61,1.31),2.79,1.11,.883,.09,STONE)
	for j in 9:soft(Vector3(1.11+.28*(j-4),.653,1.79),.189,.967,.073,.02,TERRA)
	soft(Vector3(1.11,1.23,1.31),3.12,.12,1.075,.05,DAWN)
	for j in 4:preserve(0,4,Vector3(.22+j*.58,1.33,1.41),.66)
	Eaves26.roof(self,Vector3(0,2.626,0),6.2,4.381,1.227,TERRA)
	Eaves26.valance(self,Vector3(-1.478,2.431,1.46),2.42,.693,RUBY,7)
	soft(Vector3(1.17,3.02,2.14),1.33,1.23,.17,.21,DARK)
	orchard_fruit(Vector3(1.17,2.91,2.32),0,1.87)
	for j in 3:crate(Vector3((j-1)*1.2,0,2.36),j)
	shape("post",Vector3(-1.5,.83,.62),Vector3(1.44,1.19,1.44),WOOD)
	for y in [.31,1.24]:shape("post",Vector3(-1.5,y,.62),Vector3(1.51,.129,1.51),IRON)
	rod(Vector3(-1.5,1.181,.62),Vector3(-1.5,2.38,.62),.212,DARK)
	rod(Vector3(-2.31,2.37,.62),Vector3(-.72,2.37,.62),.096,DARK)
func gear_wheel()->void:
	for j in 12:
		var a:=TAU*j/12.
		var b:=TAU*(j+1)/12.
		var end:=Vector3(.75*sin(a),.75*cos(a),0)
		rod(end,Vector3(.75*sin(b),.75*cos(b),0),.18,TERRA)
		if j%2==0:rod(Vector3.ZERO,end,.079,WOOD)
	orb(Vector3.ZERO,.38,.38,.32,GOLD)

func glasshouse()->void:
	soft(Vector3(0,.26,0),6.48,.51,4.04,.21,TERRA)
	var glass:=Color("#72b3bd")
	Eaves26.plinth(self,Vector3(0,.246,2.034),6.37,12,.351)
	for side in [-1,1]:
		Eaves26.sconce(self,Vector3(side*.754,1.995,2.061),1.21)
		var upper:=Vector3(0,3.885,0)
		var bottom:=Vector3(0,2.596,side*2.081)
		rod(upper+Vector3.RIGHT*3.13,bottom+Vector3.RIGHT*3.13,.098,Eaves26.CAP)
		rod(upper+Vector3.LEFT*3.13,bottom+Vector3.LEFT*3.13,.098,Eaves26.CAP)
		for x in [-1.513,1.513]:
			rod(Vector3(x,3.925,0),Vector3(x,2.575,side*2.188),.077,TILES)
	for s in [-1,1]:
		for x in [-3.1,-1.93,-.75,.75,1.93,3.1]:
			soft(Vector3(x,1.52,s*1.91),.101,2.47,.103,.02,DAWN)
			soft(Vector3(x,3.31,s*1.07),.112,.13,2.59,.028,DAWN,Vector3(s*.557,0,0))
		for i in 5:
			var x:=1.24*(i-2)
			soft(Vector3(x,3.195,s*1.01),1.23,.125,2.59,.018,glass.lightened(.04*(i%2)),Vector3(s*.557,0,0))
		for y in [.52,2.58]:soft(Vector3(0,y,s*1.91),6.52,.153,.175,.038,DAWN)
		for i in 3:
			soft(Vector3(3.12*s,1.51,(i-1)*1.24),.107,1.95,1.17,.034,glass)
		soft(Vector3(s*3.108,1.55,0),.168,.14,3.93,.038,DAWN)
		soft(Vector3(s*3.105,2.51,0),.168,.14,3.93,.038,DAWN)
		for z in [-.64,.64]:soft(Vector3(s*3.14,1.55,z),.184,2.,.13,.047,DAWN)
		for j in 3:
			var p:=Vector3(s*(1.06+j*.683),.51,1.49)
			shape("post",p+Vector3.UP*.33,Vector3(.582,.69,.582),TERRA)
			rod(p,p+Vector3.UP*1.4,.069,LEAF)
			rosette(1,p+Vector3.UP*(1.47+.21*cos(j)),.75)
	soft(Vector3(0,1.51,-1.88),6.08,2.13,.09,.04,glass)
	soft(Vector3(0,3.966,0),6.45,.169,.241,.067,Eaves26.CAP)
	for side in [-1,1]:orb(Vector3(3.21*side,3.961,0),.24,.249,.249,GOLD)
	soft(Vector3(0,.25,2.17),1.18,.44,.49,.083,BEAM)
	for s in [-1,1]:
		soft(Vector3(1.97*s,.424,2.18),1.8,.767,.52,.112,WOOD)
		for j in 5:orb(Vector3(1.97*s+.31*(j-2),.93,2.16),.49,.46,.39,LEAF)
func orchid(kind:int)->void:
	var tint:Color=[Color("#db65c6"),Color("#f7b348"),Color("#78cff1")][kind]
	rod(Vector3.ZERO,Vector3.UP*1.73,.11,LEAF)
	for i in 3:
		orb(Vector3(.203*(i%2*2-1),.48+.241*i,0),.64,.28,.27,LEAF,Vector3(0,0,.427*(i%2*2-1)))
		var center:=Vector3(.36*(i%2*2-1),1.06+.275*i,.082)
		for j in 6:
			var a:=j*TAU/6.
			orb(center+Vector3(cos(a),sin(a),0)*.234,.313,.33,.13,tint.lightened(.073*j))
		orb(center+Vector3(0,0,.11),.269,.26,.131,GOLD)

func jetty_sign()->void:
	shape("post",Vector3(0,1.,0),Vector3(.169,2.,.169),DARK)
	soft(Vector3(0,1.77,0),1.38,.82,.162,.213,BRINE)
	orb(Vector3(.105,1.77,.103),.77,.406,.133,PALE)
	for s in [-1,1]:orb(Vector3(-.373,1.77+.087*s,.103),.36,.18,.13,PALE,Vector3(0,0,s*-.633))
	orb(Vector3(.265,1.82,.169),.078,.078,.072,IRON)
func chest()->void:
	soft(Vector3(0,.37,0),1.4,.77,1.02,.16,DARK)
	soft(Vector3(0,.749,0),1.38,.448,.98,.18,WOOD)
	for x in [-.43,.43]:soft(Vector3(x,.489,0),.124,.933,1.04,.046,GOLD)
	soft(Vector3(0,.612,.525),.352,.282,.088,.061,SAFFRON)
	for j in 4:
		var p:=Vector3(sin(j*2.16)*.69,1.245+.49*cos(j),cos(j*2.16)*.5)
		for i in 2:orb(p,.073,.382,.081,Color("#fff791"),Vector3(0,0,i*PI*.5))

func trading_hall()->void:
	soft(Vector3(0,.192,0),6.31,.38,4.27,.31,BEAM)
	soft(Vector3(0,1.66,0),5.87,2.77,3.8,.196,STONE)
	for j in 3:soft(Vector3(0,.304-j*.101,2.23+j*.239),2.86,.22,.46,.046,DAWN)
	for j in [-1,1]:
		var x:float=1.99*j
		soft(Vector3(x,1.71,1.922),1.412,1.61,.12,.19,BRINE)
		soft(Vector3(x,1.71,2.012),.101,1.61,.092,.03,DAWN)
		soft(Vector3(x,1.94,1.986),1.409,.119,.091,.03,DAWN)
		soft(Vector3(.491*j,1.45,1.94),.952,2.21,.161,.14,DARK)
		soft(Vector3(.491*j,1.95,2.02),.691,.87,.151,.117,TILES)
		orb(Vector3(.167*j,1.24,2.07),.13,.14,.12,GOLD)
		for p in [1.12,2.89]:
			rod(Vector3(p*j,.28,2.09),Vector3(p*j,3.27,2.09),.26,DAWN)
			for y in [.49,2.83]:shape("post",Vector3(p*j,y,2.09),Vector3(.357,.278,.357),PALE)
		for i in 3:
			var width:=6.48-i*1.63
			soft(Vector3(0,3.23+i*.448,2.04*j),width,.57,.158,.068,DAWN)
		Eaves26.sconce(self,Vector3(.874*j,2.134,2.224),1.357)
	Eaves26.roof(self,Vector3(0,3.055,0),4.70,6.899,1.666,TILES,true)
	Eaves26.seal(self,Vector3(0,3.695,2.188),.583,TILES)
	rod(Vector3.UP*4.86,Vector3.UP*6.,.08,BEAM)
	soft(Vector3(.56,5.673,0),1.14,.533,.049,.015,RUBY)

func auto_house()->void:
	soft(Vector3(0,.08,0),6.74,.166,4.41,.2,IRON)
	for i in [-1,1]:
		soft(Vector3(i*3.13,1.52,0),.403,3.02,4.178,.09,TERRA)
		soft(Vector3(i*2.83,1.55,2.03),.293,2.994,.276,.042,DAWN)
		for j in 3:soft(Vector3(i*3.334,1.61,(j-1)*1.12),.153,1.219,.961,.033,BRINE)
	soft(Vector3(0,1.49,-1.98),6.29,2.99,.233,.09,TERRA)
	soft(Vector3(0,3.08,0),7.21,.39,4.84,.199,DAWN)
	soft(Vector3(0,3.26,0),7.26,.266,4.91,.132,RUBY)
	soft(Vector3(0,2.731,2.13),5.65,.43,.09,.024,STONE)
	for i in 10:soft(Vector3((i-4.5)*.546,2.75,2.183),.28,.431,.071,.02,IRON,Vector3(0,0,-.41))
	for i in [-1,1]:orb(Vector3(i*1.634,2.84,2.23),.307,.169,.226,SAFFRON)
	soft(Vector3(0,3.64,1.93),2.45,.911,.139,.23,TILES)
	rod(Vector3(-.72,3.64,2.087),Vector3(.72,3.64,2.087),.16,DAWN)
	for i in [-1,1]:orb(Vector3(i*.745,3.64,2.087),.41,.41,.186,DAWN)

func wagon()->void:
	soft(Vector3(0,.866,0),4.99,.54,2.61,.145,BEAM)
	for i in [-1,1]:
		for j in [-1,1]:
			var p:=Vector3(1.74*i,.661,1.33*j)
			shape("post",p,Vector3(1.302,.237,1.302),DARK,Vector3(PI*.5,0,0))
			for k in 4:soft(p+Vector3(0,0,.135*j),.109,1.17,.094,.035,WOOD,Vector3(0,0,k*.785))
			orb(p+Vector3(0,0,.207*j),.322,.32,.153,GOLD)
			soft(Vector3(2.28*i,1.836,j*1.11),.144,2.1,.135,.041,DARK)
	for j in 10:
		var col:=DAWN if j%2 else Color("#bc5671")
		var x:=.505*(j-4.5)
		for s in [-1,1]:
			soft(Vector3(x,2.89,s*.72),.515,.16,1.753,.08,col,Vector3(s*.491,0,0))
			orb(Vector3(x,2.39,s*1.5),.543,.43,.24,col)
	soft(Vector3(0,1.251,.929),4.76,.144,.851,.033,WOOD)
	for i in 3:crate(Vector3((i-1)*1.22,1.27,.97),i)
	rod(Vector3(-2.358,.913,0),Vector3(-3.64,.173,0),.111,WOOD)

func kiosk(n:int)->void:
	var dye:Color=[Color("#d26749"),Color("#519aa4"),Color("#8165a7")][n]
	soft(Vector3(0,.096,0),5.25,.182,3.46,.221,BEAM)
	soft(Vector3(0,.654,1.071),4.65,.936,.908,.119,STONE)
	for j in 4:soft(Vector3((j-1.5)*1.119,.61,1.522),.997,.701,.146,.114,dye)
	soft(Vector3(0,1.126,1.078),4.832,.21,.984,.094,DAWN)
	for s in [-1,1]:
		for z in [-1.22,1.196]:
			soft(Vector3(2.19*s,1.44,z),.181,2.711,.169,.054,BEAM)
	Eaves26.valance(self,Vector3(0,2.717,-1.767),5.562,3.744,dye,11)
	soft(Vector3(0,3.09,1.163),1.184,1.1,.218,.14,dye.darkened(.21))
	orchard_fruit(Vector3(0,3.071,1.37),n,1.6)
	for i in 3:crate(Vector3(1.29*(i-1),1.233,1.127),i)

func vehicle(n:int,paint:int,integral_wheels:=true)->void:
	var col:Color=PAINT[paint]
	var body:=Vector3(0,.704,0)
	soft(body,1.54,.48,2.98,.239,col)
	soft(Vector3(0,.497,1.441),1.675,.169,.208,.073,PALE)
	soft(Vector3(0,.784,1.499),.763,.22,.11,.041,IRON)
	for s in [-1,1]:
		orb(Vector3(.536*s,.782,1.435),.215,.218,.209,Color("#fff6a0"))
		soft(Vector3(.542*s,.643,-1.46),.341,.251,.109,.04,Color("#fc4537"))
		if integral_wheels:
			for j in [-1,1]:
				var r:=.378 if n==0 else (.474 if j>0 else .673)
				var p:=Vector3(.771*s,r,j*.902)
				shape("post",p,Vector3(r*2.,.381,r*2.),IRON,Vector3(0,0,PI*.5))
				shape("post",p+Vector3(s*.177,0,0),Vector3(r*1.11,.12,r*1.11),PALE,Vector3(0,0,PI*.5))
				orb(p+Vector3(s*.252,0,0),.127,r*.528,r*.528,col)
		if n:soft(Vector3(s*.793,1.337,-.882),.54,.124,1.411,.05,col)
	var more:=.29*n
	soft(Vector3(0,1.193+more,-.189),1.339,.695,1.573,.221,BRINE)
	for s in [-1,1]:
		for j in [-1,1]:
			soft(Vector3(.604*s,1.244+more,-.195+j*.685),.137,.758,.14,.046,col)
		soft(Vector3(s*.666,1.244+more,-.373),.119,.625,.135,.033,col)
		soft(Vector3(.817*s,1.195+more,.519),.292,.169,.17,.041,col)
		orb(Vector3(.406*s,1.345+more,.601),.394,.087,.052,WIND,Vector3(0,0,.38))
	soft(Vector3(0,1.573+more,-.191),1.47,.182,1.746,.11,DAWN)
	if n:
		soft(Vector3(0,1.033,.821),1.096,.42,1.193,.123,col)
		shape("post",Vector3(-.38,1.497,.968),Vector3(.123,.627,.123),IRON)
		orb(Vector3(0,1.997,-.267),.298,.313,.263,GOLD)
	else:
		soft(Vector3.ZERO+Vector3(0,.942,.948),1.343,.157,.851,.074,col)
		for side in [-1,1]:soft(Vector3(.244*side,1.018,.963),.113,.016,.765,.006,DAWN)
func avenue()->void:
	shape("box",Vector3(0,-.23,-25),Vector3(80,.4,136),Color("#98c766"))
	soft(Vector3(0,0,-25),9.2,.067,132,.3,Color("#848e8a"))
	for i in 2:
		var s:=2*i-1
		soft(Vector3(4.29*s,.049,-25),.132,.033,130,.019,DAWN)
		for j in 28:
			var z:=14.-3.17*j
			soft(Vector3(1.32*s,.05,z),.12,.036,1.74,.022,DAWN)
			copse(Vector3(s*(8.44+2.01*sin(j*1.59)),0,z),j%3,j%5)
			if j%4==0:light_post(Vector3(5.43*s,0,z))
			if j%5==1:orb(Vector3(12.862*s,-1.292,z),11.14,7.37,10.,LEAF.lightened(.17))

func speedboat()->void:
	# Ownership of the motor launch is already recorded in the lake ledger.
	# Bow points along local +X, as on the original fishing boat.
	var blue:=Color("#187683")
	var coral:=Color("#ef513e")
	slab(Vector3(0,.325,0),3.29,1.446,.302,.497,blue,blue)
	slab(Vector3(.043,.445,0),3.44,1.558,.173,.513,PALE,coral)
	slab(Vector3(.043,.554,0),3.401,1.531,.079,.52,WOOD,PALE)
	soft(Vector3(-.338,.619,0),1.653,.078,1.147,.17,IRON)
	soft(Vector3(1.038,.653,0),1.133,.203,1.156,.26,blue)
	soft(Vector3(.522,.937,0),.146,.529,1.131,.064,BRINE,Vector3(0,0,.37))
	soft(Vector3(.416,1.169,0),.118,.086,1.218,.044,PALE)
	for s in [-1,1]:
		var z:float=.568*s
		soft(Vector3(-.423,.773,.301*s),.525,.197,.482,.084,PALE)
		soft(Vector3(-.694,.946,.301*s),.178,.498,.487,.07,PALE)
		soft(Vector3(-.591,.972,.302*s),.053,.237,.434,.022,coral)
		soft(Vector3(-.026,.939,z),.981,.328,.109,.047,BRINE)
		soft(Vector3(-.026,1.11,z),1.026,.062,.105,.032,PALE)
		soft(Vector3(.121,.699,.697*s),2.193,.249,.127,.049,blue)
		for j in 3:
			var p:=Vector3(-1.166+.199*j,.712,.736*s)
			rod(p,p+Vector3(.108,.177,0),.049,PALE)
		orb(Vector3(.879,.829,z),.139,.112,.12,coral if s>0 else LEAF)
		soft(Vector3(1.076,.758,.154*s),.822,.026,.067,.01,PALE)
		soft(Vector3(-1.571,.422,.284*s),.374,.669,.384,.083,IRON)
		soft(Vector3(-1.588,.762,.285*s),.431,.254,.41,.109,coral)
		soft(Vector3(-1.607,.887,.284*s),.267,.034,.252,.028,PALE)
	rod(Vector3(-1.167,.531,.611),Vector3(-1.367,1.761,.611),.047,PALE)
	orb(Vector3(-1.369,1.789,.611),.099,.114,.093,GOLD)
	var p:=Vector3(-1.352,1.698,.611)
	triangle(p,p+Vector3(-.549,-.131,0),p+Vector3(.053,-.331,0),coral)
	triangle(p,p+Vector3(.053,-.331,0),p+Vector3(-.549,-.131,0),coral)
