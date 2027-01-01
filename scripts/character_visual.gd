extends Node3D
const Finish=preload("res://scripts/cast_finish.gd")
## The farmer has her own skeleton and bind poses. The crowd shares a
## separate set of retargeted clips and keeps the original job sockets.
const CastRig=preload("res://scripts/cast_rig.gd")
const CastFace=preload("res://scripts/cast_portrait.gd")
const CastClothes=preload("res://scripts/cast_clothes.gd")
const HeroRig=preload("res://scripts/hero_rig.gd")
const Portrait=preload("res://scripts/hero_portrait.gd")
const Pattern=preload("res://scripts/hero_workwear.gd")
const PLAYER_SCALE:=.936
const PACK_ORIGIN:=Vector3(0,.947,-.246)
const PACK_SCALE:=Vector3(.431,.595,.416)
static var hero_binds:Skin
const Couture=preload("res://scripts/couture28.gd")
const Atelier=preload("res://scripts/finery26.gd")
const Models=preload("res://scripts/procedural_meshes.gd")
const CIVILIAN:=preload("res://assets/models/characters/Rogue.glb")
const CLOTHES:={"farmer":"#315969","gatherer":"#93ac47","porter":"#415e99","driver":"#344166","seller":"#db4547","jam":"#c84169","mill":"#739050","kettle":"#e6a336","perfume":"#9670bc"}
# The first five slots also accept 0.8 saves, including the postman and cook.
const CUSTOMER_COLORS:=["#395083","#ffe2bd","#255345","#a13952","#d48c2f","#f9ad33","#996739","#c84135","#5974ad","#445188","#619073","#9d643e"]
const IVORY:=Color("#fff0cf")
const TOMATO:=Color("#e64339")
const GOLD:=Color("#ffbc35")
const INK:=Color("#432629")
const DENIM:=Color("#33446a")
const BOOTS:=Color("#76402a")
static var garments:Dictionary={}
static var shadow_mesh:PlaneMesh
static var binds:Skin
static var motions:={}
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
var greeting:=false
var keepsake:SkeletonModifier3D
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
	shadow.name="ContactShadow"
	shadow.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var rig:Node3D=HeroRig.make_rig() if role=="farmer" else CIVILIAN.instantiate()
	for piece in rig.find_children("*","MeshInstance3D",true,false):piece.free()
	add_child(rig)
	if role=="farmer":rig.scale=Vector3.ONE*PLAYER_SCALE
	if role=="customer":
		variant=posmod(outfit,CUSTOMER_COLORS.size())
		shade=Color(CUSTOMER_COLORS[variant])
		cadence=1.+.055*(variant%5-2)
	else:
		variant={"farmer":0,"gatherer":2,"porter":1,"driver":8,"seller":3,"mill":6,"kettle":4,"perfume":7,"jam":5}.get(role,0)
		shade=Color(CLOTHES.get(role,"#307c76"))
	phase=variant*.17
	var sk:Skeleton3D=rig.find_children("*","Skeleton3D",true,false)[0]
	if role=="farmer":
		if hero_binds==null:
			hero_binds=sk.create_skin_from_rest_transforms()
			# One additional bind lets the study open the left kimono sleeve.
			var arm:=sk.find_bone("upperarm.l")
			hero_binds.add_bind(arm,hero_binds.get_bind_pose(arm))
	else:
		CastRig.adapt(rig,sk,role,variant)
		if binds==null:binds=preload("res://scripts/cast_grip.gd").bindings(sk)
	var key:="suit_%s_%d"%[role,variant]
	if not garments.has(key):garments[key]=build_suit(sk)
	suit=MeshInstance3D.new()
	suit.name="WorkClothes"
	suit.skin=hero_binds if role=="farmer" else binds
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
	if role!="farmer":
		CastRig.mount(face,role,variant,false,.082)
		CastRig.mount(cap,role,variant,true,.125)
	animator=rig.find_children("*","AnimationPlayer",true,false)[0]
	for clip in [&"Idle",&"Running_A",&"Interact",&"Cheer"]:
		var animation:=animator.get_animation(clip)
		animation.loop_mode=Animation.LOOP_LINEAR if clip in [&"Idle",&"Running_A"] else Animation.LOOP_NONE
	if role=="customer":
		if not motions.has(key):
			var clips:=AnimationLibrary.new()
			clips.add_animation(&"Walk",walk_clip(false,false))
			clips.add_animation(&"Carry",walk_clip(true,false))
			clips.add_animation(&"Hold",walk_clip(true,true))
			motions[key]=clips
		animator.add_animation_library(&"market",motions[key])
	elif role!="farmer":
		if not motions.has(key):
			var clips:=AnimationLibrary.new()
			for name in animator.get_animation_library(&"").get_animation_list():
				clips.add_animation(name,walk_clip(false,false) if name==&"Running_A" else animator.get_animation(name))
			motions[key]=clips
		animator.remove_animation_library(&"")
		animator.add_animation_library(&"",motions[key])
	if role!="farmer":preload("res://scripts/cast_action_stride.gd").new().setup(self,sk)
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
	face.material_override=CastFace.material(sitter(),variant)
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

# The farm camera looks down past the brim. Tilt around the midpoint of
# the head so that the gaze remains visible without shifting the chin off
# the neck. In the orbit viewer keep the neutral portrait pose.
func field_gaze()->void:
	if role!="farmer":return
	var pivot:=Vector3(0,.141,0)
	for piece in [face,cap]:
		piece.rotation.x=-.231 if piece==face else -.282
		piece.position=pivot-piece.basis*pivot

