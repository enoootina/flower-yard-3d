extends Node3D
## The existing KayKit armature drives a single textured suit.
## Faces and hats stay on the head socket so a change of mood or VIP status
## never rebuilds an animation, a material or a whole character.
const Couture=preload("res://scripts/couture28.gd")
const Atelier=preload("res://scripts/finery26.gd")
const Models=preload("res://scripts/procedural_meshes.gd")
const CIVILIAN:=preload("res://assets/models/characters/Rogue.glb")
const CLOTHES:={"farmer":"#315969","gatherer":"#93ac47","porter":"#415e99","driver":"#344166","seller":"#db4547","jam":"#c84169","mill":"#739050","kettle":"#e6a336","perfume":"#9670bc"}
# The first five slots also accept 0.8 saves, including the postman and cook.
const CUSTOMER_COLORS:=["#395083","#ffe2bd","#255345","#a13952","#d48c2f","#f9ad33","#996739","#c84135","#5974ad","#445188","#619073","#9d643e"]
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
const FABRIC:=["#315969","#d26d78","#f0a42a","#344e78"]
const SCARF:=["#d73c2d","#882a36","#ffefd2","#dc392d"]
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
var cadence:=1.

# A curved profile, revolved around Y. Values are [height, x radius, z radius].
# Smooth normals keep the head, straw brim and hems legible from above.
class Tailor:
	extends "res://scripts/procedural_meshes.gd"
	var bone_ids:=PackedInt32Array()
	var weights:=PackedFloat32Array()

	var atlas:=PackedVector2Array()
	var dye:=PackedVector2Array()

	func paint(index:int,pixel:Vector2,coverage:float,fill:=.0)->void:
		if atlas.size()<verts.size():
			var capacity:=maxi(verts.size(),atlas.size()*2)
			atlas.resize(capacity)
			dye.resize(capacity)
		atlas[index]=pixel/Vector2(1536,1024)
		dye[index]=Vector2(clampf(coverage,0.,1.),fill)

	func sewn()->ArrayMesh:
		if atlas.is_empty():return finish()
		atlas.resize(verts.size())
		dye.resize(verts.size())
		return finish(atlas,dye)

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
		var raw:=sewn()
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
	# A short contact shadow also works with low detail or software previews.
	if not shadow_mesh:
		shadow_mesh=PlaneMesh.new()
		shadow_mesh.size=Vector2(1.09,.793)
		var ink:=ShaderMaterial.new()
		ink.shader=preload("res://shaders/contact_shadow.gdshader")
		shadow_mesh.material=ink
	var shadow:=Models.instance(self,shadow_mesh,Vector3(0,.10,0))
	shadow.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var rig:Node3D=CIVILIAN.instantiate()
	for piece in rig.find_children("*","MeshInstance3D",true,false):piece.free()
	add_child(rig)
	rig.scale=Vector3(.633,.992,.654) if role=="farmer" else Vector3(.628,.884,.648)
	if role=="customer":
		variant=posmod(outfit,CUSTOMER_COLORS.size())
		shade=Color(CUSTOMER_COLORS[variant])
		var height:float=HEIGHT[variant]
		var build:float=[1.06,.94,1.02,1.08,.94,1.05,.95,1.06,.97,1.08,.92,1.03][variant]
		rig.scale*=Vector3((2.-height)*build,height,(2.-height)*build)
		cadence=1.+.055*(variant%5-2)
	else:
		variant={"farmer":0,"gatherer":2,"porter":1,"driver":8,"seller":3,"mill":6,"kettle":4,"perfume":7,"jam":5}.get(role,0)
		shade=Color(CLOTHES.get(role,"#307c76"))
		if role=="porter":rig.scale*=Vector3(1.11,1.04,1.1)
		if role=="gatherer":rig.scale*=Vector3(1.,.96,1.)
	phase=variant*.17
	var sk:Skeleton3D=rig.find_children("*","Skeleton3D",true,false)[0]
	if not binds:binds=sk.create_skin_from_rest_transforms()
	# Only adjust pose translations without animation tracks. Joint names,
	# original bind transforms, arms and hand socket offsets remain intact.
	if role=="farmer":
		rig.position.y=.205
		for side in [".l",".r"]:
			for joint in ["lowerleg","foot"]:
				var id:=sk.find_bone(joint+side)
				sk.set_bone_pose_position(id,sk.get_bone_pose_position(id)+Vector3.UP*(.108 if joint=="lowerleg" else .097))
		var chest:=sk.find_bone("chest")
		sk.set_bone_pose_position(chest,sk.get_bone_pose_position(chest)-Vector3.UP*.15)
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
	apply_cloth()
	# Lift the chin towards the elevated camera; tilt the brim a little
	# further so the farmer's eyes stay visible when facing the player.
	tilt_headpiece(face,.207 if role=="farmer" else .196)
	tilt_headpiece(cap,.335 if role=="farmer" else .306)
	animator=rig.find_children("*","AnimationPlayer",true,false)[0]
	if role=="farmer":relax_stance()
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

