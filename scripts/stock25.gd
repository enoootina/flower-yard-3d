extends Node3D
## Live harvest flowers in the conservatory and a single interior pantry.
const Art=preload("res://scripts/atelier.gd")
const District=preload("res://scripts/district_art.gd")
const Heirloom=preload("res://scripts/heirloom.gd")
const BOX_Y:=.584
const DISPLAY_Y:=1.206
const PRODUCT_X:=[-.788,-.394,.0,.394,.788]
static var fixtures:={}
var boxes:Array[MeshInstance3D]=[]
var harvest:Array[MultiMesh]=[]
var products:Array[MeshInstance3D]=[]
var levels:=[-1,-1,-1,-1,-1,-1,-1,-1]

static func box_mesh(region:int,k:int)->Mesh:
	var id:=10+region*3+k
	if fixtures.has(id):return fixtures[id]
	var a=Art.new()
	var paint:=Color(Heirloom.PALETTES[region][k])
	a.disk(Vector3.UP*.008,.163,.022,Art.MOSS,Vector3.ZERO,10)
	for j in 4:
		var left:=Vector3(.088 if j%2==0 else -.088,0,.088 if j in [0,3] else -.088)
		a.bar(Vector3.ZERO,left+Vector3.UP*.322,.026,Art.MOSS)
		a.shape("petal",left+Vector3.UP*.218,Vector3(.177,.065,.131),Art.MOSS.lightened(.067*j),Vector3(.06,.778*j,.25))
		a.shape("petal",left+Vector3.UP*.275,Vector3(.166,.102,.164),paint.darkened(.234))
	fixtures[id]=a.finish()
	return fixtures[id]

static func no_shadow(view:GeometryInstance3D)->void:
	view.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

static var glass_material:StandardMaterial3D
static var glass_mesh:Mesh
static var lamp_mesh:Mesh

func install_lights()->void:
	if lamp_mesh==null:
		var frame=Art.new()
		Art.Nursery.lamp(frame)
		lamp_mesh=frame.finish()
		var lens:=ShaderMaterial.new()
		lens.shader=preload("res://shaders/barn_lamp27.gdshader")
		lamp_mesh.surface_set_material(0,lens)
	for side in [-1,1]:
		var holder:=Art.instance(self,lamp_mesh,Vector3(1.42*side,1.513,1.052))
		holder.name="BarnLampL" if side<0 else "BarnLampR"
		holder.add_to_group("yard_lamp26")
		no_shadow(holder)
	if glass_material==null:
		var panes=Art.new()
		Art.Nursery.panes(panes)
		glass_mesh=panes.finish()
		glass_material=StandardMaterial3D.new()
		glass_material.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
		glass_material.cull_mode=BaseMaterial3D.CULL_DISABLED
		glass_material.albedo_color=Color(.49,.794,.985,.18)
		glass_material.roughness=.113
		glass_material.metallic_specular=.78
	var window:=Art.instance(self,glass_mesh)
	window.name="Conservatory"
	window.material_override=glass_material
	no_shadow(window)

func setup(m)->void:
	name="Stock25"
	m.room_art.add_child(self)
	install_lights()
	var region:int=m.campaign.region
	for k in 3:
		var box:=Art.instance(self,box_mesh(region,k),Vector3(1.805,BOX_Y,.55*(k-1)))
		no_shadow(box)
		boxes.append(box)
		var batch:=MultiMesh.new()
		batch.transform_format=MultiMesh.TRANSFORM_3D
		batch.mesh=Art.new().bake("sample",region,k)
		batch.instance_count=4
		var bounds:=batch.mesh.get_aabb()
		var unit:=minf(.233/bounds.size.y,.228/maxf(bounds.size.x,bounds.size.z))
		for i in 4:
			var facing:=Basis(Vector3.UP,.91*i+.46*k).scaled(Vector3.ONE*unit)
			var pos:=Vector3(.101 if i%2==0 else -.101,.279+.045*((i+k)%3),.101 if i in [0,3] else -.101)
			pos.y-=bounds.position.y*unit
			batch.set_instance_transform(i,Transform3D(facing,pos))
		harvest.append(batch)
		var fruit:=MultiMeshInstance3D.new()
		fruit.multimesh=batch
		box.add_child(fruit)
		no_shadow(fruit)
	# Glass lids catch the same highlights as the brass door fittings.
	var gloss:=StandardMaterial3D.new()
	gloss.vertex_color_use_as_albedo=true
	gloss.vertex_color_is_srgb=true
	gloss.metallic_specular=.71
	gloss.roughness=.29
	for k in range(3,8):
		var item:=Art.instance(self,District.goods(m,k))
		no_shadow(item)
		if k>=4:item.material_override=gloss
		var bounds:=item.mesh.get_aabb()
		var unit:=minf(.324/bounds.size.y,.286/maxf(bounds.size.z,bounds.size.x))
		item.scale=Vector3.ONE*unit
		item.position=Vector3(PRODUCT_X[k-3],DISPLAY_Y,.426)-Vector3(bounds.get_center().x,bounds.position.y,bounds.get_center().z)*unit
		products.append(item)
	sync(m.goods,m.LIMIT[m.storage_tier])

func sync(amounts:Array,capacity:int)->void:
	for k in 8:
		var count:=clampi(int(amounts[k]),0,capacity)
		var level:=ceili(4.*count/capacity) if k<3 else mini(1,count)
		if levels[k]==level:continue
		levels[k]=level
		if k<3:
			boxes[k].visible=level>0
			harvest[k].visible_instance_count=level
		else:products[k-3].visible=level>0
