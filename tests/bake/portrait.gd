extends SceneTree
# Position all parts as the gallery will, including finger bends, before
# tracing occlusion across surfaces. No dynamic shadows are baked into
# the unposed game meshes.
const Book=preload("res://scripts/showcase27.gd")
const Pose=preload("res://scripts/cast_pose.gd")
const Surface=preload("res://scripts/portrait_surface.gd")
const DIR:="res://build/ao/"
func _initialize()->void:call_deferred("run")
func run()->void:
	var pack:=OS.get_environment("AO_PACK")=="yes"
	DirAccess.make_dir_recursive_absolute(DIR)
	var table:=Resource.new()
	var stage:=Node3D.new()
	root.add_child(stage)
	for id in 23:
		var sheet:=2 if id>=20 else (3 if id<8 else 4)
		var slot:=id-20 if id>=20 else (id-8 if id>=8 else id)
		var model:=Book.build(stage,sheet,slot)
		Pose.stage(model,sheet,slot)
		await process_frame
		await process_frame
		var list:=Surface.surfaces(model)
		var key:="s%d"%id
		var path:=DIR+"cast"+key
		var counts:=PackedInt32Array()
		var p:=PackedVector3Array()
		var n:=PackedVector3Array()
		var triangles:=PackedInt32Array()
		var count:=0
		for part in list:
			var size:int=part.mesh.surface_get_array_len(0)
			counts.append(size)
			count+=size
			if pack:continue
			var data:Array=part.mesh.surface_get_arrays(0)
			var pos:PackedVector3Array=data[Mesh.ARRAY_VERTEX]
			var norms:PackedVector3Array=data[Mesh.ARRAY_NORMAL]
			var ix:PackedInt32Array=data[Mesh.ARRAY_INDEX]
			var first:=p.size()
			for i in ix.size():ix[i]+=first
			triangles.append_array(ix)
			if part.skin and data[Mesh.ARRAY_BONES]!=null:
				var ids:PackedInt32Array=data[Mesh.ARRAY_BONES]
				var w:PackedFloat32Array=data[Mesh.ARRAY_WEIGHTS]
				var sk:Skeleton3D=part.get_node(part.skeleton)
				var transform:Array[Transform3D]=[]
				for j in part.skin.get_bind_count():
					var bone:int=part.skin.get_bind_bone(j)
					if bone<0:bone=sk.find_bone(part.skin.get_bind_name(j))
					transform.append(sk.get_bone_global_pose(bone)*part.skin.get_bind_pose(j))
				for i in pos.size():
					var v:=Vector3.ZERO
					var d:=Vector3.ZERO
					for j in range(4*i,4*i+4):
						if w[j]<=0.:continue
						v+=(transform[ids[j]]*pos[i])*w[j]
						d+=(transform[ids[j]].basis*norms[i])*w[j]
					pos[i]=v
					norms[i]=d
			var normal:Basis=part.global_transform.basis.inverse().transposed()
			for i in pos.size():norms[i]=(normal*norms[i]).normalized()
			p.append_array(part.global_transform*pos)
			n.append_array(norms)
		model.free()
		if pack:
			var values:=FileAccess.get_file_as_bytes(path+".bin")
			if values.size()!=count:
				push_error("Missing surface data for "+key)
				quit(1)
				return
			table.set_meta(key,[counts,Marshalls.raw_to_base64(values.compress(FileAccess.COMPRESSION_DEFLATE))])
			if id%6==5 or id==22:
				if ResourceSaver.save(table,"res://art/portraits%d.tres"%(id/6))!=OK:
					quit(1)
					return
				table=Resource.new()
		else:
			var f:=FileAccess.open(path+".geo",FileAccess.WRITE)
			f.store_32(count)
			f.store_32(triangles.size())
			f.store_buffer(p.to_byte_array())
			f.store_buffer(n.to_byte_array())
			f.store_buffer(triangles.to_byte_array())
			f.close()
	stage.free()
	print("PASS: 23 posed silhouettes and props")
	quit()
