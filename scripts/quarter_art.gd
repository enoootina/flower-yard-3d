extends "res://scripts/heirloom.gd"
## Shared meshes for seasonal beds, the small accents worn by customers,
## and the illuminated brackets on workshop fronts.
const BLOOM:=[Color("#f86b91"),Color("#f7bc29"),Color("#d34d37"),Color("#ede9ff")]
const PIP:=[Color("#fff4d7"),Color("#7c4c30"),Color("#ffb352"),Color("#7ccad0")]
static var quarters:={}

static func mesh_for_season(piece_name:String,n:int=0)->Mesh:
	var key:=piece_name+str(n)
	if quarters.has(key):return quarters[key]
	var a=load("res://scripts/quarter_art.gd").new()
	match piece_name:
		"bed":a.planter()
		"crop":a.stems(n)
		"trim":a.trim(n)
		"arc":a.spectrum()
		"bracket":a.bracket()
	var built:Mesh=a.finish()
	if piece_name in ["arc","bracket"]:
		var ink:=StandardMaterial3D.new()
		ink.vertex_color_use_as_albedo=true
		ink.vertex_color_is_srgb=true
		ink.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		ink.cull_mode=BaseMaterial3D.CULL_DISABLED
		if piece_name=="arc":
			ink.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
			ink.disable_fog=true
		else:
			ink.emission_enabled=true
			ink.emission=Color("#ff9d38")
			ink.emission_energy_multiplier=.36
		built.surface_set_material(0,ink)
	quarters[key]=built
	return built

func planter()->void:
	# Round wicker basket. The bed stays below the farmer's knees.
	shape("post",Vector3.UP*.105,Vector3(1.34,.173,1.34),Color("#c98553"))
	for i in 12:
		var t:=i*TAU/12.
		shape("box",Vector3(.611*cos(t),.13,.611*sin(t)),Vector3(.11,.208,.182),Color("#f3c77a") if i%2==0 else WOOD,Vector3(0,-t,0))
	shape("post",Vector3.UP*.236,Vector3(1.44,.064,1.44),Color("#e4a857"))
	shape("post",Vector3.UP*.269,Vector3(1.28,.031,1.28),Color("#815439"))
	for i in 8:
		var t:=i*2.399
		shape("petal",Vector3(.37*cos(t),.318,.36*sin(t)),Vector3(.576,.111,.252),LEAF.lightened(.07*(i%3)),Vector3(0,-t,.25))

func stems(n:int)->void:
	for i in 7:
		var t:=i*2.399
		var h:=.28+.085*(i%3)+(.156 if n==1 else 0.)
		var head:=Vector3(.447*cos(t),h,.44*sin(t)) if i else Vector3(0,h+.25,0)
		shape("stalk",Vector3(head.x,h*.5,head.z),Vector3(.039,head.y,.039),Color("#568543"))
		for j in 2:
			var a:=t+j*PI
			shape("petal",head+Vector3(.118*cos(a),-.126,.118*sin(a)),Vector3(.323,.087,.104),Color("#82bd48"),Vector3(0,-a,.39))
		var count:int=[5,9,7,5][n]
		for j in count:
			var a:=j*TAU/count
			var turn:float=[1.06,.22,.59,.79][n]
			var s:=.098 if n==0 else .128
			shape("petal",head+Vector3(s*cos(a),.014,s*sin(a)),Vector3(.26,.09,.13),BLOOM[n].lightened(.14*(j%2)),Vector3(0,-a,turn))
		orb(head+Vector3.UP*.047,.135,.13,.135,PIP[n])

func trim(n:int)->void:
	# Local to the portrait. The same transform as the face compensates
	# for the wearer's proportions and follows the tilt of the head.
	match n:
		0,4:
			var summer:=n==4
			var center:=Vector3(-.122,.202,.110)
			var count:=8 if summer else 5
			for i in count:
				var a:=i*TAU/count
				var offset:=Vector3(.026*cos(a),.026*sin(a),.010*cos(a))
				orb(center+offset,.038 if summer else .044,.026,.023,BLOOM[1 if summer else 0],Vector3(0,-.34,a))
			orb(center+Vector3(-.004,0,.012),.036,.036,.023,PIP[1] if summer else GOLD)
		1:
			# The bridge clears the nose. Arms run from the outer rims to
			# the ears rather than through the tinted lenses.
			for side in [-1,1]:
				var pos:=Vector3(side*.056,.150,.142)
				var turn:=Vector3(0,side*.18,0)
				orb(pos,.095,.073,.018,Color("#fac869"),turn)
				orb(pos+Vector3.BACK*.006,.081,.061,.018,Color("#305363"),turn)
				orb(pos+Vector3(-.010,.012,.014),.022,.008,.006,PALE,Vector3(0,side*.18,.4))
				rod(Vector3(side*.100,.155,.134),Vector3(side*.123,.144,.041),.006,GOLD)
			rod(Vector3(-.016,.154,.150),Vector3(.016,.154,.150),.007,GOLD)
		2:
			orb(Vector3(0,-.026,0),.274,.068,.230,Color("#b34521"))
			for j in 2:soft(Vector3(-.040-j*.036,-.080+j*.010,.103),.043,.133,.037,.008,WOOD,Vector3(-.15,0,-.213-j*.35))
		3:
			orb(Vector3(0,-.023,0),.278,.071,.232,Color("#388194"))
			for side in [-1,1]:
				var pos:=Vector3(side*.141,.117,.037)
				orb(pos,.074,.104,.096,Color("#d24769"))
				orb(pos+Vector3(side*.020,.0,.0),.052,.073,.063,PALE)

func bracket()->void:
	for i in 2:
		var tint:=Color("#ffe09b") if i==0 else Color("#ffb749")
		var pos:=Vector3(i*.165,0.,0)
		soft(pos,.142,.289,.207,.02,tint)
		soft(pos+Vector3.UP*.192,.142,.069,.21,.01,PALE)

func spectrum()->void:
	var colors:=[Color("#ff867a"),Color("#ffbb68"),Color("#ffe987"),Color("#8ef8bc"),Color("#7ae7ff"),Color("#8ca3fc"),Color("#ce9dfb")]
	for band in colors.size():
		var tone:Color=colors[band]
		var r1:=1.-band*.028
		var r2:=r1-.028
		for i in 32:
			var u:float=(i+.5)/32.
			tone.a=.73*pow(sin(u*PI),.64)
			var a:=PI*(.086+i*.828/32.)
			var b:=a+PI*.828/32.
			var p:=Vector3(cos(a),sin(a),0.)
			var q:=Vector3(cos(b),sin(b),0.)
			quad(r1*p,r1*q,r2*q,r2*p,tone)
