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
const WARDROBE:=["Садовник","Сакура","Пасечник","Морской бриз"]
const FABRIC:=["#207b78","#b93967","#ed8b26","#20568f"]
const SCARF:=["#e64339","#ffd96f","#332939","#ed4352"]
var custom:=[-1,-1,-1,-1,-1]
var outfit_index:=0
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
var blinking:=false
var distant:=false
var full_suit:Mesh
const IRIS:=[Color("#34625f"),Color("#794b2e"),Color("#346784"),Color("#744030"),Color("#4c713c")]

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
		var build:float=[1.06,.94,1.02,1.08,.94,1.05,.95,1.06,.97,1.08,.92,1.03][variant]
		rig.scale*=Vector3((2.-height)*build,height,(2.-height)*build)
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
	if role in ["customer","farmer"]:
		if not motions:
			motions=AnimationLibrary.new()
			motions.add_animation(&"Walk",walk_clip(false,false))
			motions.add_animation(&"Carry",walk_clip(true,false))
			motions.add_animation(&"Hold",walk_clip(true,true))
		animator.add_animation_library(&"market",motions)
	animator.animation_finished.connect(_finished)
	animator.play(&"Idle")
	animator.seek(fmod(phase,1.),true)

# Keep only the most recent uniform for each role and staff slot. Rank
# changes preserve the rig, attachments, harvest IK and animation clocks.
var supervisor:=false
var uniform_id:=""
var stars:=0
func staff_style(index:int,grade:int,manager:bool)->void:
	if not is_instance_valid(suit) or role not in ["gatherer","seller","porter"]:return
	var key:="uniform_%s_%d_%d_%d"%[role,index,grade,int(manager)]
	if key==uniform_id:return
	uniform_id=key
	variant=posmod(5*index+2,12)
	stars=grade
	supervisor=manager
	var colors:Dictionary={"gatherer":["80b948","45976a","579f87","b3c247"],"seller":["f05e71","d44f8c","e36344","a85792"],"porter":["477abe","478caa","5862a6","548ec9"]}
	shade=Color(colors[role][(index+floori(index/4.))%4])
	if supervisor:shade=shade.darkened(.17)
	var slot:="worker_%s_%d"%[role,index]
	if not garments.has(slot) or garments[slot].get_meta("style")!=key:
		garments[slot]=build_suit(suit.get_parent() as Skeleton3D)
		garments[slot].set_meta("style",key)
	suit.mesh=garments[slot]
	var hat:="hat_%s_%d_%d"%[role,index,int(manager)]
	if not garments.has(hat):garments[hat]=headwear()
	cap.mesh=garments[hat]
	show_face()

func change_outfit(index:int)->void:
	if role!="farmer" or not is_instance_valid(suit):return
	var next:=index if index>=0 and index<WARDROBE.size() else 0
	if next==outfit_index:return
	outfit_index=next
	shade=Color(FABRIC[next])
	var suit_key:="suit_farmer_0" if next==0 else "farmer_body%d"%next
	var hat_key:="hat_farmer_0" if next==0 else "farmer_hat%d"%next
	if not garments.has(suit_key):garments[suit_key]=build_suit(head_socket.get_parent() as Skeleton3D)
	if not garments.has(hat_key):garments[hat_key]=headwear()
	suit.mesh=garments[suit_key]
	cap.mesh=garments[hat_key]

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

func separate(items:Array)->void:
	if role!="farmer" or not is_instance_valid(suit):return
	custom=items.duplicate()
	shade=Color(FABRIC[outfit_index]) if custom[2]<0 else Color(["#843967","#16688a","#c24454","#738634"][custom[2]])
	# Only the player uses this combination. Do not retain hundreds of
	# unique clothes meshes in the shared NPC cache.
	suit.mesh=build_suit(head_socket.get_parent() as Skeleton3D)
	cap.mesh=headwear()