# Match the bag socket to the standing grip while the free arm swings.
func walk_clip(carrying:bool,standing:bool)->Animation:
	var sk:=head_socket.get_parent() as Skeleton3D
	var idle:=animator.get_animation(&"Idle")
	if carrying:
		idle=idle.duplicate(true) as Animation
		var reach:=animator.get_animation(&"Interact")
		for bone in ["upperarm.r","lowerarm.r","hand.r"]:
			var path:=NodePath("Rig/Skeleton3D:"+bone)
			var track:=idle.find_track(path,Animation.TYPE_ROTATION_3D)
			var ref:=reach.find_track(path,Animation.TYPE_ROTATION_3D)
			if track<0 or ref<0:continue
			var hold:=reach.rotation_track_interpolate(ref,.307)
			for k in idle.track_get_key_count(track):
				var q:Quaternion=idle.track_get_key_value(track,k)
				idle.track_set_key_value(track,k,q.slerp(hold,.912).normalized())
	if standing:return idle
	return preload("res://scripts/cast_stride.gd").new().bake(sk,suit.mesh,role,variant,idle,carrying)

func separate(items:Array)->void:
	if role!="farmer" or not is_instance_valid(suit):return
	custom=items.duplicate()
	shade=Color(FABRIC[outfit_index]) if custom[2]<0 else Color(["#843967","#16688a","#c24454","#738634"][custom[2]])
	# Only the player uses this combination. Do not retain hundreds of
	# unique clothes meshes in the shared NPC cache.
	suit.mesh=build_suit(head_socket.get_parent() as Skeleton3D)
	cap.mesh=headwear()
	apply_cloth()

# Occlusion of seams, cuffs and folds is sampled on the original geometry.
# Apply it once, before caching, with no new texture or draw call per actor.
const BAKED_CLOTH=preload("res://art/tailoring.tres")
func fit_shadows(a:Tailor,kind:String)->void:
	var id:=Finish.slot(sitter(),variant,outfit_index)
	if role=="farmer" and outfit_index==0:id=23
	var key:=kind+str(id)
	if not BAKED_CLOTH.has_meta(key):return
	var entry:Array=BAKED_CLOTH.get_meta(key)
	if entry[0]!="%d_%d"%[a.verts.size(),a.indices.size()]:return
	var value:=Marshalls.base64_to_raw(entry[1]).decompress(a.verts.size(),FileAccess.COMPRESSION_DEFLATE)
	if value.size()!=a.verts.size():return
	for i in value.size():a.colors[i].a=value[i]/255.

func build_suit(sk:Skeleton3D)->Mesh:
	var a:=Tailor.new()
	if role!="farmer":
		CastClothes.build(a,sk,role,variant,shade,stars,supervisor)
		CastRig.fit(a)
		Finish.finish(a,Finish.slot(sitter(),variant,0),Finish.SUIT)
		if not stars and not supervisor:fit_shadows(a,"seam")
		return a.posed()
	var shirt:=Color(["#f5ddc1","#e7898f","#ffdfaf","#fff3de"][outfit_index])
	if custom[1]>=0:shirt=Color(["#ffeab6","#a4d5ed","#db7d46","#99deb6"][custom[1]])
	var boot:=Color("#884628") if custom[3]<0 else Color(["#bb7431","#a581cc","#ef5641","#473e46"][custom[3]])
	var scarf:=Color(SCARF[outfit_index]) if custom[4]<0 else Color(["#fcb442","#f6edce","#b82946","#767dde"][custom[4]])
	Pattern.build(a,sk,shade,shirt,boot,scarf,outfit_index,custom)
	if outfit_index>0:Finish.finish(a,Finish.slot(role,0,outfit_index),Finish.SUIT)
	if custom[1]<0 and custom[3]<0:fit_shadows(a,"seam")
	return a.posed()

# Distance can reduce shadow work, but never changes the customer's
# silhouette, expression, clothing, accessories or skeleton.
func distance_detail(reduced:bool)->void:
	if role!="customer" or distant==reduced or not suit:return
	distant=reduced
	var mode:=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if reduced else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	for piece in [suit,face,cap]:piece.cast_shadow=mode
	if vip_hat:vip_hat.cast_shadow=mode
	if keepsake:
		for piece in keepsake.meshes:piece.cast_shadow=mode

func greet()->void:
	if greeting:return
	greeting=true
	# A slight turn and an upward glance keep the eyes visible to the
	# overhead camera. Rotate the hat and face about the same point.
	if role!="farmer":
		var id:=Finish.slot(sitter(),variant,0)
		if id>=0:
			var tilt:Array=preload("res://scripts/cast_pose.gd").LOOK[id]
			var gaze:=Basis.from_euler(Vector3(-.103+deg_to_rad(tilt[1])*.18,deg_to_rad(tilt[0])*.29,deg_to_rad(tilt[2])*.34))
			var pivot:=Vector3(0,.097,0)
			head_socket.set_meta(&"market_gaze",Transform3D(gaze,pivot-gaze*pivot))
			for part in [face,cap]:part.transform=head_socket.get_meta(&"market_gaze")*part.transform
	if mood=="smile":expression("welcome")

var _attention:=Vector3.ZERO
var _attention_left:=0.

# Track a point in the world, not a screen-space offset. Inverting the
# mounted face below also accounts for the head turn and the hat tilt.
func look_at_point(world_point:Vector3,hold_seconds:float=.36)->void:
	_attention=world_point
	_attention_left=maxf(.0,hold_seconds)

const FaceMotion=preload("res://scripts/face_motion29.gd")
var _face_material:ShaderMaterial
var _face_clock:=0.
var _expression_age:=0.
var _face_rng:=RandomNumberGenerator.new()
var _next_blink:=0.
var _blink_span:=.19
var _lid:=0.
var _gaze:=Vector2.ZERO
var _fixation:=Vector2.ZERO
var _refocus:=0.
var _pose:=""
var _weight:=1.
var _jaw_release:=0.
var _animated_face:=false
var _sleeping:=false
var _face_drive:=Vector4.ZERO

