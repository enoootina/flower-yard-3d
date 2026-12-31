extends Node3D
## Cosmetic stock outside the barn. The side bins sit over the cart, and the
## front shelf hooks onto the lintel above both doors. The ramp stays free.
const Art=preload("res://scripts/atelier.gd")
const District=preload("res://scripts/district_art.gd")
const Heirloom=preload("res://scripts/heirloom.gd")
const BOX_Y:=1.219
const DISPLAY_Y:=1.979
const PRODUCT_X:=[-.98,-.53,.404,.728,1.052]
static var fixtures:={}
var boxes:Array[MeshInstance3D]=[]
var harvest:Array[MultiMesh]=[]
var products:Array[MeshInstance3D]=[]
var levels:=[-1,-1,-1,-1,-1,-1,-1,-1]

static func shelf(region:int)->Mesh:
	if fixtures.has(region):return fixtures[region]
	var a=Art.new()
	var trim:Color=[Art.BLUE,Color("#28a693"),Color("#387d95")][region]
	# The shelf runs along the right wall with triangular timber braces.
	for z in [-.636,.636]:
		a.bar(Vector3(1.429,.891,z),Vector3(1.842,1.13,z),.066,Art.OAK)
		a.bar(Vector3(1.454,1.1,z),Vector3(1.454,.839,z),.086,Art.BUTTER)
	a.soft(Vector3(1.718,BOX_Y-.053,0),Vector3(.638,.106,1.724),Art.MAPLE,.025)
	a.soft(Vector3(2.02,BOX_Y-.023,0),Vector3(.066,.119,1.744),trim,.025)
	for i in 3:
		a.disk(Vector3(2.056,BOX_Y-.02,.553*(i-1)),.039,.016,Art.SUN,Vector3(0,0,PI*.5),9)
	# Leave the gable emblem and the bell visible in the centre.
	for side in [-1,1]:
		var x:float=.77*side
		a.soft(Vector3(x,DISPLAY_Y-.052,1.106),Vector3(1.094,.104,.509),Art.MAPLE,.035)
		a.soft(Vector3(x,DISPLAY_Y-.022,1.352),Vector3(1.103,.103,.057),trim,.022)
		for edge in [-1,1]:
			a.soft(Vector3(x+edge*.517,DISPLAY_Y+.005,1.111),Vector3(.056,.118,.488),Art.BUTTER,.02)
			a.disk(Vector3(x+edge*.453,DISPLAY_Y-.021,1.384),.031,.018,Art.SUN,Art.FACE,8)
	fixtures[region]=a.finish()
	return fixtures[region]

static func box_mesh(region:int,k:int)->Mesh:
	var id:=10+region*3+k
	if fixtures.has(id):return fixtures[id]
	var a=Art.new()
	a.crate(Vector3.ZERO,.495)
	var paint:=Color(Heirloom.PALETTES[region][k])
	a.soft(Vector3(.251,.171,0),Vector3(.026,.145,.298),Art.IVORY,.012)
	a.soft(Vector3(.27,.171,0),Vector3(.015,.102,.248),paint,.006)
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
		glass_material.albedo_color=Color(.44,.76,.98,.245)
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
	no_shadow(Art.instance(self,shelf(region)))
	for k in 3:
		var box:=Art.instance(self,box_mesh(region,k),Vector3(1.737,BOX_Y,.55*(k-1)))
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
			var pos:=Vector3(.109 if i%2==0 else -.109,.312,.107 if i in [0,3] else -.107)
			pos.y-=bounds.position.y*unit
			batch.set_instance_transform(i,Transform3D(facing,pos))
		harvest.append(batch)
		var fruit:=MultiMeshInstance3D.new()
		fruit.multimesh=batch
		box.add_child(fruit)
		no_shadow(fruit)
	for k in range(3,8):
		var item:=Art.instance(self,District.goods(m,k))
		no_shadow(item)
		var bounds:=item.mesh.get_aabb()
		var unit:=minf(.343/bounds.size.y,.279/maxf(bounds.size.z,bounds.size.x))
		item.scale=Vector3.ONE*unit
		item.position=Vector3(PRODUCT_X[k-3],DISPLAY_Y,1.209)-Vector3(bounds.get_center().x,bounds.position.y,bounds.get_center().z)*unit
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
