extends Node3D
## Mature at 9 seconds. The 1.15 / 3 normalized bud threshold follows the reference.
const Models = preload("res://scripts/procedural_meshes.gd")
const Farmer = preload("res://scripts/farmer.gd")
const REGROW := 9.0
var kind := 0
var age := REGROW
var buds: MeshInstance3D
var flowers: MeshInstance3D

func plant(variety: int, foliage: Mesh, closed: Mesh, open: Mesh) -> void:
	kind = variety
	Models.instance(self,foliage)
	buds = Models.instance(self,closed)
	flowers = Models.instance(self,open)
	buds.visible = false

func advance(dt: float, visitor: Farmer) -> void:
	age = minf(REGROW,age+dt)
	if age>=REGROW and global_position.distance_squared_to(visitor.global_position)<1.50 and visitor.collect(kind,global_position+Vector3.UP*.8):
		age=0.0
	buds.visible = age>=3.45 and age<REGROW
	flowers.visible = age>=REGROW
	if buds.visible:
		buds.scale=Vector3.ONE*lerpf(.72,1.0,(age-3.45)/5.55)
