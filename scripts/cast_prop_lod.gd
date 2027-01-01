extends RefCounted
## Rigid props only. Keep the original workshop recipes and all hand anchors.
## A lower sampling rate affects round details, never the number of flowers,
## basket courses, berries, handles or ingredients in a customer's purchase.
const Props=preload("res://scripts/cast_props.gd")
const Travel=preload("res://scripts/cast_travel.gd")
const HEAVY:=[8,11,16]
static var compact:={}

class CoarseWorkshop:
	extends Props.Workshop

	func shape(kind:String,center:Vector3,size:Vector3,tint:Color,angles:=Vector3.ZERO)->void:
		# The six-sided welded sphere uses the same unit bounds and tint.
		super.shape("petal" if kind=="round" else kind,center,size,tint,angles)

	func turn(p:Vector3,rows:Array,c:Color,n:=24,square:=1.)->void:
		# Four samples per icing wave preserve the twelve scallops.
		super.turn(p,rows,c,48 if n==144 else (24 if n>=36 else mini(n,8)),square)

	func cord(path:Array,r:float,c:Color,axis:=Vector3.BACK,sides:=7,closed:=false)->void:
		# Keep both grip endpoints and the exact handle apex. Closed rims
		# retain all 48 samples to avoid cutting across a woven corner.
		var sample:=path
		if not closed and path.size()==31:
			sample=[]
			for i in path.size():
				if i%2==0 or i==15:sample.append(path[i])
		super.cord(sample,r,c,axis,mini(4,sides),closed)

static func reduced(slot:int)->ArrayMesh:
	if compact.has(slot):return compact[slot]
	var a:=CoarseWorkshop.new()
	a.weave_segments=48
	if slot==11:Props.cake(a)
	else:Props.basket(a,slot)
	Props.Finish.finish(a,slot,Props.Finish.PROP)
	var surface:=a.finish()
	surface.surface_set_material(0,Props.cache[slot].surface_get_material(0))
	compact[slot]=surface
	return surface

# One update per existing market visibility tick. The orthographic view
# changes object size on zoom, not as the customer walks to the screen edge.
# Retain a dead band when pinching. Portraits never enter this code path.
static func update(skin,extent:float,quality:int,allow_build:=true)->void:
	if not skin.keepsake:return
	var slot:int=Travel.FOLIO[skin.variant]
	if slot not in HEAVY:return
	var part:MeshInstance3D=skin.keepsake.meshes[0]
	var full:Mesh=Props.cache[slot]
	var use_coarse:=part.mesh!=full
	var threshold:=16. if quality<2 or skin.distant else 21.
	if quality==3:threshold=30.
	if extent>=threshold+1. and not use_coarse:
		if allow_build or compact.has(slot):part.mesh=reduced(slot)
	elif extent<=threshold-1. and use_coarse:part.mesh=full
