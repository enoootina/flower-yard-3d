extends Node3D
## The existing KayKit armature drives a single, shared, vertex-coloured suit.
## Faces and hats stay on the head socket so a change of mood or VIP status
## never rebuilds an animation, a material or a whole character.
const Models=preload("res://scripts/procedural_meshes.gd")
const CIVILIAN:=preload("res://assets/models/characters/Rogue.glb")
const CLOTHES:={"farmer":"#207b78","gatherer":"#93ac47","porter":"#415e99","seller":"#db4547","jam":"#c84169","mill":"#739050","kettle":"#e6a336","perfume":"#9670bc"}
# The first five slots also accept 0.8 saves, including the postman and cook.
const CUSTOMER_COLORS:=["#3f85c6","#f2ac33","#eb6580","#46a381","#9265b9","#db6946","#4bb5c0","#c43860","#819d39","#5570af","#b86738","#db82bf"]
const SKINS:=["#ffc18d","#b86b40","#f8b280","#df935f","#914e39","#f1a37c"]
const HAIR:=["#542d23","#633520","#ab5025","#503033","#3c2927","#804331","#d18a3d","#64402f","#462c20","#9a5730","#62433b","#4d3430"]
const HEIGHT:=[1.04,.95,.99,1.08,.91,1.04,1.1,.94,1.,.97,1.06,.96]
const IVORY:=Color("#fff0cf")
const TOMATO:=Color("#e64339")
const GOLD:=Color("#ffbc35")
const INK:=Color("#432629")
const DENIM:=Color("#33446a")
const BOOTS:=Color("#76402a")
static var garments:Dictionary={}
static var shadow_mesh:PlaneMesh
static var binds:Skin
static var motions:AnimationLibrary
var has_package:=false
var head_socket:BoneAttachment3D
var shopping_hand:BoneAttachment3D
var face:MeshInstance3D
var cap:MeshInstance3D
var vip_hat:MeshInstance3D
var animator:AnimationPlayer
var suit:MeshInstance3D
var moving:=false
var acting:=false
var role:=""
var regular:=""
var variant:=0
var shade:=Color.WHITE
var mood:=""
var speed_hint:=0.
var phase:=0.
var cadence:=1.

# A curved profile, revolved around Y. Values are [height, x radius, z radius].
# Smooth normals keep the head, straw brim and hems legible from above.
class Tailor:
	extends "res://scripts/procedural_meshes.gd"
	var bone_ids:=PackedInt32Array()
	var weights:=PackedFloat32Array()

	func form(center:Vector3,profile:Array,tint:Color,segments:=16,stripes:=0)->void:
		var first:=verts.size()
		for row in profile.size():
			var p=profile[row]
			var low=profile[maxi(0,row-1)]
			var high=profile[mini(profile.size()-1,row+1)]
			var dy:float=high[0]-low[0]
			for i in segments:
				var a:=TAU*i/segments
				var x:=cos(a)
				var z:=sin(a)
				verts.append(center+Vector3(x*p[1],p[0],z*p[2]))
				var slope:float=(high[1]-low[1])*x*x+(high[2]-low[2])*z*z
				normals.append(Vector3(x*dy,-slope,z*dy).normalized())
				var cloth:=Color("#ffefd3") if stripes and i%stripes in [0,1] else tint
				colors.append(cloth.lerp(cloth.darkened(.13),1.-float(row)/(profile.size()-1)))
				if row:
					var v:=first+(row-1)*segments+i
					var w:=first+(row-1)*segments+(i+1)%segments
					indices.append_array(PackedInt32Array([v,w,v+segments,w,w+segments,v+segments]))
	func puff(at:Vector3,size:Vector3,col:Color,tilt:=0.)->void:
		shape("round",at,size,col,Vector3(0,0,tilt))
	func bow(at:Vector3,s:float,col:Color)->void:
		for side in [-1,1]:
			puff(at+Vector3(.158*side,.025,0)*s,Vector3(.32,.23,.17)*s,col,.36*side)
			puff(at+Vector3(.10*side,-.125,0)*s,Vector3(.125,.31,.095)*s,col.darkened(.12),.45*side)
		puff(at,Vector3(.162,.16,.19)*s,col.lightened(.14))
	func bind_to(sk:Skeleton3D,bone:String)->void:
		var id:=sk.find_bone(bone)
		assert(id>=0)
		var start:=bone_ids.size()
		bone_ids.resize(verts.size()*4)
		weights.resize(verts.size()*4)
		for j in range(start,bone_ids.size(),4):
			bone_ids[j]=id
			weights[j]=1.
			for tail in [1,2,3]:
				bone_ids[j+tail]=0
				weights[j+tail]=0.
	func posed()->Mesh:
		var raw:=finish()
		var arrays:=raw.surface_get_arrays(0)
		arrays[Mesh.ARRAY_BONES]=bone_ids
		arrays[Mesh.ARRAY_WEIGHTS]=weights
		var m:=ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
		m.surface_set_material(0,raw.surface_get_material(0))
		return m

