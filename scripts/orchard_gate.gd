extends Node3D
## A visual boundary, independent of navigation and the permanent purchase pad.
## The two leaves pivot on their actual hinges. Nothing runs while shut.
const Art=preload("res://scripts/procedural_meshes.gd")
const GATE_Z:=12.77
const SETBACK:=.50
const HINGE:=1.19
const OAK:=Color("#ce884c")
const DARK:=Color("#72452f")
const CREAM:=Color("#ffe6b4")
const PINE:=Color("#186053")
const BRASS:=Color("#f5b443")
const COPPER:=Color("#9a5c35")
const TIPS:=[Color("#85b440"),Color("#7bbb58"),Color("#79b5a3")]
const GREENS:=[Color("#337046"),Color("#25755c"),Color("#3c696c")]
const BLOSSOMS:=[Color("#ff7791"),Color("#ff9d51"),Color("#e14056")]

static var last_key:=-1
static var hedge_mesh:ArrayMesh
static var leaves:Array[ArrayMesh]=[]
static var glass_mesh:ArrayMesh

var glow:=OmniLight3D.new()
var _glass:StandardMaterial3D
var _wings:Array[MeshInstance3D]=[]

func build(east:float,region:int,sector:int)->void:
	position=Vector3(east,0,GATE_Z)
	name="OrchardGate"
	var key:=sector+4*region
	if last_key!=key:
		var b:=Art.new()
		for s in [-1,1]:
			_border(b,s,region,sector)
			_pier(b,s,region)
		hedge_mesh=b.finish()
		last_key=key
	Art.instance(self,hedge_mesh).name="RoseHedge"
	if leaves.is_empty():
		var glass:=Art.new()
		for s in [-1,1]:
			leaves.append(_leaf(s))
			glass.shape("box",Vector3(SETBACK,1.435,s*1.40),Vector3(.26,.32,.26),Color("#ffe097"))
		glass_mesh=glass.finish()
	var lanterns:=Art.instance(self,glass_mesh)
	lanterns.name="LanternGlass"
	lanterns.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_glass=Art.surface_material.duplicate() as StandardMaterial3D
	_glass.emission_enabled=true
	_glass.emission=Color("#ffb63c")
	lanterns.material_override=_glass
	# A single shadowless pool of light spans both gateposts.
	add_child(glow)
	glow.position=Vector3(-.38,1.39,0.)
	glow.light_color=Color("#ffb44d")
	glow.omni_range=3.15
	glow.visible=false
	ready_light(false)
	for i in 2:
		var leaf:=Art.instance(self,leaves[i],Vector3(SETBACK,0,(2*i-1)*HINGE))
		leaf.name="GardenDoor%d"%i
		_wings.append(leaf)

func ready_light(active:bool)->void:
	# Amber even when locked. The active gate also glows in daylight.
	if _glass:_glass.emission_energy_multiplier=3.0 if active else .86

func open()->Tween:
	# The market outlives the doors. Keep the newly connected path in
	# view for a moment after removing the hedge, even on a level win.
	var motion:=get_parent().create_tween().set_parallel()
	for i in _wings.size():
		motion.tween_property(_wings[i],"rotation:y",deg_to_rad(90.)*(1-2*i),.59).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	motion.tween_property(self,"position:y",-.12,.39).set_delay(.69)
	motion.tween_property(self,"scale:y",.02,.52).set_delay(.56).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	motion.tween_property(_glass,"emission_energy_multiplier",.0,.37).set_delay(.56)
	motion.tween_property(glow,"light_energy",.0,.62).set_delay(.35)
	motion.chain().tween_callback(queue_free)
	motion.chain().tween_interval(1.34)
	return motion

static func _leaf(s:int)->ArrayMesh:
	var a:=Art.new()
	# Arched picket tops, two painted rails and a diagonally braced frame.
	for i in 6:
		var t:=(i+.5)/6.
		var z:=-s*1.17*t
		var h:=.84+.24*smoothstep(0.,1.,t)
		a.shape("box",Vector3(0.,(h+.17)*.5,z),Vector3(.096,h-.17,.161),OAK.lightened(.11*(i%2)))
		a.shape("box",Vector3(0.,h,z),Vector3(.116,.097,.117),CREAM,Vector3(PI*.25,0.,0.))
	for h in [.26,.715]:
		a.shape("box",Vector3(0.,h,-s*.59),Vector3(.164,.123,1.17),PINE)
		a.shape("box",Vector3(0.,h+.059,-s*.59),Vector3(.169,.022,1.17),CREAM)
		a.shape("post",Vector3(0.,h,.009*s),Vector3(.112,.177,.112),COPPER)
		a.shape("post",Vector3(0.,h+.075,.009*s),Vector3(.115,.046,.115),BRASS)
	for face in [-1.,1.]:
		a.shape("box",Vector3(face*.064,.488,-s*.58),Vector3(.045,.088,1.04),CREAM,Vector3(s*.395,0.,0.))
		a.shape("box",Vector3(face*.091,.64,-s*1.049),Vector3(.046,.27,.15),DARK)
		a.shape("petal",Vector3(face*.131,.66,-s*1.049),Vector3(.132,.12,.12),BRASS)
	return a.finish()

