extends RefCounted
## One continuous phase for both legs, independent of the action clock.
## Mixer supplies the upper-body action. This layer runs before the arm IK.
const Rig=preload("res://scripts/hero_rig.gd")
const SCALE:=.936
var sk:Skeleton3D
var actor
var angle:=0.
var phase:=.0
var run:=.0
var stride:=1.4
var moving:=.0
var gesture:=.0
var torso:=Vector3.ZERO
var brake:=.0
var last_speed:=.0
var planting:=0
var names:=PackedStringArray()
var lower:=PackedByteArray()
var step_pose:={}
var blend_pose:={}
var step_distance:=.0

func setup(rig:Skeleton3D,body)->void:
	sk=rig
	actor=body
	for i in sk.get_bone_count():
		var label:=sk.get_bone_name(i)
		names.append(label)
		lower.append(1 if label=="hips" or "leg" in label or "foot" in label else 0)
	body.animator.mixer_applied.connect(compose)

func advance(delta:Vector3,dt:float,yaw_error:float)->void:
	var d:=Vector2(delta.x,delta.z).length()
	var v:=d/maxf(.0001,dt)
	var active:=v>.045
	var stopping:=not active and last_speed>.2
	planting=0
	if stopping:brake=minf(.088,last_speed*.016)
	brake=move_toward(brake,0.,dt*.38)
	last_speed=v
	angle=lerpf(angle,clampf(yaw_error,-1.,1.),1.-exp(-22.*dt))
	moving=move_toward(moving,1. if active else .0,dt*(12. if active else 8.))
	gesture=move_toward(gesture,1. if actor.acting else .0,dt*9.)
	if not active:return
	run=smoothstep(1.86,2.81,v)
	# Faster upgrades extend the airborne part, not the planted footprint.
	var walk:=clampf(.50+v*.49,.56,1.43)
	var sprint:=maxf(1.28+v*.31,v/(3.22*SCALE))
	stride=lerpf(walk,sprint,run)
	step_distance=stride*SCALE
	var next:=phase+d/step_distance
	if floori(phase*2.)!=floori(next*2.):planting=1 if floori(next*2.)%2==0 else -1
	phase=fposmod(next,1.)

func compose()->void:
	if not sk or not actor.animator.is_playing():return
	var mix:=smoothstep(.0,1.,moving)
	if mix>.0001:
		var mid:=run>.001 and run<.999
		var p:=Rig._pose(step_pose,"Run" if run>=.999 else "Walk",phase,stride)
		if mid:
			var p2:=Rig._pose(blend_pose,"Run",phase,stride)
			p=p.lerp(p2,run)
			var pelvis:Quaternion=step_pose.hips.slerp(blend_pose.hips,run)
			# Solve against one contact plane, avoiding interpolated knee angles.
			for side in [1.,-1.]:
				Rig._stride(step_pose,side,p,pelvis,fposmod(phase+(.0 if side>0. else .5),1.),false,stride,run)
		sk.set_bone_pose_position(0,sk.get_bone_pose_position(0).lerp(p,mix))
		for i in names.size():
			var weight:=mix if lower[i] else mix*(1.-gesture)
			if weight<.0001:continue
			var pose:Quaternion=step_pose[names[i]]
			if mid and (not lower[i] or names[i]=="hips"):pose=pose.slerp(blend_pose[names[i]],run)
			sk.set_bone_pose_rotation(i,sk.get_bone_pose_rotation(i).slerp(pose,weight))
	# Keep the boots on the plane. Lean and reach above the pelvis only.
	if torso.length_squared()>.000001 or absf(angle)+brake>.0001:
		var add:=torso+Vector3(brake,.15*angle,-.092*angle)
		for index in [1,2]:
			sk.set_bone_pose_rotation(index,Quaternion.from_euler(add*.5)*sk.get_bone_pose_rotation(index))
		sk.set_bone_pose_rotation(4,Quaternion.from_euler(Vector3(-.25*add.x,.31*angle,-.34*add.z))*sk.get_bone_pose_rotation(4))
