extends RefCounted
## Compact botanical groups. Branches fan out around the plant, so a change
## of camera bearing reveals side flowers at a different depth.
const Folio=preload("res://scripts/folio.gd")
static var built:={}
static func garden(kind:int,closed:bool)->Mesh:
	var key:=kind+3*int(closed)
	if built.has(key):return built[key]
	var positions:=PackedVector3Array()
	var normals:=PackedVector3Array()
	var tex:=PackedVector2Array()
	var indices:=PackedInt32Array()
	var row:=3*kind
	var h:float=[.97,.61,.855][kind]
	for j in 3:
		var s:=1. if j==1 else -1.
		var size:=Vector3(1.91,h*2.,1.61)
		var center:=Vector3(0,h*.15,0)
		var spin:=0.
		var part:=row
		if j>0:
			part=row+1
			var width:=.681 if kind==0 else .546
			size=Vector3(width,width*(.91 if kind!=2 else .8),.64)
			center=Vector3(s*.53,.27*h,.342 if j==1 else -.361)
			spin=s*.874
		if closed:
			part=row+2
			size=Vector3(.746,h*.723,.66)
			center=Vector3(0.,h*.269,-.11) if j==0 else Vector3(s*.529,h*.16,.165*s)
		var src:=Folio.model(8,part,1.).surface_get_arrays(0)
		var basis:=Basis(Vector3.UP,spin)*Basis(Vector3.RIGHT,-.21)*Basis.from_scale(size)
		var xform:=Transform3D(basis,center)
		var offset:=positions.size()
		positions.append_array(xform*src[Mesh.ARRAY_VERTEX])
		var normal_matrix:=basis.inverse().transposed()
		for n in src[Mesh.ARRAY_NORMAL]:normals.append((normal_matrix*n).normalized())
		tex.append_array(src[Mesh.ARRAY_TEX_UV])
		for index in src[Mesh.ARRAY_INDEX]:indices.append(offset+index)
	var a:=[]
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX]=positions
	a[Mesh.ARRAY_NORMAL]=normals
	a[Mesh.ARRAY_TEX_UV]=tex
	a[Mesh.ARRAY_INDEX]=indices
	var mesh:=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
	mesh.surface_set_material(0,Folio.ink(8))
	mesh.resource_name="Botanical_%d"%key
	built[key]=mesh
	return mesh
