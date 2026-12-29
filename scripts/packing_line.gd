extends Node3D
## A short roller table on the working side of each workshop. Its load follows
## the actual batch clock, so a stopped or blocked machine stops visibly.
const Art = preload("res://scripts/market_art.gd")
const District = preload("res://scripts/district_art.gd")
var load_view := MeshInstance3D.new()
var mesh_key := -1

func _ready() -> void:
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
	add_child(load_view)
	load_view.hide()

func follow(fraction:float,raw:int,finished:int) -> void:
	load_view.visible=fraction>=0.
	if not load_view.visible:return
	var t:=clampf(fraction,0.,1.)
	var kind:=raw if t<.58 else finished
	if mesh_key!=kind:
		mesh_key=kind
		load_view.mesh=District.goods(self,kind)
	load_view.position=Vector3(lerpf(-.78,.78,t),.73+.025*sin(t*PI),0)
	load_view.scale=Vector3.ONE*(1.15+.18*smoothstep(.45,.70,t))
