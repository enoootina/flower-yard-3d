extends RefCounted
## Smooth the same indexed patterns up close while keeping all UV seams,
## bone attachments and multiple materials separate. The original, shared
## game meshes remain unchanged. No per-frame geometry work.
const SHADES:=[preload("res://art/portraits0.tres"),preload("res://art/portraits1.tres"),preload("res://art/portraits2.tres"),preload("res://art/portraits3.tres")]

static func surfaces(model:Node3D)->Array[MeshInstance3D]:
	var list:Array[MeshInstance3D]=[]
	for child in model.find_children("*","MeshInstance3D",true,false):
		var part:=child as MeshInstance3D
		if not part.is_visible_in_tree() or not part.mesh is ArrayMesh:continue
		if part.mesh.get_surface_count()!=1:continue
		var m:=part.get_active_material(0)
		if m is BaseMaterial3D and m.transparency!=BaseMaterial3D.TRANSPARENCY_DISABLED:continue
		list.append(part)
	return list

static func light_wrap(model:Node3D,sheet:int,slot:int)->void:
	var list:=surfaces(model)
	var id:=20+slot if sheet==2 else (slot if sheet==3 else 8+slot)
	var key:="s%d"%id
	var table:Resource=SHADES[id/6]
	var packed:=PackedByteArray()
	var offset:=0
	var count:=0
	var lengths:=PackedInt32Array()
	for part in list:
		var v:int=part.mesh.surface_get_array_len(0)
		lengths.append(v)
		count+=v
	if table.has_meta(key):
		var sample:Array=table.get_meta(key)
		if sample[0]==lengths:
			packed=Marshalls.base64_to_raw(sample[1]).decompress(count,FileAccess.COMPRESSION_DEFLATE)
	var actor=model.get_child(0)
	var trim:=ShaderMaterial.new()
	trim.shader=preload("res://shaders/portrait_object.gdshader")
	for part in list:
		var accessory:bool=part!=actor.suit and part!=actor.cap and part!=actor.face
		var size:int=part.mesh.surface_get_array_len(0)
		var values:=packed.slice(offset,offset+size) if packed.size()==count else PackedByteArray()
		part.mesh=round_edges(part.mesh,values,part==actor.face)
		if accessory:
			if part.get_parent().name=="Honeycomb":
				var gold:=trim.duplicate() as ShaderMaterial
				gold.set_shader_parameter("honeycomb",true)
				part.material_override=gold
			else:part.material_override=trim
		offset+=size

