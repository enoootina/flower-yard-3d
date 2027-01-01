extends SceneTree
# Track the same point on the contact patch across consecutive samples,
# including the walk-to-run transition and stacked movement upgrades.
var failures:=0
func _initialize()->void:call_deferred("go")
func go()->void:
	var scene:=Node3D.new()
	root.add_child(scene)
	var f:=preload("res://scripts/farmer.gd").new()
	scene.add_child(f)
	f.set_physics_process(false)
	var x=f.body
	var worst:=.0
	var least:=INF
	var cases:=0
	var sk:Skeleton3D=f.pack_rig
	var arrays=x.suit.mesh.surface_get_arrays(0)
	var pts:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
	var ids:PackedInt32Array=arrays[Mesh.ARRAY_BONES]
	var weights:PackedFloat32Array=arrays[Mesh.ARRAY_WEIGHTS]
	for side in [".r",".l"]:
		var foot:=sk.find_bone("foot"+side)
		var sole:=PackedVector3Array()
		for i in pts.size():
			if pts[i].y>=.085:continue
			for k in range(i*4,i*4+4):
				if ids[k]==foot and weights[k]>.999:sole.append(pts[i])
		for v in [.9,1.9,2.4,3.,4.8,6.,8.4,10.8,14.4,17.28]:
			x.locomotion(v/4.8)
			for i in 12:
				f.steps.advance(Vector3.BACK*v/60.,1./60.,0.)
				x.animator.advance(.01666667)
			var last:=Transform3D.IDENTITY
			var prev:=INF
			var low:=INF
			var high:=-INF
			var slip:=0.
			var count:=0
			var prev_pt:=Vector3.ZERO
			for i in 121:
				f.steps.phase=i/120.
				x.animator.advance(.001)
				var pose:Transform3D=sk.global_transform*sk.get_bone_global_pose(foot)*x.suit.skin.get_bind_pose(foot)
				var y:=INF
				var pt:=Vector3.ZERO
				for p in sole:
					var height:float=(pose*p).y
					if height<y:
						pt=p
						y=height
				low=minf(y,low)
				high=maxf(y,high)
				if y<.013 and prev<.013:
					slip+=absf((pose*prev_pt-last*prev_pt).z+f.steps.step_distance/120.)
					count+=1
				prev=y
				prev_pt=pt
				last=pose
			worst=maxf(worst,slip)
			least=minf(least,low)
			cases+=1
			if count<10 or slip>.022 or low<-.0001 or low>.006 or high<.05:
				push_error("ground contact %s v=%.2f drift=%.5f count=%d y=%.5f..%.5f"%[side,v,slip,count,low,high])
				failures+=1
	scene.free()
	if failures==0:print("PASS: ",cases," boot cycles, peak drift ",worst,", minimum clearance ",least)
	quit(1 if failures>0 else 0)