# Manual posing for the studio and stills is immediate. The live blink
# instead closes over a round iris without changing the surface or hair.
func blink(enabled:bool)->void:
	if blinking==enabled:return
	blinking=enabled
	show_face()

func expression(value:String)->void:
	if greeting and value=="smile":value="welcome"
	if mood==value:return
	mood=value
	_expression_age=0.
	if _animated_face and mood!="portrait":
		# A reaction may postpone the next blink, but must never reverse
		# one that has already started closing the eyelids.
		if value=="joy" and _next_blink>=0.:_next_blink=maxf(_next_blink,.47)
		return
	_pose=value
	_weight=1.
	show_face()

func _anchor(pose:String)->String:
	return "welcome" if greeting and pose=="joy" else "smile"

func _head(pose:String,closed:bool)->Mesh:
	var anchor:=_anchor(pose)
	var key:="face_%s_%d_%s_%s"%[sitter(),variant,pose+("_blink" if closed else ""),anchor]
	if not garments.has(key):
		var source:Mesh
		if not closed and pose!=anchor and pose!="portrait":source=_head(anchor,false)
		garments[key]=build_face(pose,closed,source)
	return garments[key]

func show_face()->void:
	var head:=_head(_pose,blinking)
	if not face:
		add_to_group(&"human_faces29")
		face=Models.instance(head_socket,head)
		face.material_override=Couture.material(1) if role=="farmer" else CastFace.material(sitter(),variant)
	else:face.mesh=head
	if _animated_face:_apply_face()

func _apply_face()->void:
	# The cloth and the other sitters keep their shared material. These
	# two eyes belong to this character, even for twins in the same queue.
	if not _face_material or face.material_override!=_face_material:
		_face_material=face.material_override.duplicate(false)
		face.material_override=_face_material
		_face_drive=Vector4.INF
	var strength:=smoothstep(0.,1.,_weight)
	if _pose in ["joy","welcome"]:strength*=1.-_jaw_release
	var value:=Vector4(_gaze.x,_gaze.y,_lid,1.-strength)
	if blinking or _pose=="portrait":value=Vector4.ZERO
	if _face_drive!=value:
		_face_material.set_shader_parameter(&"face_motion",value)
		_face_drive=value

func pause_face()->void:
	if not _animated_face:return
	_animated_face=false
	_attention_left=0.
	_gaze=Vector2.ZERO
	_pose=mood
	_weight=_greeting_weight() if mood=="welcome" else 1.
	_jaw_release=0.
	if _sleeping:_sleeping=get_parent().get("rest")=="sleep"
	_lid=1. if _sleeping else .0
	blinking=_sleeping
	show_face()
	_apply_face()

func _greeting_weight()->float:
	# Relax the lips back towards the soft smile while waiting. The
	# greeting remains the direct bridge to the next purchase reaction.
	return lerpf(1.,.16,smoothstep(.57,1.88,_expression_age))

func _animate_mouth(dt:float,target:String,greeting_weight:float=1.,speaking:bool=false)->void:
	# Each sculpt knows its parent pose. A turn from disappointment to
	# delight passes through a relaxed mouth. From a greeting, the jaw
	# can open directly into a laugh without first closing the lips.
	if _pose!=target and (_pose=="smile" or _anchor(target)==_pose) and _weight>=1. and _jaw_release<=.001:
		_pose="welcome" if target=="joy" and greeting and _pose=="smile" else target
		_weight=0.
		show_face()
	var approach:=target==_pose or _anchor(target)==_pose
	var duration:=.195 if approach else .145
	if _pose=="sip":duration=.117
	elif _pose=="sad":duration=.255 if approach else .174
	var goal:=1. if approach else .0
	if _pose=="welcome" and target=="welcome":
		goal=greeting_weight
		if speaking:duration=.105
	_weight=move_toward(_weight,goal,dt/duration)
	if _weight<=0. and not approach:
		_pose=_anchor(_pose)
		_weight=1.
		_jaw_release=0.
		show_face()

func _eye_focus(dt:float)->void:
	_refocus-=dt
	if _refocus<=0.:
		_refocus=_face_rng.randf_range(.62,2.24)
		_fixation=Vector2(_face_rng.randf_range(-.118,.118),_face_rng.randf_range(-.064,.074))
	var aim:=_fixation
	if _attention_left>0.:
		# The hand lifts and turns during the handover. Follow the item
		# for the original glance duration, not its position at pickup.
		if role=="customer" and has_package and mood=="joy":
			var parcel:=get_parent().get("parcel") as Node3D
			if is_instance_valid(parcel):_attention=parcel.global_position
		var frame:=face.global_transform
		if absf(frame.basis.determinant())>1.e-7:
			var ray:Vector3=(frame.affine_inverse()*_attention-Vector3(0.,.148,.13)).normalized()
			aim=Vector2(ray.x*.42,ray.y*.31).limit_length(.36)+_fixation*.19
	elif mood=="sip" or (acting and animator.current_animation!=&"Cheer"):
		aim.y-=.206
	elif mood=="sad":
		aim.y-=.14
	elif moving:
		aim=aim*.45+Vector2(0.,-.065)
	_gaze=_gaze.lerp(aim,1.-exp(-dt*(26. if _attention_left>0. else 19.)))
	if _gaze.distance_squared_to(aim)<.000001:_gaze=aim

