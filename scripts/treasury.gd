extends Node3D
const Art = preload("res://scripts/market_art.gd")
const Badge = preload("res://scripts/market_badge.gd")
var pile: Array[Transform3D] = []
var glow:=OmniLight3D.new()
var radius:=1.12
var amount := 0
var coins := MultiMesh.new()
var coin := CylinderMesh.new()
signal collected
var signboard:Badge
var label:Label3D

func _ready() -> void:
	var box:=Art.new()
	box.slab(Vector3.UP*.13,1.58,1.13,.13,.10,Art.HONEY,Art.WALNUT)
	box.slab(Vector3.UP*.19,1.50,1.06,.06,.09,Art.CREAM,Art.HONEY)
	box.slab(Vector3.UP*.23,1.38,.94,.04,.07,Color("#34594b"),Art.WALNUT)
	for side in [-1,1]:
		box.shape("box",Vector3(.68*side,.31,0),Vector3(.10,.24,.98),Art.HONEY)
		box.shape("box",Vector3(.68*side,.435,0),Vector3(.12,.035,.99),Art.CREAM)
	box.shape("box",Vector3(0,.35,-.45),Vector3(1.38,.24,.10),Art.WALNUT)
	box.shape("box",Vector3(0,.69,-.55),Vector3(1.46,.60,.10),Art.WALNUT,Vector3(-.27,0,0))
	for x in [-.60,0,.60]:
		box.shape("box",Vector3(x,.69,-.545),Vector3(.095,.63,.13),Art.HONEY,Vector3(-.27,0,0))
	box.shape("box",Vector3(0,.26,.48),Vector3(1.40,.17,.10),Art.WALNUT)
	box.shape("box",Vector3(0,.33,.54),Vector3(.22,.15,.046),Art.CREAM)
	for wing in [-1,1]:
		box.shape("round",Vector3(wing*.71,.35,.32),Vector3(.07,.12,.19),Art.HONEY)
	Art.instance(self,box.finish())
	var brass:=StandardMaterial3D.new()
	brass.albedo_color=Color("#ffd35a")
	brass.metallic=.67
	brass.roughness=.26
	brass.emission_enabled=true
	brass.emission=Color("#e79b24")
	brass.emission_energy_multiplier=.23
	coin.top_radius= .16/3.
	coin.bottom_radius= .17/3.
	coin.height= .084/3.
	coin.radial_segments=24
	coin.rings=0
	coin.material=brass
	coins.transform_format=MultiMesh.TRANSFORM_3D
	coins.mesh=coin
	build_pile()
	coins.instance_count=pile.size()
	for i in pile.size():
		coins.set_instance_transform(i,pile[i])
	var stacks:=MultiMeshInstance3D.new()
	stacks.multimesh=coins
	add_child(stacks)
	signboard=Badge.new()
	signboard.setup(self,Vector3(0,1.02,-.20),2.18,.40,"Общая казна",.25)
	label=signboard.lettering
	add_child(glow)
	glow.position.y=.78
	glow.light_color=Color("#ffd77c")
	glow.light_energy=1.5
	glow.omni_range=2.2
	set_amount(amount)

func build_pile()->void:
	var rng:=RandomNumberGenerator.new()
	rng.seed=74319
	for layer in 8:
		var layer_coins:Array[Vector3]=[]
		var radius:=1.-layer*.107
		for row in range(-5,6):
			for col in range(-7,8):
				var x:=(col+.5*posmod(row+layer,2))*.091
				var z:=(row+.36*(layer%2))*.077
				if Vector2(x/.59,z/.36).length()>radius:continue
				layer_coins.append(Vector3(x+rng.randf_range(-.012,.012),.275+layer*.027+rng.randf_range(-.003,.003),z+rng.randf_range(-.010,.010)))
		layer_coins.sort_custom(func(a:Vector3,b:Vector3):return a.length_squared()<b.length_squared())
		for at in layer_coins:
			var tilt:=Vector3(rng.randf_range(-.23,.23),rng.randf_range(0,TAU),rng.randf_range(-.21,.21))
			pile.append(Transform3D(Basis.from_euler(tilt),at))

func slot(i:int)->Vector3:
	return pile[i].origin

func set_amount(value:int)->void:
	amount=maxi(0,value)
	glow.visible=amount>500
	coins.visible_instance_count=mini(coins.instance_count,ceili(amount/5.0))
	label.text="Общая казна" if amount==0 else "Казна · %d"%amount

func fly(start:Vector3,target:Node3D,offset:Vector3,rise:float,duration:float,delay:=0.)->void:
	var token:=Art.instance(self,coin,to_local(start))
	token.scale=Vector3.ONE*(4.1 if target==self else 2.45)
	var tween:=token.create_tween()
	if delay>0.:
		token.hide()
		tween.tween_interval(delay)
		tween.tween_callback(token.show)
	tween.tween_method(func(t:float):
		if not is_instance_valid(target):return
		token.global_position=start.lerp(target.global_position+offset,t)+Vector3.UP*(4.*t*(1.-t)*rise)
		token.rotation=Vector3(.44+t*PI*2.,t*PI,0),0.,1.,duration)
	tween.tween_callback(token.queue_free)

func deposit(origin:Vector3,value:int,delay:=0.)->void:
	if value<=0:return
	set_amount(amount+value)
	fly(origin+Vector3.UP*.8,self,slot(coins.visible_instance_count-1),1.60,.78,delay)

func collect(collector:Node3D)->int:
	if amount<=0 or global_position.distance_to(collector.global_position)>radius:return 0
	var payout:=amount
	for i in mini(9,coins.visible_instance_count):
		var index:=coins.visible_instance_count-1-i
		fly(to_global(slot(index)),collector,Vector3.UP*.83,.47,.23+i*.028)
	set_amount(0)
	collected.emit()
	return payout
