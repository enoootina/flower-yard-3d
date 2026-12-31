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

# Rims have their own normals, UVs and paint. A stamped seam runs from the
# back to the eaves instead of stretching a row of texture across the roof.
const CANVAS:=["c4535d","754786","bf3430","28766f","992e45","e4972e","b1511f","624387"]
const MOTORS:=["b52e28","286597","bd5065","266e68","277671","db8235","755898","225c6a"]
static func trim(sheet:int,slot:int,a:Array,_width:float)->void:
	var indexed:PackedInt32Array=a[Mesh.ARRAY_INDEX]
	var vs:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
	var ns:PackedVector3Array=a[Mesh.ARRAY_NORMAL]
	var tex:PackedVector2Array=a[Mesh.ARRAY_TEX_UV]
	var pal:PackedColorArray=a[Mesh.ARRAY_COLOR]
	var dye:=Color("#985233")
	var tint:=Color("#247279")
	match sheet:
		5,6:
			dye=Color("#b77541")
			tint=Color("#cb9058")
		10,15,17:
			tint=Color(CANVAS[slot]) if sheet==10 else (Color("#b7843a") if sheet==15 else Color("#dcdbdc"))
		13:
			tint=Color(MOTORS[slot])
			dye=tint.darkened(.16)
			if slot in [5,7]:tint=Color("#efd6aa")
		11,12,25:
			tint=Color("#a66239")
		16:tint=Color("#dae1f2")
		23:tint=Color("#335581")
		26:tint=Color("#dfac54")
	var original:=vs.size()
	var top:=.0
	for v in vs:top=maxf(top,v.y)
	var edges:={}
	for j in range(0,indexed.size(),3):
		var a0:=indexed[j]
		var b0:=indexed[j+1]
		var c0:=indexed[j+2]
		# The paired front and back vertices are interleaved by the baker.
		if (((a0^b0)|(a0^c0))&1)==0:continue
		for k in range(j,j+3):
			var old:=indexed[k]
			if not edges.has(old):
				var point:=vs[old]
				var f:=clampf(point.y/top,0.,1.)
				var pigment:=dye.lerp(tint,smoothstep(.57,.72,f))
				pigment= pigment.lightened(.11*f)
				pigment.a=0.
				edges[old]=vs.size()
				vs.append(point)
				ns.append(ns[old])
				tex.append(tex[old])
				pal.append(pigment)
			indexed[k]=edges[old]
	if vs.size()==original:return
	a[Mesh.ARRAY_INDEX]=indexed
	a[Mesh.ARRAY_VERTEX]=vs
	a[Mesh.ARRAY_NORMAL]=ns
	a[Mesh.ARRAY_TEX_UV]=tex
	a[Mesh.ARRAY_COLOR]=pal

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
	if sheet not in [8,28] and not (sheet in [14,16] and slot<3):trim(sheet,slot,a,width)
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
