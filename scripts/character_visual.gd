extends Node3D
## Shared animation controller. The owning actor supplies speed and discrete actions.
const Models := preload("res://scripts/procedural_meshes.gd")
# The bare-headed rig keeps the original KayKit face, hands and animation skeleton.
const CIVILIAN:=preload("res://assets/models/characters/Rogue.glb")
const CLOTHES:={"farmer":"#618e89","gatherer":"#809860","porter":"#637e9a","seller":"#ad7762","jam":"#ae5771","mill":"#669278","kettle":"#d99b48","perfume":"#a77cac"}
const CUSTOMER_COLORS:=["#4197ec","#efbd43","#eb77a1","#52b97a","#ac79df"]
static var garments:Dictionary={}
static var hat: Mesh
static var shadow_mesh:PlaneMesh
var head_socket:BoneAttachment3D
var shopping_hand:BoneAttachment3D
var cap:MeshInstance3D
var vip_hat:MeshInstance3D
var animator: AnimationPlayer
var moving := false
var acting := false

func dress(role: String,outfit:=-1) -> void:
	if OS.has_feature("mobile"):
		if not shadow_mesh:
			shadow_mesh=PlaneMesh.new()
			shadow_mesh.size=Vector2(.86,.61)
			var ink:=ShaderMaterial.new()
			ink.shader=preload("res://shaders/contact_shadow.gdshader")
			shadow_mesh.material=ink
		var shade:=Models.instance(self,shadow_mesh,Vector3(0,.10,0))
		shade.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var rig:Node3D=CIVILIAN.instantiate()
	add_child(rig)
	rig.scale=Vector3.ONE*.80
	if role=="customer":
		var height:float=[1.10,.93,1.0,1.15,.88][outfit]
		rig.scale*=Vector3(2.-height,height,2.-height)
	work_clothes(rig,role,outfit)
	animator=rig.find_children("*","AnimationPlayer",true,false)[0]
	for clip in [&"Idle",&"Running_A",&"Interact",&"Cheer"]:
		var animation:=animator.get_animation(clip)
		animation.loop_mode=Animation.LOOP_LINEAR if clip in [&"Idle",&"Running_A"] else Animation.LOOP_NONE
	animator.animation_finished.connect(_finished)
	animator.play(&"Idle")
	if role in ["farmer","gatherer"]:
		var skeleton: Skeleton3D=rig.find_children("*","Skeleton3D",true,false)[0]
		var socket:=BoneAttachment3D.new()
		skeleton.add_child(socket)
		socket.bone_name="head"
		if not hat:
			var straw:=Models.new()
			straw.shape("round",Vector3(0,0,.08),Vector3(1.36,.10,1.14),Color("#e9b766"))
			straw.shape("round",Vector3.UP*.14,Vector3(1.03,.50,.91),Color("#f9d991"))
			straw.shape("post",Vector3.UP*.09,Vector3(1.04,.10,.95),Color("#ae674c"))
			straw.shape("round",Vector3(.51,.062,.025),Vector3(.28,.074,.54),Color("#edc47d"),Vector3(0,0,.29))
			hat=straw.finish()
		Models.instance(socket,hat,Vector3(0,.82,0))

func vip_attire(enabled:bool)->void:
	if not head_socket:return
	if cap:cap.visible=not enabled
	if enabled and not vip_hat:
		if not garments.has("gold_boater"):
			var straw:=Models.new()
			straw.shape("round",Vector3.ZERO,Vector3(1.43,.14,1.30),Color("#c59240"))
			straw.shape("post",Vector3.UP*.13,Vector3(.96,.27,.87),Color("#ffce69"))
			straw.shape("post",Vector3.UP*.065,Vector3(.99,.10,.9),Color("#86527c"))
			straw.shape("round",Vector3(.45,.095,.12),Vector3(.14,.14,.08),Color("#fff0b0"))
			garments["gold_boater"]=straw.finish()
		vip_hat=Models.instance(head_socket,garments["gold_boater"],Vector3(0,.83,0))
	if vip_hat:vip_hat.visible=enabled

func locomotion(speed: float) -> void:
	moving=speed>.035
	if not acting:
		var clip:=&"Running_A" if moving else &"Idle"
		if animator.current_animation!=clip: animator.play(clip,.17)
		animator.speed_scale=clampf(speed,.60,1.2) if moving else 1.0

func action(clip: StringName) -> void:
	if acting and (animator.current_animation==clip or animator.current_animation==&"Cheer"): return
	acting=true
	animator.speed_scale=1.0
	animator.play(clip,.13)

func _finished(_clip: StringName) -> void:
	acting=false
	locomotion(1 if moving else 0)

