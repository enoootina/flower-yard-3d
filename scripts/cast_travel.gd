extends SkeletonModifier3D
## Carry a visitor's belongings relative to the animated rib cage.
## Only the supporting arm(s) override the locomotion clip.
const FOLIO:=[9,11,10,8,12,13,14,15,16,17,18,19]
const Portrait=preload("res://scripts/cast_pose.gd")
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
	if not patterns.has(id):
		modifier.fit(sk,id)
		patterns[id]=[modifier.carrying,modifier.joints,modifier.poses,modifier.item_rest,modifier.needs_left]
	else:
		var record:Array=patterns[id]
		modifier.carrying=record[0]
		modifier.joints=record[1]
		modifier.poses=record[2]
		modifier.item_rest=record[3]
		modifier.needs_left=record[4]
		visual.suit.skin=modifier.carrying
	modifier.is_cane=id==19
	modifier.object=Props.make(id)
	visual.socket(sk,"chest").add_child(modifier.object)
	modifier.object.transform=modifier.item_rest
	for part in modifier.object.find_children("*","MeshInstance3D",true,false):
		modifier.meshes.append(part)
	visual.keepsake=modifier
	sk.add_child(modifier)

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
		8:Vector3(-.345,1.075,.216),9:Vector3(-.041,1.025,.274),10:Vector3.ZERO,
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
		pose.item.basis=Basis(Vector3(.99,0,0),Vector3(.072,.955,-.127),Vector3(0,0,1.)).scaled(Vector3.ONE*ratio)
	var sides:=[1] if id in [11,16,18] else [-1]
	if id in [10,11,12,13,14,15,18]:sides=[-1,1]
	needs_left=1 in sides

	var front:=Vector3.BACK
	match id:
		8,16,17,19:
			var side:int=sides[0]
			var ridge:Vector3={8:Vector3(0,.023,.032),16:Vector3(0,.018,.032),17:Vector3(0,.031,.049),19:Vector3(-.007,.032,.036)}[id]
			var pitch:=.57 if id in [8,17] else .46
			pose.hold(side,ridge,Vector3(-.08*side,-pitch,1.),Vector3(0,1.,pitch),1.97,.83 if id==19 else .28,pose.item)
		9:pose.hold(-1,Vector3(.012,.008,.033),Vector3(.95,.11,.15),front,.48,.54,pose.item)
		10:
			# The gloves meet above the skirt. The left hand rests on the right.
			pose.hold(-1,Vector3(.006,.938*pose.tall,.235),Vector3(.79,-.56,.14),front,.47,.21)
			pose.hold(1,Vector3(.036,.911*pose.tall,.267),Vector3(-.83,-.52,.08),front,.49,.27)
		11:
			pose.hold(-1,Vector3(-.305,.957*pose.tall,.252),Vector3(.86,-.38,.33),Vector3(-.48,.21,.94),1.51,.49)
			pose.hold(1,Vector3(-.055,-.023,.011),Vector3(.66,.09,.75),Vector3.DOWN,.11,.02,pose.item)
		12:
			pose.hold(1,Vector3(.172,.828*pose.tall,.103),Vector3(-.32,-.96,-.12),Vector3(.58,.14,.95),.54,.38)
			pose.hold(-1,Vector3(.015,.002,.006),Vector3(.65,.21,.83),Vector3(-.51,.0,.94),.87,.69,pose.item)
		13:
			pose.hold(1,Vector3(.389,1.276*pose.tall,.124),Vector3(.87,.41,.29),Vector3(.35,-.84,.24),.32,.19)
			pose.hold(-1,Vector3(.0,.004,.038),Vector3(.97,.24,.28),front,1.9,.98,pose.item)
		14,15:pose.hands()
		18:
			pose.hold(-1,Vector3(-.188,.901*pose.tall,.118),Vector3(.74,-.62,.28),front,.61,.41)
			pose.hold(1,Vector3(.085,.042,.129),Vector3(-.15,-.92,.28),front,1.41,.83,pose.item)
	for side in sides:
		for part in ["upperarm","lowerarm","wrist","hand"]:
			var n:=sk.find_bone(part+(".r" if side<0 else ".l"))
			joints.append(n)
			poses.append(sk.get_bone_pose(n))
	item_rest=(pose.rig*sk.get_bone_global_pose(sk.find_bone("chest"))).affine_inverse()*pose.item
	for i in saved.size():sk.set_bone_pose(i,saved[i])

func available()->bool:
	if actor.acting or actor.has_package:return false
	if not guest:return true
	if guest.purchased or guest.drinking or guest.has_node("Stroller") or guest.has_node("Puppy") or guest.has_node("Junior"):return false
	if needs_left and guest.get_meta(&"rain_canopy",false):return false
	return true

func _process_modification()->void:
	var show_item:=available()
	if show_item!=object.visible:
		object.visible=show_item
		actor.suit.skin=carrying if show_item else normal
	if not show_item:return
	var sk:=get_skeleton()
	if is_cane:
		# Keep the brass tip clear of the pavement as the chest sways.
		# Pivot at the handle; only the shaft length needs a correction.
		var chest:Transform3D=actor.global_transform.affine_inverse() * sk.global_transform * sk.get_bone_global_pose(sk.find_bone("chest"))
		var local:Transform3D=item_rest
		var handle:Transform3D=chest*local
		var lift:=.014+maxf(.0,handle.origin.y-.838)*.48
		local.basis.y*=clampf((handle.origin.y-lift)/maxf(.1,handle.basis.y.y*.838),.76,1.19)
		object.transform=local
	for i in joints.size():sk.set_bone_pose(joints[i],poses[i])