static func _pier(b:Art,s:int,region:int)->void:
	var foot:=Vector3(SETBACK,0,s*1.40)
	b.slab(foot+Vector3.UP*.24,.44,.44,.26,.055,CREAM,Color("#bf9266"))
	b.slab(foot+Vector3.UP*.305,.485,.485,.07,.068,CREAM,OAK)
	b.slab(foot+Vector3.UP*1.13,.345,.345,.83,.046,CREAM,OAK)
	b.slab(foot+Vector3.UP*1.17,.41,.41,.08,.04,BRASS,PINE)
	b.slab(foot+Vector3.UP*1.24,.46,.46,.07,.05,CREAM,OAK)
	b.slab(foot+Vector3.UP*1.30,.341,.341,.062,.025,COPPER,PINE)
	for x in [-.136,.136]:
		for z in [-.136,.136]:
			b.shape("box",foot+Vector3(x,1.44,z),Vector3(.032,.306,.032),DARK)
	b.slab(foot+Vector3.UP*1.625,.436,.436,.052,.025,PINE,BRASS)
	var rim:=[Vector3(-.222,1.614,-.222),Vector3(.222,1.614,-.222),Vector3(.222,1.614,.222),Vector3(-.222,1.614,.222)]
	for i in 4:
		b.triangle(foot+Vector3.UP*1.786,foot+rim[i],foot+rim[(i+1)%4],PINE.lightened(.048*(i%2)))
	b.shape("petal",foot+Vector3.UP*1.80,Vector3(.124,.139,.124),BRASS)
	# Trailing roses draped over the outer shoulder of each gatepost.
	for i in 6:
		var at:=foot+Vector3(.175+.063*cos(i),1.05-.134*i,s*(.09+i*.084))
		b.shape("petal",at,Vector3(.218,.24,.315),GREENS[region].lerp(TIPS[region],.13*(i%5)),Vector3(s*.67,.15*i,0.))
		if i%2==0:_rose(b,at+Vector3(.085,.074,.04),BLOSSOMS[region] if i!=2 else CREAM,.93)

static func _rose(b:Art,at:Vector3,tint:Color,size:float)->void:
	for k in 5:
		var a:=k*TAU/5.
		var off:=Vector3(.066*cos(a),.045*sin(a),-.051*sin(a))
		b.shape("petal",at+off*size,Vector3(.126,.09,.115)*size,tint.lightened(.12*(k%2)),Vector3(.57,-a,0.))
	b.shape("petal",at+Vector3(.003,.047,.044)*size,Vector3.ONE*.083*size,BRASS)

static func _border(b:Art,s:int,region:int,sector:int)->void:
	var extent:=GATE_Z+15.6 if s<0 else 22.75-GATE_Z
	var count:=ceili((extent-1.6)/.77)
	var gap:=(extent-1.6)/count
	var rng:=RandomNumberGenerator.new()
	rng.seed=12133+sector*47+s*13
	var green:Color=GREENS[region]
	var tips:Color=TIPS[region]
	for i in count:
		var distance:=1.6+gap*(i+.48)
		var z:=distance*s
		# A shallow curve forms the recessed entry. At the square the hedge
		# is lower, so even the near edge of a busy shop stays visible.
		var x:=SETBACK*(1.-smoothstep(1.48,3.54,distance))+.048*sin(z*2.7)
		var short:=1.-smoothstep(3.84,4.87,absf(z+GATE_Z-5.35))
		var h:=(.835+.085*cos(z*1.83)+rng.randf_range(-.073,.073))*(1.-.37*short)
		var at:=Vector3(x,0.,z)
		b.shape("petal",at+Vector3.UP*h*.315,Vector3(.79,.88*h,1.27),green.darkened(.11))
		var tint:=green.lerp(tips,rng.randf_range(.18,.42))
		b.shape("petal",at+Vector3(.012,h*.62,.027),Vector3(.714,.80*h,1.177),tint,Vector3(.046,.12*sin(z*1.5),-.11))
		var side:=1. if i%2==0 else -1.
		var bud:=at+Vector3(side*.212,h*.73,.286)
		b.shape("petal",bud,Vector3(.416,h*.59,.608),tint.lerp(tips,.36),Vector3(.18,.32*sin(z),0.))
		if region==2:b.shape("petal",at+Vector3(0,h*.93,0),Vector3(.645,.272,.958),Color("#e5f2f4"))
		if i%5==1 or i==0:
			_rose(b,bud+Vector3(.023,h*.245,.021),BLOSSOMS[region],1.09)
			_rose(b,at+Vector3(.19,h*.94,.082),CREAM,.8)
		elif i%3==0:
			for k in 3:
				b.shape("petal",at+Vector3(.283,h*.78+.047*sin(k*2),.123*k-.232),Vector3.ONE*.099,BLOSSOMS[region].lerp(BRASS,.43))
