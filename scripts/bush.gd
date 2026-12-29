extends Node3D
## Mature at 9 seconds. The 1.15 / 3 normalized bud threshold follows the reference.
const Models = preload("res://scripts/procedural_meshes.gd")
const Farmer = preload("res://scripts/farmer.gd")
const Library = preload("res://scripts/model_library.gd")
const REGROW := 9.0
var kind := 0
var age := REGROW
var watered:=false
var infested:=false
var clearing:=0.0
var bugs:Node3D
signal cleared
func water() -> void:
	watered=true
func cut() -> void:
	age=0
	leaves.scale=grown_scale*Vector3(.35,.15,.35)
	watered=false
	flowers.visible=false
	buds.visible=false
func infest() -> void:
	if infested:return
	infested=true
	bugs=Node3D.new()
	add_child(bugs)
	var b:=Models.new()
	for i in 3:
		var a:=TAU*i/3
		var pt:=Vector3(cos(a)*.41,.63,sin(a)*.38)
		b.shape("round",pt,Vector3(.16,.12,.19),Color("#422537"))
		b.shape("round",pt+Vector3(.02,.04,.055),Vector3(.11,.08,.09),Color("#a54835"))
	Models.instance(bugs,b.finish())
	var sign:=Label3D.new()
	sign.text="!"
	sign.modulate=Color("#ff6354")
	sign.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	sign.position.y=1.1
	sign.pixel_size=.012
	bugs.add_child(sign)
var leaves:Node3D
var grown_scale:=Vector3.ONE
var growth:=1.0
var buds: MeshInstance3D
var flowers: Node3D

func plant(variety: int, closed: Mesh, open: Mesh) -> void:
	kind = variety
	leaves=Library.place(self,"bush_base",Vector3.ZERO,true)
	if Library.imported("bush_base") and leaves.get_child_count()>0:
		# Keep the leafy canopy below its flowers, including for replacement GLBs.
		var mesh_bounds: Array[AABB]=[]
		Library.inspect(leaves.get_child(0),Transform3D.IDENTITY,mesh_bounds)
		if not mesh_bounds.is_empty():
			var box:=mesh_bounds[0]
			for section in mesh_bounds: box=box.merge(section)
			leaves.scale=Vector3(clampf(1.56/maxf(.1,box.size.x),1.,2.2),1.,clampf(1.34/maxf(.1,box.size.z),1.,2.55))
	grown_scale=leaves.scale*Vector3(1.64,1.09,1.48)
	leaves.scale=grown_scale
	buds = Models.instance(self,closed)
	Library.wind(buds)
	if Library.imported(Library.FLOWERS[kind]):
		flowers=Node3D.new()
		add_child(flowers)
		for i in 6:
			var a:=TAU*i/6.0+kind*.4
			Library.place(flowers,Library.FLOWERS[kind],Vector3(cos(a)*.49,.72+.09*sin(2*a),sin(a)*.43),true)
	else:
		flowers=Models.instance(self,open)
		Library.wind(flowers)
	flowers.scale=Vector3(1.46,1.05,1.4)
	buds.visible = false

func advance(dt: float, visitor: Farmer, can_pick:=true) -> void:
	if infested:
		bugs.rotation.y+=dt*1.7
		clearing=clearing+dt if position.distance_to(visitor.position)<1.12 else 0.0
		if clearing>=.5:
			infested=false
			clearing=0
			bugs.queue_free()
			age=REGROW
			flowers.visible=true
			buds.visible=false
			cleared.emit()
		return
	age = minf(REGROW,age+dt*growth*(1.5 if watered else 1.0))
	if can_pick and age>=REGROW and global_position.distance_squared_to(visitor.global_position)<2.1 and visitor.collect(kind,global_position+Vector3.UP*.8):
		visitor.harvested.emit(kind)
		cut()
	var grown:=smoothstep(0.,REGROW,age)
	leaves.scale=grown_scale*Vector3(.35+.65*grown,.15+.85*grown,.35+.65*grown)
	buds.visible = age>=3.45 and age<REGROW
	flowers.visible = age>=REGROW
	if buds.visible:
		buds.scale=Vector3.ONE*lerpf(.72,1.0,(age-3.45)/5.55)