func apply_cloth()->void:
	var page:=4 if role=="customer" else 3
	if role=="farmer":page=1 if outfit_index==0 else 2
	suit.material_override=Couture.material(page)
	cap.material_override=Couture.material(page)

func sitter()->String:
	return "driver" if role=="porter" and supervisor else role

func change_outfit(index:int)->void:
	if role!="farmer" or not is_instance_valid(suit):return
	var next:=index if index>=0 and index<WARDROBE.size() else 0
	if next==outfit_index:return
	outfit_index=next
	if custom!=[-1,-1,-1,-1,-1]:
		separate(custom)
		return
	shade=Color(FABRIC[next])
	var suit_key:="suit_farmer_0" if next==0 else "farmer_body%d"%next
	var hat_key:="hat_farmer_0" if next==0 else "farmer_hat%d"%next
	if not garments.has(suit_key):garments[suit_key]=build_suit(head_socket.get_parent() as Skeleton3D)
	if not garments.has(hat_key):garments[hat_key]=headwear()
	suit.mesh=garments[suit_key]
	cap.mesh=garments[hat_key]
	apply_cloth()

func tilt_headpiece(node:Node3D,angle:float)->void:
	var factor:=.612 if role=="farmer" else .682
	node.scale=Vector3.ONE*factor
	node.scale.y*=.802 if role!="farmer" else 1.
	if role=="farmer":
		node.scale*=Vector3(.967,.728,1.038)
		node.rotation.z=-.064
	var pivot:=Vector3.UP*(-.074 if role=="farmer" else -.067)
	node.rotation.x=-angle
	node.position=pivot-node.basis*pivot-Vector3.UP*(.023 if role=="farmer" else .014)

# Keep one local copy of Idle. All other clips retain the original arm
# reaches, which are also used by the shop and picking hand targets.
static var rest_library:AnimationLibrary
func relax_stance()->void:
	if rest_library==null:
		var library:=animator.get_animation_library(&"")
		rest_library=AnimationLibrary.new()
		for name_key in library.get_animation_list():
			var source:=library.get_animation(name_key)
			if name_key!=&"Idle":
				rest_library.add_animation(name_key,source)
				continue
			var clip:=source.duplicate(true) as Animation
			for i in clip.get_track_count():
				if clip.track_get_type(i)!=Animation.TYPE_ROTATION_3D:continue
				var path:=clip.track_get_path(i)
				if path.get_subname_count()!=1:continue
				var joint:=String(path.get_subname(0))
				var side:=1. if joint.ends_with(".r") else -1.
				var relax:=.0
				if joint.begins_with("upperarm."):relax=.19 if side>0. else .161
				if joint.begins_with("upperleg."):relax=.079
				if relax==0.:continue
				var roll:=Quaternion(Vector3.BACK,relax*side)
				for k in clip.track_get_key_count(i):
					var rotation:Quaternion=clip.track_get_key_value(i,k)
					clip.track_set_key_value(i,k,(roll*rotation).normalized())
			rest_library.add_animation(name_key,clip)
	animator.remove_animation_library(&"")
	animator.add_animation_library(&"",rest_library)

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
	apply_cloth()