func play_face(dt:float,calm:bool=false)->void:
	if not face or mood=="portrait":return
	if not _animated_face:
		_animated_face=true
		if _face_clock==0.:
			# Keep these small movements independent of the save's RNG.
			_face_rng.seed=int(get_instance_id())+variant*71
			_next_blink=_face_rng.randf_range(.64,4.2)
		if greeting and mood=="welcome" and _face_clock==0.:_weight=.32
	_face_clock+=dt
	_expression_age+=dt
	var actor:=get_parent()
	_sleeping=role in ["seller","porter","gatherer"] and actor and actor.get("rest")=="sleep"
	var target:="smile" if _sleeping else mood
	var close:=0.
	if not calm and not _sleeping:
		_eye_focus(dt)
		_next_blink-=dt
		if _next_blink<0.:
			var t:=-_next_blink/_blink_span
			close=smoothstep(.0,.34,t)*(1.-smoothstep(.47,1.,t))
			# At low frame rates an entire closed interval can fall
			# between two frames. Keep one closed sample in that case.
			if t>.47 and t<1. and t-dt/_blink_span<.34:close=1.
			if t>=1.:
				_next_blink=_face_rng.randf_range(2.46,5.63)
				_blink_span=_face_rng.randf_range(.164,.215)
		# A smiling cheek lifts the lower lid without closing the eyes.
		var warmth:=.108 if _pose=="joy" else (.057 if _pose=="welcome" else .0)
		var base:=.057 if greeting and _pose=="joy" else .0
		close=maxf(close,lerpf(base,warmth,smoothstep(.0,1.,_weight)))
		if mood=="sip":close=maxf(close,.36*smoothstep(.0,.145,_expression_age))
	else:
		_gaze=Vector2.ZERO
	_attention_left=maxf(0.,_attention_left-dt)
	if _sleeping:
		_lid=move_toward(_lid,1.,dt*4.2) if not calm else 1.
	elif calm:_lid=0.
	else:_lid=maxf(close,_lid-dt*8.6)
	# During a conversation the market actor alternates speaking (joy)
	# and listening (welcome). Vary the opening of the existing smile
	# instead of holding a full laugh for the entire speaking turn.
	var opening:=1. if calm else _greeting_weight()
	var speaking:=false
	if not calm and greeting and target in ["joy","welcome"] and role in ["gatherer","porter"] and actor and actor.get("chatting") and not actor.get("drinking"):
		speaking=target=="joy"
		target="welcome"
		opening=.24
		if speaking:
			var beat:=_expression_age*TAU*(3.25+.12*variant)
			opening=.52-.29*cos(beat+.52*sin(beat*.41))+.09*sin(beat*.57)
	# Keep the release during the fade. Reopening the jaw at this point
	# made a laugh briefly grow wider just before a change of mood.
	if calm:_jaw_release=0.
	elif _pose=="joy" and target=="joy":
		_jaw_release=move_toward(_jaw_release,.36*smoothstep(.56,1.52,_expression_age),dt*1.7)
	_animate_mouth(dt if not calm else 1.,target,opening,speaking)
	# Fully sleeping actors also have closed geometry in distant LOD.
	if blinking!=(_sleeping and _lid>=1.):
		blinking=_sleeping and _lid>=1.
		show_face()
	_apply_face()

# Six tapered lashes follow the upper lids. The free ends lift slightly
# from the cheeks so they still read at a three-quarter angle. They belong
# to the cached head surface and disappear completely during a blink.
static func upper_lashes(a:Tailor)->void:
	for side in [-1,1]:
		for row in 3:
			var x0:float=([.083,.080,.075][row] if side<0 else [.089,.085,.081][row])
			var y0:float=[.153,.158,.163][row]
			var start:=a.verts.size()
			for i in 5:
				var t:=float(i)*.25
				var x:float=side*(x0+t*(.012-.002*row))
				var y:=y0+t*(.005+.002*row)+.004*t*t
				var z:=Portrait.surface(x,y)+.0023+t*(.006+.002*row)
				var radius:=.0039*(1.-t)
				for k in (1 if i==4 else 2):
					var off:float=(k*2.-1.)*radius
					a.verts.append(Vector3(x-side*.43*off,y+off,z))
					a.colors.append(Color("#2e1515").lerp(Color("#502521"),t*.58))
					a.normals.append(Vector3(.34*side,.22,.93).normalized())
					a.paint(a.verts.size()-1,Vector2.ZERO,0.,.61)
			for i in 7:
				var j:=start+i
				a.indices.append_array(PackedInt32Array([j,j+1,j+2,j+2,j+1,j]))

func build_face(pose:String=mood,closed:bool=blinking,source:Mesh=null)->Mesh:
	var a:=Tailor.new()
	var eyes:=Vector4(1.,1.,2.,.0)
	var child:=false
	if role=="farmer":
		var studio:=pose in ["portrait","welcome"]
		Portrait.face(a,"joy" if studio else pose,closed,true,studio or pose=="joy")
		if not closed:
			var start:=a.verts.size()
			upper_lashes(a)
			a.set_meta(&"lash_left",Vector2i(start,a.verts.size()))
	else:
		CastFace.build(a,sitter(),variant,pose,closed)
		Finish.finish(a,Finish.slot(sitter(),variant,0),Finish.LOCKS)
		var who:String=CastFace.GUEST[variant] if role=="customer" else sitter()
		eyes=CastFace.SCULPTS[who][1]
		child=who=="child"
	if closed or pose=="portrait":return a.sewn()
	return FaceMotion.sew(a,source,eyes,child)

func blossom(a:Tailor,p:Vector3,size:float,colour:Color)->void:
	for j in 6:
		var t:=TAU*j/6.
		var at:=p+Vector3(.151*sin(t),.138*cos(t),.044*sin(t))*size
		a.puff(at,Vector3(.162,.221,.128)*size,colour.lightened(.098*(j%2)),-t)
	a.puff(p+Vector3(.0,.0,.054)*size,Vector3.ONE*.138*size,GOLD)

