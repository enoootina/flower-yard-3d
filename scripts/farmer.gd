extends CharacterBody3D
const District=preload("res://scripts/district_art.gd")
const Models = preload("res://scripts/procedural_meshes.gd")
const Library = preload("res://scripts/model_library.gd")
const Visual = preload("res://scripts/character_visual.gd")
const CAPACITY := 15
const Art = preload("res://scripts/market_art.gd")
const BASKET_ORIGIN := Visual.PACK_ORIGIN
const WILLOW_SCALE := Visual.PACK_SCALE
const Peonies=preload("res://scripts/basket_peonies.gd")
const BASE_MOVE_SPEED := 4.8
signal harvested(kind:int)
var speed_tier:=0
var driving:="":
	set(value):
		driving=value
		# Tractor seats raise the rig above its own vehicle shadow.
		if footprint:footprint.visible=value!="tractor"
var pushing:=false
var grips:Array[Marker3D]=[]
const Cart=preload("res://scripts/handcart.gd")
var has_speed_boost:=false
signal inventory_changed(count: int)

var motion_input := Vector2.ZERO
var camera_yaw := 0.0
var look := Node3D.new()
var basket:MeshInstance3D
var pack_rig:Skeleton3D
var pack_bone:int
var pack_inverse:Transform3D
var pack_scale:Transform3D
var foot_phase:=0.
var steps:=preload("res://scripts/field_stride.gd").new()
var body := Visual.new()
var bundles: Array[Node3D] = []
var cut_arc:=MeshInstance3D.new()
var glints:MeshInstance3D
var shimmer:=1.0
var gather_bend:=Vector2.ZERO
var settle_time:=0.
var harvest_arms:Array[SkeletonIK3D]=[]
var harvest_tip:=Marker3D.new()
var cut_origin:=Vector3.ZERO
var reach_time:=0.
var working:=-1
var picking_up:=false
var pose_facing:=0.
var support_arm:=SkeletonIK3D.new()
var tracks:Array[MeshInstance3D]=[]
var track_cursor:=0
var stride_distance:=0.
var last_step:=Vector3.INF
var deflection := Vector3.ZERO
var spring_speed := Vector3.ZERO

const Ground=preload("res://scripts/field_ground.gd")
var paving:MeshInstance3D
var footprint:MeshInstance3D
var footprint_ink:ShaderMaterial
var left_boot:int
var right_boot:int

func setup_footing()->void:
	paving=get_node_or_null("../GardenFlagstones") as MeshInstance3D
	if not paving:return
	footprint=body.get_node("ContactShadow")
	footprint.visible=driving!="tractor"
	var plane:=PlaneMesh.new()
	plane.size=Vector2(1.09,1.66)
	footprint.mesh=plane
	footprint_ink=ShaderMaterial.new()
	footprint_ink.shader=preload("res://shaders/market_contact.gdshader")
	footprint.material_override=footprint_ink
	left_boot=pack_rig.find_bone("foot.l")
	right_boot=pack_rig.find_bone("foot.r")
	pack_rig.skeleton_updated.connect(shade_boots)

func align_floor(dt:float)->void:
	# Leave the capsule, speed and saved position on the navigation plane.
	# Basket, grip targets, clothing and the body ride over the kerb together.
	var ground:=Ground.level(paving,Vector2(position.x,position.z))
	var target:=ground-.001 if driving=="" else .0
	var amount:=.64*dt if position.distance_squared_to(last_step)<.25 else 1.
	look.position.y=move_toward(look.position.y,target,amount)
	footprint.position.y=ground+.004-look.position.y