func socket(sk:Skeleton3D,bone:String)->BoneAttachment3D:
	var node:=BoneAttachment3D.new()
	node.bone_name=bone
	sk.add_child(node)
	return node

func dress(job:String,outfit:=-1)->void:
	role=job
	if OS.has_feature("mobile"):
		if not shadow_mesh:
			shadow_mesh=PlaneMesh.new()
			shadow_mesh.size=Vector2(.86,.61)
			var ink:=ShaderMaterial.new()
			ink.shader=preload("res://shaders/contact_shadow.gdshader")
			shadow_mesh.material=ink
		var shadow:=Models.instance(self,shadow_mesh,Vector3(0,.10,0))
		shadow.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var rig:Node3D=CIVILIAN.instantiate()
	for piece in rig.find_children("*","MeshInstance3D",true,false):piece.free()
	add_child(rig)
	rig.scale=Vector3.ONE*.80
	if role=="customer":
		variant=posmod(outfit,CUSTOMER_COLORS.size())
		shade=Color(CUSTOMER_COLORS[variant])
		var height:float=HEIGHT[variant]
		rig.scale*=Vector3(2.-height,height,2.-height)
		cadence=1.+.055*(variant%5-2)
	else:
		variant={"farmer":0,"gatherer":2,"porter":1,"seller":3,"mill":6,"kettle":4,"perfume":7,"jam":5}.get(role,0)
		shade=Color(CLOTHES.get(role,"#307c76"))
		if role=="porter":rig.scale*=Vector3(1.11,1.04,1.1)
		if role=="gatherer":rig.scale*=Vector3(1.,.96,1.)
	phase=variant*.17
	var sk:Skeleton3D=rig.find_children("*","Skeleton3D",true,false)[0]
	if not binds:binds=sk.create_skin_from_rest_transforms()
	var key:="suit_%s_%d"%[role,variant]
	if not garments.has(key):garments[key]=build_suit(sk)
	suit=MeshInstance3D.new()
	suit.name="WorkClothes"
	suit.skin=binds
	suit.skeleton=NodePath("..")
	suit.mesh=garments[key]
	sk.add_child(suit)
	if role=="customer":shopping_hand=socket(sk,"hand.r")
	head_socket=socket(sk,"head")
	expression("smile")
	var hat_key:="hat_%s_%d"%[role,variant]
	if not garments.has(hat_key):garments[hat_key]=headwear()
	cap=Models.instance(head_socket,garments[hat_key])
	# Lift the chin towards the elevated camera; tilt the brim a little
	# further so the farmer's eyes stay visible when facing the player.
	tilt_headpiece(face,.149)
	tilt_headpiece(cap,.149+(.127 if role=="farmer" else 0.))
	animator=rig.find_children("*","AnimationPlayer",true,false)[0]
	for clip in [&"Idle",&"Running_A",&"Interact",&"Cheer"]:
		var animation:=animator.get_animation(clip)
		animation.loop_mode=Animation.LOOP_LINEAR if clip in [&"Idle",&"Running_A"] else Animation.LOOP_NONE
	if role=="customer":
		if not motions:
			motions=AnimationLibrary.new()
			motions.add_animation(&"Walk",walk_clip(false,false))
			motions.add_animation(&"Carry",walk_clip(true,false))
			motions.add_animation(&"Hold",walk_clip(true,true))
		animator.add_animation_library(&"market",motions)
	animator.animation_finished.connect(_finished)
	animator.play(&"Idle")
	animator.seek(fmod(phase,1.),true)