func daisy(a:Tailor,center:Vector3,s:float)->void:
	var up:=Vector3(-.26,.79,-.56)
	var right:=Vector3(.906,0,-.423)
	for i in 8:
		var t:=TAU*i/8.
		var at:=center+(up*sin(t)+right*cos(t))*.15*s
		a.puff(at,Vector3(.178,.174,.159)*s,Color("#fffdf0"))
	a.puff(center+Vector3(.03,.055,.058)*s,Vector3(.194,.183,.194)*s,GOLD)

# Cup the petals around a raised golden centre on the brim. The pin
# follows the hatband around the crown rather than facing the camera.
func corsage(a:Tailor,center:Vector3,scale_flower:float,ivory:bool,angle:float)->void:
	var tangent:=Vector3(center.z,0,-center.x).normalized()
	var axis:=Vector3(center.x,.0,center.z).normalized()
	var frame:=Basis(tangent,Vector3.UP,axis)
	var count:=6 if ivory else 5
	var ink:=Color("#fff6e3") if ivory else Color("#ff8faa")
	for i in count:
		var t:=TAU*i/count+angle
		var b:=frame*Basis(Vector3.BACK,t)
		var at:=center+b.x*.093*scale_flower
		var first:=a.verts.size()
		a.puff(Vector3.ZERO,Vector3(.171,.119 if ivory else .127,.068)*scale_flower,ink)
		for k in range(first,a.verts.size()):
			var v:=a.verts[k]/scale_flower
			var d:=v.x+.093
			v.z+=.81*d*d+2.6*v.y*v.y-.013
			v.y*=.82+2.9*d
			var n:=a.normals[k]
			n.x-=n.z*1.62*d
			n.y-=n.z*5.2*v.y
			a.normals[k]=(b*n).normalized()
			a.verts[k]=at+b*v*scale_flower
			var shade:=smoothstep(.004,.164,d)
			a.colors[k]=Color("#daad6e" if ivory else "#de3c61").lerp(Color("#fffdf3" if ivory else "#ffcfca"),shade)
	a.puff(center+.034*axis*scale_flower,Vector3(.082,.083,.061)*scale_flower,Color("#eb8c23"))
	for i in 7:
		var t:=TAU*i/7.
		var at:=center+frame*Vector3(.035*cos(t),.035*sin(t),.057)*scale_flower
		a.shape("petal",at,Vector3.ONE*.022*scale_flower,Color("#ffe271"))