func shade_boots()->void:
	if not is_instance_valid(footprint) or not footprint.is_inside_tree() or not footprint.is_visible_in_tree():return
	var local:=footprint.global_transform.affine_inverse()*pack_rig.global_transform
	var binds:=body.suit.skin
	var left:=local*pack_rig.get_bone_global_pose(left_boot)*binds.get_bind_pose(left_boot)
	var right:=local*pack_rig.get_bone_global_pose(right_boot)*binds.get_bind_pose(right_boot)
	footprint_ink.set_shader_parameter(&"left_heel",left*Vector3(.127,.003,-.088))
	footprint_ink.set_shader_parameter(&"left_toe",left*Vector3(.127,.003,.155))
	footprint_ink.set_shader_parameter(&"right_heel",right*Vector3(-.127,.003,-.088))
	footprint_ink.set_shader_parameter(&"right_toe",right*Vector3(-.127,.003,.155))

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
		if not look.is_visible_in_tree():return
		shimmer=0.
		cut_arc.show()
		glints.global_position=position+Vector3.UP*.35
		glints.show())
	# Reuse staggered bootprints. Stamps fade by shrinking into the ground, with
	# no transparent particles, allocation or growing trail during long runs.
	var imprint:=Models.new()
	imprint.shape("round",Vector3(0,0,.065),Vector3(.145,.012,.175),Color("#8c8467"))
	imprint.shape("round",Vector3(0,0,-.074),Vector3(.115,.012,.075),Color("#8c8467"))
	var mesh:=imprint.finish()
	for i in 12:
		var step:=Models.instance(get_parent(),mesh)
		step.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		step.hide()
		tracks.append(step)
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
	body.field_gaze()
	var rim:=Marker3D.new()
	look.add_child(rim)
	rim.position=BASKET_ORIGIN+Vector3(.44,.40,.22)*WILLOW_SCALE
	var bones:Skeleton3D=body.find_children("*","Skeleton3D",true,false)[0]
	pack_rig=bones
	setup_footing()
	steps.setup(bones,body)
	pack_bone=bones.find_bone("chest")
	pack_scale=Transform3D(Basis.from_scale(Vector3.ONE*Visual.PLAYER_SCALE),Vector3.ZERO)
	pack_inverse=(pack_scale*bones.get_bone_global_rest(pack_bone)).affine_inverse()
	look.add_child(harvest_tip)
	for side in ["l","r"]:
		var arm:=SkeletonIK3D.new()
		arm.root_bone="upperarm."+side
		arm.tip_bone="hand."+side
		bones.add_child(arm)
		arm.override_tip_basis=false
		arm.target_node=arm.get_path_to(harvest_tip)
		harvest_arms.append(arm)
	support_arm.root_bone="upperarm.l"
	support_arm.tip_bone="hand.l"
	bones.add_child(support_arm)
	support_arm.override_tip_basis=false
	support_arm.target_node=support_arm.get_path_to(rim)
	basket=Models.instance(look,Visual.basket_model(),BASKET_ORIGIN)
	basket.scale=WILLOW_SCALE
	look.visibility_changed.connect(sync_carry_visibility)

func sync_carry_visibility()->void:
	# Harvest goods fly in world coordinates, so hiding the rider alone
	# cannot hide them. End any in-flight pickup before changing maps.
	var shown:=look.is_visible_in_tree()
	for item in bundles:
		item.visible=shown
		if not shown:item.set_meta("flight",1.)
	if shown:
		# The dock and district code can set the destination after show().
		# Resolve the final position before drawing the first frame back.
		if not bundles.is_empty():restore_carry.call_deferred()
	else:
		for stamp in tracks:stamp.hide()
		shimmer=1.
		glints.hide()
		cut_arc.hide()

func restore_carry()->void:
	if is_inside_tree() and look.is_visible_in_tree():
		place_bundles(.0,.0,basket_carry(),Basis.IDENTITY)

func grip_cart(value:bool)->void:
	if pushing==value:return
	pushing=value
	velocity=Vector3.ZERO
	settle_time=0.
	reach_time=0.
	working=-1
	gather_bend=Vector2.ZERO
	support_arm.stop()
	body.rotation=Vector3.ZERO
	if grips.is_empty():
		for side in [1,-1]:
			var tip:=Marker3D.new()
			look.add_child(tip)
			tip.position=Cart.GRIP*Vector3(side,1,1)
			grips.append(tip)
	for i in 2:
		var arm:=harvest_arms[i]
		arm.stop()
		arm.override_tip_basis=value
		arm.target_node=arm.get_path_to(grips[i] if value else harvest_tip)
		arm.interpolation=1.
		if value:arm.start()
	preload("res://scripts/cart_hands.gd").attach(body,look,value)

func recalculate_player_speed()->float:
	return BASE_MOVE_SPEED * (1.0 + 0.25 * speed_tier) * (1.8 if has_speed_boost else 1.0)