func build_suit(sk:Skeleton3D)->Mesh:
	var a:=Tailor.new()
	var tone:=Color(SKINS[variant%SKINS.size()])
	var skirt:=role in ["seller","gatherer","jam","perfume","mill"] or role=="customer" and variant in [2,3,7,11]
	var shirt:=shade if role=="customer" else (Color("#ef9136") if role=="gatherer" else IVORY)
	if role=="farmer":
		shirt=Color(["#fff0cf","#ffdae0","#ffe7a4","#b5f2f4"][outfit_index])
	if custom[1]>=0:shirt=Color(["#ffeab6","#a4d5ed","#db7d46","#99deb6"][custom[1]])
	var boot:=BOOTS if custom[3]<0 else Color(["#bb7431","#a581cc","#ef5641","#473e46"][custom[3]])
	var pants:=shade if role in ["farmer","porter"] or skirt else DENIM
	for side in [-1,1]:
		var suffix:=".l" if side==1 else ".r"
		var x:float=.171*side
		a.puff(Vector3(x,.414,.002),Vector3(.32,.44,.329),pants)
		a.bind_to(sk,"upperleg"+suffix)
		a.puff(Vector3(x,.247,-.007),Vector3(.30,.295,.316),pants)
		a.shape("post",Vector3(x,.209,-.007),Vector3(.319,.088,.324),pants.lightened(.2))
		a.bind_to(sk,"lowerleg"+suffix)
		a.puff(Vector3(x,.107,.041),Vector3(.319,.237,.436),boot)
		a.puff(Vector3(x,.051,.041),Vector3(.32,.106,.445),boot.darkened(.29))
		if role=="farmer":
			a.puff(Vector3(x,.174,.141),Vector3(.256,.071,.089),boot.lightened(.23))
			for j in 2:
				a.shape("box",Vector3(x,.193+j*.023,.174-j*.037),Vector3(.136,.028,.023),IVORY,Vector3(0,side*(j-.5)*.49,0))
		a.bind_to(sk,"foot"+suffix)
		a.puff(Vector3(.346*side,1.107,-.003),Vector3(.41,.341,.358),shirt)
		a.puff(Vector3(.456*side,1.107,-.009),Vector3(.19,.317,.32),shirt.lightened(.15))
		a.bind_to(sk,"upperarm"+suffix)
		a.puff(Vector3(.578*side,1.107,0),Vector3(.43,.222,.236),tone)
		a.bind_to(sk,"lowerarm"+suffix)
		# Thumb and individual knuckles share the hand joint, so the fingers
		# remain with the IK grip during a turn, a harvest or a hand-off.
		a.puff(Vector3(.786*side,1.105,0),Vector3(.231,.184,.205),tone)
		for j in 4:
			var size:float=[.118,.133,.122,.103][j]
			var finger:=Vector3((.854+size*.24)*side,1.093,.079-.053*j)
			a.puff(finger,Vector3(size,.134,.069),tone.lightened(.025*(j%2)),side*(-.356+.061*j))
		a.puff(Vector3(.803*side,1.035,.088),Vector3(.151,.114,.098),tone.lightened(.038),side*.311)
		if role=="farmer":
			a.puff(Vector3(.724*side,1.116,0),Vector3(.053,.21,.217),BOOTS)
			a.puff(Vector3(.727*side,1.197,.052),Vector3(.054,.045,.086),GOLD)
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
		if role!="farmer" or outfit_index<2:
			a.puff(Vector3(0,.81,.288),Vector3(.28,.174,.071),shade.lightened(.14))
		for s in [-1,1]:
			a.shape("box",Vector3(s*.207,1.071,.184),Vector3(.11,.321,.083),shade,Vector3(-.4,0,-.112*s))
			a.puff(Vector3(s*.203,.986,.282),Vector3(.093,.093,.052),GOLD)
			a.shape("box",Vector3(.2*s,1.04,-.184),Vector3(.093,.34,.08),BOOTS if role=="farmer" else shade,Vector3(.39,0,0))
		if role=="farmer":
			var scarf:=Color(SCARF[outfit_index]) if custom[4]<0 else Color(["#fcb442","#f6edce","#b82946","#767dde"][custom[4]])
			# Buttoned braces, crossed at the back above the stitched waistband.
			for pin in [-1,1]:
				a.puff(Vector3(.188*pin,.914,-.25),Vector3(.115,.125,.062),BOOTS,.22*pin)
				a.puff(Vector3(.188*pin,.913,-.279),Vector3(.056,.05,.033),GOLD)
				a.shape("box",Vector3(.14*pin,.826,-.278),Vector3(.17,.032,.029),shade.lightened(.36))
				a.puff(Vector3(.24*pin,.813,.235),Vector3(.107,.067,.095),GOLD)
			a.puff(Vector3(.03,1.152,-.201),Vector3(.437,.184,.163),scarf)
			a.puff(Vector3(.12,1.07,-.256),Vector3(.139,.246,.093),scarf,.42)
			a.puff(Vector3(0,1.204,0),Vector3(.625,.218,.526),scarf)
			a.puff(Vector3(-.069,1.081,.25),Vector3(.12,.251,.078),scarf,-.44)
			a.puff(Vector3(.08,1.073,.254),Vector3(.125,.243,.077),scarf,.49)
			a.puff(Vector3(0,1.165,.262),Vector3(.169,.146,.094),scarf.lightened(.13))
			if outfit_index==1:
				a.form(Vector3.ZERO,[[.558,.368,.289],[.697,.384,.302],[.729,.374,.296]],GOLD)
				a.bow(Vector3(-.246,.79,.252),.54,Color("#ff8499"))
			elif outfit_index in [2,3]:
				a.slab(Vector3(0,.987,.271),.49,.105,.264,.021,shade,shade)
				for i in 3:
					var y:=.767+i*.084
					a.shape("box",Vector3(0,y,.328),Vector3(.46,.042,.016),INK if outfit_index==2 else IVORY)
		if role=="seller":
			for s in [-1,0,1]:a.shape("box",Vector3(.176*s,.857,.305),Vector3(.081,.24,.016),IVORY)
	else:
		var trim:=IVORY if variant%2==0 else shade.darkened(.25)
		a.puff(Vector3(0,1.182,0),Vector3(.596,.186,.48),trim)
		if variant%3==0:
			for side in [-1,1]:a.shape("box",Vector3(side*.19,.961,.206),Vector3(.071,.451,.052),DENIM,Vector3(-.29,0,0))
		else:
			for row in 3:a.puff(Vector3(0,.78+.127*row,.267-row*.009),Vector3(.066,.066,.049),GOLD)
	for i in stars:
		a.puff(Vector3(-.126+i*.084,.94,.325),Vector3(.059,.057,.032),GOLD)
	if supervisor:
		a.puff(Vector3(0,1.156,0),Vector3(.659,.179,.515),Color("#ed632e"))
		a.bow(Vector3(-.075,1.111,-.263),.75,Color("#ffc740"))
		a.puff(Vector3(.151,1.072,.285),Vector3(.131,.137,.063),GOLD)
	a.bind_to(sk,"chest")
	return a.posed()