func tilt_headpiece(node:Node3D,angle:float)->void:
	var pivot:=Vector3.UP*.43
	node.rotation.x=-angle
	node.position=pivot-node.basis*pivot

# Reuse one baked walk cycle for the whole queue. Smaller arm swings and
# a steadier torso distinguish a stroll with a package from a running worker.
func walk_clip(carrying:bool,standing:bool)->Animation:
	var idle:=animator.get_animation(&"Idle")
	var reach:=animator.get_animation(&"Interact")
	var clip:=animator.get_animation(&"Idle" if standing else &"Running_A").duplicate(true) as Animation
	for track in clip.get_track_count():
		var path:=clip.track_get_path(track)
		if path.get_subname_count()!=1:continue
		var bone:=String(path.get_subname(0))
		var hold:=carrying and bone in ["upperarm.r","lowerarm.r","hand.r"]
		var kind:=clip.track_get_type(track)
		var ref:=reach if hold else idle
		var source:=ref.find_track(path,kind)
		if source<0:continue
		if kind==Animation.TYPE_POSITION_3D and bone=="hips" and not standing:
			var rest:=ref.position_track_interpolate(source,0.)
			for k in clip.track_get_key_count(track):
				var point:Vector3=clip.track_get_key_value(track,k)
				clip.track_set_key_value(track,k,rest.lerp(point,.46))
		elif kind==Animation.TYPE_ROTATION_3D:
			var relaxed:=ref.rotation_track_interpolate(source,.307 if hold else .0)
			var blend:=.36
			if hold:blend=.912
			elif bone in ["spine","chest","hips","head"]:blend=.61
			elif bone.contains("leg") or bone.begins_with("foot"):blend=.18
			elif standing:continue
			for k in clip.track_get_key_count(track):
				var q:Quaternion=clip.track_get_key_value(track,k)
				clip.track_set_key_value(track,k,q.slerp(relaxed,blend).normalized())
	clip.loop_mode=Animation.LOOP_LINEAR
	return clip