func build_suit(sk:Skeleton3D)->Mesh:
	var a:=Tailor.new()
	var tone:=Couture.skin_color(sitter(),variant)
	var skirt:=role in ["seller","gatherer","jam","perfume","mill"] or role=="customer" and variant in [2,3,7,8]
	var shirt:=shade if role=="customer" or role in ["porter","driver","kettle","perfume"] else Color("#ffdfb6")
	if role=="customer" and variant in [3,8]:shirt=Color("#efc699") if variant==3 else IVORY
	if role=="farmer":
		shirt=Color(["#f5ddc1","#e7898f","#ffdfaf","#fff3de"][outfit_index])
	if custom[1]>=0:shirt=Color(["#ffeab6","#a4d5ed","#db7d46","#99deb6"][custom[1]])
	var boot:=BOOTS if custom[3]<0 else Color(["#bb7431","#a581cc","#ef5641","#473e46"][custom[3]])
	if role=="farmer":
		var scarf:=Color(SCARF[outfit_index]) if custom[4]<0 else Color(["#fcb442","#f6edce","#b82946","#767dde"][custom[4]])
		Atelier.workwear(a,sk,shade,shirt,Color("#884628") if custom[3]<0 else boot,scarf,outfit_index,custom)
		return a.posed()
	var pants:=Color("#513727") if role=="porter" else DENIM
	if role=="customer" and variant in [1,6,9,10,11]:pants=Color("#453b39") if variant==1 else Color("#845332")
	if role=="customer" and variant in [5,10,11]:boot=[Color("#f6ac30"),Color("#e6bc89"),Color("#572d1f")][[5,10,11].find(variant)]
	if role=="kettle":pants=Color("#bf9261")
	if skirt:pants=Color("#674235")
	for side in [-1,1]:
		var suffix:=".l" if side==1 else ".r"
		var x:float=.171*side
		if role=="customer" and variant==3:
			# The skirt hides the upper leg. A fitted stocking meets the boot
			# below the moving hem without sticking out through the pleats.
			a.form(Vector3(x,0,0),[[.096,.061,.061],[.184,.086,.084],[.264,.081,.083],[.334,.062,.064]],Color("#dca579"),14)
		else:
			var leg:int=a.verts.size()
			a.form(Vector3(x,0,0),[[.21,.08,.08],[.269,.135,.141],[.348,.147,.152],[.454,.161,.17],[.537,.162,.178],[.639,.132,.133]],pants,14)
			Couture.calf(a,leg,x,sitter(),variant)
			a.bind_to(sk,"upperleg"+suffix)
			leg=a.verts.size()
			a.form(Vector3(x,0,0),[[.137,.119,.122],[.183,.133,.145],[.263,.132,.141],[.335,.141,.15],[.385,.106,.114]],pants,14)
			Couture.calf(a,leg,x,sitter(),variant)
			a.form(Vector3(x,0,0),[[.157,.143,.152],[.166,.152,.158],[.204,.151,.158],[.217,.143,.153]],Color("#e3b989") if role!="customer" or variant in [4,5,10] else pants.lightened(.13),14)
		a.bind_to(sk,"lowerleg"+suffix)
		if role=="customer" and variant==3:
			a.form(Vector3(x,0,.048),[[.0,.001,.001],[.0,.121,.189]],boot.darkened(.53),14)
		a.form(Vector3(x,0,.048),[[.0,.121,.189],[.011,.141,.206],[.044,.144,.208],[.052,.137,.198]],boot.darkened(.47),14)
		a.form(Vector3(x,0,.043),[[.043,.133,.195],[.05,.142,.206],[.059,.143,.206],[.076,.137,.201],[.115,.128,.184],[.137,.104,.129],[.161,.094,.084]],boot,14)
		a.form(Vector3(x,0,-.013),[[.075,.122,.128],[.124,.116,.127],[.148,.124,.131],[.186,.117,.127]],boot,14)
		var wax:=boot.lerp(Color("#ffe3a3"),.51)
		for j in 3:
			a.shape("box",Vector3(x,.114+j*.018,.214-j*.034),Vector3(.106,.011,.014),wax,Vector3(-.2,.32*side*(j%2-.5),0))
		a.bind_to(sk,"foot"+suffix)
		var long_sleeve:=role in ["kettle","perfume"] or (role=="customer" and variant in [0,3,5,7,9,10,11])
		if long_sleeve:
			Atelier.sleeve(a,side,[[.114,.042,.049],[.153,.093,.092],[.21,.113,.124],[.266,.129,.126],[.316,.133,.137],[.377,.119,.122],[.443,.108,.107],[.474,.084,.093]],shirt)
		else:Atelier.blouse(a,side,shirt,shirt.lightened(.238))
		a.bind_to(sk,"upperarm"+suffix)
		var forearm:int=a.verts.size()
		Atelier.sleeve(a,side,[[.408,.056,.07],[.453,.085,.086],[.488,.089,.092],[.537,.092,.095],[.6,.083,.086],[.68,.067,.067],[.742,.051,.054],[.775,.049,.048]],tone)
		if long_sleeve:
			Atelier.sleeve(a,side,[[.381,.07,.07],[.418,.099,.107],[.461,.111,.115],[.508,.106,.111],[.583,.104,.104],[.679,.086,.086],[.701,.092,.093],[.709,.081,.083]],shirt)
			Atelier.sleeve(a,side,[[.674,.082,.081],[.68,.095,.096],[.689,.096,.097],[.728,.088,.089],[.735,.081,.087],[.736,.052,.051]],shirt.lightened(.105))
		a.bind_to(sk,"lowerarm"+suffix)
		Atelier.joint(a,sk,forearm,"upperarm"+suffix,.414,.52)
		var palm:int=a.verts.size()
		Atelier.hand_form(a,side,tone)
		a.bind_to(sk,"hand"+suffix)
		Atelier.joint(a,sk,palm,"lowerarm"+suffix,.736,.801)
	var seat:=pants
	if role=="customer" and variant==10:seat=Color("#dcb689")
	if role=="customer" and variant==1:seat=Color("#685249")
	a.form(Vector3.ZERO,[[.462,.02,.031],[.476,.127,.085],[.509,.235,.159],[.578,.304,.194],[.626,.316,.218],[.697,.273,.211]],seat,22)
	if skirt:
		var long_dress:=role in ["jam","perfume","seller"] or (role=="customer" and variant in [2,3,8])
		var hem:=.118 if long_dress else .309
		var bottom:=shade
		if role=="customer" and variant==7:bottom=Color("#506080")
		if role=="customer" and variant==3:
			var gown:int=a.verts.size()
			Couture.embroidered_skirt(a,hem)
			a.bind_to(sk,"hips")
			Couture.fit_skirt(a,sk,gown)
		else:
			var base:int=a.verts.size()
			a.form(Vector3.ZERO,[[hem-.009,.03,.024],[hem,.439,.357],[hem+.024,.466,.371],[hem+.054,.464,.366],[.468,.397,.312],[.583,.347,.274],[.708,.306,.242],[.766,.285,.232]],bottom,28)
			Couture.skirting(a,base,hem,sitter(),variant)
		if role in ["seller","mill","jam"]:a.bow(Vector3(0,.709,-.273),.8,shade.lightened(.125))
	a.bind_to(sk,"hips")
	var bodice:int=a.verts.size()
	a.form(Vector3.ZERO,[[.572,.292,.202],[.588,.328,.239],[.599,.331,.247],[.641,.321,.25],[.719,.291,.229],[.784,.272,.211],[.882,.281,.217],[.976,.301,.236],[1.054,.302,.232],[1.128,.278,.219],[1.179,.205,.168],[1.217,.117,.11]],shade,24)
	Couture.jacket(a,bodice,sitter(),variant)
	a.form(Vector3.ZERO,[[1.136,.129,.125],[1.212,.118,.12],[1.288,.108,.107],[1.368,.107,.109]],tone,14)
	if role in ["seller","jam","mill","gatherer"] or role=="customer" and variant in [2,8]:
		a.form(Vector3.ZERO,[[1.126,.238,.21],[1.14,.263,.224],[1.171,.221,.199],[1.202,.13,.137]],shirt,20)
	var hem_tone:=BOOTS if not skirt else shade.darkened(.23)
	if role=="customer" and variant==3:
		a.form(Vector3.ZERO,[[.673,.303,.246],[.681,.331,.274],[.692,.331,.274],[.738,.31,.26],[.748,.299,.246]],hem_tone,28)
	else:
		a.form(Vector3.ZERO,[[.684,.306,.242],[.693,.313,.251],[.731,.306,.246],[.741,.292,.232]],hem_tone,22)
	if role!="customer":
		for s in [-1,1]:
			var braces:=Color("#724125") if role=="porter" else shade.darkened(.08)
			Atelier.braces(a,s,braces,true)
			a.puff(Vector3(s*.177,.993,.23),Vector3(.064,.061,.045),GOLD)
		if sitter()=="driver":
			a.form(Vector3.ZERO,[[1.133,.176,.152],[1.171,.214,.185],[1.213,.146,.138]],TOMATO,18)
			a.puff(Vector3(.028,1.107,.197),Vector3(.084,.204,.062),TOMATO,.371)
			a.puff(Vector3(.089,1.133,.182),Vector3(.073,.197,.064),TOMATO,.841)
			a.puff(Vector3(-.121,1.033,.216),Vector3(.097,.098,.05),GOLD)
		if role=="perfume":
			a.puff(Vector3(0,1.128,.223),Vector3(.128,.129,.054),GOLD)
			a.puff(Vector3(0,1.13,.24),Vector3(.079,.086,.049),Color("#672973"))
			a.shape("petal",Vector3(-.011,1.146,.262),Vector3(.029,.03,.021),IVORY)
		if role in ["jam","kettle","perfume"]:
			a.form(Vector3.ZERO,[[1.145,.162,.141],[1.169,.213,.184],[1.216,.164,.149]],IVORY,18)
	elif variant in [1,3,5,6,11]:
		var neck:Color=[TOMATO,Color("#9a3751"),Color("#546998"),Color("#526637"),Color("#903145")][[1,3,5,6,11].find(variant)]
		a.form(Vector3.ZERO,[[1.128,.212,.176],[1.163,.226,.194],[1.192,.183,.163],[1.204,.131,.126]],neck,18)
		if variant==3:
			a.form(Vector3.ZERO,[[1.068,.219,.209],[1.118,.301,.238],[1.178,.248,.197],[1.203,.159,.139]],neck,24)
			a.puff(Vector3(-.052,1.015,.247),Vector3(.104,.234,.05),neck,-.289)
			a.puff(Vector3(.061,1.038,.246),Vector3(.104,.214,.053),neck,.322)
			for j in 6:
				var ang:=TAU*j/6.
				a.shape("petal",Vector3(.041*cos(ang),1.106+.041*sin(ang),.253),Vector3(.056,.067,.041),Color("#fda8a8"))
			a.puff(Vector3(0,1.106,.266),Vector3(.067,.064,.043),GOLD)
		else:a.bow(Vector3(.036,1.14,.186),.44,neck)
	if not skirt:
		a.shape("box",Vector3(0,.706,.254),Vector3(.112,.069,.032),GOLD)
		a.shape("box",Vector3(0,.706,.276),Vector3(.078,.039,.014),BOOTS)
	for i in stars:
		a.puff(Vector3(-.126+i*.084,.94,.325),Vector3(.059,.057,.032),GOLD)
	if supervisor:
		a.puff(Vector3(0,1.156,0),Vector3(.659,.179,.515),Color("#ed632e"))
		a.bow(Vector3(-.075,1.111,-.263),.75,Color("#ffc740"))
		a.puff(Vector3(.151,1.072,.285),Vector3(.131,.137,.063),GOLD)
	if role=="customer" and variant in [5,6,9]:
		a.shape("box",Vector3(.289,.652,.141),Vector3(.224,.244,.157),Color("#8f4d24"),Vector3(0,.44,.05))
		a.puff(Vector3(.32,.689,.215),Vector3(.057,.061,.044),GOLD)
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
				a.shape("petal",Vector3(.667*side,1.108,.008),Vector3(.559,.245,.238),Couture.skin_color(sitter(),variant))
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
	var key:="face_%s_%d_%s"%[sitter(),variant,"far" if distant else mood+("_blink" if blinking else "")]
	if not garments.has(key):garments[key]=build_face()
	if not face:
		face=Models.instance(head_socket,garments[key])
		face.material_override=Couture.material(1 if role=="farmer" else (4 if role=="customer" else 3))
	else:face.mesh=garments[key]

