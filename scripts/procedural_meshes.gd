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
		for col in 71:
			var x:=-12.25+col*.68+(row%2)*.22
			var z:=1.72+row*.47
			var color:=Color("#d4b69c").lightened(rng.randf_range(0.,.065))
			slab(Vector3(x,.041,z),.673,.464,.060,.061,color,color.darkened(.13))
	return finish()

## Two low whorls leave space at the centre for the stems. The outside
## leaves stay dark so that even a small violet stands clear of its bed.
func foliage(_kind:int)->ArrayMesh:
	for ring in 2:
		var count:=15 if ring==0 else 10
		for i in count:
			var a:=TAU*i/count+.35*ring
			var axis:=Vector3(cos(a),0,sin(a))
			var r:=.56-.234*ring+.048*sin(i*3.1)
			var p:=axis*r+Vector3.UP*(.121+.104*ring+.033*sin(i*1.62))
			var green:=Color("#458442") if ring==0 else Color("#81b644")
			shape("petal",p,Vector3(.621-.104*ring,.149,.27+.027*(i%3)),green.lightened(.058*(i%3)),Vector3(.08,-a,.157+.24*ring+.13*sin(i)))
	return finish()

# The nursery uses the kiosk palette, with a much lighter mesh per head.
# Petal thickness is modelled on both sides, including the curled inner whorl.
func flower(kind:int)->ArrayMesh:
	var main:Color=PETALS[kind]
	for layer in (3 if kind==0 else 1):
		var count:int=[9,6,4][layer] if kind==0 else (5 if kind==1 else 6)
		for j in count:
			var angle:=j*TAU/count+layer*.61
			var radius:float=[.15-.047*layer,.105,.127][kind]
			var rise:float=[.045+.051*layer,.032,.054+.019*(j%2)][kind]
			var p:=Vector3(cos(angle)*radius,rise,sin(angle)*radius)
			var tilt:float=[.65+.207*layer,.24,.31+.206*(j%2)][kind]
			var size:Vector3=[Vector3(.218-.021*layer,.106,.157-.01*layer),Vector3(.244,.099,.176),Vector3(.269,.102,.219)][kind]
			var tint:=main.lightened(.147*layer+.045*(j%3))
			shape("petal",p,size,tint,Vector3(.06*sin(j),-angle,tilt))
	var centre:Color=[Color("#ffb2b7"),Color("#ffc23d"),Color("#442436")][kind]
	var height:float=[.171,.087,.104][kind]
	shape("petal",Vector3.UP*height,Vector3(.146,.111,.146),centre)
	if kind==2:
		for i in 5:
			var a:=i*TAU/5.
			shape("petal",Vector3(.081*cos(a),.118,.081*sin(a)),Vector3(.044,.045,.045),Color("#ffb93d"))
	return finish()

static var garden_crowns:Dictionary={}
func bush_crown(kind:int,bud:bool)->ArrayMesh:
	var key:=kind+(3 if bud else 0)
	if garden_crowns.has(key):return garden_crowns[key]
	var arrays:Array=[]
	if not bud:
		var builder=get_script().new()
		var blossom:ArrayMesh=builder.flower(kind)
		arrays=blossom.surface_get_arrays(0)
	var offsets:=PackedVector2Array()
	var rhythm:=PackedVector2Array()
	var count:int=[8,23,7][kind]
	for i in count:
		var a:=i*2.39996+kind*.51
		var spread:=1.05*sqrt((i+.5)/float(count))
		var head_y:float=[.835,.435,1.076][kind]+(.085 if kind==1 else .141)*sin(a*2.)+.084*(1.-spread)
		var tip:=Vector3(cos(a)*spread,head_y,sin(a)*spread*.82)
		var root:=Vector3(tip.x*.73,.065,tip.z*.73)
		var stalk:=tip-root
		var tilt:=Quaternion(Vector3.UP,stalk.normalized()).get_euler()
		shape("stalk",(root+tip)*.5,Vector3(.039,stalk.length(),.039),Color("#40884b"),tilt)
		var green:=Color("#60a743").lightened(.061*(i%3))
		for j in (2 if kind==2 else 1):
			var angle:=a+PI*j+.478
			var at:=root+stalk*(.699-.24*j)+Vector3(cos(angle)*.094,.036,sin(angle)*.094)
			shape("petal",at,Vector3(.301,.081,.138),green,Vector3(.09,-angle,.454))
		if bud:
			var size:Vector3=[Vector3(.227,.267,.233),Vector3(.15,.16,.15),Vector3(.147,.222,.145)][kind]
			shape("petal",tip+Vector3.UP*.049,size,PETALS[kind].lightened(.111),Vector3(.33 if kind==2 else 0.,a,0.))
			shape("petal",tip-Vector3.UP*.04,size*Vector3(1.05,.55,1.05),green)
		else:
			var nod:=Basis(Vector3.RIGHT,.192)*Basis(Vector3.UP,-a)*Basis(Vector3.FORWARD,.302*spread)
			var width:float=[1.29,.94,1.098][kind]*(.985+.061*sin(i*4.1))
			var base:=verts.size()
			# UVs encode each petal relative to its own stem. One crown
			# resource handles all growth stages, including staggered buds.
			offsets.resize(base)
			rhythm.resize(base)
			var delay:=float(i%5)*.064
			for v in arrays[Mesh.ARRAY_VERTEX]:
				var offset:Vector3=nod*v*width
				verts.append(tip+offset)
				offsets.append(Vector2(offset.x,offset.z))
				rhythm.append(Vector2(offset.y,delay))
			for n in arrays[Mesh.ARRAY_NORMAL]:normals.append(nod*n)
			colors.append_array(arrays[Mesh.ARRAY_COLOR])
			for index in arrays[Mesh.ARRAY_INDEX]:indices.append(base+index)
	garden_crowns[key]=finish(offsets,rhythm)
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
