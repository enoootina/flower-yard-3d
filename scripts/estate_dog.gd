extends Node3D
const Art=preload("res://scripts/market_art.gd")
var nav:=NavigationAgent3D.new()
var body:MeshInstance3D
var phase:=0.
var destination:=Vector3.INF

func _ready()->void:
	var b:=Art.new()
	var coat:=Color("#ce8848")
	b.shape("round",Vector3(0,.31,0),Vector3(.35,.39,.62),coat)
	b.shape("round",Vector3(0,.52,.25),Vector3(.36,.37,.34),coat)
	b.shape("round",Vector3(0,.46,.43),Vector3(.23,.18,.20),Art.CREAM)
	b.shape("round",Vector3(0,.49,.51),Vector3(.12,.09,.07),Art.WALNUT)
	for x in [-.13,.13]:
		b.shape("round",Vector3(x,.63,.22),Vector3(.12,.24,.14),Art.WALNUT)
		b.shape("round",Vector3(x*.73,.55,.39),Vector3(.04,.04,.04),Art.WALNUT)
		for z in [-.16,.19]:b.shape("post",Vector3(x,.15,z),Vector3(.09,.26,.09),coat)
	b.shape("round",Vector3(0,.45,-.29),Vector3(.10,.36,.13),Art.CREAM,Vector3(-.58,0,0))
	body=Art.instance(self,b.finish())
	add_child(nav)
	nav.path_desired_distance=.17
	nav.target_desired_distance=.20

func approach(goal:Vector3,dt:float)->void:
	if position.distance_to(goal)<.28 or NavigationServer3D.map_get_iteration_id(nav.get_navigation_map())==0:
		body.position.y=0
		return
	if goal!=destination:
		destination=goal
		nav.target_position=goal
	var step:=nav.get_next_path_position()-position
	if step.length()<.015:return
	position+=step.limit_length(2.9*dt)
	rotation.y=lerp_angle(rotation.y,atan2(step.x,step.z),1.-exp(-12.*dt))
	phase+=dt*14.
	body.position.y=absf(sin(phase))*.065
