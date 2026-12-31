extends Node3D
## A non-interactive garden tabby. The indoor pet keeps its own adoption
## state. This one visits the loading dock and shares its baked model.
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
	patch.size=Vector2(.748,1.08)
	var shadow:=ShaderMaterial.new()
	shadow.shader=preload("res://shaders/contact_shadow.gdshader")
	patch.material=shadow
	var foot:=Art.instance(self,patch,Vector3(0,.039,0))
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
	# Take the side path to the conservatory when the farmer walks there.
	# This is a visual companion only, with no collision or trade events.
	var near_house:=farmer.x< -6.13 and farmer.x> -10.77 and farmer.z< -2.91 and farmer.z> -7.52
	if near_house:
		desired=Vector3(clampf(farmer.x+.97+.216*sin(cycle),-8.28,-7.16),.017,clampf(farmer.z-.297+.16*cos(cycle),-5.06,-3.592))
	if near_house and position.z>-.28:desired=Vector3(-9.75,.026,-.46)
	elif near_house and position.z> -3.48:desired=Vector3(-9.38,.026,-3.57)
	elif not near_house and position.z< -2.98:desired=Vector3(-9.38,.026,-2.91)
	elif not near_house and position.z<.17:desired=Vector3(-9.75,.026,.29)
	var motion:Vector3=(desired-position).limit_length(dt*(2.45 if near_house else 1.17))
	position+=motion
	var speed:=minf(1.,motion.length()/maxf(dt*.68,.001))
	step+=motion.length()*12.
	var look:=motion if speed>.35 else -away+Vector3.BACK*(.41 if near_house else 0.)
	if look.length_squared()>.00001:
		rotation.y=lerp_angle(rotation.y,atan2(look.x,look.z),1.-exp(-7.*dt))
	fur.get_child(0).rotation.z=.28*sin(time*3.13)
	fur.position.y=.019*absf(sin(step))*speed
	for k in 4:
		fur.get_child(k+1).rotation.x=.64*sin(step+(PI if k in [0,3] else 0.))*speed
