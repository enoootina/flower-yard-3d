extends Node3D
## A non-interactive garden tabby. The indoor pet keeps its own adoption
## state. This one stays on the promenade and shares its baked model.
const Art=preload("res://scripts/tea_room_art.gd")
const WALK:=Vector3(-6.49,.081,2.13)
var step:=.0
var time:=.0
var fur:MeshInstance3D

func _ready()->void:
	name="Ginger"
	position=WALK
	rotation.y=-.83
	fur=Art.instance(self,Art.part("pet",0))
	Art.instance(fur,Art.part("tail",0),Vector3(0,.31,-.302))
	for k in 4:
		Art.instance(fur,Art.part("leg",0),Vector3(.138*(-1 if k%2 else 1),.213,(.177 if k<2 else -.177)))
	var patch:=PlaneMesh.new()
	patch.size=Vector2(.59,.98)
	var shadow:=ShaderMaterial.new()
	shadow.shader=preload("res://shaders/contact_shadow.gdshader")
	patch.material=shadow
	var foot:=Art.instance(self,patch,Vector3(0,.01,0))
	foot.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	scale=Vector3.ONE*.84

func tick(game,dt:float,tier:int,calm:bool)->void:
	visible=tier>0 and WALK.distance_squared_to(game.focus)<139.
	if not visible or calm:return
	time+=dt
	# Length of each step is tied to actual travel. Pause to watch nearby
	# feet and curl the tail without entering the queue or blocking a stall.
	var cycle:=time*.45
	var desired:=WALK+Vector3(1.71*sin(cycle),0,.473*sin(2.*cycle)+.28)
	var farmer:Vector3=game.player.position
	var away:=position-farmer
	away.y=0.
	if away.length_squared()<1.46:
		desired=farmer+away.normalized()*1.34
		desired.y=WALK.y
		desired.z=clampf(desired.z,1.52,3.54)
		desired.x=clampf(desired.x,-10.65,-4.41)
	var motion:Vector3=(desired-position).limit_length(dt*.94)
	position+=motion
	var speed:=minf(1.,motion.length()/maxf(dt*.68,.001))
	step+=motion.length()*12.
	var look:=motion if speed>.13 else -away
	if look.length_squared()>.00001:
		rotation.y=lerp_angle(rotation.y,atan2(look.x,look.z),1.-exp(-7.*dt))
	fur.get_child(0).rotation.z=.28*sin(time*3.13)
	fur.position.y=.019*absf(sin(step))*speed
	for k in 4:
		fur.get_child(k+1).rotation.x=.64*sin(step+(PI if k in [0,3] else 0.))*speed