func build_suit(sk:Skeleton3D)->Mesh:
	var a:=Tailor.new()
	var tone:=Color(SKINS[variant%SKINS.size()])
	var skirt:=role in ["seller","gatherer","jam","perfume","mill"] or role=="customer" and variant in [2,3,7,11]
	var shirt:=shade if role=="customer" else (Color("#ef9136") if role=="gatherer" else IVORY)
	var pants:=shade if role in ["farmer","porter"] or skirt else DENIM
	for side in [-1,1]:
		var suffix:=".l" if side==1 else ".r"
		var x:float=.171*side
		a.puff(Vector3(x,.414,.002),Vector3(.32,.44,.329),pants)
		a.bind_to(sk,"upperleg"+suffix)
		a.puff(Vector3(x,.247,-.007),Vector3(.30,.295,.316),pants)
		a.shape("post",Vector3(x,.209,-.007),Vector3(.319,.088,.324),pants.lightened(.2))
		a.bind_to(sk,"lowerleg"+suffix)
		a.puff(Vector3(x,.107,.041),Vector3(.319,.237,.436),BOOTS)
		a.puff(Vector3(x,.051,.041),Vector3(.32,.106,.445),BOOTS.darkened(.29))
		a.bind_to(sk,"foot"+suffix)
		a.puff(Vector3(.346*side,1.107,-.003),Vector3(.41,.341,.358),shirt)
		a.puff(Vector3(.456*side,1.107,-.009),Vector3(.19,.317,.32),shirt.lightened(.15))
		a.bind_to(sk,"upperarm"+suffix)
		a.puff(Vector3(.578*side,1.107,0),Vector3(.43,.222,.236),tone)
		a.bind_to(sk,"lowerarm"+suffix)
		a.puff(Vector3(.80*side,1.103,.0),Vector3(.28,.224,.244),tone)
		a.puff(Vector3(.788*side,1.026,.082),Vector3(.14,.125,.135),tone)
		a.bind_to(sk,"hand"+suffix)
	a.puff(Vector3(0,.57,0),Vector3(.68,.426,.51),pants)
	if skirt:
		a.form(Vector3.ZERO,[[.335,0.,0.],[.34,.455,.36],[.39,.482,.38],[.73,.34,.27],[.81,.285,.246]],shade,32,4 if role=="seller" else 0)
		a.puff(Vector3(0,.736,-.289),Vector3(.48,.16,.094),shade.lightened(.2))
		if role=="seller":a.bow(Vector3(0,.72,-.285),.92,TOMATO)
	a.bind_to(sk,"hips")
	a.form(Vector3.ZERO,[[.5,.247,.184],[.62,.35,.281],[.90,.344,.268],[1.08,.319,.238],[1.205,.234,.18],[1.24,0.,0.]],shirt)
	if role!="customer":
		var bib:=IVORY if role=="gatherer" else shade
		if role=="gatherer":
			a.puff(Vector3(0,.611,.281),Vector3(.676,.46,.188),bib)
		a.form(Vector3.ZERO,[[.524,.275,.208],[.62,.363,.287],[.75,.36,.289],[.803,.35,.276]],shade)
		a.slab(Vector3(0,.995,.246),.497,.109,.274,.035,shade,shade)
		a.puff(Vector3(0,.81,.288),Vector3(.28,.174,.071),shade.lightened(.14))
		for s in [-1,1]:
			a.shape("box",Vector3(s*.207,1.071,.184),Vector3(.11,.321,.083),shade,Vector3(-.4,0,-.112*s))
			a.puff(Vector3(s*.203,.986,.282),Vector3(.093,.093,.052),GOLD)
			a.shape("box",Vector3(.2*s,1.04,-.184),Vector3(.093,.34,.08),BOOTS if role=="farmer" else shade,Vector3(.39,0,0))
		if role=="farmer":
			a.puff(Vector3(0,1.204,0),Vector3(.625,.218,.526),TOMATO)
			a.puff(Vector3(-.069,1.081,.25),Vector3(.12,.251,.078),TOMATO,-.44)
			a.puff(Vector3(.08,1.073,.254),Vector3(.125,.243,.077),TOMATO,.49)
			a.puff(Vector3(0,1.165,.262),Vector3(.169,.146,.094),TOMATO.lightened(.13))
		if role=="seller":
			for s in [-1,0,1]:a.shape("box",Vector3(.176*s,.857,.305),Vector3(.081,.24,.016),IVORY)
	else:
		var trim:=IVORY if variant%2==0 else shade.darkened(.25)
		a.puff(Vector3(0,1.182,0),Vector3(.596,.186,.48),trim)
		if variant%3==0:
			for side in [-1,1]:a.shape("box",Vector3(side*.19,.961,.206),Vector3(.071,.451,.052),DENIM,Vector3(-.29,0,0))
		else:
			for row in 3:a.puff(Vector3(0,.78+.127*row,.267-row*.009),Vector3(.066,.066,.049),GOLD)
	a.bind_to(sk,"chest")
	return a.posed()

func expression(value:String)->void:
	if mood==value:return
	mood=value
	var key:="face_%d_%s"%[variant,value]
	if not garments.has(key):garments[key]=build_face()
	if not face:face=Models.instance(head_socket,garments[key])
	else:face.mesh=garments[key]

