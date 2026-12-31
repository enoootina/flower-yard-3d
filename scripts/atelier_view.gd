extends Node3D
## A visual companion only. Production is authoritative in Market. Movement and
## effects use the same progress as the recipe so a paused batch never advances.
const Facades=preload("res://scripts/market_folio.gd")
const Atelier=preload("res://scripts/atelier.gd")
var kind:String
var region:int
var drop:MeshInstance3D
var spoon:MeshInstance3D
var clouds:Array[MeshInstance3D]=[]
var wrapping:MeshInstance3D
var tap:Vector3
var pin:Vector3
var left:MeshInstance3D
var right:MeshInstance3D
var tier_view:MeshInstance3D
var crates:Array[MeshInstance3D]=[]
var progress:=.14
var working_height:=1.0
var rig:=Transform3D.IDENTITY
var unit:=1.
static var glass_material:StandardMaterial3D

func model(id:String,pos:=Vector3.ZERO,stage:=0)->MeshInstance3D:
	var part:=Atelier.instance(self,Atelier.new().bake(id,region,stage),pos)
	part.name=id.capitalize()
	return part

func setup(parent:Node3D,id:String,biome:int,at:Vector3)->void:
	kind=id
	region=biome
	name="Atelier"+id.capitalize()
	parent.add_child(self)
	position=at
	if kind!="barn":
		var machine:=Facades.workshop(self,kind,region)
		working_height=machine.get_aabb().size.y
		rig=machine.transform*machine.mesh.get_meta("rig",Transform3D.IDENTITY)
		unit=rig.basis.x.length()
	else:
		model(kind)
		model("roof").add_to_group("yard_roof")
	match kind:
		"barn":
			left=model("left",Vector3(-1.167,1.068,.829))
			right=model("right",Vector3(1.167,1.068,.829))
			var petal_light:=ShaderMaterial.new()
			petal_light.shader=preload("res://shaders/barn_stock27.gdshader")
			for i in 6:
				var crop:=model("sample",Vector3.ZERO,i/3)
				crop.material_override=petal_light
				crop.name="CrateCrop%d"%i
				crop.position=Vector3((-.59 if i<3 else .59)+((i%3)-1)*.225,.906,.835-.076*(i%2))
				crop.rotation=Vector3(0,i*.37,.12*(i%3)-.12)
				crates.append(crop)
			open_doors(.14)
		"mill":
			pin=rig*Vector3(-.16,1.144,.184)
			wrapping=model("wrap",pin)
		"jam":
			pin=rig*Vector3(-.097,1.451,-.067)
			spoon=model("wand",pin)
			spoon.scale=Vector3.ONE*unit
		"kettle":
			tap=rig*Vector3(.745,1.099,.33)
			drop=model("drop",tap)
			drop.hide()
		"perfume":
			tap=rig*Vector3(.298,1.70,-.04)
			drop=model("drop",tap,1)
			drop.hide()
			if not glass_material:
				glass_material=StandardMaterial3D.new()
				glass_material.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
				glass_material.albedo_color=Color(.92,.836,.957,.25)
				glass_material.metallic_specular=.9
				glass_material.roughness=.094
			var glass:=model("glass")
			glass.transform=rig
			glass.material_override=glass_material
			glass.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		"coffee":
			pin=rig*Vector3(0,1.085,.211)
	if kind in ["jam","coffee"]:
		for i in 3:
			var cloud:=model("steam",pin)
			cloud.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			cloud.hide()
			clouds.append(cloud)
	if id=="barn" and biome==0:preload("res://scripts/depot27.gd").dress(self)

func expand(stage:int)->void:
	if is_instance_valid(tier_view):tier_view.free()
	tier_view=null
	if stage>0:tier_view=model("extension",Vector3.ZERO,stage)

func inspect_stock(goods:Array,limit:int)->void:
	for i in crates.size():
		var sku:int=i/3
		var amount:=int(goods[sku])
		var count:=0 if amount==0 else 1+mini(2,floori(amount*3./float(limit)))
		crates[i].visible=i%3<count

func open_doors(f:float)->void:
	left.rotation.y=lerpf(-.878,-1.968,smoothstep(.14,.921,f))
	right.rotation.y=lerpf(.713,1.968,smoothstep(.212,1.,f))

func approach(near_barn:bool,calm:bool,dt:float)->void:
	var goal:=1. if near_barn or calm else .14
	if is_equal_approx(progress,goal):return
	progress=goal if calm else move_toward(progress,goal,dt*1.72)
	open_doors(progress)

func spin(phase:float,running:bool,calm:bool)->void:
	var active:=running and not calm
	if drop:
		drop.visible=active
		if active:
			var t:=fposmod(phase*1.88,1.)
			drop.position=tap+Vector3.DOWN*unit*(.331 if kind=="perfume" else .292)*t*t
			drop.scale=Vector3.ONE*(.52+.48*sin(t*PI))
	if spoon:
		if active:
			var a:=phase*4.06
			spoon.position=pin+Vector3(.124*sin(a),-.021+.021*sin(a*2.),.068*cos(a))
			spoon.rotation=Vector3(.145*sin(a),.557-.315*cos(a),.26*sin(a)-.088)
		else:
			spoon.position=pin+Vector3(.062,-.059,-.11)
			spoon.rotation=Vector3(.07,.59,-.19)
	for i in clouds.size():
		var cloud:=clouds[i]
		cloud.visible=active
		if active:
			var t:=fposmod(phase*1.04+float(i)/3.,1.)
			cloud.position=pin+Vector3(.112*sin(t*6.+i),t*.69,-.184*t)
			cloud.scale=Vector3.ONE*(.037+sin(PI*t)*(.395 if kind=="coffee" else .814))
	if wrapping:
		var t:=clampf(phase*.5,0.,1.) if active else 1.
		wrapping.visible=active
		wrapping.rotation.x=-TAU*smoothstep(.15,.83,t)
		wrapping.position.y=pin.y+.101*unit*sin(t*PI)
		wrapping.scale=Vector3.ONE*unit*(.54+.231*t)
