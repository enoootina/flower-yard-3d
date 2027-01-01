extends Node3D
## Ambient stage-one cast; routes use the clear aisles around each workstation.
const Visual:=preload("res://scripts/character_visual.gd")
var actor:=Visual.new()
var route: PackedVector3Array
var role: String
var stop:=0
var pause:=0.0

func setup(job: String, points: PackedVector3Array, delay: float) -> void:
	role=job
	route=points
	position=points[0]
	pause=delay
	add_child(actor)
	actor.dress(job)
	stop=1%route.size()

func _physics_process(dt: float) -> void:
	if pause>0:
		pause-=dt
		actor.locomotion(0)
		return
	var offset:=route[stop]-position
	if offset.length()<.04:
		actor.locomotion(0)
		actor.action(&"Cheer" if role=="customer" and stop==1 else &"Interact")
		pause=3.8 if role=="seller" else 2.4
		stop=(stop+1)%route.size()
		return
	var previous:=position
	position=position.move_toward(route[stop],dt*1.35)
	rotation.y=lerp_angle(rotation.y,atan2(offset.x,offset.z),1-exp(-8*dt))
	actor.locomotion(previous.distance_to(position)/(3.*maxf(dt,.00001)*actor.scale.z*scale.z))
