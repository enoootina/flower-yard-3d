extends SkeletonModifier3D
## Carry a visitor's belongings relative to the animated rib cage.
## Only the supporting arm(s) override the locomotion clip.
const FOLIO:=[9,11,10,8,12,13,14,15,16,17,18,19]
const Portrait=preload("res://scripts/cast_pose.gd")
const Ground=preload("res://scripts/field_ground.gd")
const Props=preload("res://scripts/cast_props.gd")
var guest
var actor
var object:Node3D
var normal:Skin
var carrying:Skin
var joints:=PackedInt32Array()
var poses:Array[Transform3D]=[]
var needs_left:=false
var meshes:Array[MeshInstance3D]=[]
var free_side:=-1
var receiving:=PackedInt32Array()
var reach:Array[Transform3D]=[]
var grips:Array[Skin]=[]
var take:=.0
var first_pose:=true
var step_anchor:=Vector3.INF
var last_root:=Vector3.INF
var last_heading:=Vector3.ZERO
var cane_stride:=.0
var previous_tip:=Vector3.INF
var cane_scale:=.0
var is_cane:=false
var item_rest:=Transform3D.IDENTITY
# All customers of the same kind use the same local arm pose and
# immutable bind matrices. Never share animation clocks or visibility.
static var patterns:={}


static func mount(visual,customer:Node3D=null)->void:
	if visual.role!="customer":return
	var id:int=FOLIO[visual.variant]
	var sk:Skeleton3D=visual.head_socket.get_parent()
	if sk.has_node("VisitorKeepsake"):return
	var modifier:=new()
	modifier.name="VisitorKeepsake"
	modifier.actor=visual
	modifier.guest=customer
	modifier.normal=visual.suit.skin
	modifier.free_side=1 if id in [8,9,12,13,17,19] else -1
	if modifier.free_side==1:visual.shopping_hand.bone_name="hand.l"
	if not patterns.has(id):
		modifier.fit(sk,id)
		patterns[id]=[modifier.carrying,modifier.joints,modifier.poses,modifier.item_rest,modifier.needs_left,modifier.receiving,modifier.reach,modifier.grips]
	else:
		var record:Array=patterns[id]
		modifier.carrying=record[0]
		modifier.joints=record[1]
		modifier.poses=record[2]
		modifier.item_rest=record[3]
		modifier.needs_left=record[4]
		modifier.receiving=record[5]
		modifier.reach=record[6]
		modifier.grips=record[7]
		visual.suit.skin=modifier.carrying
	modifier.is_cane=id==19
	modifier.object=Props.make(id)
	if modifier.is_cane:
		visual.add_child(modifier.object)
		modifier.object.global_transform=sk.global_transform*sk.get_bone_global_pose(sk.find_bone("chest"))*modifier.item_rest
	else:
		visual.socket(sk,"chest").add_child(modifier.object)
		modifier.object.transform=modifier.item_rest
	for part in modifier.object.find_children("*","MeshInstance3D",true,false):
		modifier.meshes.append(part)
	visual.keepsake=modifier
	sk.add_child(modifier)
	if customer:sk.skeleton_updated.connect(modifier.align_purchase)

func align_purchase()->void:
	# A BoneAttachment inherits the final (nonuniform) hand basis.
	# Restore the parcel's world scale and tilt after that update,
	# including the very first frame of a restored purchase.
	if actor.has_package and is_instance_valid(guest) and is_instance_valid(guest.parcel) and guest.parcel.is_inside_tree():
		guest.pose_parcel()