func headwear()->Mesh:
	var a:=Tailor.new()
	var style:=sitter()
	if role=="customer":
		style=["bill","chef","tiara","beret","curls","ponytail","scholar","straw","bob","wool","rider","bowler"][variant]
	if role=="farmer":style=["farmer","blossom","beekeeper","sailor"][outfit_index] if custom[0]<0 else ["blossom","bill","beret","braids"][custom[0]]
	match style:
		"blossom":
			if outfit_index==0:Atelier.straw(a)
			else:Atelier.straw(a,"blossom")
			for j in 3:
				if outfit_index==1:
					# Fan the flowers over the ribbon, following its curvature.
					var center:Vector3=[Vector3(-.013,.938,.558),Vector3(.145,.884,.552),Vector3(.235,.964,.507)][j]
					corsage(a,center,1.05-.093*j,false,j*.374)
					continue
				var p:=Vector3(.269+j*.091,.944-.054*j,.452-.046*j)
				var size:=.81-j*.119
				for i in 5:
					var angle:=TAU*i/5.
					a.puff(p+Vector3(cos(angle)*.127,.106*sin(angle),-.09*sin(angle))*size,Vector3(.168,.163,.173)*size,Color("#fa6e91") if j%2==0 else IVORY)
				a.puff(p+Vector3(0,.045,.066)*size,Vector3.ONE*.107*size,GOLD)
		"beekeeper":
			Atelier.straw(a,"honey")
			veil(a)
			for side in [-1,1]:
				var button:=Vector3(side*.236,.868,.463)
				a.puff(button,Vector3(.098,.07,.042),Color("#8b4e24"))
				a.puff(button+Vector3(.0,.005,.014),Vector3(.079,.056,.037),Color("#e4a95c"))
				a.puff(button+Vector3(-.011,.012,.029),Vector3(.032,.014,.017),IVORY)
		"sailor":
			Atelier.straw(a,"marine")
			var pin:=Vector3(-.386,.895,.401)
			a.puff(pin+Vector3(-.076,.103,-.129),Vector3(.101,.255,.085),Color("#638637"),.345)
			a.puff(pin+Vector3(-.083,-.045,-.107),Vector3(.09,.217,.092),Color("#799636"),1.125)
			corsage(a,pin,.90,true,.25)
			a.bow(Vector3(-.575,.722,-.441),1.04,Color("#28365a"))
			for side in [-1,1]:
				a.puff(Vector3(-.62+.136*side,.493,-.477),Vector3(.153,.559,.092),Color("#28365a"),.42*side)
		"farmer":
			Portrait.hat(a)
		"gatherer":
			Atelier.straw(a,"olive")
			for i in 3:
				var p:=Vector3(-.444+i*.145,.868+sin(i*1.63)*.08,.354+i*.077)
				blossom(a,p,[.49,.72,.48][i],Color("#f36372") if i!=0 else Color("#ffb0ac"))
			for j in 3:
				a.puff(Vector3(-.51+.047*j,.886+.077*j,.308),Vector3(.124,.24,.082),Color("#678529"),.84-j*.304)
		"seller","bow":
			# Taper the folded ribbon over the crown. The rear edge sits
			# inside the curls rather than bridging above the scalp.
			a.form(Vector3(0,0,-.013),[[.691,.425,.416],[.706,.481,.471],[.744,.467,.446],[.792,.432,.407],[.814,.395,.374],[.811,.303,.299]],shade,32)
			a.bow(Vector3(-.089,.849,.383),1.06,shade)
			for side in [-1,1]:
				var start:=a.verts.size()
				for j in 13:
					var f:=j/12.
					var p:=Vector3(-.068+side*.517*sin(f*1.72),.884-.504*pow(f,1.52),.382-.339*f)
					for k in 8:
						var t:=TAU*k/8.
						var n:=Vector3(side*sin(f*1.72),cos(f*1.72),.36).normalized()
						var across:=Vector3(.13*side,-.13,-1).normalized()
						a.verts.append(p+.037*cos(t)*n+.087*sin(t)*across)
						a.colors.append(shade.lightened(.052*cos(t)))
						a.normals.append((n*cos(t)+across*sin(t)).normalized())
					if j:Portrait.join(a,start+(j-1)*8,8)
		"porter","bill","driver":
			var felt:=shade if style!="driver" else Color("#36405c")
			var visor:=felt.darkened(.36)
			a.puff(Vector3(0,.687,.356),Vector3(.907,.107,.727),visor)
			a.form(Vector3.ZERO,[[.687,.514,.473],[.714,.541,.494],[.769,.542,.501],[.836,.599,.579],[.906,.627,.605],[.99,.489,.461],[1.028,.229,.221],[1.034,.0001,.0001]],felt,24)
			var band:=GOLD if style=="bill" else visor
			a.form(Vector3.ZERO,[[.712,.547,.503],[.74,.547,.505],[.752,.545,.504]],band,24)
			if style=="bill":
				var origin:=Vector3(0,.878,.609)
				for side in [-1,1]:
					for j in 3:
						a.puff(origin+Vector3(side*(.13-.019*j),.044-j*.037,-.008),Vector3(.159-.014*j,.032,.027),GOLD,side*.24)
				a.puff(origin,Vector3(.174,.169,.045),GOLD)
				a.puff(origin+Vector3.BACK*.014,Vector3(.118,.115,.049),felt)
				a.puff(origin+Vector3.BACK*.034,Vector3(.062,.063,.029),GOLD)
			elif style=="driver":
				a.puff(Vector3(0,.886,.591),Vector3(.184,.164,.053),GOLD)
				a.puff(Vector3(0,.889,.617),Vector3(.139,.117,.052),Color("#b96425"))
				a.shape("petal",Vector3(0,.893,.646),Vector3(.071,.077,.022),IVORY)
			else:a.puff(Vector3(0,1.017,.008),Vector3(.116,.095,.134),felt.lightened(.23))
		"mill":
			daisy(a,Vector3(-.362,.787,.344),.595)
		"cloche":
			a.puff(Vector3(0,.763,0),Vector3(1.273,.175,1.183),shade)
			a.puff(Vector3(0,.84,0),Vector3(1.084,.536,.986),shade)
			a.shape("post",Vector3(0,.838,0),Vector3(1.09,.096,1.002),IVORY)
			daisy(a,Vector3(-.34,.885,.378),.63)
		"chef":
			chef_cap(a)
		"jam":
			a.puff(Vector3(-.072,.79,-.116),Vector3(1.097,.43,.915),TOMATO)
			for j in 9:
				var angle:=TAU*j/9.
				a.shape("petal",Vector3(-.072+.505*cos(angle),.883,-.116+.412*sin(angle)),Vector3(.059,.048,.053),IVORY)
			a.bow(Vector3(-.112,.946,.333),.86,TOMATO)
			for k in 17:
				var t:=k*2.39
				var r:=.40*sqrt((k+1)/17.)
				var p:=Vector3(-.072+r*cos(t),.806+.214*sqrt(1.-pow(r/.467,2.)),-.11+r*sin(t))
				a.shape("petal",p,Vector3.ONE*.048,IVORY)
		"kettle":
			Atelier.straw(a,"apiary")
			daisy(a,Vector3(-.338,.925,.402),.57)
			veil(a)
		"straw":
			Atelier.straw(a,"summer")
			daisy(a,Vector3(-.292,.864,.44),.6)
		"tiara":
			a.form(Vector3.ZERO,[[.739,.433,.389],[.771,.437,.39],[.817,.411,.37]],GOLD,28)
			for i in 7:
				var u:=(i-3)*.365
				var pos:=Vector3(.425*sin(u),.815+.104*(1.-absf(i-3.)/3.),.382*cos(u))
				a.puff(pos,Vector3(.126,.268,.093),GOLD,-u*.45)
				a.puff(pos+Vector3(.048*sin(u),.118,.029),Vector3.ONE*.087,Color("#f56974") if i%2 else IVORY)
			daisy(a,Vector3(-.332,.794,.299),.485)
		"scholar":
			# Two swept-back grey locks complete the nape under the temples.
			for side in [-1,1]:
				a.puff(Vector3(side*.214,.371,-.389),Vector3(.229,.318,.183),Color("#715952"),-.31*side)
		"bowler":
			a.form(Vector3.ZERO,[[.733,.422,.411],[.722,.703,.657],[.775,.706,.656],[.79,.525,.481],[1.108,.484,.413],[1.176,.31,.262],[1.19,.01,.01]],BOOTS,24)
			a.form(Vector3.ZERO,[[.799,.537,.489],[.867,.527,.481]],Color("#702932"),24)
		"wool":
			a.puff(Vector3(0,.847,-.04),Vector3(1.229,.617,1.135),DENIM)
			a.form(Vector3.ZERO,[[.705,.571,.557],[.736,.615,.572],[.863,.622,.587],[.881,.584,.534]],DENIM.lightened(.075),24)
			# Narrow ribbing around the sailor's turned-up woollen brim.
			for i in 54:
				var t:=TAU*i/54.
				var q:=Vector3(sin(t)*.618,.806,cos(t)*.578)
				a.shape("petal",q,Vector3(.035,.18,.036),DENIM.lightened(.155))
			var blue:=Vector3(.0,.807,.6)
			a.puff(blue,Vector3(.253,.163,.042),DENIM.darkened(.21))
			a.shape("box",blue+Vector3.BACK*.024,Vector3(.019,.12,.02),GOLD)
			a.shape("box",blue+Vector3(0,.024,.024),Vector3(.096,.016,.018),GOLD)
			for side in [-1,1]:
				a.puff(blue+Vector3(side*.032,-.032,.024),Vector3(.091,.023,.02),GOLD,side*.54)
			a.puff(blue+Vector3(0,.059,.025),Vector3(.039,.039,.022),GOLD)
		"rider","ponytail":
			# The raincoat has a red hairband sewn into the hair mesh.
			# Tie the ponytail locally, without a second band round the skull.
			if style=="ponytail":
				a.bow(Vector3(-.237,.762,-.441),.45,Color("#c22e43"))
			else:
				for side in [-1,1]:
					a.puff(Vector3(side*.165,.81,.524),Vector3(.329,.27,.11),GOLD)
					a.puff(Vector3(side*.165,.811,.55),Vector3(.28,.219,.087),INK)
					# The arms curve back from the hinges into the curled hair.
					var temple:=a.verts.size()
					for mark in [[.299,.806,.531],[.328,.79,.51],[.364,.764,.413],[.387,.72,.272],[.382,.686,.194],[.33,.67,.124]]:
						var c:=Vector3(side*mark[0],mark[1],mark[2])
						for j in 6:
							var t:=TAU*j/6.
							var n:=Vector3(cos(t),sin(t),.27*side*cos(t)-.23*sin(t)).normalized()
							a.verts.append(c+n*.015)
							a.colors.append(BOOTS)
							a.normals.append(n)
						if a.verts.size()>temple+6:Portrait.join(a,a.verts.size()-12,6)
				a.puff(Vector3(.0,.821,.531),Vector3(.098,.035,.04),GOLD)
		"bun","perfume":
			a.bow(Vector3(.041,.734,-.435),.84,shade)
			if role=="perfume":daisy(a,Vector3(-.463,.604,.372),.59)
		"braids":
			braids(a,Couture.hair_color(sitter(),variant),shade)
		"curls":
			# Thin woven band below the curls.
			a.form(Vector3.ZERO,[[.685,.374,.383],[.71,.36,.373]],shade.darkened(.18),20)
		"bob":
			a.bow(Vector3(-.408,.696,.386),.7,Color("#6b81b6"))
			daisy(a,Vector3(-.438,.723,.461),.57)
		_:
			a.puff(Vector3(-.089,.826,-.042),Vector3(1.154,.422,1.014),shade,.15)
			a.puff(Vector3(-.134,1.061,-.023),Vector3(.14,.125,.129),GOLD)
			if style=="beret":
				daisy(a,Vector3(-.373,.878,.356),.601)
				blossom(a,Vector3(-.198,.93,.411),.475,Color("#f5a1a1"))
	if style in ["gatherer","blossom","straw","sailor"] and (role!="farmer" or outfit_index>0):
		# A dropped rear brim and a rolled front reveal the eyes even
		# on the two figures leaning toward the basket.
		for i in mini(12*52,a.verts.size()):
			var p:=a.verts[i]
			var edge:=smoothstep(.535,.869,Vector2(p.x,p.z).length())
			var dip:=.355 if style=="gatherer" else (.241 if style=="blossom" else .123)
			p.y-=edge*dip*smoothstep(-.123,.71,-p.z)
			if style=="gatherer":
				p.x+=edge*(.043-.024*p.x)
			if style=="blossom":
				p.x-=edge*.068
				p.z*=1.+.102*edge
			a.verts[i]=p
	# Rotate the brim and crown as a unit.
	if role=="farmer" and style!="farmer":
		# The alternate hats were authored in the older millinery units.
		var b:=Basis(Vector3.RIGHT,-.075).scaled(Vector3(.34,.35,.34))
		var normal_basis:=b.inverse().transposed()
		for i in a.verts.size():
			a.verts[i]=b*a.verts[i]+Vector3.UP*(.006 if style=="bill" else .015)
			a.normals[i]=(normal_basis*a.normals[i]).normalized()
		if style=="braids":Portrait.braid_crown(a)
	if role!="farmer" or custom[0]<0:Finish.finish(a,Finish.slot(sitter(),variant,outfit_index),Finish.HAT)
	if custom[0]<0 and not supervisor:fit_shadows(a,"brim")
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

