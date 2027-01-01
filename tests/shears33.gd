extends SceneTree
## Approximate both grip pads by their authored ellipsoids. Sample the
## skinned vertices at rest, through opening, and after repeated cuts.
const Actor=preload("res://scripts/market_actor.gd")
func _initialize()->void:call_deferred("run")
func run()->void:
	var a:=Actor.new()
	root.add_child(a)
	a.setup("gatherer",Vector3.ZERO)
	var sk:Skeleton3D=a.skin.suit.get_parent()
	var skin:=a.skin.suit.skin
	var data:=a.skin.suit.mesh.surface_get_arrays(0)
	var pts:PackedVector3Array=data[Mesh.ARRAY_VERTEX]
	var ids:PackedInt32Array=data[Mesh.ARRAY_BONES]
	var weights:PackedFloat32Array=data[Mesh.ARRAY_WEIGHTS]
	var palm:=sk.find_bone("hand.r")
	var hand:=sk.get_bone_global_rest(palm)
	var first:=0
	while first<pts.size() and ids[first*4]!=palm:first+=1
	if first<72 or first+360>pts.size():
		a.free()
		quit(1)
		return
	var bad:=0
	var worst:=0.
	var contact:=0.
	var closed:=skin.get_bind_pose(a._grip_first)
	for cycle in 20:
		a.set_shears(.33)
		a.set_shears(.035)
	if not closed.is_equal_approx(skin.get_bind_pose(a._grip_first)):bad+=1
	for angle in [.035,.125,.20,.25,.33,.035]:
		a.set_shears(angle)
		for j in 2:
			var blade:=a.shears[j]
			var model:Transform3D=hand*blade.get_parent().transform*blade.transform
			var side:=j*2-1
			var pivot:=Vector3(-.046*side,.016*side,-.149)
			for n in range(-1,5):
				var gap:=10000.
				for i in range(first+n*72,first+(n+1)*72):
					var p:=Vector3.ZERO
					for q in 4:
						var b:=ids[4*i+q]
						p+=weights[4*i+q]*(sk.get_bone_global_rest(skin.get_bind_bone(b))*skin.get_bind_pose(b)*pts[i])
					var loc:Vector3=model.affine_inverse()*p-pivot
					var d:=((loc/Vector3(.041,.0415,.1505)).length()-1.)*.041
					gap=minf(gap,d)
				if gap<-.001 or not is_finite(gap):bad+=1
				worst=minf(gap,worst)
				if (j==0 and n==4) or (j==1 and n in [0,1,2,3]):
					contact=maxf(contact,gap)
					if gap>.009:bad+=1
	print("Grip proxy worst ",worst," contact ",contact," failed ",bad)
	a.free()
	if bad==0:print("PASS: pruner contact across six poses and repeated closure")
	quit(1 if bad else 0)
