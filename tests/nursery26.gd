extends SceneTree
## Verify the baked geometry and material state without a graphics context.
const Art=preload("res://scripts/atelier.gd")
const Town=preload("res://scripts/town_art.gd")
const Stock=preload("res://scripts/stock25.gd")
var checks:=0
var bad:=0

func check(ok:bool,msg:String)->void:
	checks+=1
	if ok:return
	bad+=1
	push_error(msg)

func audit(mesh:Mesh,budget:int,label:String)->void:
	check(mesh.get_surface_count()==1,"Single batch for "+label)
	var data:=mesh.surface_get_arrays(0)
	var pos:PackedVector3Array=data[Mesh.ARRAY_VERTEX]
	var colors:PackedColorArray=data[Mesh.ARRAY_COLOR]
	var normals:PackedVector3Array=data[Mesh.ARRAY_NORMAL]
	var index:PackedInt32Array=data[Mesh.ARRAY_INDEX]
	check(pos.size()==colors.size() and normals.size()==pos.size(),label+" vertex channels")
	check(index.size()>30 and index.size()<=budget*3,label+" triangles "+str(index.size()/3))
	var valid:=true
	for i in pos.size():
		if not pos[i].is_finite() or not normals[i].is_finite():valid=false;break
	for i in index:
		if i<0 or i>=pos.size():valid=false;break
	check(valid,label+" finite vertices and valid indices")

func _initialize()->void:
	var shades:=[]
	for r in 3:
		var barn:=Art.new().bake("barn",r)
		var roof:=Art.new().bake("roof",r)
		audit(barn,26000,"warehouse")
		audit(roof,10000,"roof")
		var tiles:=roof.surface_get_arrays(0)
		shades.append(tiles[Mesh.ARRAY_COLOR][100])
		check(roof==Art.new().bake("roof",r),"Cached tile roof")
		var glaze:=roof.surface_get_material(0) as ShaderMaterial
		check(glaze and glaze.shader==preload("res://shaders/slate26.gdshader"),"Glaze")
		check(roof.get_aabb().end.y>3.32 and roof.get_aabb().size.x<3.6,"Chimney, width")
		var rack:=Stock.new()
		root.add_child(rack)
		rack.install_lights(r!=0)
		var left:Node3D=rack.get_node("BarnLampL")
		var right:Node3D=rack.get_node("BarnLampR")
		check(left.is_in_group("yard_lamp26") and right.is_in_group("yard_lamp26"),"Lamp group")
		check(left.position.x< -1.35 and right.position.x>1.35 and left.position.y==right.position.y,"Clear door")
		check(left.mesh==right.mesh,"Shared lantern")
		if r==0:
			check(rack.get_node("Conservatory").material_override.transparency==1,"Transparent annex")
		else:
			check(not rack.has_node("Conservatory"),"Regional glass is included in the annexe mesh")
		rack.free()
		for k in 8:
			var small:=Town.new().part("open%d"%k,r,1)
			var full:=Town.Kiosks.piece("roof",r,k)
			audit(small,3800,"starter canopy")
			audit(full,4000,"pavilion")
			check(full.get_aabb().size.x>small.get_aabb().size.x,"Visible stall expansion")
			check(small.get_aabb().position.y>1.54 and full.get_aabb().end.z<.18,"Visible checkout")
		for id in ["mill","jam","coffee","kettle","hive","perfume"]:
			var top:=Town.new().part(id,r,5)
			audit(top,30000,"workshop "+id)
			check(top.surface_get_material(0)==glaze,"Shared weather shader")
	check(shades[0]!=shades[1] and shades[1]!=shades[2],"Regional roof colors")
	if not bad:print("PASS: %d nursery checks, all regions, baked facade, mobile geometry budgets, lamps, glass and awnings"%checks)
	quit(1 if bad else 0)
