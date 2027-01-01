extends SkeletonModifier3D
## Leave an interaction's upper body to AnimationPlayer. When a worker
## cheers en route, only the legs keep sampling the interrupted stride.
## This modifier runs before props, wrist IK and head tracking.
var actor
var gait:Animation
var phase:=.0
var weight:=.0
var previous:=Vector3.ZERO
var position_tracks:=PackedInt32Array()
var rotation_tracks:=PackedInt32Array()
var bones:=PackedInt32Array()

func setup(visual,sk:Skeleton3D)->void:
	name="ActionStride"
	active=false
	actor=visual
	gait=actor.animator.get_animation(&"market/Walk" if actor.role=="customer" else &"Running_A")
	for bone in ["root","hips","upperleg.l","lowerleg.l","foot.l","upperleg.r","lowerleg.r","foot.r"]:
		var path:=NodePath("Rig/Skeleton3D:"+bone)
		bones.append(sk.find_bone(bone))
		position_tracks.append(gait.find_track(path,Animation.TYPE_POSITION_3D))
		rotation_tracks.append(gait.find_track(path,Animation.TYPE_ROTATION_3D))
	sk.add_child(self)

func begin()->void:
	if actor.acting:return
	var player:AnimationPlayer=actor.animator
	var walking:=player.current_animation in [&"market/Walk",&"market/Carry",&"Running_A"]
	phase=player.current_animation_position if walking else .0
	weight=1. if walking else .0
	previous=actor.global_position if actor.is_inside_tree() else Vector3.ZERO
	active=true

func _process_modification()->void:
	var delta:Vector3=actor.global_position-previous
	previous=actor.global_position
	var distance:=Vector2(delta.x,delta.z).length()
	if actor.acting:
		var walking:bool=actor.moving and distance>.00001 and distance<.65
		if walking:phase=fposmod(phase+distance/float(gait.get_meta(&"travel")),1.)
		weight=move_toward(weight,1. if walking else .0,9.*get_process_delta_time())
	else:
		# Keep the legs aligned until the player has blended out the action.
		if actor.moving:phase=actor.animator.current_animation_position
		weight=move_toward(weight,.0,5.*get_process_delta_time())
		if weight<=0.:active=false
	if weight<=0.:return
	var sk:=get_skeleton()
	var blend:=smoothstep(.0,1.,weight)
	for i in bones.size():
		var id:=bones[i]
		var pose:=sk.get_bone_rest(id)
		if position_tracks[i]>=0:pose.origin=gait.position_track_interpolate(position_tracks[i],phase)
		if rotation_tracks[i]>=0:pose.basis=Basis(gait.rotation_track_interpolate(rotation_tracks[i],phase))
		sk.set_bone_pose(id,sk.get_bone_pose(id).interpolate_with(pose,blend))
