extends RefCounted
const District=preload("res://scripts/district_art.gd")
const Library=preload("res://scripts/model_library.gd")
const Models=preload("res://scripts/procedural_meshes.gd")
static var glass:CylinderMesh
static var jar:Mesh
static func place(parent:Node3D,k:int)->Node3D:
	if District.region_of(parent)>0:return Models.instance(parent,District.goods(parent,k))
	if k in [5,6]:
		var root:=Node3D.new()
		parent.add_child(root)
		Models.instance(root,District.goods(parent,k))
		if not glass:
			glass=CylinderMesh.new()
			glass.top_radius=.171
			glass.bottom_radius=.171
			glass.height=.255
			glass.radial_segments=12
			var mat:=StandardMaterial3D.new()
			mat.albedo_color=Color(.92,.98,1.,.16)
			mat.roughness=.14
			mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
			glass.material=mat
		Models.instance(root,glass,Vector3.UP*.15)
		return root
	if k>=5:return Models.instance(parent,preload("res://scripts/market_art.gd").model("cargo%d"%k))
	if k==4:
		if not jar:
			var b:=Models.new()
			b.shape("post",Vector3.UP*.15,Vector3(.32,.28,.32),Color("#ae4059"))
			b.shape("post",Vector3.UP*.18,Vector3(.326,.10,.326),Color("#ffdec0"))
			b.shape("post",Vector3.UP*.31,Vector3(.35,.07,.35),Color("#f0af61"))
			jar=b.finish()
		return Models.instance(parent,jar)
	var item:=Library.place(parent,Library.FLOWERS[k%3])
	if k==3:
		for j in [1,2]:Library.place(item,Library.FLOWERS[j],Vector3((j-1.5)*.24,.08,0))
	return item