func _physics_process(dt: float) -> void:
	var direction := Vector3(motion_input.x,0,motion_input.y).rotated(Vector3.UP,camera_yaw)
	var desired:=direction*recalculate_player_speed()*(1.4 if driving=="tractor" else 1.)
	var pace:=direction.length()
	var cart_turn:=0.
	if pushing:
		# Steer first. A 180° reversal pivots in place, never strafes or
		# coasts backwards. The joystick and camera supply only the heading.
		if pace>.01:
			var error:=angle_difference(look.rotation.y,atan2(direction.x,direction.z))
			cart_turn=clampf(error,-12.*dt,12.*dt)
			look.rotation.y+=cart_turn
		var forward:=look.global_basis.z
		var speed:=maxf(0.,desired.dot(forward))*.78
		speed=minf(speed,velocity.length()+dt*21.)
		# Check the path up to the front axle using the player capsule.
		# Turning is always possible, even when parked against a fence.
		if speed>.01 and test_move(global_transform,forward*(1.31+speed*dt)):speed=0.
		velocity=forward*speed
		pace=clampf(speed/BASE_MOVE_SPEED,0.,1.)
	else:
		var steering:=pace>.01 and driving==""
		if pace>.01:
			var heading:=atan2(direction.x,direction.z)
			var error:=angle_difference(look.rotation.y,heading)
			if steering and absf(error)>.39:
				body.look_at_point(global_position+direction.normalized()*2.2+Vector3.UP*1.35,.20)
			look.rotation.y+=clampf(error*(1.-exp(-19.*dt)),-16.*dt,16.*dt)
		if steering:
			# Check the stride before reversing. The old velocity first
			# comes to rest, then the new lead leg pushes off.
			var turn:=maxf(.0,look.basis.z.dot(direction.normalized()))
			var target_speed:=desired*(.09+.91*turn)
			var rate:=maxf(40.,recalculate_player_speed()*9.)
			velocity=velocity.move_toward(target_speed,rate*dt)
		else:velocity=desired
	move_and_slide()
	if paving:align_floor(dt)
	var travelled:=get_position_delta()
	if pushing:
		get_parent().market.daylife.align_cart(travelled.dot(look.global_basis.z),cart_turn)
	var motion:=Vector3.ZERO if driving=="tractor" else travelled
	pace=motion.length()/(maxf(.0001,dt)*BASE_MOVE_SPEED)
	if motion.length_squared()<.0000001:pace=0.
	var aim:=angle_difference(look.rotation.y,atan2(direction.x,direction.z)) if direction.length_squared()>.01 else .0
	body.locomotion(pace)
	steps.advance(motion,dt,aim)
	pace=minf(1.,pace)
	if driving!="":get_parent().machines.move_vehicle(dt)
	settle_time=maxf(0.,settle_time-dt)
	gather_bend=gather_bend.lerp(Vector2.ZERO,1.-exp(-8.*dt))
	steps.torso.x=.098 if pushing else gather_bend.y
	steps.torso.z=-gather_bend.x
	if support_arm.is_running():
		support_arm.interpolation=smoothstep(0.,.10,settle_time)*.86
		if settle_time<=0.:support_arm.stop()
	var settle:float=sin((1.-settle_time/.30)*PI)*settle_time/.30

	if last_step.is_finite():
		var distance_moved:=position.distance_to(last_step)
		if distance_moved<.5:stride_distance+=distance_moved
		elif distance_moved>9.:
			for mark in tracks:mark.hide()
			working=-1
	last_step=position
	for stamp in tracks:
		if stamp.visible:
			var life:=float(stamp.get_meta("life"))-dt
			stamp.set_meta("life",life)
			stamp.visible=life>0.
			stamp.scale=Vector3.ONE*maxf(.02,smoothstep(0.,.48,life))
	if steps.planting!=0 and pace>.08 and driving!="tractor" and look.is_visible_in_tree():
		stride_distance=0.
		var stamp:=tracks[track_cursor]
		var side:=float(steps.planting)
		track_cursor=(track_cursor+1)%tracks.size()
		stamp.global_position=global_position+look.basis.x*.093*side+look.basis.z*steps.contact_lead
		stamp.position.y=Ground.level(paving,Vector2(stamp.position.x,stamp.position.z))+.001
		stamp.rotation.y=look.rotation.y
		stamp.scale=Vector3.ONE
		var game=get_parent()
		var snow:bool=game.market.campaign.region==2 or game.climate.index()==3
		stamp.set_meta("life",3.3 if snow else .84)
		stamp.show()
	reach_time=maxf(0.,reach_time-dt)
	if reach_time>0.:
		var t:=1.-reach_time/.48
		var amount:=sin(t*PI)
		if working<0:
			var tuck:=smoothstep(.32,1.,t)
			harvest_tip.position=cut_origin.lerp(BASKET_ORIGIN+Vector3(signf(cut_origin.x)*.39,.46,0)*WILLOW_SCALE,tuck)+Vector3.UP*.206*amount
			steps.torso.y=signf(cut_origin.x)*.22*amount
		else:
			if pace<.02:look.rotation.y=lerp_angle(look.rotation.y,pose_facing,1.-exp(-18.*dt))
			var cooking:=working>5
			var turn:=Vector3(.158*cos(TAU*t),.087*sin(PI*t),.145*sin(TAU*t)) if cooking else Vector3(.20*cos(PI*t),.33*amount,0)
			var stretch:=smoothstep(.05,.73,t)
			var a:=1.-stretch if picking_up else stretch
			harvest_tip.position=Vector3(-.292,.826,.138).lerp(cut_origin,a)+turn
			steps.torso.y=-.22*amount
			steps.torso.x=(.146 if cooking else .323)*amount
	else:steps.torso.y=lerp_angle(steps.torso.y,0.,minf(1.,dt*10.))
	for arm in harvest_arms:
		if not pushing and arm.is_running():
			arm.interpolation=.75*sin(PI*reach_time/.48)
			if reach_time<=0.:arm.stop()
	foot_phase=fmod(foot_phase+minf(6.,get_real_velocity().length())*dt*3.65,TAU)
	var load_ratio:=float(bundles.size())/CAPACITY
	# Follow the chest in look space, including the lean during picking.
	# Basket hooks and collected goods keep the same transform.
	var carry:=basket_carry()
	var swing:=.022*pace*sin(foot_phase)
	var offset:=Vector3.UP*(.01*pace*sin(foot_phase)-.021*settle-.014*load_ratio)
	var sway:=Basis(Vector3.BACK,swing)
	basket.transform=carry*Transform3D(sway.scaled(WILLOW_SCALE),BASKET_ORIGIN+offset)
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
	if not bundles.is_empty():place_bundles(dt,settle,carry,sway)