func build_face()->Mesh:
	var a:=Tailor.new()
	var skin:=Couture.skin_color(sitter(),variant)
	var hair:=Couture.hair_color(sitter(),variant)
	if distant:
		a.form(Vector3.ZERO,[[-.023,0.,0.],[.212,.492,.432],[.583,.525,.477],[.856,0.,0.]],skin,10)
		a.shape("petal",Vector3(0,.578,-.151),Vector3(1.134,.931,.918),hair)
		for side in [-1,1]:
			a.shape("petal",Vector3(.178*side,.415,.434),Vector3(.124,.158,.069),INK)
		return a.finish()
	Atelier.portrait(a,variant,skin,hair,mood,blinking,sitter())
	return a.sewn()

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
	var hair:=Couture.hair_color(sitter(),variant)
	var style:=sitter()
	if role=="customer":
		style=["bill","chef","tiara","beret","curls","ponytail","scholar","straw","bob","wool","rider","bowler"][variant]
	if role=="farmer":style=["farmer","blossom","beekeeper","sailor"][outfit_index] if custom[0]<0 else ["blossom","bill","beret","braids"][custom[0]]
	match style:
		"blossom":
			if outfit_index==0:Atelier.straw(a)
			else:Atelier.straw(a,"blossom")
			for j in 3:
				var p:=Vector3(.269+j*.091,.944-.054*j,.452-.046*j)
				var size:=.81-j*.119
				for i in 5:
					var angle:=TAU*i/5.
					a.puff(p+Vector3(cos(angle)*.127,.106*sin(angle),-.09*sin(angle))*size,Vector3(.168,.163,.173)*size,Color("#fa6e91") if j%2==0 else IVORY)
				a.puff(p+Vector3(0,.045,.066)*size,Vector3.ONE*.107*size,GOLD)
		"beekeeper":
			Atelier.straw(a,"honey")
			# Thin, three-dimensional veil hems frame the face.
			for side in [-1,1]:
				for i in 4:
					var t:=i*.25
					var p:=Vector3(side*(.753-.127*t),.656,-.276+t*.54)
					Atelier.lock(a,p,Vector3(side*(.562+.084*t),.054,-.141+t*.16),.017,side*.025,.021,IVORY)
				a.puff(Vector3(side*.236,1.025,.428),Vector3(.084,.083,.045),BOOTS)
		"sailor":
			Atelier.straw(a,"marine")
			a.bow(Vector3(-.386,.76,-.449),.674,shade)
			for side in [-1,1]:
				a.puff(Vector3(-.426+.094*side,.564,-.491),Vector3(.139,.541,.11),shade,.32*side)
		"farmer":
			Atelier.straw(a)
		"gatherer":
			Atelier.straw(a,"olive")
			braids(a,hair,Color("#ef6b76"))
		"seller","bow":
			a.puff(Vector3(0,.857,-.338),Vector3(.702,.669,.601),hair)
			a.puff(Vector3(0,.773,.002),Vector3(1.042,.287,.924),shade)
			a.bow(Vector3(.104,.955,.212),1.16,shade)
			for side in [-1,1]:a.puff(Vector3(.522*side,.261,.079),Vector3(.093,.104,.085),IVORY)
		"porter","bill","driver":
			var felt:=shade if style!="driver" else Color("#36405c")
			var visor:=felt.darkened(.36)
			a.puff(Vector3(0,.687,.356),Vector3(.907,.107,.727),visor)
			a.form(Vector3.ZERO,[[.687,.514,.473],[.714,.541,.494],[.769,.542,.501],[.836,.599,.579],[.906,.627,.605],[.99,.489,.461],[1.028,.229,.221],[1.034,.028,.021]],felt,24)
			var band:=GOLD if style=="bill" else visor
			a.form(Vector3.ZERO,[[.712,.547,.503],[.74,.547,.505],[.752,.545,.504]],band,24)
			if style!="porter":
				a.puff(Vector3(0,.886,.591),Vector3(.184,.164,.053),GOLD)
				a.puff(Vector3(0,.889,.617),Vector3(.139,.117,.052),Color("#b96425"))
				a.shape("petal",Vector3(0,.893,.646),Vector3(.071,.077,.022),IVORY)
			else:a.puff(Vector3(0,1.017,.008),Vector3(.116,.095,.134),felt.lightened(.23))
		"mill":
			a.puff(Vector3(0,.567,-.324),Vector3(1.151,.96,.874),hair)
			daisy(a,Vector3(-.336,.791,.326),.737)
		"cloche":
			a.puff(Vector3(0,.763,0),Vector3(1.273,.175,1.183),shade)
			a.puff(Vector3(0,.84,0),Vector3(1.084,.536,.986),shade)
			a.shape("post",Vector3(0,.838,0),Vector3(1.09,.096,1.002),IVORY)
			daisy(a,Vector3(-.34,.885,.378),.63)
		"chef":
			chef_cap(a)
		"jam":
			a.puff(Vector3(-.072,.79,-.116),Vector3(1.134,.452,.91),TOMATO)
			a.bow(Vector3(-.176,.929,.282),.807,TOMATO)
		"kettle":
			Atelier.straw(a,"apiary")
			daisy(a,Vector3(-.338,.925,.402),.57)
		"straw":
			Atelier.straw(a,"summer")
			braids(a,hair,shade)
		"tiara":
			a.form(Vector3.ZERO,[[.781,.512,.438],[.835,.51,.444],[.864,.5,.434]],GOLD,20)
			for i in 7:
				var pos:=Vector3(.46*sin(i*.36-1.08),.89+.06*sin(i*1.6),.364*cos(i*.36-1.08))
				a.puff(pos,Vector3(.129,.33,.111),GOLD)
				a.puff(pos+Vector3(.0,.136,.04),Vector3.ONE*.121,Color("#f56974") if i%2 else IVORY)
			daisy(a,Vector3(-.342,.839,.288),.608)
		"scholar":
			a.puff(Vector3(-.202,.76,.197),Vector3(.556,.382,.457),hair.lightened(.12),.026)
			a.puff(Vector3(.193,.814,.133),Vector3(.675,.307,.423),hair)
		"bowler":
			a.form(Vector3.ZERO,[[.733,.422,.411],[.722,.703,.657],[.775,.706,.656],[.79,.525,.481],[1.108,.484,.413],[1.176,.31,.262],[1.19,.01,.01]],BOOTS,24)
			a.form(Vector3.ZERO,[[.799,.537,.489],[.867,.527,.481]],Color("#702932"),24)
		"wool":
			a.puff(Vector3(0,.847,-.04),Vector3(1.229,.617,1.135),DENIM)
			a.form(Vector3.ZERO,[[.705,.571,.557],[.736,.615,.572],[.863,.622,.587],[.881,.584,.534]],DENIM.lightened(.075),24)
			a.puff(Vector3(0,.81,.574),Vector3(.153,.15,.057),GOLD)
		"rider","ponytail":
			a.puff(Vector3(-.388,.698,-.493),Vector3(.521,.619,.575),hair)
			a.puff(Vector3(-.496,.398,-.565),Vector3(.416,.557,.392),hair.lightened(.046))
			a.form(Vector3.ZERO,[[.733,.532,.467],[.804,.51,.481]],shade,24)
			if style=="rider":
				for side in [-1,1]:
					a.puff(Vector3(side*.17,.829,.459),Vector3(.305,.247,.089),GOLD)
					a.puff(Vector3(side*.17,.832,.48),Vector3(.258,.213,.077),INK)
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
			if style=="beret":daisy(a,Vector3(-.373,.878,.356),.615)
	return a.sewn()

