extends RefCounted
## Vertex-coloured shapes baked into a single surface per rigid model.
## All bushes of one variety share the same crown and blossom resources.
const PINK := Color("#ff4d85")
const VIOLET := Color("#9150df")
const RED := Color("#ff3827")
const PETALS := [PINK, VIOLET, RED]

static var primitives: Dictionary = {}
static var surface_material: StandardMaterial3D
var verts := PackedVector3Array()
var normals := PackedVector3Array()
var colors := PackedColorArray()
var indices := PackedInt32Array()

static func primitive(kind: String) -> void:
	if not primitives.has(kind):
		var mesh: PrimitiveMesh
		match kind:
			"round","petal":
				var sphere := SphereMesh.new()
				sphere.radial_segments = 6 if kind=="petal" else 10
				sphere.rings = 2 if kind=="petal" else 4
				mesh = sphere
			"post","stalk":
				var cylinder := CylinderMesh.new()
				cylinder.radial_segments = 6 if kind=="stalk" else 10
				if kind=="stalk":
					cylinder.cap_top=false
					cylinder.cap_bottom=false
				cylinder.rings = 0
				cylinder.height = 1.0
				mesh = cylinder
			_:
				mesh = BoxMesh.new()
		var source:=mesh.get_mesh_arrays()
		if kind=="petal":
			# The micro-spheres have no UVs in our baked meshes. Weld their seam
			# and pole duplicates once here, before stamping thousands of petals.
			var points:=PackedVector3Array()
			var faces:=PackedInt32Array()
			var ids:={}
			for v in source[Mesh.ARRAY_VERTEX]:
				var key:=Vector3i((v*10000.).round())
				if not ids.has(key):
					ids[key]=points.size()
					points.append(v)
			var original:PackedInt32Array=source[Mesh.ARRAY_INDEX]
			var raw:PackedVector3Array=source[Mesh.ARRAY_VERTEX]
			for i in range(0,original.size(),3):
				var a:int=ids[Vector3i((raw[original[i]]*10000.).round())]
				var b:int=ids[Vector3i((raw[original[i+1]]*10000.).round())]
				var c:int=ids[Vector3i((raw[original[i+2]]*10000.).round())]
				if a!=b and b!=c and a!=c:faces.append_array(PackedInt32Array([a,b,c]))
			source[Mesh.ARRAY_VERTEX]=points
			var directions:=PackedVector3Array()
			for v in points:directions.append(v.normalized())
			source[Mesh.ARRAY_NORMAL]=directions
			source[Mesh.ARRAY_INDEX]=faces
		primitives[kind]=source

func shape(kind: String, center: Vector3, size: Vector3, tint: Color, angles := Vector3.ZERO) -> void:
	if not primitives.has(kind):
		primitive(kind)
	var arrays: Array = primitives[kind]
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var directions: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var faces: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var rotation := Basis.from_euler(angles)
	var start := verts.size()
	for i in points.size():
		verts.append(center + rotation * (points[i] * size))
		normals.append((rotation * (directions[i] / size)).normalized())
		colors.append(tint.darkened(.07).lerp(tint.lightened(.045),clampf(points[i].y+.5,0,1)))
	for index in faces:
		indices.append(start + index)

func triangle(a: Vector3, b: Vector3, c: Vector3, col: Color) -> void:
	var normal := (c-a).cross(b-a).normalized()
	for pt in [a,b,c]:
		indices.append(verts.size())
		verts.append(pt)
		normals.append(normal)
		colors.append(col)

func slab(center: Vector3, width: float, depth: float, height: float, cut: float, top: Color, edge: Color) -> void:
	var w := width * 0.5
	var d := depth * 0.5
	var outline := PackedVector2Array([Vector2(-w+cut,-d),Vector2(w-cut,-d),Vector2(w,-d+cut),Vector2(w,d-cut),Vector2(w-cut,d),Vector2(-w+cut,d),Vector2(-w,d-cut),Vector2(-w,-d+cut)])
	for i in outline.size():
		var a := center + Vector3(outline[i].x,0,outline[i].y)
		var next := outline[(i+1)%outline.size()]
		var b := center + Vector3(next.x,0,next.y)
		var down := Vector3.DOWN * height
		triangle(center,a,b,top)
		triangle(a,a+down,b+down,edge)
		triangle(a,b+down,b,edge)

