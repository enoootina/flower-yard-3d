extends Node3D
## Live harvest blooms in the conservatory. Two short ledges stay above the
## door hinges and clear of the centre ornament even at full stock.
const Art=preload("res://scripts/atelier.gd")
const District=preload("res://scripts/district_art.gd")
const Heirloom=preload("res://scripts/heirloom.gd")
const BOX_Y:=.584
const DISPLAY_Y:=1.953
const PRODUCT_X:=[-.991,-.687,.563,.797,1.031]
static var fixtures:={}
var boxes:Array[MeshInstance3D]=[]
var harvest:Array[MultiMesh]=[]
var products:Array[MeshInstance3D]=[]
var levels:=[-1,-1,-1,-1,-1,-1,-1,-1]

static func shelf(region:int)->Mesh:
	if fixtures.has(region):return fixtures[region]
	var a=Art.new()
	var trim:Color=[Color("#a5663a"),Color("#b77947"),Color("#90543a")][region]
	for side in [-1,1]:
		var x:float=.831*side
		a.soft(Vector3(x,DISPLAY_Y-.038,1.047),Vector3(.783,.074,.395),Art.OAK,.024)
		a.shape("box",Vector3(x,DISPLAY_Y-.069,1.244),Vector3(.784,.017,.024),Art.MAPLE)
		a.soft(Vector3(x,DISPLAY_Y-.022,1.231),Vector3(.79,.073,.044),trim,.016)
		for edge in [-1,1]:
			a.soft(Vector3(x+edge*.379,DISPLAY_Y-.005,1.053),Vector3(.044,.075,.36),Art.MAPLE,.012)
			a.disk(Vector3(x+edge*.324,DISPLAY_Y-.021,1.259),.022,.012,Art.SUN,Art.FACE,8)
	fixtures[region]=a.finish()
	return fixtures[region]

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
	no_shadow(Art.instance(self,shelf(region)))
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
	for k in range(3,8):
		var item:=Art.instance(self,District.goods(m,k))
		no_shadow(item)
		var bounds:=item.mesh.get_aabb()
		var unit:=minf(.222/bounds.size.y,.182/maxf(bounds.size.z,bounds.size.x))
		item.scale=Vector3.ONE*unit
		item.position=Vector3(PRODUCT_X[k-3],DISPLAY_Y,1.143)-Vector3(bounds.get_center().x,bounds.position.y,bounds.get_center().z)*unit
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