func fit(sk:Skeleton3D,id:int)->void:
	var saved:Array[Transform3D]=[]
	for i in sk.get_bone_count():saved.append(sk.get_bone_pose(i))
	sk.reset_bone_poses()
	carrying=normal.duplicate()
	actor.suit.skin=carrying
	var pose:=Portrait.new()
	pose.id=id
	pose.sk=sk
	pose.actor=actor
	var ancestor:Node3D=sk
	while ancestor!=actor:
		pose.rig=ancestor.transform*pose.rig
		ancestor=ancestor.get_parent()
	pose.tall=pose.rig.basis.y.length()/.9
	var p:Array=Portrait.PROPS[id]
	var ratio:float=clampf(pose.tall,.867,1.035)*p[6]
	# In motion the shoulders face forward. Leave space for the
	# advancing knee, the coat, and the free arm's swing.
	var offsets:={
		8:Vector3(-.327,1.064,.251),9:Vector3(-.041,1.025,.274),10:Vector3.ZERO,
		11:Vector3(.439,1.224,.259),12:Vector3(-.217,1.017,.328),
		13:Vector3(-.213,1.18,.115),14:Vector3(.009,1.068,.339),
		15:Vector3(.01,1.021,.285),16:Vector3(.383,.924,.187),
		17:Vector3(-.416,.812,.161),18:Vector3(.319,.855,.222),
		19:Vector3(-.305,.838,.262)}
	var origin:Vector3=offsets[id]
	origin.y*=pose.tall
	pose.item=Transform3D(Basis.from_euler(Vector3(p[3],p[4],p[5])*PI/180.).scaled(Vector3.ONE*ratio).rotated(Vector3.UP,p[9]),origin)
	if id in [9,11,13,14,15,16,17]:pose.item.basis*=Basis.from_scale(Vector3(p[7],p[8],1.))
	if id==13:pose.item.basis=Basis(Vector3.BACK,.135)*pose.item.basis
	if id==19:
		pose.item.origin.y=.876*ratio
		pose.item.basis=Basis(Quaternion(Vector3.UP,Vector3(.072,.955,-.127).normalized())).scaled(Vector3.ONE*ratio*1.044)
	var sides:=[1] if id in [11,16,18] else [-1]
	if id in [10,11,12,13,14,15,18]:sides=[-1,1]
	needs_left=1 in sides

	var front:=Vector3.BACK
	match id:
		8,16,17,19:pose.carry_handle(sides[0])
		9:pose.hold(-1,Vector3(.003,.012,.024),Vector3(.96,-.16,.33),front,.32,.49,pose.item)
		10:
			# The gloves meet above the skirt. The left hand rests on the right.
			pose.hold(-1,Vector3(.006,.938*pose.tall,.235),Vector3(.79,-.56,.14),front,.47,.21)
			pose.hold(1,Vector3(.036,.911*pose.tall,.267),Vector3(-.83,-.52,.08),front,.49,.27)
		11:
			pose.hold(-1,Vector3(-.305,.957*pose.tall,.252),Vector3(.86,-.38,.33),Vector3(-.48,.21,.94),1.51,.49)
			pose.hold(1,Vector3(-.055,-.023,.011),Vector3(.66,.09,.75),Vector3.DOWN,.11,.02,pose.item)
		12:
			pose.hold(1,Vector3(.192,.79*pose.tall,.119),Vector3(-.37,-.91,.24),Vector3(.39,.05,.93),.89,.48)
			pose.hold(-1,Vector3(.015,.002,.006),Vector3(.65,.21,.83),Vector3(-.51,.0,.94),.87,.69,pose.item)
		13:
			pose.hold(1,Vector3(.389,1.276*pose.tall,.124),Vector3(.87,.41,.29),Vector3(.35,-.84,.24),.32,.19)
			pose.hold(-1,Vector3(-.014,.005,.047),Vector3(.73,.632,.351),Vector3(-.37,-.3,.97),1.96,.79,pose.item)
		14,15:pose.hands()
		18:
			pose.hold(-1,Vector3(-.188,.901*pose.tall,.118),Vector3(.74,-.62,.28),front,.61,.41)
			pose.hold(1,Vector3(.082,.045,.14),Vector3(-.19,-.74,.61),front,1.6,.68,pose.item)
	for side in sides:
		for part in ["upperarm","lowerarm","wrist","hand"]:
			var n:=sk.find_bone(part+(".r" if side<0 else ".l"))
			joints.append(n)
			poses.append(sk.get_bone_pose(n))
	item_rest=(pose.rig*sk.get_bone_global_pose(sk.find_bone("chest"))).affine_inverse()*pose.item
	var order:=fit_purchase(sk,id,pose,free_side,carrying)
	receiving=order[0]
	reach=order[1]
	grips=order[2]
	actor.suit.skin=carrying
	for i in saved.size():sk.set_bone_pose(i,saved[i])