func finish(folds:=PackedVector2Array(),rhythm:=PackedVector2Array()) -> ArrayMesh:
	if surface_material == null:
		surface_material = StandardMaterial3D.new()
		surface_material.vertex_color_use_as_albedo = true
		surface_material.vertex_color_is_srgb = true
		surface_material.roughness = 0.82
		surface_material.metallic_specular = 0.28
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	if not folds.is_empty():
		arrays[Mesh.ARRAY_TEX_UV]=folds
		arrays[Mesh.ARRAY_TEX_UV2]=rhythm
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0,surface_material)
	return mesh

# Surface slots keep the default material accessible to the roof cutaway,
# growth, seasonal and cloth systems. Only opaque rigid batches are treated.
static var finishes26:ShaderMaterial
static func varnish(item:MeshInstance3D)->void:
	var model:=item.mesh
	if not model is ArrayMesh or not surface_material or model.get_surface_count()!=1:return
	if model.surface_get_material(0)!=surface_material or model.get_aabb().size.length_squared()<.84:return
	if not finishes26:
		finishes26=ShaderMaterial.new()
		finishes26.shader=preload("res://shaders/finishes26.gdshader")
	item.set_surface_override_material(0,finishes26)

static func instance(parent: Node3D, model: Mesh, pos := Vector3.ZERO) -> MeshInstance3D:
	var item := MeshInstance3D.new()
	item.mesh = model
	item.position = pos
	varnish(item)
	parent.add_child(item)
	return item

const Flora26 := preload("res://scripts/flora26.gd")
func foliage(kind:int)->ArrayMesh:
	Flora26.foliage(self,kind<0)
	return finish()

func flower(kind:int)->ArrayMesh:
	Flora26.blossom(self,kind,Vector3.ZERO,1.,Basis.IDENTITY,0.,true)
	return finish()

static var garden_crowns:Dictionary={}
func bush_crown(kind:int,bud:bool)->ArrayMesh:
	var key:=kind+(3 if bud else 0)
	if not garden_crowns.has(key):
		garden_crowns[key]=Flora26.crown(self,kind,bud)
	return garden_crowns[key]

func farmer() -> ArrayMesh:
	shape("round",Vector3(0,0.8,0),Vector3(.68,.76,.5),Color("#f1c994"))
	shape("round",Vector3(0,.66,.05),Vector3(.64,.53,.49),Color("#417777"))
	for side in [-1,1]:
		shape("box",Vector3(side*.15,.9,.20),Vector3(.075,.35,.055),Color("#507f79"))
		shape("round",Vector3(side*.34,.77,0),Vector3(.20,.43,.22),Color("#e6b18a"),Vector3(0,0,side*.12))
	shape("round",Vector3(0,1.25,0),Vector3(.61,.61,.55),Color("#eeb791"))
	shape("round",Vector3(0,1.45,-.04),Vector3(.64,.36,.56),Color("#794c36"))
	for side in [-1,1]:
		shape("round",Vector3(side*.112,1.27,.254),Vector3(.055,.078,.045),Color("#493f38"))
	shape("round",Vector3(0,1.23,.275),Vector3(.11,.10,.10),Color("#df9b78"))
	shape("post",Vector3(0,1.49,0),Vector3(.99,.068,.88),Color("#e4b86e"),Vector3(.05,0,-.045))
	shape("round",Vector3(0,1.57,0),Vector3(.64,.36,.58),Color("#f6d28a"))
	shape("post",Vector3(0,1.54,0),Vector3(.646,.08,.586),Color("#987047"))
	shape("round",Vector3(0,.78,-.26),Vector3(.53,.48,.32),Color("#af794a"))
	return finish()

func boot_model() -> ArrayMesh:
	shape("round",Vector3(0,0.26,0),Vector3(.24,.38,.26),Color("#447574"))
	shape("round",Vector3(0,.095,.07),Vector3(.265,.18,.38),Color("#806144"))
	return finish()