func build_face()->Mesh:
	var a:=Tailor.new()
	var skin:=Color(SKINS[variant%SKINS.size()])
	var hair:=Color(HAIR[variant])
	a.form(Vector3.ZERO,[[-.032,0.,0.],[.014,.226,.229],[.13,.418,.383],[.286,.505,.459],[.47,.509,.461],[.608,.467,.429],[.76,.359,.351],[.87,0.,0.]],skin,20)
	a.puff(Vector3(0,.557,-.136),Vector3(1.065,.826,.83),hair)
	a.puff(Vector3(0,.717,-.03),Vector3(1.03,.473,.958),hair)
	for s in [-1,1]:
		a.puff(Vector3(s*.496,.322,0),Vector3(.182,.234,.164),skin)
		a.puff(Vector3(.422*s,.517,.181),Vector3(.178,.318,.24),hair,-.19*s)
		a.puff(Vector3(.297*s,.31,.372),Vector3(.138,.072,.054),skin.lerp(TOMATO,.46))
		if mood=="joy":
			for j in [-1,1]:a.puff(Vector3(s*.181+.031*j,.455,.442),Vector3(.092,.043,.039),INK,-j*.52)
		else:
			a.puff(Vector3(s*.181,.442,.439),Vector3(.096,.147,.059),INK)
			a.puff(Vector3(s*.181-.016,.482,.466),Vector3(.032,.036,.016),IVORY)
		a.puff(Vector3(s*.183,.561,.414),Vector3(.146,.042,.049),hair,(-.47 if mood=="sad" else -.12)*s)
	a.puff(Vector3(0,.34,.458),Vector3(.09,.086,.07),skin.lightened(.07))
	a.puff(Vector3(-.195,.67,.366),Vector3(.451,.219,.225),hair.lightened(.05),.37)
	a.puff(Vector3(.187,.667,.354),Vector3(.445,.198,.22),hair,-.43)
	var happy:=mood=="joy"
	for i in range(-2,3):
		var x:=i*(.049 if happy else .044)
		var y:=.227+i*i*(.012 if happy else .008) if mood!="sad" else .247-i*i*.009
		a.puff(Vector3(x,y,.446-.002*i*i),Vector3(.069,.051 if happy else .033,.036),INK,(.31 if mood!="sad" else -.31)*i)
	return a.finish()

func daisy(a:Tailor,center:Vector3,s:float)->void:
	var up:=Vector3(-.26,.79,-.56)
	var right:=Vector3(.906,0,-.423)
	for i in 8:
		var t:=TAU*i/8.
		var at:=center+(up*sin(t)+right*cos(t))*.15*s
		a.puff(at,Vector3(.178,.174,.159)*s,Color("#fffdf0"))
	a.puff(center+Vector3(.03,.055,.058)*s,Vector3(.194,.183,.194)*s,GOLD)

