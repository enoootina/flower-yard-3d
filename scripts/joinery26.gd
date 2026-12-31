extends RefCounted
## Wooden fittings are local-space solids. The money animation, trophy
## locations, doors, walking surface and collision footprints stay independent.
const Frame=preload("res://scripts/heirloom.gd")
const OAK:=Color("#bf703a")
const WOOD:=Color("#884927")
const BRASS:=Color("#e79d38")
const GILT:=Color("#ffd577")
const BRONZE:=Color("#773e27")
const GREEN:=Color("#256550")
const EDGE:=Color("#e69c56")

static func chest()->Mesh:
	var a:=Frame.new()
	a.soft(Vector3(0,.122,0),1.532,.223,1.08,.054,WOOD)
	a.soft(Vector3(0,.215,0),1.429,.04,.983,.022,Color("#26574d"))
	for s in [-1,1]:
		var z:float=.493*s
		for i in 2:
			a.soft(Vector3(0,.123+.176*i,z),1.467,.171,.098,.018,OAK.darkened(.115*i))
		a.soft(Vector3(0,.402,z),1.535,.058,.129,.026,EDGE)
		a.soft(Vector3(.707*s,.244,0),.097,.329,1.031,.02,OAK)
		a.soft(Vector3(.703*s,.402,0),.133,.06,1.04,.023,EDGE)
		for y in [.08,.32]:
			a.soft(Vector3(.575*s,y,.555),.149,.139,.058,.012,BRASS)
			a.orb(Vector3(.575*s,y,.592),.047,.047,.025,GILT)
		a.soft(Vector3(.575*s,.21,.558),.14,.383,.044,.014,BRASS)
		a.soft(Vector3(.575*s,.427,.497),.14,.032,.144,.012,GILT)
	a.soft(Vector3(0,.308,.565),.27,.179,.058,.021,BRASS)
	a.orb(Vector3(0,.315,.605),.059,.063,.021,BRONZE)
	a.shape("box",Vector3(0,.288,.607),Vector3(.028,.039,.012),BRONZE)
	# Nine boards form the curved lid, lined on the inside.
	for i in 9:
		var t:float=(float(i)-4.)*.249
		var point:=Vector3(0,.753+.38*sin(t),-.802+.375*(1.-cos(t)))
		a.shape("box",point,Vector3(1.48,.104,.083),OAK.lightened(.045*(i%3)),Vector3(t,0,0))
		for s in [-1,1]:
			a.shape("box",point+Vector3.RIGHT*.565*s,Vector3(.143,.109,.106),BRASS,Vector3(t,0,0))
			a.shape("box",point+Vector3.RIGHT*.731*s,Vector3(.065,.11,.11),WOOD,Vector3(t,0,0))
	a.soft(Vector3(0,1.095,-.59),1.528,.061,.118,.023,EDGE)
	for s in [-1,1]:
		a.soft(Vector3(.568*s,1.10,-.59),.15,.077,.14,.012,GILT)
	a.soft(Vector3(0,1.05,-.535),.176,.176,.039,.017,BRASS,Vector3(.42,0,0))
	return a.finish()

static func display_seat()->Mesh:
	var a:=Frame.new()
	for side in [-1,1]:
		for z in [-.186,.186]:
			a.soft(Vector3(side*.703,.325,z),.106,.674,.085,.023,WOOD)
			a.soft(Vector3(side*.703,.065,z),.126,.083,.103,.015,GREEN)
		a.soft(Vector3(side*.724,.75,-.198),.1,.867,.096,.018,WOOD)
		a.soft(Vector3(side*.721,.588,0),.13,.098,.54,.017,OAK)
		a.soft(Vector3(side*.754,.856,0),.083,.062,.519,.019,OAK)
		a.rod(Vector3(side*.755,.63,.162),Vector3(side*.755,.822,.236),.063,WOOD)
		a.orb(Vector3(side*.724,1.183,-.198),.117,.067,.117,BRASS)
	for i in 3:
		a.soft(Vector3(0,.662,(i-1)*.177),1.732,.104,.172,.028,OAK.lightened(i*.077))
	for j in 9:
		var x:=(j-4)*.154
		a.soft(Vector3(x,.895,-.224),.083,.423,.059,.014,OAK)
	for i in 8:
		var x:=(i-4)*.178
		var z:=(i-3)*.178
		a.rod(Vector3(x,1.217-.31*x*x,-.218),Vector3(z,1.217-.31*z*z,-.218),.113,EDGE)
	for s in [-1,1]:
		a.orb(Vector3(.722*s,1.078,-.14),.037,.037,.023,BRASS)
	return a.finish()

static func lamp(a)->void:
	var frame:=Color("#53342d")
	a.soft(Vector3.UP*.096,.382,.181,.38,.034,Color("#d5aa86"))
	a.soft(Vector3.UP*.25,.252,.189,.252,.036,BRONZE)
	a.rod(Vector3.UP*.281,Vector3.UP*1.36,.127,frame)
	for y in [.297,.43,1.206,1.308]:a.rod(Vector3.UP*y,Vector3.UP*(y+.047),.186,BRASS)
	a.soft(Vector3.UP*1.356,.453,.078,.453,.04,BRONZE)
	a.soft(Vector3.UP*1.393,.416,.037,.416,.015,BRASS)
	a.soft(Vector3.UP*1.57,.289,.341,.289,.038,Color("#ffdd96"))
	for s in [-1,1]:
		for z in [-1,1]:
			a.rod(Vector3(s*.138,1.389,z*.138),Vector3(s*.181,1.78,z*.181),.042,frame)
		a.rod(Vector3(s*.159,1.55,-.155),Vector3(s*.159,1.61,.156),.018,BRASS)
	a.soft(Vector3.UP*1.764,.456,.063,.456,.018,BRASS)
	a.soft(Vector3.UP*1.802,.513,.047,.513,.016,frame)
	for j in 4:
		var p:=Basis(Vector3.UP,j*PI*.5)
		a.triangle(p*Vector3(-.26,1.82,.26),Vector3.UP*1.993,p*Vector3(.26,1.82,.26),BRONZE.lightened(.028*j))
		a.rod(p*Vector3(.248,1.818,.248),Vector3.UP*1.987,.023,BRASS)
	a.orb(Vector3.UP*2.013,.124,.144,.124,BRASS)