func fit_purchase(sk:Skeleton3D,id:int,pose:Portrait,side:int,start:Skin)->Array:
	var arm_bones:=PackedInt32Array()
	var poses_out:Array[Transform3D]=[]
	var layers:Array[Skin]=[]
	# The order goes into the hand opposite the cane, umbrella, basket, etc.
	# Bake only the receiving arm, including the three finger control binds.
	var suffix:=".l" if side==1 else ".r"
	var binds:=PackedInt32Array()
	var held:Skin=start.duplicate()
	for part in ["upperarm","lowerarm","wrist","hand"]:
		var j:=sk.find_bone(part+suffix)
		arm_bones.append(j)
		binds.append(j)
		sk.set_bone_pose(j,sk.get_bone_rest(j))
	for k in 3:binds.append(sk.get_bone_count()+(3 if side==1 else 0)+k)
	for j in binds:held.set_bind_pose(j,normal.get_bind_pose(j))
	actor.suit.skin=held
	var width:=.37 if id in [10,14,15,17] else .308
	var grip:=Vector3(side*width,.981*pose.tall,.346)
	pose.parcel_arm=true
	pose.hold(side,grip,Vector3(.28*side,.04,.96),Vector3(.89*side,.18,-.21),1.92,.88)
	pose.parcel_arm=false
	for j in arm_bones:poses_out.append(sk.get_bone_pose(j))
	layers.append(start)
	for k in range(1,10):
		var blend:Skin=start.duplicate()
		for j in binds:
			blend.set_bind_pose(j,start.get_bind_pose(j).interpolate_with(held.get_bind_pose(j),k*.1))
		layers.append(blend)
	layers.append(held)
	return [arm_bones,poses_out,layers]

static var partner_poses:={}
# A leash, child's hand or stroller can occupy either side depending on
# the queue lane. Only compute the extra grip for pairs that actually occur.
func partner_grip(sk:Skeleton3D)->Array:
	var side:=1 if actor.shopping_hand.bone_name=="hand.l" else -1
	var id:int=FOLIO[actor.variant]
	var key:=id*3+side
	if not partner_poses.has(key):
		var saved:Array[Transform3D]=[]
		for i in sk.get_bone_count():saved.append(sk.get_bone_pose(i))
		sk.reset_bone_poses()
		var pose:=Portrait.new()
		pose.id=id
		pose.sk=sk
		pose.actor=actor
		pose.rig=actor.global_transform.affine_inverse()*sk.global_transform
		pose.tall=pose.rig.basis.y.length()/.9
		partner_poses[key]=fit_purchase(sk,id,pose,side,normal)
		for i in saved.size():sk.set_bone_pose(i,saved[i])
	return partner_poses[key]

func available()->bool:
	if not guest:return true
	if guest.drinking or guest.has_node("Stroller") or guest.has_node("Puppy") or guest.has_node("Junior"):return false
	if needs_left and guest.get_meta(&"rain_canopy",false):return false
	return true

func _process_modification()->void:
	# A final skeleton notification can arrive after the player selects
	# Save & Exit. The visitor and its prop no longer have world transforms.
	if not is_inside_tree() or not is_instance_valid(actor) or not actor.is_inside_tree():return
	if not is_instance_valid(object) or not object.is_inside_tree():return
	var show_item:=available()
	if show_item!=object.visible:object.visible=show_item
	var sk:=get_skeleton()
	var buying:bool=actor.has_package or (guest!=null and (guest.purchased or guest.has_meta("choosing")))
	var dt:=get_process_delta_time()
	# Loaded orders are already in hand when the customer appears.
	if first_pose and actor.has_package:take=1.
	first_pose=false
	take=move_toward(take,1. if buying else 0.,dt*4.6)
	var weight:=smoothstep(.0,1.,take)
	var arm:=receiving
	var target:=reach
	var skin:=grips[roundi(weight*10.)]
	if show_item:
		for i in joints.size():sk.set_bone_pose(joints[i],poses[i])
	else:
		step_anchor=Vector3.INF
		skin=normal
		if buying and not guest.drinking:
			var pair:=partner_grip(sk)
			arm=pair[0]
			target=pair[1]
			skin=pair[2][roundi(weight*10.)]
		else:weight=.0
	if actor.suit.skin!=skin:actor.suit.skin=skin
	if weight>.0:
		for i in arm.size():
			var joint:=arm[i]
			sk.set_bone_pose(joint,sk.get_bone_pose(joint).interpolate_with(target[i],weight))
	if show_item and is_cane:plant_cane(sk)

# The stick can be on the grass while both shoes are still on the
# path. Sample the floor at the ferrule, independently of torso lean.
func support_height(point:Vector3)->float:
	if guest and guest.paving:
		var floor_point:Vector3=guest.get_parent().to_local(point)
		return guest.global_position.y+Ground.level(guest.paving,Vector2(floor_point.x,floor_point.z))+.003
	return actor.global_position.y+.009