func braids(a:Tailor,hair:Color,bow:Color)->void:
	for side in [-1,1]:
		# Three interwoven locks follow the cheek and taper to a bow.
		for strand in 3:
			var first:int=a.verts.size()
			for i in 23:
				var t:=i/22.
				var wave:=TAU*(strand/3.+t*1.632)
				var width:=.069-.024*t
				var center:=Vector3(.459*side+width*sin(wave),.563-.682*t,.117+.15*t+.49*width*cos(wave*2.))
				for k in 6:
					var theta:float=k*TAU/6.
					var normal:=Vector3(cos(theta),0.,sin(theta))
					a.verts.append(center+width*normal)
					a.normals.append(normal)
					a.colors.append(hair.lightened(.05+.044*sin(wave*2.+theta)))
					a.paint(a.verts.size()-1,Vector2.ZERO,0.,-1.-.41*cos(theta))
					if i:
						var j:=first+6*(i-1)+k
						var m:=first+6*(i-1)+(k+1)%6
						a.indices.append_array(PackedInt32Array([j,j+6,m,m,j+6,m+6]))
		a.bow(Vector3(side*.457,-.079,.268),.369,bow)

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
	if crate:
		a.slab(Vector3.UP*.099,1.015,.643,.118,.098,oak,oak.darkened(.21))
		for s in [-1,1]:
			for i in 3:
				var col:=amber.darkened(.13 if i==1 else .05)
				a.shape("box",Vector3(0,.122+i*.159,s*.301),Vector3(1.07,.145,.063),col)
				a.shape("box",Vector3(s*.493,.122+i*.159,0),Vector3(.069,.145,.591),col)
			for d in [-1,1]:
				a.shape("box",Vector3(s*.462,.287,d*.322),Vector3(.136,.533,.072),oak)
				for y in [.152,.427]:a.puff(Vector3(s*.46,y,d*.366),Vector3(.073,.073,.03),GOLD)
	else:
		Atelier.weave(a)
	garments[key]=a.finish()
	return garments[key]
