extends RefCounted
## Vertex-coloured shapes baked into a single surface per rigid model.
## All bushes of one variety share the same crown and blossom resources.
const PINK := Color("#eb6691")
const VIOLET := Color("#9972df")
const RED := Color("#e95748")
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
			"round":
				var sphere := SphereMesh.new()
				sphere.radial_segments = 10
				sphere.rings = 4
				mesh = sphere
			"post":
				var cylinder := CylinderMesh.new()
				cylinder.radial_segments = 10
				cylinder.rings = 0
				cylinder.height = 1.0
				mesh = cylinder
			_:
				mesh = BoxMesh.new()
		primitives[kind] = mesh.get_mesh_arrays()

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

func finish() -> ArrayMesh:
	if surface_material == null:
		surface_material = StandardMaterial3D.new()
		surface_material.vertex_color_use_as_albedo = true
		surface_material.vertex_color_is_srgb = true
		surface_material.roughness = 0.82
		surface_material.metallic_specular = 0.28
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0,surface_material)
	return mesh

static func instance(parent: Node3D, model: Mesh, pos := Vector3.ZERO) -> MeshInstance3D:
	var item := MeshInstance3D.new()
	item.mesh = model
	item.position = pos
	parent.add_child(item)
	return item

func terrain() -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4197
	slab(Vector3(0,-0.23,0),18.1,18.1,0.8,1.1,Color("#9a9261"),Color("#bc986a"))
	slab(Vector3.ZERO,18.3,18.3,0.25,1.15,Color("#a3c776"),Color("#749a63"))
	for row in 4:
		for col in 12:
			var x := -7.5 + col*1.35 + (row%2)*0.35
			var z := 0.95 + row*0.78
			var stone := Color("#e3d3b2").darkened(rng.randf_range(0,0.09))
			slab(Vector3(x,0.045,z),1.31,0.745,0.055,rng.randf_range(0.06,0.13),stone,Color("#b7ad92"))
	for i in 320:
		var x := rng.randf_range(-8,8)
		var z := rng.randf_range(-8,8)
		if z > 0.45 and z < 3.8:
			continue
		var point := Vector3(x,0.01,z)
		for j in 3:
			var offset := Vector3(j*0.07,0,0)
			triangle(point+offset,point+offset+Vector3(-0.035,0.12+j*0.03,0.025),point+offset+Vector3(0.055,0,0.015),Color("#77a467"))
		if i%13 == 0:
			shape("round",point+Vector3.UP*0.1,Vector3(0.12,0.055,0.12),Color("#fff0b0"))
	for side in [-1,1]:
		for i in 15:
			var hedge := Vector3(side*8.6,0.45,i*1.14-8.0)
			shape("round",hedge,Vector3(1.05,1.1,1.45),Color("#568b67"))
			shape("round",hedge+Vector3(0,0.28,0.1),Vector3(0.9,0.72,1.15),Color("#79a86c"))
		for i in 12:
			var x := -8.0+i*1.45
			var z: float = side*8.1
			slab(Vector3(x,0.94,z),0.17,0.19,0.94,0.035,Color("#edd3a0"),Color("#b49166"))
			if i < 11:
				for h in [0.37,0.69]:
					shape("box",Vector3(x+0.725,h,z),Vector3(1.45,0.105,0.10),Color("#d4ae7f"))
	return finish()

func foliage(kind: int) -> ArrayMesh:
	for i in 9:
		var a := i*TAU/9.0
		var pos := Vector3(cos(a)*0.43,0.29+0.08*sin(a*3+kind),sin(a)*0.39)
		shape("round",pos,Vector3(0.93,0.68,0.8),Color("#508860") if i%2 else Color("#729e58"))
		shape("round",pos+Vector3(0,0.19,0),Vector3(0.59,0.34,0.52),Color("#93b866"))
	return finish()

func flower(kind: int) -> ArrayMesh:
	var main: Color = PETALS[kind]
	var petals: int = [9,5,6][kind]
	for layer in (2 if kind == 0 else 1):
		for i in petals:
			var a := i*TAU/petals + layer*0.32
			var radius := 0.145-layer*0.055
			shape("round",Vector3(cos(a)*radius,0.04+layer*0.07,sin(a)*radius),
				Vector3(0.28-layer*0.06,0.145,0.22-layer*0.025),main.lightened(layer*0.2+i%2*0.07),Vector3(0,-a,0.32))
	shape("round",Vector3.UP*0.12,Vector3(0.12,0.10,0.12),Color("#633c38") if kind==2 else Color("#ffc767"))
	return finish()

func bush_crown(kind: int, bud: bool) -> ArrayMesh:
	var arrays: Array = []
	if not bud:
		var builder = get_script().new()
		var blossom: ArrayMesh = builder.flower(kind)
		arrays = blossom.surface_get_arrays(0)
	for i in 6:
		var a := TAU*i/6.0+kind*0.4
		var pt := Vector3(cos(a)*0.49,0.58+0.09*sin(a*2.0),sin(a)*0.43)
		shape("post",pt,Vector3(0.045,0.32,0.045),Color("#568357"))
		if bud:
			shape("round",pt+Vector3.UP*0.18,Vector3(.14,.20,.14),PETALS[kind])
		else:
			var base := verts.size()
			for v in arrays[Mesh.ARRAY_VERTEX]:
				verts.append(pt+Vector3.UP*0.15+v)
			normals.append_array(arrays[Mesh.ARRAY_NORMAL])
			colors.append_array(arrays[Mesh.ARRAY_COLOR])
			for index in arrays[Mesh.ARRAY_INDEX]:
				indices.append(base+index)
	return finish()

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
