extends Node3D
const District=preload("res://scripts/district_art.gd")
## Mature at 9 seconds. The 1.15 / 3 normalized bud threshold follows the reference.
const Models = preload("res://scripts/procedural_meshes.gd")
const Farmer = preload("res://scripts/farmer.gd")
const Library = preload("res://scripts/model_library.gd")
const Corolla=preload("res://scripts/corolla27.gd")
const Folio=preload("res://scripts/folio.gd")
const REGROW := 9.0
var kind := 0
var age := REGROW
var watered:=false
var infested:=false
var clearing:=0.0
var bugs:Node3D
signal cleared
signal plucked(bush)
var thaw:MeshInstance3D
func water() -> void:
	watered=true
func cut() -> void:
	if age>=REGROW:plucked.emit(self)
	age=0
	stubble.visible=crop_region==0
	leaves.scale=grown_scale*Vector3(.35,.15,.35)
	watered=false
	flowers.visible=false
	buds.visible=false
var swarm:Node3D
var pest_pin:Sprite3D
var pest_time:=0.
static var pin_texture:ImageTexture
static var beetle_mesh:Mesh
static var bed_mesh:Mesh
static var garden_rosette:Mesh
static var shrub_mesh:Mesh
var bed:MeshInstance3D

func infest() -> void:
	if infested:return
	infested=true
	bugs=Node3D.new()
	add_child(bugs)
	swarm=Node3D.new()
	bugs.add_child(swarm)
	if not beetle_mesh:
		var b:=Models.new()
		b.shape("round",Vector3.ZERO,Vector3(.20,.13,.26),Color("#351e36"))
		for side in [-1,1]:
			b.shape("round",Vector3(side*.045,.047,0),Vector3(.083,.065,.17),Color("#f2994e"))
		beetle_mesh=b.finish()
	for i in 3:
		var angle:=.25+i*.55
		var bug:=Models.instance(swarm,beetle_mesh,Vector3(cos(angle)*.82,.73,sin(angle)*.73))
		bug.rotation.y=-angle
	if not pin_texture:
		var art:=Image.new()
		art.load_svg_from_string('<svg xmlns="http://www.w3.org/2000/svg" width="72" height="88" viewBox="0 0 72 88"><path d="M36 84 L24 66 A31 31 0 1 1 48 66 Z" fill="#922e38" stroke="#fff1bc" stroke-width="5"/><g stroke="#ffedc7" stroke-width="4" stroke-linecap="round"><path d="M22 30l-7-5m7 13h-9m10 8l-7 6m34-22l7-5m-7 13h9m-10 8l7 6"/></g><ellipse cx="36" cy="27" rx="8" ry="7" fill="#341e30"/><ellipse cx="36" cy="39" rx="13" ry="15" fill="#ffd46a"/><path d="M36 26v26" stroke="#963c37" stroke-width="3"/></svg>')
		pin_texture=ImageTexture.create_from_image(art)
	pest_pin=Sprite3D.new()
	pest_pin.texture=pin_texture
	pest_pin.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	pest_pin.pixel_size=.011
	pest_pin.position.y=1.42
	pest_pin.no_depth_test=true
	pest_pin.render_priority=8
	pest_pin.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bugs.add_child(pest_pin)

var stubble:MeshInstance3D
static var cut_stems:Mesh
var hot:=false
var crop_region:=0
func regional_crop(r:int)->void:
	if r==0 or r==crop_region:return
	crop_region=r
	if bed:bed.mesh=bed_mesh
	if r==2:
		var soil:=Models.new()
		soil.shape("round",Vector3.UP*.034,Vector3(1.7,.065,1.42),Color("#678978"))
		for i in 8:
			var a:=i*2.4
			soil.shape("round",Vector3(.66*cos(a),.12,.52*sin(a)),Vector3(.21,.17,.10),Color("#a3cb7c"),Vector3(0,-a,.53))
		thaw=Models.instance(self,soil.finish())
		thaw.visible=watered
	leaves.free()
	flowers.free()
	leaves=Models.instance(self,District.mesh_for("crop_%d_%d_0"%[r,kind]))
	flowers=Folio.place(self,14 if r==1 else 16,kind,1.52,Vector3(0,.134,0),.38-rotation.y+.245*sin(position.x*1.435+position.z))
	flowers.rotation.x=-.26
	leaves.position.y=-.09
	grown_scale=Vector3.ONE
	flowers.visible=age>=REGROW
	buds.hide()

