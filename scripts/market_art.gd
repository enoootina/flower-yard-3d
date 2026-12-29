extends "res://scripts/procedural_meshes.gd"
## Shared solid silhouettes for the market, readable from the portrait camera.
const HONEY := Color("#e0a249")
const CREAM := Color("#ffe4a0")
const WALNUT := Color("#774527")
const TEAL := Color("#145944")
static var cache := {}

static func model(key:String) -> Mesh:
	if cache.has(key): return cache[key]
	var art = load("res://scripts/market_art.gd").new()
	match key:
		"basket": art.basket()
		"platform": art.platform()
		_: art.icon(key)
	cache[key]=art.finish()
	return cache[key]

func basket() -> void:
	slab(Vector3.UP*.04,1.05,.68,.09,.07,WALNUT,WALNUT)
	slab(Vector3.UP*.17,.97,.60,.115,.07,Color("#684931"),WALNUT)
	for row in 6:
		var y:=.075+row*.085
		var w:=1.00+row*.036
		var d:=.65+row*.023
		var cane:=HONEY.lightened(.20) if row==5 else HONEY.darkened(.13+.08*(row%2))
		for side in [-1,1]:
			shape("box",Vector3(0,y*(.58 if side<0 else 1.),side*d*.5),Vector3(w,.088 if side<0 else .073,.065),cane)
			shape("box",Vector3(side*w*.5,y,0),Vector3(.06,.073,d),cane.darkened(.13))
	for side in [-1,1]:
		for x in [-.42,-.19,.04,.27,.46]:
			shape("box",Vector3(x,.16 if side<0 else .26,side*.364),Vector3(.043,.32 if side<0 else .53,.056),WALNUT.lightened(.15),Vector3(side*.1,0,0))
		shape("box",Vector3(side*.28,.42,.37),Vector3(.13,.74,.075),WALNUT,Vector3(.24,0,0))

# Five stems across and three staggered rows inside the wicker rim.
static func basket_slot(i:int,kind:int=0) -> Vector3:
	# Fill the visible rim first. The last five crowns rise above both rows.
	var col:=i%5
	var row:=floori(i/5.)
	var base:=.39 if kind>=3 else .22
	var depth:float=[-.23,.10,-.04][row%3]
	return Vector3((col-2)*.215,base+[0.,.11,.36][row%3]+.27*floori(row/3.),depth)

static func basket_tilt(i:int) -> Vector3:
	var slot:=basket_slot(i)
	return Vector3(-.10+slot.z*.35,i*2.40,-slot.x*.51)

func platform() -> void:
	slab(Vector3.UP*.12,1.53,1.00,.12,.14,WALNUT,WALNUT)
	slab(Vector3.UP*.155,1.51,.99,.035,.14,CREAM,HONEY)
	slab(Vector3.UP*.178,1.40,.88,.023,.12,TEAL,TEAL)
	for x in [-.58,.58]:
		for z in [-.29,.29]:
			shape("post",Vector3(x,.19,z),Vector3(.065,.025,.065),HONEY)

func flower_head(k:int,at:Vector3,s:float) -> void:
	var t:Color=[Color("#f04d91"),Color("#9a57ec"),Color("#fc5940")][k]
	for i in 5:
		var a:=i*TAU/5.0
		shape("round",at+Vector3(cos(a)*.12,0,sin(a)*.12)*s,Vector3(.27,.105,.13)*s,Color("#349660"),Vector3(0,-a,0))
	for layer in (3 if k==0 else 1):
		var n:=(10-layer*2) if k==0 else (5 if k==1 else 4)
		for i in n:
			var a:=i*TAU/n+layer*.47
			var r:=.14-layer*.044
			shape("round",at+Vector3(cos(a)*r,.06+layer*.059,sin(a)*r)*s,Vector3(.24 if k==2 else .208,.05 if k==2 else .10,.21 if k==2 else .176)*s,t.lightened(.10*(i%2)+.18*layer),Vector3(0,-a,.33))
	shape("round",at+Vector3.UP*.163*s,Vector3(.128,.096,.128)*s,CREAM if k!=2 else WALNUT)

func crystal_bloom()->void:
	flower_head(1,Vector3.ZERO,2.)
	# A faceted turquoise crystal stands above the petals, even with particles off.
	var center:=Vector3.UP*.58
	for i in 6:
		var a:=i*TAU/6.
		var b:=(i+1)*TAU/6.
		var p:=center+Vector3(cos(a),0,sin(a))*.22
		var q:=center+Vector3(cos(b),0,sin(b))*.22
		triangle(center+Vector3.UP*.18,p,q,Color("#8bfffc").lightened((i%3)*.14))
		triangle(center-Vector3.UP*.26,q,p,Color("#199ebd").lightened((i%3)*.22))

