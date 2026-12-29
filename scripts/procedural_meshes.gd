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
	for row in 5:
		for col in 42:
			var x := -12.2+col*.91+(row%2)*.40+rng.randf_range(-.035,.035)
			var z := 1.83+row*.55+.20*sin(x*.62)+rng.randf_range(-.025,.025)
			var color: Color=[Color("#ad9f89"),Color("#bbaf97"),Color("#a99d88"),Color("#c8b99c")][rng.randi_range(0,3)]
			slab(Vector3(x,.045+rng.randf_range(-.009,.008),z),rng.randf_range(.83,.88),rng.randf_range(.49,.53),.086,rng.randf_range(.065,.14),color,color.darkened(.22))
	return finish()

## Folded leaves serve as a lightweight fallback if the imported shrub is removed.
func foliage(_kind: int) -> ArrayMesh:
	for i in 58:
		var a:=i*2.39996
		var r:=.68*sqrt((i+.5)/58.)
		var root:=Vector3(cos(a)*r*.76,.10+.45*(1.-r),sin(a)*r*.76)
		var tip:=root+Vector3(cos(a)*.30,.16+sin(i)*.07,sin(a)*.30)
		var rib:=(root+tip)*.5+Vector3.UP*.075
		var w:=Vector3(-sin(a),0,cos(a))*.09
		var color:=Color("#699b54").lightened((i%5)*.032)
		for side in [-1,1]:
			var edge: Vector3=(root+tip)*.5+w*side
			triangle(root,rib,edge,color)
			triangle(edge,rib,tip,color.lightened(.07))
	return finish()

func flower(kind: int) -> ArrayMesh:
	var main: Color = PETALS[kind]
	var petals:int=[9,5,5][kind]
	for layer in (3 if kind==0 else 1):
		for i in petals:
			var a:=i*TAU/petals+layer*.42
			var axis:=Vector3(cos(a),0,sin(a))
			var across:=Vector3(-axis.z,0,axis.x)
			var radius:=.24-layer*.055
			var root:=Vector3.UP*(.018+layer*.046)
			var width:float=[.105,.12,.17][kind]-layer*.019
			var rise:float=[.105,.045,.125][kind]
			var rib:=root+axis*radius*.55+Vector3.UP*.025
			var tint:=main.lightened(layer*.14+(i%3)*.035)
			var edge:Array[Vector3]=[]
			for step in 7:
				var arc:float=PI*step/6.
				edge.append(root+axis*radius*(.54+.46*sin(arc))+across*width*cos(arc)+Vector3.UP*(rise+.022*cos(arc*4.)))
			for step in 6:
				triangle(rib,edge[step+1],edge[step],tint.lightened(.07*sin(PI*step/6.)))
			triangle(root,rib,edge[0],tint.darkened(.12))
			triangle(root,edge[6],rib,tint)

	shape("round",Vector3.UP*0.12,Vector3(0.12,0.10,0.12),Color("#633c38") if kind==2 else Color("#ffc767"))
	return finish()

func bush_crown(kind: int, bud: bool) -> ArrayMesh:
	var arrays: Array = []
	if not bud:
		var builder = get_script().new()
		var blossom: ArrayMesh = builder.flower(kind)
		arrays = blossom.surface_get_arrays(0)
	var count:int=[9,12,8][kind]
	for i in count:
		var a := i*2.39996+kind*.51
		var spread:=.85*sqrt((i+.5)/float(count))
		var head_y:float=[.70,.30,1.03][kind]+.14*sin(a*2.)+.07*(1.-spread)
		var tip:=Vector3(cos(a)*spread,head_y,sin(a)*spread*.82)
		var root:=Vector3(tip.x*.73,.065,tip.z*.73)
		var stalk:=tip-root
		var tilt:=Vector3(atan2(stalk.z,stalk.y),0,-atan2(stalk.x,stalk.y))
		shape("post",(root+tip)*.5,Vector3(.028,stalk.length(),.028),Color("#468257"),tilt)
		var pt:=tip-Vector3.UP*.15
		var nod:=Basis(Vector3(cos(a),0,sin(a)),.52 if kind==0 else .13)
		if bud:
			shape("round",pt+Vector3.UP*0.18,Vector3(.14,.20,.14),PETALS[kind])
		else:
			var base := verts.size()
			for v in arrays[Mesh.ARRAY_VERTEX]:
				verts.append(tip+nod*v*(1.12 if kind!=1 else .82))
			for n in arrays[Mesh.ARRAY_NORMAL]:normals.append(nod*n)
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
