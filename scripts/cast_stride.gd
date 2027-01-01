extends RefCounted
## Bake the feet in floor coordinates once per costume. The animation player
## advances by distance travelled, so the support shoe stays put at any speed.
const Rig=preload("res://scripts/cast_rig.gd")
const SAMPLES:=96
const SIDES:=[".l",".r"]
const PATH:="Rig/Skeleton3D:"

var rig:Skeleton3D
var clip:=Animation.new()
var soles:Array[PackedVector3Array]=[PackedVector3Array(),PackedVector3Array()]
var stride:=.0
var stance:=.0
var compact:=false
var worker:=false
var lead:=0.
var toe_angle:=.0
var leg_depth:=1.

func bake(sk:Skeleton3D,mesh:Mesh,role:String,variant:int,idle:Animation,parcel:bool)->Animation:
	rig=sk
	worker=role!="customer"
	var style:=Rig.stride(role,variant)
	compact=style!=Rig.Stride.OPEN
	var size:=Rig.build(role,variant)
	var depth:=Rig.depth(size)
	var leg_scale:=.912*size.x/depth
	# The second heel must land before the first toe lifts. Fit a stride
	# to the costume rather than stretching the floating part of a step.
	stance=.521
	# Costumes use unequal depth and height scales. Work in a metric
	# frame so a slim character need not take two steps for one of a
	# broader visitor of the same height.
	leg_depth=lerpf(1.,leg_scale,.83 if compact else .95)
	var span:=(.680 if compact else .809)*leg_depth
	stride=span/stance
	lead=span*(.406 if compact else .391)
	toe_angle=.436 if compact else .611
	clip.length=1.
	clip.set_meta(&"travel",stride*depth)
	clip.loop_mode=Animation.LOOP_LINEAR
	# Clear offsets from actions on all joints, including the root and wrists.
	# Preserve the grip and curled hand from the corresponding standing pose.
	for i in idle.get_track_count():
		var path:=idle.track_get_path(i)
		if path.get_subname_count()!=1:continue
		var bone:=String(path.get_subname(0))
		var id:=rig.find_bone(bone)
		if id<0:continue
		if idle.track_get_type(i)==Animation.TYPE_POSITION_3D:
			clip.position_track_insert_key(track(bone,Animation.TYPE_POSITION_3D),0.,rig.get_bone_rest(id).origin)
		elif idle.track_get_type(i)==Animation.TYPE_ROTATION_3D:
			rotate(bone,.0,Basis(idle.rotation_track_interpolate(i,.0)))
	var data:=mesh.surface_get_arrays(0)
	var points:PackedVector3Array=data[Mesh.ARRAY_VERTEX]
	var ids:PackedInt32Array=data[Mesh.ARRAY_BONES]
	var weights:PackedFloat32Array=data[Mesh.ARRAY_WEIGHTS]
	# The two shoes can have different heel heights and toe springs.
	var lengths:=PackedFloat32Array()
	var support:Array[PackedVector3Array]=[]
	for j in 2:
		var foot:=rig.find_bone("foot"+SIDES[j])
		var ankle:=rig.get_bone_global_rest(foot).origin
		var knee:=rig.get_bone_global_rest(rig.get_bone_parent(foot)).origin
		var thigh:=rig.get_bone_global_rest(rig.find_bone("upperleg"+SIDES[j])).origin
		lengths.append(thigh.distance_to(knee)+knee.distance_to(ankle)-.00125)
		var sole:=PackedVector3Array()
		for i in points.size():
			if points[i].y>.075:continue
			for k in range(i*4,i*4+4):
				if ids[k]==foot and weights[k]>.999:sole.append(points[i]-ankle)
		soles[j]=sole
		# Retain a small set of possible contact points in bind space for
		# whole-body leans. Shared by every instance of the same costume.
		var patch:=PackedVector3Array()
		for p in sole:
			var at:=p+ankle
			if at.y<.03 and not patch.has(at):patch.append(at)
		support.append(patch)
	clip.set_meta(&"support",support)
	# Fit one smooth, periodic pelvis curve under the reach limits of both
	# feet. A local clamp at every frame would make the head bob abruptly.
	var high:=.589
	var feet_at:Array[Array]=[]
	for i in SAMPLES:
		var t:=float(i)/SAMPLES
		var phase:=TAU*t
		var pelvic:=pelvis(phase)
		var hips:=sway_point(phase)
		var feet:=[target(t,0),target(fposmod(t+.5,1.),1)]
		feet_at.append(feet)
		for j in 2:
			var joint:=pelvic*rig.get_bone_rest(rig.find_bone("upperleg"+SIDES[j])).origin
			var d:Vector3=feet[j].origin-hips-joint
			d.z/=leg_depth
			var limit:float=feet[j].origin.y-joint.y+sqrt(maxf(.0,lengths[j]*lengths[j]-d.x*d.x-d.z*d.z))
			high=minf(high,limit-hips.y)
	for i in SAMPLES+1:
		var t:=float(i)/SAMPLES
		var phase:=TAU*t
		var pelvic:=pelvis(phase)
		var hips:=sway_point(phase)+Vector3.UP*high
		var feet:=feet_at[i%SAMPLES]
		clip.position_track_insert_key(track("hips",Animation.TYPE_POSITION_3D),t,hips)
		rotate("hips",t,pelvic)
		var sway:=.046 if parcel else .09
		var torso:=Basis(Vector3.UP,sway*cos(phase-.11))*Basis(Vector3.RIGHT,.106 if worker else .034)
		rotate("spine",t,pelvic.inverse()*torso)
		rotate("chest",t,Basis(Vector3.BACK,.025*sin(phase-.16)))
		rotate("head",t,torso.inverse()*Basis(Vector3.RIGHT,.024+.012*sin(2.*phase-.4))*Basis(Vector3.UP,.026*cos(phase-.29)))
		for j in 2:
			var side:String=SIDES[j]
			solve_leg(t,side,hips,pelvic,feet[j])
			if parcel and j==1:continue
			var amplitude:=.41 if worker else .27
			if compact:amplitude*=.78
			var sign_side:=1. if j==0 else -1.
			# The shoulder counters the pelvis before the heel lands. Let
			# the forearm follow with a small delay rather than a rigid arc.
			var swing:=sign_side*amplitude*cos(phase+.094)
			for arm in ["upperarm","lowerarm"]:
				var name:String=arm+side
				var index:=idle.find_track(NodePath(PATH+name),Animation.TYPE_ROTATION_3D)
				var rest:=Basis(idle.rotation_track_interpolate(index,.0))
				if arm=="upperarm":
					rotate(name,t,Basis(Vector3.RIGHT,swing+(-.084 if worker else .022))*rest)
				else:
					rotate(name,t,Basis(Vector3.RIGHT,.12*swing+.047*sign_side*sin(phase-.18))*rest)
	return clip

