extends MultiMeshInstance3D
## Draw all sole prints with one draw call. Use distance travelled rather
## than frame count so a stationary character won't wear a hole in the snow.
const Art=preload("res://scripts/lakeside_art.gd")
const CAPACITY:=48
var stamps:=[]
var previous:=Vector3.INF
var side:=1.
var zone:=-9
var clock:=0.

func build()->void:
	name="SnowFootprints"
	cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var a:=Art.new()
	var ink:=Color("#89aabd")
	a.orb(Vector3(0,0,.055),.197,.009,.221,ink)
	a.orb(Vector3(0,0,-.093),.154,.009,.119,ink)
	for j in 3:
		a.shape("box",Vector3(0,.005,-.014+j*.055),Vector3(.128,.005,.024),ink.lightened(.27),Vector3(0,.21,0))
	multimesh=MultiMesh.new()
	multimesh.transform_format=MultiMesh.TRANSFORM_3D
	multimesh.mesh=a.finish()
	multimesh.instance_count=CAPACITY
	multimesh.visible_instance_count=0

func update(dt:float,at:Vector3,current_zone:int,enable:bool,detail:int)->void:
	if zone!=current_zone or not enable:
		previous=Vector3.INF
		stamps.clear()
		multimesh.visible_instance_count=0
		zone=current_zone
		hide()
	if not enable:return
	at.y=.081 if zone==-1 else .059
	if not previous.is_finite() or previous.distance_squared_to(at)>4.:
		previous=at
		return
	var stride:=at-previous
	if stride.length()>.47:
		var yaw:=atan2(stride.x,stride.z)
		side*=-1.
		stamps.append([at+Vector3.RIGHT.rotated(Vector3.UP,yaw)*side*.117,yaw+.099*side,clock])
		previous=at
	clock+=dt
	var capacity:int=CAPACITY if detail>0 else 16
	var lifetime:float=8. if detail>0 else 4.
	while stamps.size()>capacity or (not stamps.is_empty() and clock-stamps[0][2]>=lifetime):stamps.pop_front()
	for i in stamps.size():
		var row:Array=stamps[i]
		var strength:=smoothstep(.0,2.,lifetime-clock+row[2])
		var axis:=Basis(Vector3.UP,row[1])*Basis.from_scale(Vector3(strength,1.,strength))
		multimesh.set_instance_transform(i,Transform3D(axis,row[0]))
	multimesh.visible_instance_count=stamps.size()
	visible=not stamps.is_empty()