# When the entire character occupies only a few pixels, keep the same
# silhouette, armature and lane motion but save the detailed skinned mesh.
func distance_detail(reduced:bool)->void:
	if role!="customer" or distant==reduced or not suit:return
	distant=reduced
	if reduced:
		full_suit=suit.mesh
		var key:="far_garment_%d"%variant
		if not garments.has(key):
			var sk:Skeleton3D=head_socket.get_parent()
			var a:=Tailor.new()
			for side in [-1,1]:
				var suffix:=".l" if side==1 else ".r"
				var x:float=.171*side
				a.shape("petal",Vector3(x,.413,0),Vector3(.36,.489,.38),DENIM)
				a.bind_to(sk,"upperleg"+suffix)
				a.shape("petal",Vector3(x,.216,.013),Vector3(.34,.339,.379),DENIM)
				a.bind_to(sk,"lowerleg"+suffix)
				a.shape("petal",Vector3(x,.092,.057),Vector3(.361,.235,.465),BOOTS)
				a.bind_to(sk,"foot"+suffix)
				a.shape("petal",Vector3(.376*side,1.092,0),Vector3(.49,.383,.364),shade)
				a.bind_to(sk,"upperarm"+suffix)
				a.shape("petal",Vector3(.667*side,1.108,.008),Vector3(.559,.245,.238),Color(SKINS[variant%SKINS.size()]))
				a.bind_to(sk,"lowerarm"+suffix)
			a.form(Vector3.ZERO,[[.35,.388,.303],[.62,.354,.269],[.979,.368,.289],[1.23,.235,.203]],shade,8)
			a.bind_to(sk,"chest")
			garments[key]=a.posed()
		suit.mesh=garments[key]
	else:
		suit.mesh=full_suit
		full_suit=null
	suit.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if reduced else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	face.cast_shadow=suit.cast_shadow
	cap.cast_shadow=suit.cast_shadow
	blink(false)
	show_face()

func blink(enabled:bool)->void:
	if blinking==enabled:return
	blinking=enabled
	show_face()

func expression(value:String)->void:
	if mood==value:return
	mood=value
	show_face()