# Move the ferrule in world space. During support it stays put on the path,
# then clears the paving and swings forward. The shaft never stretches.
func plant_cane(sk:Skeleton3D)->void:
	var chest:=sk.global_transform*sk.get_bone_global_pose(sk.find_bone("chest"))
	var base:=chest*item_rest
	var root:Vector3=actor.global_position
	var ahead:Vector3=actor.global_basis.z.slide(Vector3.UP).normalized()
	var natural:=base*Vector3(0,-.838,0)
	natural.y=root.y
	var travel:=(root-last_root).slide(Vector3.UP).length() if last_root.is_finite() else 0.
	var turn:=ahead.distance_to(last_heading) if last_root.is_finite() else 0.
	last_heading=ahead
	last_root=root
	if not step_anchor.is_finite() or travel>.36 or turn>1.3 or (cane_stride<=.16 and step_anchor.distance_to(natural)>.76):
		step_anchor=natural
		step_anchor.y=support_height(step_anchor)
		cane_stride=.0
		travel=.0
		turn=.0
	var cycle:=1.52
	if actor.animator.is_playing():
		var clip:Animation=actor.animator.get_animation(actor.animator.current_animation)
		cycle=clampf(float(clip.get_meta(&"travel",cycle)),1.18,2.4)
	# A turn in place must lift the stick too. Count the arc around the
	# feet, but only predict forward travel from actual translation.
	var progress:=maxf(travel/cycle,turn*.64)
	var target:=step_anchor
	if progress>.00001:
		var old:=cane_stride
		cane_stride=fposmod(old+progress,1.)
		var lead:=travel/progress
		if old<.92 and old+progress>=.92:
			# Land once, even when a long frame skips the whole contact
			# interval. Keep the landing fixed through the cycle boundary.
			step_anchor=natural+ahead*(lead*(1.06-old-progress))
			step_anchor.y=support_height(step_anchor)
			target=step_anchor
		if cane_stride>.16 and cane_stride<.92:
			var lift:=smoothstep(.16,.92,cane_stride)
			var next:=natural+ahead*(lead*(1.06-cane_stride))
			target=step_anchor.lerp(next,lift)
			var level:=support_height(target)
			target.y=maxf(lerpf(step_anchor.y,level,lift),level)+.095*sin(PI*lift)
	elif cane_stride>.16:
		# Set the tip down at a stop, including halfway through a swing.
		target=previous_tip if previous_tip.is_finite() else natural
		var floor_y:=support_height(target)
		target.y=move_toward(target.y,floor_y,get_process_delta_time()*.88)
		step_anchor=target
		if is_equal_approx(target.y,floor_y):cane_stride=.0
	previous_tip=target
	var axis:=(base.origin-target).normalized()
	if cane_scale==.0:cane_scale=base.basis.y.length()
	var ortho:=base.basis.orthonormalized()
	var direction:=Basis(Quaternion(ortho.y,axis))*ortho
	var goal:=Transform3D(direction.scaled(Vector3.ONE*cane_scale),target+axis*cane_scale*.838)
	object.global_transform=goal
	var rel:=sk.global_transform.affine_inverse()*goal*base.affine_inverse()*sk.global_transform
	# Two-segment solve. Keep the original wrist-to-handle transform, and
	# choose the bend closest to the carried pose to avoid elbow flips.
	var arm:=sk.get_bone_global_pose(joints[0])
	var fore:=sk.get_bone_global_pose(joints[1])
	var cuff:=sk.get_bone_global_pose(joints[2])
	var hand:=sk.get_bone_global_pose(joints[3])
	var end:=rel*hand
	var a:=fore.origin-arm.origin
	var b:=hand.origin-fore.origin
	var ray:=end.origin-arm.origin
	var d:=maxf(.001,ray.length())
	var along:=(a.length_squared()-b.length_squared()+d*d)/(2.*d)
	var middle:=arm.origin+ray.normalized()*along+a.slide(ray.normalized()).normalized()*sqrt(maxf(0.,a.length_squared()-along*along))
	arm.basis=Basis(Quaternion(a.normalized(),arm.origin.direction_to(middle)))*arm.basis
	fore.basis=Basis(Quaternion(b.normalized(),middle.direction_to(end.origin)))*fore.basis
	fore.origin=middle
	cuff.origin=middle.lerp(end.origin,.779)
	cuff.basis=rel.basis*cuff.basis
	var solved:=[arm,fore,cuff,end]
	for k in 4:
		var j:=joints[k]
		sk.set_bone_pose(j,sk.get_bone_global_pose(sk.get_bone_parent(j)).affine_inverse()*solved[k])
