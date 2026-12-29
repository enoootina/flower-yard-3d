extends Node3D
## A short roller table on the working side of each workshop. Its load follows
## the actual batch clock, so a stopped or blocked machine stops visibly.
const Art = preload("res://scripts/market_art.gd")
const District = preload("res://scripts/district_art.gd")
var load_view := MeshInstance3D.new()
var mesh_key := -1
var flywheel:MeshInstance3D

func _ready() -> void:
	# Fit the roller between the input and output drawers.
	scale=Vector3(.474,.842,.671)
	var bench := Art.new()
	bench.slab(Vector3(0,.61,0),1.96,.61,.12,.08,Color("#294f4a"),Art.WALNUT)
	for x in [-.81,.81]:
		for z in [-.21,.21]:
			bench.shape("post",Vector3(x,.26,z),Vector3(.09,.52,.09),Art.WALNUT)
	for i in 12:
		bench.shape("post",Vector3(-.84+i*.15,.64,0),Vector3(.12,.48,.12),Color("#90bab0") if i%2 else Color("#729c95"),Vector3(PI/2,0,0))
	for side in [-1,1]:
		bench.shape("box",Vector3(0,.68,side*.29),Vector3(1.95,.09,.055),Art.HONEY)
	Art.instance(self,bench.finish())
	var wheel:=Art.new()
	wheel.shape("post",Vector3.ZERO,Vector3(.39,.085,.39),Art.WALNUT,Vector3(PI/2,0,0))
	wheel.shape("post",Vector3(0,0,.052),Vector3(.32,.042,.32),Art.HONEY,Vector3(PI/2,0,0))
	for spoke in 3:
		wheel.shape("box",Vector3(0,0,.083),Vector3(.26,.044,.032),Art.TEAL,Vector3(0,0,spoke*PI/3.))
	wheel.shape("round",Vector3(0,0,.11),Vector3(.084,.084,.06),Art.CREAM)
	flywheel=Art.instance(self,wheel.finish(),Vector3(.61,.46,.32))
	add_child(load_view)
	load_view.hide()

func follow(fraction:float,raw:int,finished:int) -> void:
	load_view.visible=fraction>=0.
	if not load_view.visible:return
	var t:=clampf(fraction,0.,1.)
	flywheel.rotation.z=-TAU*t
	var kind:=raw if t<.58 else finished
	if mesh_key!=kind:
		mesh_key=kind
		load_view.mesh=District.goods(self,kind)
	load_view.position=Vector3(lerpf(-.78,.78,t),.73+.025*sin(t*PI),0)
	load_view.scale=Vector3(1./scale.x,1./scale.y,1./scale.z)*(.71+.125*smoothstep(.45,.70,t))
