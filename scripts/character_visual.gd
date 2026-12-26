extends Node3D
## Shared animation controller. The owning actor supplies speed and discrete actions.
const Models := preload("res://scripts/procedural_meshes.gd")
const CAST := {"farmer":"Rogue","gatherer":"Mage","porter":"Barbarian","seller":"Knight","customer":"Rogue_Hooded"}
static var hat: Mesh
var animator: AnimationPlayer
var moving := false
var acting := false

func dress(role: String) -> void:
	var scene: PackedScene=load("res://assets/models/characters/%s.glb"%CAST[role])
	var rig: Node3D=scene.instantiate()
	add_child(rig)
	rig.scale=Vector3.ONE*.80
	animator=rig.find_children("*","AnimationPlayer",true,false)[0]
	for clip in [&"Idle",&"Running_A",&"Interact",&"Cheer"]:
		var animation:=animator.get_animation(clip)
		animation.loop_mode=Animation.LOOP_LINEAR if clip in [&"Idle",&"Running_A"] else Animation.LOOP_NONE
	animator.animation_finished.connect(_finished)
	animator.play(&"Idle")
	if role in ["farmer","gatherer"]:
		var skeleton: Skeleton3D=rig.find_children("*","Skeleton3D",true,false)[0]
		var socket:=BoneAttachment3D.new()
		skeleton.add_child(socket)
		socket.bone_name="head"
		if not hat:
			var straw:=Models.new()
			straw.shape("round",Vector3.ZERO,Vector3(1.56,.14,1.43),Color("#e9b766"))
			straw.shape("round",Vector3.UP*.14,Vector3(1.03,.50,.91),Color("#f9d991"))
			straw.shape("post",Vector3.UP*.09,Vector3(1.04,.10,.95),Color("#ae674c"))
			hat=straw.finish()
		Models.instance(socket,hat,Vector3(0,.82,0))

func locomotion(speed: float) -> void:
	moving=speed>.035
	if not acting:
		var clip:=&"Running_A" if moving else &"Idle"
		if animator.current_animation!=clip: animator.play(clip,.17)
		animator.speed_scale=clampf(speed,.60,1.2) if moving else 1.0

func action(clip: StringName) -> void:
	if acting and (animator.current_animation==clip or animator.current_animation==&"Cheer"): return
	acting=true
	animator.speed_scale=1.0
	animator.play(clip,.13)

func _finished(_clip: StringName) -> void:
	acting=false
	locomotion(1 if moving else 0)