func veil(a:Tailor)->void:
	# The veil opens in front. Stitched rings run around the nape, all
	# within the hat surface so the net doesn't require a transparent pass.
	# Sub-pixel threads need just four sides. Use the same sample
	# positions for both directions so the intersections stay closed.
	const STEPS:=28
	# Follow the underside of the actual undulating straw brim. The
	# crown and brim share the same 52 samples in both beekeeper outfits.
	var seam:Array[Vector3]=[]
	for j in STEPS+1:
		var az:=lerpf(-1.821,1.821,j/float(STEPS))
		var v:=fposmod(atan2(-cos(az)/.759,sin(az)/.845),TAU)*52./TAU
		var k:=floori(v)%52
		var next:=(k+1)%52
		var weight:=v-floorf(v)
		var inner:Vector3=a.verts[52+k].lerp(a.verts[52+next],weight)
		var outer:Vector3=a.verts[104+k].lerp(a.verts[104+next],weight)
		seam.append(inner.lerp(outer,.756)+Vector3.UP*.021)
	# A curved sheet fills the space between the piping and the crown.
	# Each side has its own normals. The material weaves the two threads
	# using the unfolded coordinates of the fabric.
	for inside in [false,true]:
		var start:=a.verts.size()
		for j in STEPS+1:
			var angle:=lerpf(-1.821,1.821,j/float(STEPS))
			var radial:=Vector3(sin(angle),.0,-cos(angle))
			for row in 9:
				var t:=row*.125
				a.verts.append(veil_point(radial,t,seam[j]))
				var normal:Vector3=(radial-Vector3.UP*(.153+.31*cos(t*PI))).normalized()
				a.normals.append(-normal if inside else normal)
				a.colors.append(Color("#eddbc7") if inside else Color("#ffeece"))
				var idx:=a.verts.size()-1
				a.paint(idx,Vector2(1536.*j/STEPS,1024.*t),.0,-5.)
				if j and row:
					var v:=start+9*(j-1)+row-1
					if inside:a.indices.append_array(PackedInt32Array([v,v+9,v+1,v+1,v+9,v+10]))
					else:a.indices.append_array(PackedInt32Array([v,v+1,v+9,v+1,v+10,v+9]))
	for j in STEPS+1:
		var angle:=lerpf(-1.821,1.821,j/float(STEPS))
		var radial:=Vector3(sin(angle),.0,-cos(angle))
		var thickness:=.011 if j==0 or j==STEPS else .0021
		for row in 5:
			var center:=veil_point(radial,row*.25,seam[j])
			for k in 4:
				var u:=k*TAU/4.
				var n:=Vector3(cos(u),0.,sin(u))
				a.verts.append(center+n*thickness)
				a.colors.append(IVORY)
				a.normals.append(n)
			if row:Portrait.join(a,a.verts.size()-8,4)
	for row in 4:
		for j in STEPS+1:
			var angle:=lerpf(-1.821,1.821,j/float(STEPS))
			var radial:=Vector3(sin(angle),.0,-cos(angle))
			var center:=veil_point(radial,row*.25,seam[j])
			for k in 6:
				var u:=k*TAU/6.
				var n:=radial*cos(u)+Vector3.UP*sin(u)
				a.verts.append(center+n*(.016 if row==0 else .0021))
				a.colors.append(IVORY)
				a.normals.append(n)
			if j:Portrait.join(a,a.verts.size()-12,6)