func show_face()->void:
	var key:="face_%d_%s"%[variant,"far" if distant else ("blink" if blinking else mood)]
	if not garments.has(key):garments[key]=build_face()
	if not face:face=Models.instance(head_socket,garments[key])
	else:face.mesh=garments[key]

func build_face()->Mesh:
	var a:=Tailor.new()
	var skin:=Color(SKINS[variant%SKINS.size()])
	var hair:=Color(HAIR[variant])
	if distant:
		a.form(Vector3.ZERO,[[-.023,0.,0.],[.212,.492,.432],[.583,.525,.477],[.856,0.,0.]],skin,10)
		a.shape("petal",Vector3(0,.578,-.151),Vector3(1.134,.931,.918),hair)
		for side in [-1,1]:
			a.shape("petal",Vector3(.178*side,.415,.434),Vector3(.124,.158,.069),INK)
		return a.finish()
	a.form(Vector3.ZERO,[[-.032,0.,0.],[.014,.226,.229],[.13,.418,.383],[.286,.505,.459],[.47,.509,.461],[.608,.467,.429],[.76,.359,.351],[.87,0.,0.]],skin,20)
	a.puff(Vector3(0,.557,-.136),Vector3(1.065,.826,.83),hair)
	a.puff(Vector3(0,.717,-.03),Vector3(1.03,.473,.958),hair)
	for s in [-1,1]:
		a.puff(Vector3(s*.496,.322,0),Vector3(.182,.234,.164),skin)
		a.puff(Vector3(.422*s,.517,.181),Vector3(.178,.318,.24),hair,-.19*s)
		a.puff(Vector3(.297*s,.31,.372),Vector3(.138,.072,.054),skin.lerp(TOMATO,.46))
		if mood=="joy" or blinking:
			for j in [-1,1]:a.puff(Vector3(s*.181+.031*j,.455,.442),Vector3(.092,.043,.039),INK,-j*.52)
		else:
			a.puff(Vector3(s*.183,.442,.433),Vector3(.148,.173,.077),IVORY)
			a.puff(Vector3(s*.175,.441,.458),Vector3(.117,.152,.055),IRIS[variant%IRIS.size()])
			a.puff(Vector3(s*.175,.454,.48),Vector3(.086,.119,.034),INK)
			a.puff(Vector3(s*.175-.025,.483,.498),Vector3(.044,.045,.018),Color.WHITE)
			a.puff(Vector3(s*.175+.024,.416,.493),Vector3(.019,.022,.012),IVORY)
			a.puff(Vector3(s*.18,.518,.449),Vector3(.132,.033,.031),hair,-.054*s)
			if variant in [0,2,7,9]:
				a.puff(Vector3(s*.251,.505,.435),Vector3(.053,.026,.032),hair,.49*s)
		if variant in [1,4,8,11]:
			for j in 3:a.puff(Vector3(s*(.19+j*.046),.323+.028*(j%2),.432-.019*j),Vector3(.023,.026,.023),hair)
		if variant in [2,6,9]:
			for j in 10:
				var ang:=TAU*j/10.
				a.puff(Vector3(s*.184+.138*cos(ang),.444+.124*sin(ang),.483-.02*s*cos(ang)),Vector3(.096,.031,.036),INK,ang+PI*.5)
			a.puff(Vector3(0,.448,.489),Vector3(.124,.032,.039),INK)
		a.puff(Vector3(s*.183,.561,.414),Vector3(.146,.042,.049),hair,(-.47 if mood=="sad" else -.12)*s)
	a.puff(Vector3(0,.34,.458),Vector3(.09,.086,.07),skin.lightened(.07))
	a.puff(Vector3(-.195,.67,.366),Vector3(.451,.219,.225),hair.lightened(.05),.37)
	a.puff(Vector3(.187,.667,.354),Vector3(.445,.198,.22),hair,-.43)
	if variant in [0,3,7,10]:
		for j in 5:a.puff(Vector3(.192*j-.38,.69+.05*sin(j*2.7),.351-.05*absf(j-2)),Vector3(.27,.29,.26),hair.lightened(.025*j))
	if variant in [4,5]:a.puff(Vector3(0,.282,.416),Vector3(.331,.094,.12),hair)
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
	if role=="farmer":style=["farmer","blossom","beekeeper","sailor"][outfit_index] if custom[0]<0 else ["blossom","bill","beret","braids"][custom[0]]
	match style:
		"blossom":
			a.form(Vector3.ZERO,[[.741,0.,0.],[.689,.811,.751],[.728,.838,.762],[.812,.589,.532],[1.047,.434,.41],[1.251,.116,.10],[1.268,0.,0.]],Color("#ffb9cf"),28)
			a.form(Vector3.ZERO,[[.779,.653,.573],[.87,.588,.536],[.893,.564,.517]],shade,28)
			for j in 3:
				var p:=Vector3(.239-j*.235,.972+.142*j,.434-.045*j)
				var size:=1.-j*.203
				for i in 5:
					var angle:=TAU*i/5.
					a.puff(p+Vector3(cos(angle)*.148,.109*sin(angle),-.09*sin(angle))*size,Vector3(.21,.179,.176)*size,Color("#f4598b") if j%2==0 else IVORY)
				a.puff(p+Vector3(0,.045,.066)*size,Vector3.ONE*.157*size,GOLD)
			a.bow(Vector3(-.32,.765,-.568),.923,shade)
		"beekeeper":
			a.form(Vector3.ZERO,[[.714,0.,0.],[.659,.729,.653],[.754,.723,.637],[.842,.568,.541],[1.075,.474,.451],[1.234,.252,.237],[1.261,0.,0.]],GOLD,24)
			for band in 2:
				var r:=.575-.069*band
				var y:=.854+.147*band
				a.form(Vector3.ZERO,[[y,r,r-.029],[y+.044,r-.003,r-.022],[y+.073,r-.014,r-.03]],INK,24)
			for side in [-1,1]:
				a.puff(Vector3(side*.325,1.141,-.263),Vector3(.377,.49,.204),IVORY,-.59*side)
				a.puff(Vector3(.203*side,1.207,.229),Vector3(.042,.318,.04),INK,-.39*side)
				a.puff(Vector3(.266*side,1.358,.229),Vector3.ONE*.131,INK)
		"sailor":
			a.form(Vector3.ZERO,[[.69,.506,.469],[.724,.591,.521],[.906,.586,.519],[1.028,.621,.538],[1.128,.472,.413],[1.168,0.,0.]],IVORY,24)
			a.puff(Vector3(0,.702,.445),Vector3(1.,.112,.611),shade)
			a.form(Vector3.ZERO,[[.75,.594,.54],[.863,.607,.531]],shade,24)
			a.puff(Vector3(0,1.179,0),Vector3(.238,.206,.238),TOMATO)
			a.puff(Vector3(0,.851,.537),Vector3(.182,.182,.056),GOLD)
			for side in [-1,1]:
				a.puff(Vector3(.094*side,.628,-.503),Vector3(.138,.495,.123),shade,.32*side)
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
	if role=="farmer" and moving:
		if speed<(.60 if animator.current_animation==&"market/Walk" else .48):clip=&"market/Walk"
	if role=="customer":
		if has_package:clip=&"market/Carry" if moving else &"market/Hold"
		elif moving:clip=&"market/Walk"
	if animator.current_animation!=clip:animator.play(clip,.17)
	var rhythm:=speed*cadence
	if role=="farmer" and clip==&"market/Walk":rhythm=speed*1.72
	animator.speed_scale=clampf(rhythm,.42 if role=="farmer" else .60,1.36) if moving else cadence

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

# Two shared halves meet at the brass pin. The handle moves with its blade.
static func shear_model(side:int)->Mesh:
	var key:="pruner_%d"%side
	if garments.has(key):return garments[key]
	var a:=Tailor.new()
	var steel:=Color("#62849b")
	var y:=.016*side
	a.puff(Vector3(-.046*side,y,-.149),Vector3(.082,.083,.301),TOMATO)
	a.puff(Vector3(-.055*side,y,-.265),Vector3(.087,.087,.086),GOLD)
	a.puff(Vector3(0,y,0),Vector3(.146,.041,.148),steel)
	a.puff(Vector3(.028*side,y,.132),Vector3(.097,.039,.334),steel)
	a.puff(Vector3(.016*side,y+.011,.153),Vector3(.066,.029,.298),Color("#eaf9fa"))
	if side>0:
		a.shape("post",Vector3.ZERO,Vector3(.075,.104,.075),GOLD)
		a.shape("box",Vector3(0,.053,0),Vector3(.052,.006,.014),BOOTS)
	garments[key]=a.finish()
	return garments[key]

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
