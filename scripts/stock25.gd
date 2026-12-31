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

var tools:MeshInstance3D

static func kraft_set()->Mesh:
	if fixtures.has(30):return fixtures[30]
	var a:=Art.new()
	var spool:=Vector3(-.535,0,.411)
	var berry:=Color("#e63362")
	var teal:=Color("#18928b")
	for j in 2:
		var at:=spool+Vector3(.32*j,0,-.041*j)
		var h:=.246-.078*j
		var dye:=berry if j==0 else teal
		a.shape("post",at+Vector3.UP*h*.5,Vector3(.249,h,.249),dye)
		for y in [.017,h-.017]:
			a.shape("post",at+Vector3.UP*y,Vector3(.291,.035,.291),dye.darkened(.41))
			a.shape("post",at+Vector3.UP*(y+.017),Vector3(.283,.01,.283),Art.MAPLE)
		a.shape("post",at+Vector3.UP*h,Vector3(.115,.046,.115),Art.BUTTER)
		a.shape("post",at+Vector3.UP*(h+.024),Vector3(.072,.009,.072),Art.INK)
	a.shape("box",Vector3(-.416,.013,.555),Vector3(.463,.016,.095),berry)
	# Tied kraft paper with a visible rolled end.
	var scroll:=Vector3(.491,.087,.305)
	var turn:=Vector3(0,.27,PI*.5)
	var axis:=Basis.from_euler(turn).y
	a.shape("post",scroll,Vector3(.171,.66,.171),Art.MAPLE,turn)
	a.shape("post",scroll,Vector3(.183,.091,.183),teal,turn)
	a.shape("post",scroll+axis*.332,Vector3(.111,.008,.111),Art.OAK,turn)
	a.shape("post",scroll+axis*.337,Vector3(.063,.008,.063),Art.INK,turn)
	# Open finger bows and crossed shears, visible from above.
	var pivot:=Vector3(.31,.035,.509)
	for s in [-1,1]:
		var centre:=pivot+Vector3(-.142,0,.055*s)
		a.turned(centre,[.035,-.016,.057,-.016,.066,0.,.057,.016,.035,.016,.035,-.016],Art.BRASS,Vector3.ZERO,10)
		a.bar(centre+Vector3.RIGHT*.046,pivot,.028,Art.BRASS)
		a.shape("box",pivot+Vector3(.104,.006*s,-.04*s),Vector3(.233,.019,.032),Art.IVORY,Vector3(0,.345*s,0))
	a.shape("post",pivot,Vector3(.055,.058,.055),Art.BRASS)
	fixtures[30]=a.finish()
	return fixtures[30]

static func oak_inserts()->Mesh:
	if fixtures.has(31):return fixtures[31]
	var a:=Art.new()
	for side in [-1,1]:
		for j in 5:
			a.shape("box",Vector3(.589*side+.135*(j-2),.859,.593),Vector3(.127,.014,.594),Art.OAK.darkened(.256+.042*((j+1)%3)))
	fixtures[31]=a.finish()
	return fixtures[31]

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
	no_shadow(Art.instance(self,oak_inserts()))
	tools=Art.instance(self,kraft_set(),Vector3.UP*DISPLAY_Y)
	no_shadow(tools)
	var varnish:=StandardMaterial3D.new()
	varnish.vertex_color_use_as_albedo=true
	varnish.vertex_color_is_srgb=true
	varnish.roughness=.327
	varnish.metallic_specular=.689
	tools.material_override=varnish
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
	var gloss:=ShaderMaterial.new()
	gloss.shader=preload("res://shaders/barn_stock27.gdshader")
	gloss.set_shader_parameter("preserve",true)
	for k in range(3,8):
		var item:=Art.instance(self,District.goods(m,k))
		no_shadow(item)
		item.material_override=gloss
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
	tools.visible=levels[3]+levels[4]+levels[5]+levels[6]+levels[7]==0