func veil_point(radial:Vector3,t:float,seam:Vector3)->Vector3:
	var root:=radial*.654+Vector3.UP*(-.105+.052*radial.z)
	return root.lerp(seam,t)+sin(t*PI)*(radial*.100+Vector3.BACK*.048)

func chef_cap(a:Tailor)->void:
	a.form(Vector3.ZERO,[[.645,.464,.441],[.688,.483,.459],[.723,.47,.451],[.925,.506,.49],[1.018,.538,.508],[1.066,.495,.47],[1.084,.302,.288],[1.084,.001,.001]],IVORY,28)
	for i in 5:
		var t:=TAU*i/5.
		a.puff(Vector3(.327*cos(t),1.083,.293*sin(t)),Vector3(.559,.49,.594),Color("#fff6e2"))
	a.puff(Vector3.UP*1.178,Vector3(.68,.417,.661),IVORY)

func vip_attire(enabled:bool)->void:
	if not head_socket:return
	if role=="customer" and variant==2 and regular!="cook":
		# The noble guest already wears a diadem. Add its central
		# emerald instead of stacking a second crown on the same hair.
		cap.visible=true
		if enabled and not vip_hat:
			if not garments.has("emerald"):
				var pin:=Tailor.new()
				pin.puff(Vector3(0,.915,.412),Vector3(.174,.216,.104),GOLD)
				pin.puff(Vector3(0,.915,.448),Vector3(.12,.148,.085),Color("#19836a"))
				pin.shape("petal",Vector3(-.017,.943,.488),Vector3(.036,.054,.021),IVORY)
				garments["emerald"]=pin.finish()
			vip_hat=Models.instance(head_socket,garments["emerald"])
		if vip_hat:
			vip_hat.visible=enabled
			vip_hat.transform=cap.transform
		return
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
		CastRig.mount(vip_hat,role,variant,true,.125)
		if greeting:vip_hat.transform=head_socket.get_meta(&"market_gaze",Transform3D.IDENTITY)*vip_hat.transform
		if regular=="cook":vip_hat.position+=vip_hat.basis.y*.36

func regular_uniform(post:bool)->void:
	var kind:="post" if post else "cook"
	if regular==kind:return
	regular=kind
	if post and role=="customer" and variant==0:return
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
	if role!="farmer":
		if animator.current_animation!=clip:
			# Picking up a parcel part-way through a stride must preserve
			# the planted foot. Both customer cycles use the same timeline.
			var same_step:=moving and animator.current_animation in [&"market/Walk",&"market/Carry"]
			var progress:=animator.current_animation_position if same_step else .0
			var legs=head_socket.get_parent().get_node("ActionStride")
			if moving and legs.active and legs.weight>.0:
				same_step=true
				progress=legs.phase
			animator.play(clip,.12 if moving else .17)
			if same_step:animator.seek(progress)
		animator.speed_scale=3.*speed/float(animator.get_animation(clip).get_meta(&"travel")) if moving else cadence
		return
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
	if role!="farmer":head_socket.get_parent().get_node("ActionStride").begin()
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