# Attribute-aware Phong subdivision. Use a single shared midpoint for
# both triangles. Separately indexed border edges remain unrounded.
static func round_edges(input:Mesh,visibility:PackedByteArray,head:bool)->Mesh:
	var a:=input.surface_get_arrays(0)
	var p:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
	var n:PackedVector3Array=a[Mesh.ARRAY_NORMAL]
	var c:PackedColorArray=a[Mesh.ARRAY_COLOR]
	var ix:PackedInt32Array=a[Mesh.ARRAY_INDEX]
	if ix.is_empty() or n.size()!=p.size() or c.size()!=p.size():return input
	var uv:=PackedVector2Array()
	var tag:=PackedVector2Array()
	var joints:=PackedInt32Array()
	var weights:=PackedFloat32Array()
	var maps:bool=a[Mesh.ARRAY_TEX_UV]!=null and a[Mesh.ARRAY_TEX_UV2]!=null
	var rig:bool=a[Mesh.ARRAY_BONES]!=null
	if maps:
		uv=a[Mesh.ARRAY_TEX_UV]
		tag=a[Mesh.ARRAY_TEX_UV2]
	if rig:
		joints=a[Mesh.ARRAY_BONES]
		weights=a[Mesh.ARRAY_WEIGHTS]
	if visibility.size()==c.size():
		for i in c.size():c[i].a=visibility[i]/255.
	var edge_map:={}
	var mids:=PackedInt32Array()
	mids.resize(ix.size())
	var next_ix:=PackedInt32Array()
	next_ix.resize(ix.size()*4)
	var size:=p.size()
	var adj:=PackedVector3Array()
	var mass:=PackedFloat32Array()
	adj.resize(size)
	mass.resize(size)
	# Relax lighting normals only within the same smooth patch. Preserve
	# eyelids, collars, cuff piping and the sharp fold around a shoe sole.
	for k in ix.size():
		var i:=ix[k]
		var j:=ix[k-2] if k%3==2 else ix[k+1]
		var w:=smoothstep(.41,.961,n[i].dot(n[j]))
		adj[i]+=w*n[j]
		mass[i]+=w
		var code:=(mini(i,j)<<32)|maxi(i,j)
		if not edge_map.has(code):edge_map[code]=-1
		else:edge_map[code]=-2
	for i in size:
		if mass[i]>.01:
			var t:=.32 if not head else (.23 if not maps or tag[i].y<-.5 else .055)
			n[i]=n[i].lerp(adj[i]/mass[i],t).normalized()
	var merge:={}
	for k in ix.size():
		var i:=ix[k]
		var j:=ix[k-2] if k%3==2 else ix[k+1]
		var code:=(mini(i,j)<<32)|maxi(i,j)
		var previous:int=edge_map[code]
		if previous>=0:
			mids[k]=previous
			continue
		var mid:=p.size()
		mids[k]=mid
		edge_map[code]=mid
		var delta:=p[j]-p[i]
		var dot:=n[i].dot(n[j])
		var h:=p[i].lerp(p[j],.5)
		if previous==-2 and dot>-.68 and delta.length_squared()>.000001:
			var shift:=.124*(n[j]*delta.dot(n[j])-n[i]*delta.dot(n[i]))
			# Do not bow internal fan spokes or flat folds.
			var lim:=minf(.072*delta.length(),.004 if head else .010)
			var bias:=1.-smoothstep(.58,.93,absf((n[i]+n[j]).normalized().dot(delta.normalized())))
			if head and maps and tag[i].y>-.5:bias*=.28
			h+=shift.limit_length(lim)*bias
		p.append(h)
		var normal:=n[i]+n[j]
		n.append(normal.normalized() if normal.length_squared()>.001 else n[i])
		c.append(c[i].lerp(c[j],.5))
		if maps:
			uv.append(uv[i].lerp(uv[j],.5))
			tag.append(tag[i].lerp(tag[j],.5))
		if rig:
			merge.clear()
			for q in 8:
				var b:=4*(i if q<4 else j)+(q%4)
				if weights[b]>.0001:
					var bone:=joints[b]
					merge[bone]=merge.get(bone,.0)+weights[b]
			# Retain the four strongest influences and normalise.
			var total:=.0
			for r in 4:
				var biggest:=.0
				var index:=0
				for bone in merge:
					if merge[bone]>biggest:
						biggest=merge[bone]
						index=bone
				merge.erase(index)
				total+=biggest
				joints.append(index)
				weights.append(biggest)
			for r in 4:weights[mid*4+r]/=maxf(.00001,total)
	for k in range(0,ix.size(),3):
		var b:=k*4
		var u:=mids[k]
		var v:=mids[k+1]
		var w:=mids[k+2]
		next_ix[b]=ix[k]
		next_ix[b+1]=u
		next_ix[b+2]=w
		next_ix[b+3]=u
		next_ix[b+4]=ix[k+1]
		next_ix[b+5]=v
		next_ix[b+6]=w
		next_ix[b+7]=v
		next_ix[b+8]=ix[k+2]
		next_ix[b+9]=u
		next_ix[b+10]=v
		next_ix[b+11]=w
	a[Mesh.ARRAY_INDEX]=next_ix
	a[Mesh.ARRAY_VERTEX]=p
	a[Mesh.ARRAY_TANGENT]=null
	a[Mesh.ARRAY_NORMAL]=n
	a[Mesh.ARRAY_COLOR]=c
	if maps:
		a[Mesh.ARRAY_TEX_UV]=uv
		a[Mesh.ARRAY_TEX_UV2]=tag
	if rig:
		a[Mesh.ARRAY_BONES]=joints
		a[Mesh.ARRAY_WEIGHTS]=weights
	var mesh:=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
	mesh.surface_set_material(0,input.surface_get_material(0))
	return mesh
