extends SceneTree
## Inspect the actual in-game indexed meshes and verify their mobile budgets.
const Builder=preload("res://scripts/procedural_meshes.gd")
const Heritage=preload("res://scripts/heirloom.gd")
var checks:=0
var bad:=0

func check(ok:bool,what:String)->void:
	checks+=1
	if not ok:
		bad+=1
		push_error(what)

func shape_data(mesh:Mesh,budget:int,tag:String)->void:
	var data:=mesh.surface_get_arrays(0)
	var positions:PackedVector3Array=data[Mesh.ARRAY_VERTEX]
	var normals:PackedVector3Array=data[Mesh.ARRAY_NORMAL]
	var indices:PackedInt32Array=data[Mesh.ARRAY_INDEX]
	var tint:PackedColorArray=data[Mesh.ARRAY_COLOR]
	var triangles:=indices.size()/3
	var seen:={}
	var ok:=normals.size()==positions.size() and tint.size()==positions.size()
	for i in positions.size():
		if not positions[i].is_finite() or not normals[i].is_finite() or normals[i].length_squared()<.91:ok=false
		seen[tint[i].to_rgba32()]=true
	for i in indices:
		if i<0 or i>=positions.size():ok=false
	check(ok,tag+" finite indexed geometry")
	check(mesh.get_surface_count()==1 and triangles>0 and triangles<=budget,tag+" one surface within budget")
	check(seen.size()>=8,tag+" pigment variation")
	print(tag," ",triangles," tris, ",seen.size()," colours")

func _initialize()->void:call_deferred("run")
func run()->void:
	for k in 3:
		for bud in [true,false]:
			var crown:Mesh=Builder.new().bush_crown(k,bud)
			shape_data(crown,3200,"Crop %d, bud %s"%[k,bud])
			check(crown==Builder.new().bush_crown(k,bud),"Shared crown")
			var scene:=Node3D.new()
			var plant:=Builder.instance(scene,crown)
			preload("res://scripts/model_library.gd").wind(plant)
			var ink:=plant.get_active_material(0) as ShaderMaterial
			check(ink!=null and ink.get_shader_parameter("vertex_paint")==true,"Wind preserves pigment over generic finish")
			scene.free()
			var bounds:=crown.get_aabb()
			check(bounds.position.y>=0. and bounds.end.y<1.6 and bounds.size.x<2.8 and bounds.size.z<2.8,"Stay inside planting envelope")
			if not bud:
				var arrays:=crown.surface_get_arrays(0)
				var offsets:PackedVector2Array=arrays[Mesh.ARRAY_TEX_UV]
				var phases:PackedVector2Array=arrays[Mesh.ARRAY_TEX_UV2]
				var hinges:={}
				var ready:=false
				for i in offsets.size():
					if offsets[i]!=Vector2.ZERO:
						var pivot:Vector3=arrays[Mesh.ARRAY_VERTEX][i]-Vector3(offsets[i].x,phases[i].x,offsets[i].y)
						hinges[pivot.snappedf(.01)]=true
						if phases[i].y>.05:ready=true
				check(hinges.size()>=4 and ready,"Distinct unfolding centres")
	shape_data(Builder.new().foliage(0),320,"Leaf whorls")
	var herbs:=Builder.new()
	Builder.Flora26.lavender(herbs,Vector3.ZERO)
	shape_data(herbs.finish(),600,"Perfume lavender")
	for k in 4:shape_data(Heritage.piece("oak",0,k),2650,"Grove %d"%k)
	for daisies in [false,true]:
		var b:=Builder.new()
		Builder.Flora26.meadow(b,daisies)
		shape_data(b.finish(),75,"Meadow "+str(daisies))
	print("Geometry ",checks," checks, ",bad," failures")
	if bad==0:print("PASS: layered flower heads, annual foliage, shared wind meshes and triangle counts")
	quit(1 if bad else 0)