func work_clothes(rig:Node3D,role:String,outfit:int)->void:
	var shade:Color=Color(CUSTOMER_COLORS[outfit]) if role=="customer" else Color(CLOTHES[role])
	var jacket:=StandardMaterial3D.new()
	jacket.albedo_color=shade
	jacket.roughness=.92
	var trousers:=jacket.duplicate() as StandardMaterial3D
	trousers.albedo_color=Color("#455970") if role!="seller" else Color("#675648")
	for piece in rig.find_children("*","MeshInstance3D",true,false):
		var part:=String(piece.name).to_lower()
		for accessory in ["sword","knife","shield","quiver","horn","crossbow","helmet","cape"]:
			if part.contains(accessory):piece.hide()
		if part.ends_with("_body"):piece.material_override=jacket
		elif part.contains("_leg"):piece.material_override=trousers
	var face_rig:Skeleton3D=rig.find_children("*","Skeleton3D",true,false)[0]
	if role=="customer":
		shopping_hand=BoneAttachment3D.new()
		face_rig.add_child(shopping_hand)
		shopping_hand.bone_name="hand.r"
	var face_socket:=BoneAttachment3D.new()
	head_socket=face_socket
	face_rig.add_child(face_socket)
	face_socket.bone_name="head"
	var variant:int=outfit if role=="customer" else ["farmer","gatherer","porter","seller"].find(role)
	if role in ["mill","kettle","perfume","jam"]:variant=["mill","kettle","perfume","jam"].find(role)+1
	var key_face:="face%d"%variant
	if not garments.has(key_face):
		var face:=Models.new()
		var skin_tone:Color=[Color("#efb68a"),Color("#bb8060"),Color("#f1c49b"),Color("#d69a72"),Color("#ab7459")][variant]
		var hair:Color=[Color("#704635"),Color("#413340"),Color("#ab6641"),Color("#795242"),Color("#413733")][variant]
		face.shape("round",Vector3(0,.40,0),Vector3(.91,.91,.85),skin_tone)
		face.shape("round",Vector3(0,.64,-.07),Vector3(.94,.51,.86),hair)
		for side in [-1,1]:
			face.shape("round",Vector3(side*.43,.37,0),Vector3(.15,.23,.17),skin_tone)
			face.shape("round",Vector3(side*.155,.43,.383),Vector3(.074,.10,.045),Color("#43323a"))
			face.shape("round",Vector3(side*.17,.53,.36),Vector3(.13,.035,.055),hair)
		face.shape("round",Vector3(0,.34,.408),Vector3(.14,.14,.13),skin_tone.lightened(.08))
		face.shape("round",Vector3(-.20,.64,.32),Vector3(.39,.19,.28),hair)
		if variant==1:face.shape("round",Vector3(0,.78,-.44),Vector3(.50,.47,.44),hair)
		if variant==3:
			for side in [-1,1]:face.shape("round",Vector3(.41*side,.36,-.24),Vector3(.27,.64,.34),hair)
		garments[key_face]=face.finish()
	for piece in rig.find_children("*","MeshInstance3D",true,false):
		if String(piece.name).to_lower().ends_with("_head"):piece.hide()
	Models.instance(face_socket,garments[key_face])
	if role=="customer" and outfit in [1,3]:return
	if role=="customer":
		var head:=BoneAttachment3D.new()
		var bones:Skeleton3D=rig.find_children("*","Skeleton3D",true,false)[0]
		bones.add_child(head)
		head.bone_name="head"
		var key:="cap%d"%outfit
		if not garments.has(key):
			var cap:=Models.new()
			if outfit==4:
				cap.shape("round",Vector3(-.12,.06,-.07),Vector3(1.18,.32,.96),Color("#ecc28c"))
				cap.shape("round",Vector3(-.2,.26,-.1),Vector3(.15,.13,.15),shade.darkened(.25))
			elif outfit==2:
				cap.shape("round",Vector3.ZERO,Vector3(1.36,.095,1.28),Color("#dca96e"))
				cap.shape("post",Vector3.UP*.13,Vector3(.88,.25,.83),shade)
			else:cap.shape("round",Vector3.ZERO,Vector3(1.02,.34,.97),shade)
			if outfit==0:cap.shape("round",Vector3(.02,-.085,.33),Vector3(.86,.09,.62),shade.darkened(.19))
			garments[key]=cap.finish()
		self.cap=Models.instance(head,garments[key],Vector3(0,.83,0))
		return
	var spine:=BoneAttachment3D.new()
	var skeleton:Skeleton3D=rig.find_children("*","Skeleton3D",true,false)[0]
	skeleton.add_child(spine)
	spine.bone_name="chest"
	if not garments.has(role):
		var bib:=Models.new()
		var fabric:=Color("#e4c698") if role=="seller" else shade.darkened(.22)
		bib.shape("box",Vector3(0,-.16,.22),Vector3(.51,.68 if role=="seller" else .45,.10),fabric)
		for side in [-1,1]:
			bib.shape("box",Vector3(side*.17,.09,.19),Vector3(.08,.27,.12),fabric)
		if role=="porter":
			bib.shape("box",Vector3(0,0,-.23),Vector3(.14,.72,.07),Color("#daa25f"),Vector3(0,0,-.61))
		if role=="farmer":
			bib.slab(Vector3(0,-.35,.17),.61,.17,.27,.055,Color("#b28a60"),Color("#826847"))
			for side in [-1,1]:bib.shape("round",Vector3(.32*side,.10,0),Vector3(.24,.25,.30),Color("#a8c6b7"))
		if role=="mill":
			for i in 2:bib.shape("box",Vector3(.22+i*.035,-.19,-.22),Vector3(.074,.36,.04),Color("#efa676"),Vector3(0,0,.19+i*.20))
		if role=="kettle":
			for i in 5:bib.shape("box",Vector3((i-2)*.10,.04,-.26),Vector3(.055,.37,.056),Color("#ded5ab"))
		bib.shape("box",Vector3(0,-.19,.28),Vector3(.23,.14,.025),fabric.lightened(.14))
		garments[role]=bib.finish()
	Models.instance(spine,garments[role])

func regular_uniform(post:bool)->void:
	var art:=Models.new()
	if post:
		art.shape("box",Vector3(.32,.68,.03),Vector3(.31,.28,.18),Color("#8e6043"),Vector3(0,0,-.13))
		art.shape("box",Vector3(.03,1.,.17),Vector3(.08,.60,.06),Color("#956a45"),Vector3(0,0,-.56))
	else:
		art.shape("round",Vector3.UP*1.77,Vector3(.61,.32,.54),Color("#fff0d6"))
	Models.instance(self,art.finish())