func headwear()->Mesh:
	var a:=Tailor.new()
	var hair:=Color(HAIR[variant])
	var style:=role
	if role=="customer":
		style=["bill","bun","cloche","braids","beret","curls","bill","bow","bob","beret","curls","braids"][variant]
	match style:
		"farmer":
			a.form(Vector3.ZERO,[[.711,0.,0.],[.665,.782,.706],[.692,.8,.733],[.76,.75,.66],[.801,.565,.519],[.99,.512,.472],[1.10,.435,.387],[1.183,.273,.243],[1.213,0.,0.]],Color("#ffcc60"),28)
			a.form(Vector3.ZERO,[[.791,.575,.523],[.806,.579,.531],[.934,.55,.507],[.957,.52,.49]],TOMATO,28)
			for i in 3:
				var y:=.99+.066*i
				var w:float=[.521,.482,.389][i]
				a.puff(Vector3.UP*y,Vector3(w*2.,.042,w*1.83),Color("#f5b746"))
			daisy(a,Vector3(.334,.972,.391),1.04)
		"gatherer":
			a.puff(Vector3(0,.601,-.201),Vector3(1.141,.886,1.),Color("#a8c340"))
			a.puff(Vector3(0,.797,-.029),Vector3(1.108,.479,.827),Color("#b7cf49"))
			a.puff(Vector3(0,.381,-.558),Vector3(.58,.529,.466),hair)
			a.bow(Vector3(.203,.587,-.612),.84,shade)
		"seller","bow":
			a.puff(Vector3(0,.857,-.338),Vector3(.702,.669,.601),hair)
			a.puff(Vector3(0,.773,.002),Vector3(1.042,.287,.924),shade)
			a.bow(Vector3(.104,.955,.212),1.16,shade)
			for side in [-1,1]:a.puff(Vector3(.522*side,.261,.079),Vector3(.093,.104,.085),IVORY)
		"porter","bill":
			a.puff(Vector3(0,.701,.343),Vector3(.952,.114,.674),shade.darkened(.23))
			a.puff(Vector3(0,.832,.028),Vector3(1.177,.517,1.128),shade)
			a.puff(Vector3(0,1.074,.039),Vector3(.128,.083,.125),shade.lightened(.23))
			a.puff(Vector3(0,.858,.567),Vector3(.123,.127,.053),GOLD)
		"mill","cloche":
			a.puff(Vector3(0,.763,0),Vector3(1.273,.175,1.183),shade)
			a.puff(Vector3(0,.84,0),Vector3(1.084,.536,.986),shade)
			a.shape("post",Vector3(0,.838,0),Vector3(1.09,.096,1.002),IVORY)
			daisy(a,Vector3(-.34,.885,.378),.63)
		"jam","kettle":
			chef_cap(a)
		"bun","perfume":
			a.puff(Vector3(0,.918,-.236),Vector3(.522,.55,.516),hair)
			a.bow(Vector3(.041,.734,-.435),.84,shade)
			if role=="perfume":daisy(a,Vector3(.308,.789,.294),.76)
		"braids":
			for side in [-1,1]:
				for i in 3:a.puff(Vector3(side*(.395+.036*i),.515-.175*i,-.168),Vector3(.281,.357,.36),hair)
				a.bow(Vector3(side*.475,.12,-.06),.46,shade)
		"curls":
			for j in 9:
				var angle:=j*TAU/9.
				a.puff(Vector3(.376*cos(angle),.769+.046*sin(j*2.7),.346*sin(angle)),Vector3(.361,.415,.356),hair.lightened(.043*(j%3)))
			a.puff(Vector3(0,.852,0),Vector3(.728,.48,.716),hair)
		"bob":
			a.puff(Vector3(0,.402,-.29),Vector3(1.079,.825,.729),hair)
			a.bow(Vector3(-.372,.717,.292),.65,IVORY)
		_:
			a.puff(Vector3(-.101,.851,-.035),Vector3(1.245,.424,1.098),shade,.15)
			a.puff(Vector3(-.134,1.061,-.023),Vector3(.14,.125,.129),GOLD)
	return a.finish()

func chef_cap(a:Tailor)->void:
	a.shape("post",Vector3(0,.852,0),Vector3(.958,.363,.917),IVORY)
	for i in 5:
		var t:=TAU*i/5.
		a.puff(Vector3(.331*cos(t),1.083,.293*sin(t)),Vector3(.517,.47,.558),Color("#fff6e2"))
	a.puff(Vector3.UP*1.178,Vector3(.68,.417,.661),IVORY)

func vip_attire(enabled:bool)->void:
	if not head_socket:return
	if cap:cap.visible=not enabled or regular=="cook"
	if enabled and not vip_hat:
		if not garments.has("crown"):
			var a:=Tailor.new()
			a.puff(Vector3.UP*.807,Vector3(1.063,.504,.985),Color("#7239a9"))
			a.shape("post",Vector3.UP*.818,Vector3(1.054,.185,.984),GOLD)
			for i in 7:
				var t:=TAU*i/7.
				var p:=Vector3(.425*sin(t),1.02,.413*cos(t))
				a.puff(p,Vector3(.164,.406,.147),GOLD)
				a.puff(p+Vector3.UP*.192,Vector3(.126,.126,.126),IVORY)
				a.puff(Vector3(.512*sin(t),.85,.478*cos(t)),Vector3(.129,.134,.122),Color("#c31e6e"))
			a.puff(Vector3.UP*1.062,Vector3(.288,.226,.261),Color("#a389ee"))
			garments["crown"]=a.finish()
		vip_hat=Models.instance(head_socket,garments["crown"])
	if vip_hat:
		vip_hat.visible=enabled
		tilt_headpiece(vip_hat,.149)
		if regular=="cook":vip_hat.position+=vip_hat.basis.y*.36

