extends SceneTree
# Regenerate with tests/bake/run.sh after changing a pattern. Work with
# undeformed geometry to keep shading glued to the moving cloth.
const Book=preload("res://scripts/showcase27.gd")
const Dir:="res://build/ao/"
func _initialize()->void:call_deferred("run")
func run()->void:
	var pack:=OS.get_environment("AO_PACK")=="yes"
	DirAccess.make_dir_recursive_absolute(Dir)
	var baked:=Resource.new()
	var stage:=Node3D.new()
	root.add_child(stage)
	for id in 24:
		var sheet:=1 if id==23 else (2 if id>=20 else (3 if id<8 else 4))
		var slot:=0 if id==23 else (id-20 if id>=20 else (id if id<8 else id-8))
		var item:=Book.build(stage,sheet,slot)
		var actor=item.get_child(0)
		for index in 2:
			var part:MeshInstance3D=actor.suit if index==0 else actor.cap
			var key:=("seam" if index==0 else "brim")+str(id)
			var data:=part.mesh.surface_get_arrays(0)
			var p:PackedVector3Array=data[Mesh.ARRAY_VERTEX]
			var n:PackedVector3Array=data[Mesh.ARRAY_NORMAL]
			var triangles:PackedInt32Array=data[Mesh.ARRAY_INDEX]
			var sig:="%d_%d"%[p.size(),triangles.size()]
			if pack:
				var active:=FileAccess.get_file_as_bytes(Dir+key+".bin")
				if active.size()!=p.size():
					push_error("Missing values for "+key)
					quit(1)
					return
				baked.set_meta(key,[sig,Marshalls.raw_to_base64(active.compress(FileAccess.COMPRESSION_DEFLATE))])
			else:
				var blob:=FileAccess.open(Dir+key+".geo",FileAccess.WRITE)
				blob.store_32(p.size())
				blob.store_32(triangles.size())
				blob.store_buffer(p.to_byte_array())
				blob.store_buffer(n.to_byte_array())
				blob.store_buffer(triangles.to_byte_array())
				blob.close()
		item.free()
	stage.free()
	if pack:
		if ResourceSaver.save(baked,"res://art/tailoring.tres")!=OK:
			quit(1)
			return
	print("PASS: ",48," garment and headwear surfaces")
	quit()
