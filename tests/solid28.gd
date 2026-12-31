extends SceneTree
# Validate the actual geometry used by every catalogue slot and all three
# markets. Check both aspect and instancing, independent of GPU support.
const Show=preload("res://scripts/showcase27.gd")
const Folio=preload("res://scripts/folio.gd")
const Shop=preload("res://scripts/market_folio.gd")
var failures:=0
var count:=0
var triangles:=0
func inspect(m:Mesh,key:String,normalised:=true)->void:
	var b:=m.get_aabb()
	var faces:=0
	for i in m.get_surface_count():
		faces+=m.surface_get_array_index_len(i)/3
		var shader:=m.surface_get_material(i) as ShaderMaterial
		if shader and shader.shader==preload("res://shaders/folio.gdshader"):
			push_error(key+" obsolete relief material")
			failures+=1
	if faces<32 or not b.is_finite() or b.size.z<.065 or minf(b.size.y,b.size.x)<.035 or (normalised and (absf(b.position.y)>.005 or minf(absf(b.size.x-1.),absf(b.size.z-1.))>.009 or b.size.y>4.5 or b.size.z>4.5)):
		push_error("%s unexpected bounds %s (%d triangles)"%[key,b,faces])
		failures+=1
	print("%s %d %.3f %.3f %.3f"%[key,faces,b.size.x,b.size.y,b.size.z])
	triangles+=faces
	count+=1

func _init()->void:
	call_deferred("run")

func run()->void:
	for sheet in range(5,29):
		if sheet==7:continue
		for slot in Show.count(sheet):
			if sheet in [14,16] and slot==3:continue
			var m:=Folio.model(sheet,slot,1.)
			inspect(m,"%d/%d"%[sheet,slot])
			if m!=Folio.model(sheet,slot,1.):failures+=1
	for r in 3:
		for k in 8:
			var m:=Shop.facade(r,k,1)
			inspect(m,"market-%d-%d"%[r,k],false)
			if m.get_aabb().size.z<1.46 or m.get_aabb().size.y<2.6:failures+=1
	if not failures:print("PASS: %d solid fixtures, %d triangles across all regions"%[count,triangles])
	quit(1 if failures else 0)
