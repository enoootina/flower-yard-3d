extends RefCounted
## Indexed relief solids, baked from the studio plates. The two sides, rims,
## normals and UVs are stored per part. Instances never face the view.
const PAINT=preload("res://shaders/folio.gdshader")
const PATH:="res://art/folio/%02d"
static var surfaces:={}
static var inks:={}
static var last_sheet:=-1
static var data:=PackedByteArray()
static var offsets:=PackedInt32Array()

static func read_sheet(sheet:int)->void:
	if last_sheet==sheet:return
	var file:=FileAccess.open((PATH%sheet)+".vol",FileAccess.READ)
	assert(file!=null,"Missing volume %d"%sheet)
	var size:=file.get_32()
	data=file.get_buffer(file.get_length()-4).decompress(size,FileAccess.COMPRESSION_DEFLATE)
	assert(size==data.size() and size>4)
	offsets.resize(data.decode_u32(0))
	var ptr:=4
	for i in offsets.size():
		offsets[i]=ptr
		ptr+=8+data.decode_u32(ptr)*32+data.decode_u32(ptr+4)*4
	assert(ptr==size)
	last_sheet=sheet

static func ink(sheet:int)->ShaderMaterial:
	if not inks.has(sheet):
		var m:=ShaderMaterial.new()
		m.shader=PAINT
		m.set_shader_parameter("atlas",load((PATH%sheet)+".webp"))
		if sheet==8 or sheet==28:m.set_shader_parameter("wind",.028)
		inks[sheet]=m
	return inks[sheet]

# Godot 4.5 on Android predates the vector-array helpers in 4.8.
# The files use 32-bit vectors, just like standard Godot Variant payloads.
static func vectors(start:int,count:int,dim:int)->Variant:
	var head:=PackedByteArray()
	head.resize(8)
	head.encode_u32(0,TYPE_PACKED_VECTOR3_ARRAY if dim==3 else TYPE_PACKED_VECTOR2_ARRAY)
	head.encode_u32(4,count)
	head.append_array(data.slice(start,start+count*dim*4))
	return bytes_to_var(head)

static func model(sheet:int,slot:int,width:float)->Mesh:
	var key:=Vector3i(sheet,slot,roundi(width*2048.))
	if surfaces.has(key):return surfaces[key]
	read_sheet(sheet)
	assert(slot>=0 and slot<offsets.size(),"Folio slot %d/%d"%[sheet,slot])
	var pos:=offsets[slot]
	var n:=data.decode_u32(pos)
	var indices:=data.decode_u32(pos+4)
	pos+=8
	var a:=[]
	a.resize(Mesh.ARRAY_MAX)
	var points:PackedVector3Array=vectors(pos,n,3)
	pos+=n*12
	if width!=1.:
		points=Transform3D(Basis.from_scale(Vector3.ONE*width),Vector3.ZERO)*points
	a[Mesh.ARRAY_VERTEX]=points
	a[Mesh.ARRAY_NORMAL]=vectors(pos,n,3)
	pos+=n*12
	a[Mesh.ARRAY_TEX_UV]=vectors(pos,n,2)
	pos+=n*8
	a[Mesh.ARRAY_INDEX]=data.slice(pos,pos+indices*4).to_int32_array()
	var colors:=PackedColorArray()
	colors.resize(n)
	colors.fill(Color.WHITE)
	a[Mesh.ARRAY_COLOR]=colors
	var volume:=ArrayMesh.new()
	volume.resource_name="Studio_%02d_%02d"%[sheet,slot]
	volume.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
	volume.surface_set_material(0,ink(sheet))
	surfaces[key]=volume
	return volume

static func place(parent:Node3D,sheet:int,slot:int,width:float,at:=Vector3.ZERO,yaw:=0.)->MeshInstance3D:
	var instance:=MeshInstance3D.new()
	instance.mesh=model(sheet,slot,width)
	instance.name="Folio%d_%d"%[sheet,slot]
	instance.position=at
	instance.rotation.y=yaw
	parent.add_child(instance)
	return instance
