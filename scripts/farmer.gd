extends CharacterBody3D
const Models = preload("res://scripts/procedural_meshes.gd")
const Library = preload("res://scripts/model_library.gd")
const Visual = preload("res://scripts/character_visual.gd")
const CAPACITY := 15
const Art = preload("res://scripts/market_art.gd")
const CARGO_SCALE := 1.75
const BASE_MOVE_SPEED := 4.8
signal harvested(kind:int)
var speed_tier:=0
var has_speed_boost:=false
signal inventory_changed(count: int)

var motion_input := Vector2.ZERO
var camera_yaw := 0.0
var look := Node3D.new()
var body := Visual.new()
var bundles: Array[Node3D] = []
var cut_arc:=MeshInstance3D.new()
var glints:MeshInstance3D
var shimmer:=1.0
var deflection := Vector3.ZERO
var spring_speed := Vector3.ZERO

func _ready() -> void:
	var stroke:=Models.new()
	for i in 12:
		var a:float=lerpf(-1.22,1.22,i/12.)
		var b:float=lerpf(-1.22,1.22,(i+1)/12.)
		var inner:=Vector3(sin(a),0,cos(a))*.96
		var outer:=inner*(1.+.13*sin(PI*i/12.))
		var next_inner:=Vector3(sin(b),0,cos(b))*.96
		var next_outer:=next_inner*(1.+.13*sin(PI*(i+1)/12.))
		stroke.triangle(inner,next_outer,outer,Color("#fff8cb"))
		stroke.triangle(inner,next_inner,next_outer,Color("#dbffaf"))
	cut_arc.mesh=stroke.finish()
	cut_arc.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	look.add_child(cut_arc)
	cut_arc.position.y=.48
	cut_arc.hide()
	var streak:=Models.new()
	for i in 7:
		var a:=i*TAU/7.
		var at:=Vector3(.42*cos(a),.12*sin(2*a),.42*sin(a))
		streak.shape("round",at,Vector3(.10,.045,.18),Color("#ffe09a") if i%2 else Color("#bcf290"),Vector3(.45,a,.35))
	glints=Models.instance(get_parent(),streak.finish())
	glints.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	glints.hide()
	harvested.connect(func(_kind:int):
		shimmer=0.
		cut_arc.show()
		glints.global_position=position+Vector3.UP*.35
		glints.show())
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
	body.dress("farmer")
	Models.instance(look,Art.model("basket"),Vector3(0,.55,-.58))

func recalculate_player_speed()->float:
	return BASE_MOVE_SPEED * (1.0 + 0.25 * speed_tier) * (1.8 if has_speed_boost else 1.0)

func _physics_process(dt: float) -> void:
	var direction := Vector3(motion_input.x,0,motion_input.y).rotated(Vector3.UP,camera_yaw)
	velocity = direction * recalculate_player_speed()
	move_and_slide()
	var pace := direction.length()
	if pace>0.01:
		look.rotation.y = lerp_angle(look.rotation.y,atan2(direction.x,direction.z),1-exp(-14*dt))
	body.locomotion(pace)
	var target := -get_real_velocity()*.058
	spring_speed += ((target-deflection)*65.0-spring_speed*12.0)*dt
	deflection += spring_speed*dt
	if shimmer<1.:
		shimmer=minf(1.,shimmer+dt/.36)
		glints.scale=Vector3.ONE*(.45+shimmer)
		glints.position.y=.35+.26*sin(shimmer*PI)
		glints.visible=shimmer<.92
		cut_arc.rotation.y=lerpf(-.82,.82,shimmer)
		cut_arc.visible=shimmer<.78
	var heights:=[.80,.80]
	var primary_kind:int=int(bundles[0].get_meta("kind")) if not bundles.is_empty() else -1
	var split:=not bundles.is_empty() and int(bundles.back().get_meta("kind"))!=primary_kind
	for i in bundles.size():
		var item:=bundles[i]
		var kind:int=int(item.get_meta("kind"))
		var lane:=0 if kind==primary_kind else 1
		var f:=clampf(float(heights[lane])/6.,0.,1.)
		var x:float=(-.33 if lane==0 else .33) if split else 0.
		var rack:=Vector3(x+.024*sin(i*1.7),heights[lane],-.86)
		heights[lane]+=.42 if kind<4 else .53
		rack=rack.rotated(Vector3.UP,look.rotation.y)
		var home:=position+rack+deflection.limit_length(.42)*f*f
		var age := minf(1.0,float(item.get_meta("flight"))+dt/.43)
		item.set_meta("flight",age)
		var start: Vector3 = item.get_meta("start")
		item.global_position = start.lerp(home,age)+Vector3.UP*sin(age*PI)*.9
		item.rotation = Vector3(deflection.z*f*.6,look.rotation.y+.20*sin(i*1.74),-deflection.x*f*.6)

func collect(kind: int, from: Vector3) -> bool:
	if bundles.size()>=CAPACITY:
		return false
	var item:=Models.instance(get_parent(),Art.model(("sheaf%d" if kind<3 else "cargo%d")%kind))
	item.scale = Vector3.ONE*CARGO_SCALE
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
	body.action(&"Cheer" if bundles.size()==CAPACITY else &"Interact")
	inventory_changed.emit(bundles.size())
	return true

func count_kind(k:int) -> int:
	var result:=0
	for item in bundles:
		if int(item.get_meta("kind"))==k: result+=1
	return result

func unload(k:int,destination:Vector3) -> bool:
	for i in bundles.size():
		var item:=bundles[i]
		if int(item.get_meta("kind"))!=k:continue
		bundles.remove_at(i)
		var tween:=item.create_tween()
		tween.tween_property(item,"global_position",destination+Vector3.UP*.48,.18)
		tween.parallel().tween_property(item,"scale",Vector3.ONE,.18)
		tween.tween_callback(item.queue_free)
		inventory_changed.emit(bundles.size())
		return true
	return false