func regular_uniform(post:bool)->void:
	var kind:="post" if post else "cook"
	if regular==kind:return
	regular=kind
	if not garments.has(kind):
		var a:=Tailor.new()
		if post:
			a.shape("box",Vector3(.375,-.302,.115),Vector3(.307,.342,.203),BOOTS,Vector3(0,0,-.13))
			a.shape("box",Vector3(.04,-.023,.266),Vector3(.102,.764,.068),BOOTS,Vector3(0,0,-.71))
			a.puff(Vector3(.375,-.318,.223),Vector3(.096,.096,.053),GOLD)
		else:chef_cap(a)
		garments[kind]=a.finish()
	if post:Models.instance(socket(head_socket.get_parent(),"chest"),garments[kind])
	else:
		cap.mesh=garments[kind]
		cap.visible=true
		if vip_hat:vip_attire(vip_hat.visible)

func locomotion(speed:float)->void:
	speed_hint=speed
	moving=speed>.035
	if acting:return
	var clip:=&"Running_A" if moving else &"Idle"
	if role=="customer":
		if has_package:clip=&"market/Carry" if moving else &"market/Hold"
		elif moving:clip=&"market/Walk"
	if animator.current_animation!=clip:animator.play(clip,.17)
	animator.speed_scale=clampf(speed*cadence,.60,1.36) if moving else cadence

func handoff()->void:
	# Restart the reach after choosing. The wrist peaks as the sale arrives.
	if animator.current_animation==&"Interact":animator.seek(0.,true)
	else:action(&"Interact")
	animator.speed_scale=.83

func action(clip:StringName)->void:
	if acting and (animator.current_animation==clip or animator.current_animation==&"Cheer"):return
	acting=true
	if clip==&"Cheer":expression("joy")
	animator.speed_scale=1.27 if clip==&"Interact" else 1.
	animator.play(clip,.13)

func _finished(clip:StringName)->void:
	acting=false
	if clip==&"Cheer":expression("smile")
	locomotion(speed_hint)

static func basket_model(crate:=false)->Mesh:
	var key:="crate" if crate else "wicker"
	if garments.has(key):return garments[key]
	var a:=Tailor.new()
	var oak:=Color("#985324")
	var amber:=Color("#e99d49")
	a.slab(Vector3.UP*.099,1.015,.643,.118,.098,oak,oak.darkened(.21))
	if crate:
		for s in [-1,1]:
			for i in 3:
				var col:=amber.darkened(.13 if i==1 else .05)
				a.shape("box",Vector3(0,.122+i*.159,s*.301),Vector3(1.07,.145,.063),col)
				a.shape("box",Vector3(s*.493,.122+i*.159,0),Vector3(.069,.145,.591),col)
			for d in [-1,1]:
				a.shape("box",Vector3(s*.462,.287,d*.322),Vector3(.136,.533,.072),oak)
				for y in [.152,.427]:a.puff(Vector3(s*.46,y,d*.366),Vector3(.073,.073,.03),GOLD)
	else:
		for row in 6:
			var y:=.092+row*.079
			var w:=.927+.034*row
			var d:=.555+.029*row
			var rim:=row==5
			for s in [-1,1]:
				for face_id in 2:
					var spans:=7 if face_id==0 else 5
					var span:float=(w if face_id==0 else d)/spans
					for i in spans:
						var x:float=(i-(spans-1)*.5)*span
						var over:=((i+row)%2==0)
						var z:float=((d if face_id==0 else w)*.5+(.012 if over else -.004))*s
						var col:=Color("#ffc86a") if rim else amber.darkened(.04 if over else .198)
						var p:=Vector3(x,y,z) if face_id==0 else Vector3(z,y,x)
						var size:=Vector3(span+.013,.105 if rim else .086,.108 if rim else .075)
						a.slab(p+Vector3.UP*.03,size.x if face_id==0 else size.z,size.z if face_id==0 else size.x,size.y,.021,col,col.darkened(.065))
		for s in [-1,1]:
			a.shape("box",Vector3(s*.254,.473,.353),Vector3(.114,.681,.083),oak,Vector3(.185,0,0))
			a.shape("box",Vector3(s*.312,.271,-.354),Vector3(.095,.41,.057),oak,Vector3(-.171,0,0))
			a.puff(Vector3(s*.314,.404,-.417),Vector3(.075,.075,.04),GOLD)
		a.bow(Vector3(0,.332,-.378),.627,TOMATO)
	garments[key]=a.finish()
	return garments[key]