func icon(key:String) -> void:
	if key.begins_with("sheaf"):
		var k:=key.trim_prefix("sheaf").to_int()
		var stem:=Color("#407944")
		shape("post",Vector3.UP*.28,Vector3(.034,.56,.034),stem)
		for side in [-1,1]:
			shape("round",Vector3(side*.050,.32+side*.05,0),Vector3(.13,.058,.068),stem.lightened(.20),Vector3(0,0,side*.48))
		flower_head(k,Vector3.UP*.55,.69)
		for side in [-1,1]:
			var bud:=Vector3(side*.096,.47,side*.048)
			shape("post",bud-Vector3(side*.04,.12,0),Vector3(.022,.28,.022),stem,Vector3(0,0,-side*.33))
			flower_head(k,bud,.38)
	elif key.begins_with("cargo"):
		var k:=int(key.trim_prefix("cargo"))
		if k<3:
			flower_head(k,Vector3.ZERO,[.67,.61,.65][k])
		elif k==3:
			for i in 3:
				var a:=i*TAU/3
				flower_head(i,Vector3(cos(a)*.091,.025,sin(a)*.091),.47)
		elif k==7:
			shape("round",Vector3.UP*.15,Vector3(.34,.30,.23),Color("#bc91d9"))
			shape("post",Vector3.UP*.30,Vector3(.12,.10,.12),HONEY)
			shape("round",Vector3.UP*.39,Vector3(.16,.12,.15),CREAM)
			shape("box",Vector3(0,.15,.11),Vector3(.14,.08,.019),CREAM)
		elif k==8:
			for i in 3:
				shape("round",Vector3((i-1)*.10,.10+.06*(i%2),0),Vector3(.17,.18,.08),HONEY)
		else:
			shape("post",Vector3.UP*.14,Vector3(.32,.27,.32),[Color("#bd3854"),HONEY,Color("#d2664b"),Color("#98becf")][clampi(k-4,0,3)])
			shape("post",Vector3.UP*.15,Vector3(.326,.09,.326),CREAM)
			shape("post",Vector3.UP*.30,Vector3(.35,.07,.35),HONEY)
			shape("round",Vector3(-.092,.21,.122),Vector3(.026,.12,.018),Color("#fff6cd"))
	elif key=="gate":
		for side in [-1,1]:
			shape("post",Vector3(side*.21,.22,0),Vector3(.09,.44,.09),CREAM)
			shape("box",Vector3(side*.13,.24,.065),Vector3(.23,.18,.07),TEAL,Vector3(0,side*.58,0))
		shape("box",Vector3.UP*.45,Vector3(.54,.075,.09),HONEY)
	elif key=="fountain":
		shape("post",Vector3.UP*.085,Vector3(.66,.13,.43),CREAM)
		shape("post",Vector3.UP*.16,Vector3(.53,.04,.32),Color("#63c7cb"))
		shape("post",Vector3.UP*.24,Vector3(.10,.24,.10),HONEY)
		shape("round",Vector3.UP*.36,Vector3(.36,.09,.26),CREAM)
		shape("round",Vector3.UP*.46,Vector3(.10,.18,.10),Color("#7adad7"))
	elif key=="hat":
		shape("round",Vector3.ZERO,Vector3(.78,.12,.68),HONEY)
		shape("round",Vector3.UP*.12,Vector3(.49,.35,.43),CREAM)
		shape("post",Vector3.UP*.09,Vector3(.49,.071,.43),Color("#c75545"))
	elif key=="cart":
		slab(Vector3.UP*.20,.52,.33,.15,.035,HONEY,WALNUT)
		for x in [-.19,.19]:
			for z in [-.18,.18]:
				shape("round",Vector3(x,.02,z),Vector3(.16,.16,.075),CREAM)
		shape("box",Vector3(.25,.24,0),Vector3(.05,.35,.06),HONEY,Vector3(0,0,-.27))
	elif key=="crate":
		basket()
	elif key=="coffee":
		shape("post",Vector3.UP*.12,Vector3(.41,.30,.41),CREAM)
		shape("post",Vector3.UP*.28,Vector3(.33,.018,.33),WALNUT)
		shape("round",Vector3(.21,.14,0),Vector3(.16,.18,.08),HONEY)