func pelvis(phase:float)->Basis:
	return Basis(Vector3.UP,-.195*cos(phase-.08))*Basis(Vector3.BACK,-.031*sin(phase))

func sway_point(phase:float)->Vector3:
	return Vector3(.047*sin(phase+.047),-.013*cos(2.*phase-1.43),.0)

func track(bone:String,kind:Animation.TrackType)->int:
	var path:=NodePath(PATH+bone)
	var index:=clip.find_track(path,kind)
	if index<0:
		index=clip.add_track(kind)
		clip.track_set_path(index,path)
	return index

func rotate(bone:String,t:float,basis:Basis)->void:
	clip.rotation_track_insert_key(track(bone,Animation.TYPE_ROTATION_3D),t,basis.orthonormalized().get_rotation_quaternion())

func target(p:float,j:int)->Transform3D:
	var flight:=clampf((p-stance)/(1.-stance),.0,1.)
	# Heel, full sole, forefoot, toe. Keep the trailing shoe on the
	# ground as the leading heel begins accepting weight.
	var pitch:=-.068*(1.-smoothstep(.0,.112,p)+smoothstep(.58,.955,flight))
	pitch+=toe_angle*smoothstep(stance*.52,stance+.021,p)*(1.-smoothstep(.09,.66,flight))
	var roll:=Basis(Vector3.RIGHT,pitch)
	var bottom:=INF
	for v in soles[j]:bottom=minf(bottom,(roll*v).y)
	var pivot:=.244 if pitch>=.0 else -.097
	# Return with zero ground-relative velocity at lift-off and landing.
	var u:=clampf((flight-.016)/.968,.0,1.)
	var ramp:=.074
	var progress:=(u-ramp*.5)/(1.-ramp)
	if u<ramp:progress=u*u/(2.*ramp*(1.-ramp))
	if u>1.-ramp:progress=1.-(1.-u)*(1.-u)/(2.*ramp*(1.-ramp))
	var z:=lead+stride*(progress-p)+.1385*sin(pitch)+pivot*(1.-cos(pitch))
	var free:=minf(p-stance,1.-p)
	if p<.2:free=maxf(free,-p)
	var clearance:=.016*smoothstep(-.014,.009,free)
	clearance+=(.031 if worker else .027)*smoothstep(.0,.22,flight)*(1.-smoothstep(.27,.58,flight))

	return Transform3D(roll,Vector3(.135 if j==0 else -.135,.0028-bottom+clearance,z))

func solve_leg(t:float,side:String,hips:Vector3,pelvic:Basis,goal:Transform3D)->void:
	var thigh:=rig.find_bone("upperleg"+side)
	var a:=rig.get_bone_global_rest(thigh)
	var b:=rig.get_bone_global_rest(rig.find_bone("lowerleg"+side))
	var c:=rig.get_bone_global_rest(rig.find_bone("foot"+side))
	var start:=hips+pelvic*rig.get_bone_rest(thigh).origin
	var end:=goal.origin
	var extent:=end-start
	extent.z/=leg_depth
	var axis:=extent.normalized()
	var length:=extent.length()
	var ab:=b.origin-a.origin
	var bc:=c.origin-b.origin
	var reach:=(ab.length_squared()+length*length-bc.length_squared())/(2.*length)
	var arc:=axis*reach+Vector3.BACK.slide(axis).normalized()*sqrt(maxf(.0,ab.length_squared()-reach*reach))
	arc.z*=leg_depth
	var knee:=start+arc
	var upper:=Basis(Quaternion(ab.normalized(),(knee-start).normalized()))*a.basis
	var lower:=Basis(Quaternion(bc.normalized(),(end-knee).normalized()))*b.basis
	# Bring the knee and the ankle back to mesh coordinates. Preserve
	# both limb lengths in the same space where the shoes touch ground.
	clip.position_track_insert_key(track("lowerleg"+side,Animation.TYPE_POSITION_3D),t,upper.inverse()*(knee-start))
	clip.position_track_insert_key(track("foot"+side,Animation.TYPE_POSITION_3D),t,lower.inverse()*(end-knee))
	rotate("upperleg"+side,t,pelvic.inverse()*upper)
	rotate("lowerleg"+side,t,upper.inverse()*lower)
	rotate("foot"+side,t,lower.inverse()*goal.basis*c.basis)
