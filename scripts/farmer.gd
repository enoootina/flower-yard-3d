extends CharacterBody3D
const Models = preload("res://scripts/procedural_meshes.gd")
const CAPACITY := 15
const SPEED := 4.8
signal inventory_changed(count: int)

var motion_input := Vector2.ZERO
var camera_yaw := 0.0
var look := Node3D.new()
var body := Node3D.new()
var legs: Array[MeshInstance3D] = []
var bundles: Array[MeshInstance3D] = []
var blooms: Array[Mesh] = []
var phase := 0.0
var deflection := Vector3.ZERO
var spring_speed := Vector3.ZERO

func _ready() -> void:
	motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	var collider := CollisionShape3D.new()
	var shape := CapsuleShape3D.new()
	shape.radius = 0.29
	shape.height = 1.4
	collider.shape = shape
	collider.position.y = .7
	add_child(collider)
	add_child(look)
	look.add_child(body)
	Models.instance(body,Models.new().farmer())
	var shoe := Models.new().boot_model()
	for side in [-1,1]:
		legs.append(Models.instance(look,shoe,Vector3(side*.15,0,0)))

func _physics_process(dt: float) -> void:
	var direction := Vector3(motion_input.x,0,motion_input.y).rotated(Vector3.UP,camera_yaw)
	velocity = direction * SPEED
	move_and_slide()
	var pace := direction.length()
	if pace>0.01:
		look.rotation.y = lerp_angle(look.rotation.y,atan2(direction.x,direction.z),1-exp(-14*dt))
	phase += pace*dt*14
	body.position.y = abs(sin(phase))*.048*pace
	for i in legs.size():
		var step := sin(phase+PI*i)*pace
		legs[i].position.z = step*.14
		legs[i].position.y = maxf(step,0)*.09
		legs[i].rotation.x = step*.34
	var target := -get_real_velocity()*.058
	spring_speed += ((target-deflection)*65.0-spring_speed*12.0)*dt
	deflection += spring_speed*dt
	for i in bundles.size():
		var item := bundles[i]
		var f := float(i+1)/CAPACITY
		var rack := Vector3(0,.93+i*.145,-.33).rotated(Vector3.UP,look.rotation.y)
		var home := position+rack+deflection*f*f
		var age := minf(1.0,float(item.get_meta("flight"))+dt/.43)
		item.set_meta("flight",age)
		var start: Vector3 = item.get_meta("start")
		item.global_position = start.lerp(home,age)+Vector3.UP*sin(age*PI)*.9
		item.rotation = Vector3(deflection.z*f*.6,i*1.7,-deflection.x*f*.6)

func collect(kind: int, from: Vector3) -> bool:
	if bundles.size()>=CAPACITY:
		return false
	var item := Models.instance(get_parent(),blooms[kind])
	item.scale = Vector3.ONE*1.4
	item.global_position = from
	item.set_meta("kind",kind)
	item.set_meta("start",from)
	item.set_meta("flight",0.0)
	var index := 0
	while index<bundles.size() and int(bundles[index].get_meta("kind"))<=kind:
		index+=1
	bundles.insert(index,item)
	if OS.get_name()=="Android":
		Input.vibrate_handheld(15)
	inventory_changed.emit(bundles.size())
	return true
