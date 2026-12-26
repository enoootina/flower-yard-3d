extends Node3D
## Mature at 9 seconds. The 1.15 / 3 normalized bud threshold follows the reference.
const Models = preload("res://scripts/procedural_meshes.gd")
const Farmer = preload("res://scripts/farmer.gd")
const Library = preload("res://scripts/model_library.gd")
const REGROW := 9.0
var kind := 0
var age := REGROW
var buds: MeshInstance3D
var flowers: Node3D

func plant(variety: int, closed: Mesh, open: Mesh) -> void:
	kind = variety
	var leaves:=Library.place(self,"bush_base",Vector3.ZERO,true)
	if Library.imported("bush_base") and leaves.get_child_count()>0:
		# Keep the leafy canopy below its flowers, including for replacement GLBs.
		var mesh_bounds: Array[AABB]=[]
		Library.inspect(leaves.get_child(0),Transform3D.IDENTITY,mesh_bounds)
		if not mesh_bounds.is_empty():
			var box:=mesh_bounds[0]
			for section in mesh_bounds: box=box.merge(section)
			leaves.scale=Vector3(clampf(1.56/maxf(.1,box.size.x),1.,2.2),1.,clampf(1.34/maxf(.1,box.size.z),1.,2.55))
	buds = Models.instance(self,closed)
	Library.wind(buds)
	if Library.imported(Library.FLOWERS[kind]):
		flowers=Node3D.new()
		add_child(flowers)
		for i in 6:
			var a:=TAU*i/6.0+kind*.4
			Library.place(flowers,Library.FLOWERS[kind],Vector3(cos(a)*.49,.72+.09*sin(2*a),sin(a)*.43),true)
	else:
		flowers=Models.instance(self,open)
		Library.wind(flowers)
	buds.visible = false

func advance(dt: float, visitor: Farmer) -> void:
	age = minf(REGROW,age+dt)
	if age>=REGROW and global_position.distance_squared_to(visitor.global_position)<1.50 and visitor.collect(kind,global_position+Vector3.UP*.8):
		age=0.0
	buds.visible = age>=3.45 and age<REGROW
	flowers.visible = age>=REGROW
	if buds.visible:
		buds.scale=Vector3.ONE*lerpf(.72,1.0,(age-3.45)/5.55)