var leaves:Node3D
var grown_scale:=Vector3.ONE
var growth:=1.0
var buds: MeshInstance3D
var flowers: Node3D
var flower_stage:=20
static var unfolding:={}
func unfold(opening:float)->void:
	var crown:=flowers as MeshInstance3D
	if crown==null:
		flowers.scale=Vector3(.79,.72,.79)*lerpf(.18,1.,opening)
		return
	var step:=clampi(roundi(opening*20.),0,20)
	if flower_stage==step:return
	flower_stage=step
	if step==20:
		crown.material_override=null
		crown.scale=Vector3(.79,.72,.79)
		return
	if not unfolding.has(step):
		var ink:=crown.get_surface_override_material(0).duplicate() as ShaderMaterial
		ink.set_shader_parameter("unfolding",step*.05)
		unfolding[step]=ink
	crown.material_override=unfolding[step]
	crown.scale=Vector3(.79,.72,.79)*lerpf(.865,1.,opening)

func plant(variety: int, closed: Mesh, open: Mesh) -> void:
	kind = variety
	# Vary the facing of repeated crowns without using the gameplay RNG.
	# Sowing a replacement in the same custom bed keeps its original pose.
	if not get_meta("custom",false):
		rotation.y+=1.36*sin(3.21*position.x+4.26*position.z)
	if not cut_stems:
		var cuttings:=Models.new()
		for i in 7:
			var a:=i*2.4
			var r:=.68*sqrt((i+.5)/7.)
			var p:=Vector3(cos(a)*r,.088,sin(a)*r*.77)
			for side in [-1,1]:
				var offset:Vector3=Vector3(cos(a),0,sin(a))*.09*side
				cuttings.shape("round",p+offset,Vector3(.34,.10,.17),Color("#569250") if side>0 else Color("#81aa58"),Vector3(0,-a,.27*side))
			cuttings.shape("post",p,Vector3(.041,.176,.041),Color("#759656"))
			cuttings.shape("round",p+Vector3.UP*.090,Vector3(.050,.021,.050),Color("#cdd68a"))
		cut_stems=cuttings.finish()
	stubble=Models.instance(self,cut_stems)
	stubble.hide()
	if not bed_mesh:
		var soil:=Models.new()
		for i in 23:
			var a:=i*2.39996
			var side:=Vector3(-sin(a),0,cos(a))*.085
			var dir:=Vector3(cos(a),0,sin(a))
			var stem:=dir*(.18+.08*(i%4))+Vector3.UP*.13
			var rib:=dir*(.48+.07*(i%3))+Vector3.UP*.24
			var tip:=dir*(.83+.09*(i%4))+Vector3.UP*(.20+.075*sin(a))
			soil.triangle(stem,rib+side,tip,Color("#4e854a"))
			soil.triangle(stem,tip,rib-side,Color("#629650"))
		bed_mesh=soil.finish()
	# The ground rosette stays low after picking. The two higher whorls
	# grow with the stems. Honour explicitly registered replacement models.
	if not garden_rosette:garden_rosette=Models.new().foliage(-1)
	bed=Models.instance(self,garden_rosette)
	Library.wind(bed)
	bed.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var base:=Library.imported("bush_base")
	if base and base.resource_path!=Library.DIR+"bush_base.glb":
		leaves=Library.place(self,"bush_base",Vector3.ZERO,true)
		grown_scale=Vector3(.96,[.55,.29,.48][kind],.82)
	else:
		if not shrub_mesh:shrub_mesh=Models.new().foliage(0)
		leaves=Models.instance(self,shrub_mesh)
		Library.wind(leaves)
		grown_scale=Vector3(.92,[1.,.61,.91][kind],.81)
	grown_scale*=1.+.055*sin(position.x*2.+position.z)
	leaves.scale=grown_scale
	var facing:=.316-rotation.y+.315*sin(position.x*3.48+position.z*2.7)
	buds=Models.instance(self,Corolla.garden(kind,true))
	buds.rotation.y=facing
	if Library.imported(Library.FLOWERS[kind]):
		flowers=Node3D.new()
		add_child(flowers)
		for i in 6:
			var a:=TAU*i/6.0+kind*.4
			Library.place(flowers,Library.FLOWERS[kind],Vector3(cos(a)*.49,.72+.09*sin(2*a),sin(a)*.43),true)
	else:
		flowers=Models.instance(self,Corolla.garden(kind,false))
		flowers.rotation.y=facing
		flowers.set_surface_override_material(0,Folio.ink(8))
	flowers.scale=Vector3(.79,.72,.79)
	buds.visible = false

