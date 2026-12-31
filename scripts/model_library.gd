extends RefCounted
## Bounding envelopes in metres. Fit uniformly, then align the bottom centre.
const DIR := "res://assets/models/world/"
const MODELS := preload("res://scripts/procedural_meshes.gd")
const PROPS := preload("res://scripts/world_props.gd")
const BREEZE := preload("res://shaders/garden_breeze.gdshader")
const FLOWERS := ["flower_peony","flower_violet","flower_poppy"]
const SIZE := {
	"barrow":Vector3(1.0,.90,1.7), "bushel":Vector3(.68,.53,.62), "garden_barrel":Vector3(.66,.91,.66),
	"canopy_oak":Vector3(5.4,6.2,5.4), "canopy_birch":Vector3(4.0,5.7,4.0),
	"tree_oak":Vector3(4.4,5.9,4.4), "tree_fir":Vector3(4.2,5.9,4.2),
	"fence":Vector3(.38,1.10,2.1), "gate":Vector3(.52,1.17,2.1),
	"stall_base":Vector3(2.7,2.2,1.9), "warehouse":Vector3(3.2,2.5,2.35),
	"bush_base":Vector3(1.70,.69,1.58), "flower_peony":Vector3(.57,.25,.57),
	"flower_violet":Vector3(.49,.22,.49), "flower_poppy":Vector3(.53,.22,.53),
	"fountain":Vector3(2.05,1.52,2.05), "apiary_hive":Vector3(1.3,1.35,1.15),
	"delivery_truck":Vector3(1.55,1.85,3.0), "well":Vector3(2.0,1.9,1.7)}
static var scenes := {}
static var meshes := {}
static var breezes := {}

static func imported(key: String) -> PackedScene:
	if not scenes.has(key):
		var path := DIR+key+".glb"
		scenes[key]=load(path) if ResourceLoader.exists(path) else null
	return scenes[key]

static func fallback(key: String) -> Mesh:
	if not meshes.has(key):
		if key=="bush_base": meshes[key]=MODELS.new().foliage(0)
		elif key in FLOWERS: meshes[key]=MODELS.new().flower(FLOWERS.find(key))
		else: meshes[key]=PROPS.new().build(key)
	return meshes[key]

static func inspect(node: Node, parent_transform: Transform3D, boxes: Array[AABB]) -> void:
	var pose := parent_transform
	if node is Node3D: pose *= (node as Node3D).transform
	if node is MeshInstance3D and node.mesh:
		node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		boxes.append(pose * node.get_aabb())
	for child in node.get_children(): inspect(child,pose,boxes)

static func place(parent: Node3D, key: String, at := Vector3.ZERO, windy := false) -> Node3D:
	assert(SIZE.has(key),"Unknown world model: "+key)
	var anchor := Node3D.new()
	parent.add_child(anchor)
	anchor.position=at
	var handmade:=key in ["fountain","well","delivery_truck","fence","gate","canopy_oak","canopy_birch","tree_oak","tree_fir"]
	# Preserve caller-installed PackedScene replacements, including modded prototypes.
	if scenes.get(key)!=null and scenes[key].resource_path!=DIR+key+".glb":handmade=false
	var scene:PackedScene=null if handmade else imported(key)
	var model: Node3D
	if handmade:
		var yard=preload("res://scripts/heirloom.gd")
		var k:=["canopy_oak","canopy_birch","tree_oak","tree_fir"].find(key)
		var fresh:=MeshInstance3D.new()
		fresh.mesh=yard.piece("oak" if k>=0 else key,yard.region_of(parent),maxi(0,k))
		if k<0:MODELS.varnish(fresh)
		model=fresh
	elif scene:
		model=scene.instantiate() as Node3D
	if not model:
		model=MeshInstance3D.new()
		(model as MeshInstance3D).mesh=fallback(key)
	var boxes: Array[AABB]=[]
	inspect(model,Transform3D.IDENTITY,boxes)
	if boxes.is_empty():
		model.free()
		model=MeshInstance3D.new()
		(model as MeshInstance3D).mesh=fallback(key)
		inspect(model,Transform3D.IDENTITY,boxes)
	var bounds := boxes[0]
	for b in boxes: bounds=bounds.merge(b)
	var size: Vector3=SIZE[key]
	var factor := INF
	for axis in 3:
		if bounds.size[axis]>.0001: factor=minf(factor,size[axis]/bounds.size[axis])
	if not is_finite(factor): factor=1.0
	var pivot := Vector3(bounds.get_center().x,bounds.position.y,bounds.get_center().z)
	anchor.add_child(model)
	model.transform=Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*factor),-pivot*factor)*model.transform
	if windy: wind(model)
	return anchor

static func wind(n: Node) -> void:
	if n is MeshInstance3D and n.mesh:
		for i in n.mesh.get_surface_count():
			var base: Material=n.get_active_material(i)
			# Procedural plants start with the shared rigid-surface finish.
			# Read their original vertex-colour settings before adding wind.
			if base and base==MODELS.finishes26:base=n.mesh.surface_get_material(i)
			if not breezes.has(base):
				var mat:=ShaderMaterial.new()
				mat.shader=BREEZE
				if base is BaseMaterial3D:
					mat.set_shader_parameter("tint",base.albedo_color)
					mat.set_shader_parameter("alpha_cut",.32 if base.transparency!=BaseMaterial3D.TRANSPARENCY_DISABLED else .01)
					if base.albedo_texture:
						mat.set_shader_parameter("textured",true)
						mat.set_shader_parameter("pigment",base.albedo_texture)
					mat.set_shader_parameter("vertex_paint",base.vertex_color_use_as_albedo)
					mat.set_shader_parameter("roughness",base.roughness)
					mat.set_shader_parameter("metalness",base.metallic)
				breezes[base]=mat
			n.set_surface_override_material(i,breezes[base])
	for child in n.get_children(): wind(child)
