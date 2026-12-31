extends Node3D
## Same silhouette, collar and soft folded ears as Tofu indoors. Reuse all
## six meshes. Animation follows distance travelled along the existing path.
const Art=preload("res://scripts/tea_room_art.gd")
var nav:=NavigationAgent3D.new()
var body:MeshInstance3D
var phase:=0.
var destination:=Vector3.INF
var wag:=0.
var legs:Array[MeshInstance3D]=[]
var tail:MeshInstance3D

func _ready()->void:
	body=Art.instance(self,Art.part("pet",1))
	body.scale=Vector3.ONE*.89
	tail=Art.instance(body,Art.part("tail",1),Vector3(0,.31,-.302))
	for k in 4:
		var hip:=Vector3(.138*(-1 if k%2 else 1),.213,(.177 if k<2 else -.177))
		legs.append(Art.instance(body,Art.part("leg",1),hip))
	add_child(nav)
	nav.path_desired_distance=.17
	nav.target_desired_distance=.20

func approach(goal:Vector3,dt:float)->void:
	var stride:=Vector3.ZERO
	if position.distance_to(goal)>=.28 and NavigationServer3D.map_get_iteration_id(nav.get_navigation_map())!=0:
		if goal!=destination:
			destination=goal
			nav.target_position=goal
		var step:=nav.get_next_path_position()-position
		if step.length()>=.015:
			stride=step.limit_length(2.9*dt)
			position+=stride
			rotation.y=lerp_angle(rotation.y,atan2(step.x,step.z),1.-exp(-12.*dt))
	var calm:bool=get_parent().campaign.profile.calm
	var speed:=.0 if calm else minf(1.,stride.length()/maxf(dt*2.,.001))
	phase=fposmod(phase+stride.length()*9.6,TAU)
	wag=fposmod(wag+dt*(6.+speed*6.),TAU)
	body.position.y=absf(sin(phase))*.035*speed
	tail.rotation.z=.0 if calm else .36*sin(wag)
	for k in 4:
		legs[k].rotation.x=sin(phase+(PI if k in [0,3] else 0.))*.61*speed