var canopy:Node3D
func fit_border(width:float,shift:float)->void:
	if not canopy:
		if width>=1. and shift==0.:return
		canopy=Node3D.new()
		add_child(canopy)
		for piece in [stubble,bed,leaves,buds,flowers,thaw,sweep]:
			if piece:piece.reparent(canopy,false)
	# Compress across the aisle, independent of the planting angle.
	# Pickup distance, growth, pest markers and crop IDs stay unchanged.
	var rot:=Basis(Vector3.UP,rotation.y)
	var size:=Vector3(width,1.,lerpf(.76,1.,width))
	canopy.transform=Transform3D(rot.transposed()*Basis.from_scale(size)*rot,rot.transposed()*Vector3.RIGHT*shift)

var cut_time:=1.
var sweep:MeshInstance3D
func sweep_cut(visitor:Farmer)->void:
	var crown:=flowers as MeshInstance3D
	if crown and crown.mesh and not get_parent().market.campaign.profile.calm:
		if not sweep:
			sweep=Models.instance(flowers.get_parent(),crown.mesh)
			var ink:=ShaderMaterial.new()
			ink=crown.get_active_material(0).duplicate()
			ink.set_shader_parameter("sweep",1.)
			sweep.material_override=ink
		sweep.mesh=crown.mesh
		sweep.transform=crown.transform
		var local:=to_local(visitor.global_position)
		sweep.material_override.set_shader_parameter("approach",Vector2(local.x,local.z).normalized())
		sweep.material_override.set_shader_parameter("phase",0.)
		sweep.show()
		cut_time=0.

func advance(dt: float, visitor: Farmer, can_pick:=true) -> void:
	if cut_time<1. and sweep:
		cut_time=minf(1.,cut_time+dt/.23)
		sweep.material_override.set_shader_parameter("phase",cut_time)
		sweep.visible=cut_time<1.
		leaves.rotation.x=.09*sin(cut_time*TAU)
	if thaw:thaw.visible=watered or (get_meta("nectar",false) and get_parent().market.campaign.heat>0)
	if infested:
		swarm.rotation.y=.26*sin(pest_time*3.)
		leaves.rotation.z=.035*sin(pest_time*11.)
		pest_time+=dt
		pest_pin.position.y=1.42+.035*sin(pest_time*3.)
		clearing=clearing+dt if position.distance_to(visitor.position)<1.12 else 0.0
		if clearing>=.5:
			clear_swarm(true)
		return
	age = minf(REGROW,age+dt*growth*(1.5 if watered else 1.0))
	if can_pick and age>=REGROW and global_position.distance_squared_to(visitor.global_position)<2.1 and visitor.collect(kind,global_position+Vector3.UP*.8):
		sweep_cut(visitor)
		get_parent().market.daylife.harvest(self)
		visitor.harvested.emit(kind)
		cut()
	stubble.visible=crop_region==0 and age<3.45
	var grown:=smoothstep(0.,REGROW,age)
	# Compressed foliage springs back after the cut. Maturing heads unfurl
	# independently of the harvest timer; a bud never becomes pickable early.
	if age>=REGROW-.85:
		var opening:=smoothstep(REGROW-.85,REGROW,age)
		if crop_region==0:unfold(opening)
		else:flowers.scale=Vector3.ONE*lerpf(.43,1.,opening)
	leaves.scale=grown_scale*Vector3(.35+.65*grown,(.15+.85*grown)*(.78 if hot and not watered else 1.),.35+.65*grown)
	buds.visible = crop_region==0 and age>=3.45 and age<REGROW
	flowers.visible = age>=REGROW-.85
	if buds.visible:
		buds.scale=Vector3(.79,.72,.79)*lerpf(.72,1.0,(age-3.45)/5.55)

func clear_swarm(manual:bool)->void:
	if not infested:return
	infested=false
	clearing=0.
	if is_instance_valid(bugs):bugs.queue_free()
	leaves.rotation.z=0.
	age=REGROW
	if crop_region==0:unfold(1.)
	else:flowers.scale=Vector3.ONE
	flowers.visible=true
	buds.visible=false
	if manual:cleared.emit()