func basket_carry()->Transform3D:
	return body.transform*pack_scale*pack_rig.get_bone_global_pose(pack_bone)*pack_inverse

func place_bundles(dt:float,settle:float,carry:Transform3D,sway:Basis)->void:
	for i in bundles.size():
		var item:=bundles[i]
		var slot:=carry_slot(i,int(item.get_meta("kind")))
		var tilt:=Basis.from_euler(Art.basket_tilt(i))
		var peony:int=item.get_meta("peony_slot",-1)
		if peony>=0 and peony!=i:
			item.mesh=Peonies.picked(i,slot*WILLOW_SCALE,tilt)
			item.set_meta("peony_slot",i)
		var rack:=basket.transform*slot
		var home:=look.to_global(rack)-Vector3.UP*.105*settle
		var layer:=float(i/5)
		home+=deflection.limit_length(.20)*(.15+.30*layer)
		var age := minf(1.0,float(item.get_meta("flight"))+dt/.43)
		item.set_meta("flight",age)
		var start: Vector3 = item.get_meta("start")
		item.global_position = start.lerp(home,smoothstep(0.,1.,age))+Vector3.UP*sin(age*PI)*.9
		item.basis=look.global_basis*(carry.basis*sway*tilt if peony>=0 else tilt)
		item.rotate(Vector3.RIGHT,deflection.z*.22)
		item.rotate(Vector3.BACK,-deflection.x*.22)

# A brief, non-blocking IK stroke. Travel and all recipe timers continue.
func work_pose(aim:Vector3,i:int,t:float)->void:
	if pushing:return
	pose_facing=atan2(aim.x,aim.z)
	body.look_at_point(global_position+aim+Vector3.UP*.94,.48)
	working=i
	picking_up=t==0.
	cut_origin=Vector3(-.305,.97 if i>5 else .566,.639)
	harvest_tip.position=cut_origin
	harvest_arms[0].stop()
	harvest_arms[1].start()
	reach_time=.48
	body.action(&"Interact")

static func carry_slot(i:int,kind:int)->Vector3:
	var slot:=Art.basket_slot(i,kind)
	slot.x*=1.38
	slot.z*=1.24
	slot.y=.32+(slot.y-.32)*1.20
	return slot

func collect(kind: int, from: Vector3) -> bool:
	if bundles.size()>=CAPACITY:
		return false
	var reach:=look.to_local(from)
	if kind<3 and driving=="" and not pushing:
		body.look_at_point(from,.36)
		working=-1
		harvest_tip.position=Vector3(clampf(reach.x,-.77,.77),.79,clampf(reach.z,-.22,.65))
		var hand:=0 if reach.x>0 else 1
		harvest_arms[1-hand].stop()
		harvest_arms[hand].start()
		cut_origin=harvest_tip.position
		reach_time=.48
	if driving=="" and not pushing:gather_bend=Vector2(reach.x,reach.z).limit_length(1.)*.32
	var pick:Mesh
	var peony:=-1
	if kind==0 and District.region_of(self)==0:
		peony=count_kind(0)
		pick=Peonies.picked(peony,carry_slot(peony,0)*WILLOW_SCALE,Basis.from_euler(Art.basket_tilt(peony)))
	elif kind>=0 and kind<3:
		pick=preload("res://scripts/folio.gd").model(26,8*District.region_of(self)+kind,.295)
	else:
		pick=District.goods(self,kind,true)
	var item:=Models.instance(get_parent(),pick)
	if peony>=0:item.set_meta("peony_slot",peony)
	if kind==7:
		var frame:=Art.new()
		frame.slab(Vector3.UP*.018,.36,.28,.05,.035,Art.HONEY,Art.WALNUT)
		for edge in [-1,1]:frame.shape("box",Vector3(edge*.17,.08,0),Vector3(.024,.14,.27),Art.WALNUT)
		Models.instance(item,frame.finish())
	item.global_position = from
	item.set_meta("kind",kind)
	item.set_meta("start",from)
	item.visible=look.is_visible_in_tree()
	item.set_meta("flight",.0 if item.visible else 1.)
	var index := 0
	while index<bundles.size() and int(bundles[index].get_meta("kind"))<=kind:
		index+=1
	bundles.insert(index,item)
	if OS.get_name()=="Android" and get_parent().market.campaign.profile.vibrate:
		Input.vibrate_handheld(15)
	if driving=="" and not pushing:body.action(&"Cheer" if bundles.size()==CAPACITY else &"Interact")
	inventory_changed.emit(bundles.size())
	return true

func count_kind(k:int) -> int:
	var result:=0
	for item in bundles:
		if int(item.get_meta("kind"))==k: result+=1
	return result

func unload(k:int,destination:Vector3,display:Node3D=null) -> bool:
	for i in bundles.size():
		var item:=bundles[i]
		if int(item.get_meta("kind"))!=k:continue
		bundles.remove_at(i)
		if driving=="" and not pushing:
			settle_time=.30
			body.look_at_point(destination,.4)
			support_arm.start()
			body.action(&"Interact")
			gather_bend=Vector2(.16,-.12)
		if display:
			# One rendered transfer: the display owns the flight from this exact slot.
			display.set_meta("arrival_origin",item.global_position)
			item.hide()
			item.queue_free()
			inventory_changed.emit(bundles.size())
			return true
		var tween:=item.create_tween()
		var start:=item.global_position
		var end:=destination+Vector3.UP*.48
		tween.tween_method(func(t:float):
			item.global_position=start.lerp(end,t)+Vector3.UP*.40*sin(PI*t)
			item.scale=Vector3.ONE*lerpf(1.,.74,t),0.,1.,.26)
		tween.tween_callback(item.queue_free)
		inventory_changed.emit(bundles.size())
		return true
	return false
