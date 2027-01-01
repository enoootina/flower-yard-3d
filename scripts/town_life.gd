extends Node3D
## Leisure scenes stay outside customer and navigation arrays. Rain accessories
## are pooled and follow real hand sockets. All motion is deterministic.
const Human=preload("res://scripts/character_visual.gd")
const Wild=preload("res://scripts/wildlife.gd")
const Art=preload("res://scripts/heirloom.gd")
const BENCH:=Vector3(-11.43,.04,16.30)
const LAWN:=Vector3(-11.49,.045,12.5)
const COLORS:=[Color("#d63463"),Color("#3a8fc1"),Color("#f4ac33"),Color("#299281"),Color("#8968ad")]
const WHITE:=Color("#fff3cc")
const INK:=Color("#374455")
static var models:={}
var game
var m
var elapsed:=0.
var pending:=0.
var check_rain:=0.
var rainy:=false
var umbrellas:Array=[]
var park:=Node3D.new()
var sitting:Human
var legs:Array=[]
var bag:MeshInstance3D
var bag_grip:Marker3D
var seat_offset:=.0
var meadow:=Node3D.new()
var children:Array[Human]=[]
var butterfly:MeshInstance3D
var portraits:=Node3D.new()
var photographer:Human
var traveller:Human
var camera_prop:MeshInstance3D
var flash:MeshInstance3D
var shutter_count:=0
var posing:=false
var last_pose:=-1.
var seated:=0.
var umbrellas_open:=0

static func mesh(key:String,id:=0)->Mesh:
	var code:=key+str(id)
	if models.has(code):return models[code]
	var art:=Art.new()
	match key:
		"canopy":
			var dye:Color=COLORS[id]
			# Twelve fabric panels have separate ribs, scallops and a brass tip.
			for i in 12:
				var a:=i*TAU/12.
				var b:=(i+1)*TAU/12.
				var direction:=Vector3(cos(a),0,sin(a))
				var end:=Vector3(cos(b),0,sin(b))
				var center:=Vector3.UP*.247
				var inner:=direction*.352+Vector3.UP*.183
				var outer:=direction*.588
				var next:=end*.352+Vector3.UP*.183
				var last:=end*.588
				var tint:=dye if i%2 else dye.lightened(.18)
				art.triangle(center,inner,next,tint)
				art.quad(inner,outer,last,next,tint)
				art.quad(next,last,outer,inner,tint.darkened(.13))
				art.triangle(next,inner,center,tint.darkened(.13))
				art.rod(inner,outer,.016,dye.darkened(.24))
				art.rod(center,inner,.011,dye.darkened(.24))
				art.orb(outer,.065,.064,.065,WHITE)
				art.rod(outer,last,.035,WHITE)
			art.shape("post",Vector3.UP*.04,Vector3(.048,.462,.048),INK)
			art.orb(Vector3.UP*.284,.094,.114,.094,Art.GOLD)
		"shaft":
			art.rod(Vector3.DOWN*.5,Vector3.UP*.5,.034,INK)
		"grip":
			art.orb(Vector3.ZERO,.081,.224,.081,Art.WOOD)
			art.orb(Vector3(-.044,-.111,0),.14,.074,.075,Art.DARK)
		"camera":
			art.soft(Vector3.ZERO,.475,.308,.187,.047,INK)
			art.soft(Vector3.UP*.119,.487,.069,.197,.025,Art.GOLD)
			art.soft(Vector3(-.12,.199,0),.125,.089,.125,.02,INK)
			for i in 3:
				var radius:float=[.236,.195,.165][i]
				art.shape("post",Vector3(0,0,.117+.056*i),Vector3(radius,.071,radius),[Art.GOLD,INK,Color("#4c9ba9")][i],Vector3(PI*.5,0,0))
			art.orb(Vector3(.043,.024,.262),.059,.063,.029,WHITE)
			art.soft(Vector3(0,.01,-.106),.31,.155,.046,.017,Color("#86bac8"))
			art.soft(Vector3(-.127,.204,.063),.11,.083,.045,.02,WHITE)
		"glint":
			for i in 4:art.orb(Vector3.ZERO,.082,.66 if i%2==0 else .44,.075,WHITE,Vector3(0,0,i*PI*.25))
			art.orb(Vector3.ZERO,.214,.214,.214,WHITE)
		"bag":
			art.soft(Vector3(0,-.214,0),.428,.39,.33,.06,Art.WOOD)
			art.soft(Vector3(0,-.068,0),.434,.066,.347,.03,Art.BERRY)
			for side in [-1,1]:
				art.rod(Vector3(.139*side,-.04,0),Vector3(0,.105,0),.032,Art.DARK)
			art.rosette(0,Vector3(.104,.041,.007),.438,true)
			art.rosette(1,Vector3(-.105,.036,-.006),.417,true)
		"lawn":
			for i in 15:
				var side:=1. if i%2 else -1.
				var pos:=Vector3(side*.859,.006,-1.34+.188*i)
				art.orb(pos,.22,.115,.274,Art.LEAF)
				if i%3:art.rosette(i%3,pos+Vector3.UP*.082,.22,true)
	models[code]=art.finish()
	return models[code]

func person(parent:Node3D,outfit:int,at:Vector3)->Human:
	var actor:=Human.new()
	parent.add_child(actor)
	actor.position=at
	actor.dress("customer",outfit)
	return actor

func setup(owner_game)->void:
	game=owner_game
	m=game.market
	name="TownLife"
	game.add_child(self)
	add_child(park)
	add_child(meadow)
	add_child(portraits)
	park.position=BENCH
	meadow.position=LAWN
	portraits.position=game.fountain_view.position
	park.rotation.y=.945
	Art.instance(park,Art.piece("bench",m.campaign.region))
	Art.instance(meadow,mesh("lawn"))
	refresh(.01)

# Measure the hip joint in the wearer's parent space after posing.
# A folded thigh rests about one trouser radius above the seat.
static func seat_height(person:Node3D,surface:float)->float:
	var sk:Skeleton3D=person.head_socket.get_parent()
	var bind:Transform3D=person.get_parent().global_transform.affine_inverse()*sk.global_transform
	var hip:=sk.get_bone_global_pose(sk.find_bone("upperleg.l")).origin
	return person.position.y+surface+.138*bind.basis.y.length()-(bind*hip).y

func setup_bench()->void:
	sitting=person(park,5,Vector3.ZERO)
	sitting.expression("joy")
	bag=Art.instance(park,mesh("bag"))
	# Save the joint orientations of this rig only. The shared animation
	# library and positions of real queue members remain untouched.
	sitting.animator.seek(.2,true)
	sitting.animator.advance(0.)
	sitting.animator.pause()
	var rig:Skeleton3D=sitting.head_socket.get_parent()
	seat_offset=seat_height(sitting,.5165)
	# The hand reaches the handle, leaving the bag upright beside the knee.
	bag_grip=Marker3D.new()
	bag.add_child(bag_grip)
	bag_grip.position=Vector3.UP*.105
	var arm:=SkeletonIK3D.new()
	arm.root_bone="upperarm.r"
	arm.tip_bone="hand.r"
	arm.override_tip_basis=false
	rig.add_child(arm)
	arm.target_node=arm.get_path_to(bag_grip)
	arm.start()
	for side in [".r",".l"]:
		for part in ["upperleg","lowerleg","foot"]:
			var id:=rig.find_bone(part+side)
			var original:Quaternion=rig.get_bone_global_pose(id).basis.get_rotation_quaternion()
			var desired:=original
			if part!="foot":
				var axis:=Vector3(0,-.236,.972) if part=="upperleg" else Vector3(0,-.98,.20)
				desired=Quaternion(original*Vector3.UP,axis.normalized())*original
			legs.append([id,original,desired])

func rest_pose(weight:float)->void:
	seated=weight
	var rig:Skeleton3D=sitting.head_socket.get_parent()
	for row in legs:
		var parent:=rig.get_bone_parent(row[0])
		var base:=rig.get_bone_global_pose(parent).basis.get_rotation_quaternion()
		var target:Quaternion=row[1].slerp(row[2],weight)
		rig.set_bone_pose_rotation(row[0],base.inverse()*target)

func bench_motion(time:float)->void:
	if not sitting:setup_bench()
	var phase:=fmod(time,15.)
	var sit:=1.-smoothstep(4.05,4.87,phase)+smoothstep(11.9,12.74,phase)
	var moving:=smoothstep(5.,6.05,phase)-smoothstep(10.3,11.38,phase)
	var walking:bool=(phase>4.95 and phase<6.12) or (phase>10.23 and phase<11.46)
	sitting.position=Vector3(-.225,seat_offset*sit,.493-.288*sit+.653*moving)
	sitting.rotation.y=-.12+.32*sin(time*1.94)+.71*moving
	if walking:
		if not sitting.animator.is_playing():sitting.animator.play(&"market/Walk",.19)
		sitting.animator.speed_scale=1. if phase<7. else -.78
		last_pose=-1.
	else:
		if last_pose<0.:
			sitting.animator.play(&"Idle")
			sitting.animator.seek(.2,true)
			sitting.animator.advance(0.)
			sitting.animator.pause()
		if not is_equal_approx(last_pose,sit):rest_pose(sit)
		last_pose=sit
	# Keep the purchased flowers upright as the shopper sits and stands.
	bag.position=sitting.position+Vector3(-.316,.842+.20*sit,.112+.065*sit).rotated(Vector3.UP,sitting.rotation.y)
	bag.rotation.y=sitting.rotation.y
	bag.rotation.z=.066*sin(time*2.9)
	if OS.has_feature("mobile"):
		for node in sitting.get_children():
			if node is MeshInstance3D and node.mesh==Human.shadow_mesh:node.position.y=.095-sitting.position.y

func setup_meadow()->void:
	for i in 2:
		var child:=person(meadow,[2,6][i],Vector3.ZERO)
		child.scale=Vector3(.55,.604,.55)
		child.expression("joy")
		children.append(child)
	butterfly=Art.instance(meadow,Wild.model("fly"))
	for i in 2:
		var wing:=Art.instance(butterfly,Wild.model("wing",0))
		wing.scale.x=1. if i else -1.

func circle(angle:float)->Vector3:
	return Vector3(.43*cos(angle),0,1.08*sin(angle))

func play_motion(time:float)->void:
	if not butterfly:setup_meadow()
	var phase:=time*1.57+.408*sin(time*2.4)
	butterfly.position=circle(phase)+Vector3.UP*(.794+.18*sin(time*2.45))
	butterfly.rotation.y=atan2(-.43*sin(phase),1.08*cos(phase))
	for i in 2:
		var wing:MeshInstance3D=butterfly.get_child(i)
		wing.rotation.z=(-1. if i==0 else 1.)*(.46+.62*sin(time*16.))
		var t:=phase-.917-i*2.18
		var child:=children[i]
		var at:=circle(t)
		child.position=at
		var forward:=circle(t+.35)-at
		child.rotation.y=atan2(forward.x,forward.z)
		var leap:=maxf(0.,cos(time*2.1+PI*i))
		child.position.y=.123*pow(leap,9.)
		var clip:=&"Running_A"
		if child.animator.current_animation!=clip:child.animator.play(clip,.16)
		child.animator.speed_scale=clampf(forward.length()*4.18,.66,1.51)

func setup_photo()->void:
	photographer=person(portraits,0,Vector3(3.49,.035,3.54))
	traveller=person(portraits,8,Vector3(1.95,.072,1.727))
	var delta:=traveller.position-photographer.position
	photographer.rotation.y=atan2(delta.x,delta.z)
	traveller.rotation.y=photographer.rotation.y+PI
	camera_prop=Art.instance(photographer,mesh("camera"))
	camera_prop.position=Vector3(0,1.077,.249)
	flash=Art.instance(camera_prop,mesh("glint"),Vector3(-.14,.218,.14))
	flash.hide()
	# The camera is rigid. Both hands follow the grips during the lift.
	var sk:Skeleton3D=photographer.head_socket.get_parent()
	for side in [-1,1]:
		var suffix:=".l" if side==1 else ".r"
		var grip:=Marker3D.new()
		camera_prop.add_child(grip)
		grip.position=Vector3(.202*side,0,0)
		var arm:=SkeletonIK3D.new()
		arm.root_bone="upperarm"+suffix
		arm.tip_bone="hand"+suffix
		sk.add_child(arm)
		arm.override_tip_basis=false
		arm.target_node=arm.get_path_to(grip)
		arm.start()

func photo_motion(time:float,calm:bool)->void:
	if not photographer:setup_photo()
	var t:=fmod(time+1.4,6.83)
	var lift:=smoothstep(.88,1.91,t)*(1.-smoothstep(3.29,4.11,t))
	camera_prop.position=Vector3(0,1.077+.447*lift,.249+.006*lift)
	camera_prop.rotation.x=-.071*lift
	traveller.rotation.y=photographer.rotation.y+PI+.376*sin(t)*(.99-lift)
	var smile:=lift>.47
	if smile and not posing and not calm:traveller.action(&"Cheer")
	posing=smile
	var sparkle:=smoothstep(2.42,2.52,t)*(1.-smoothstep(2.55,2.85,t))
	if sparkle>.10 and not calm and not flash.visible:shutter_count+=1
	flash.visible=sparkle>.10 and not calm
	if flash.visible:flash.scale=Vector3.ONE*sparkle

func make_umbrella()->Dictionary:
	var holder:=Node3D.new()
	add_child(holder)
	var shade:=Art.instance(holder,mesh("canopy"))
	var shaft:=Art.instance(holder,mesh("shaft"))
	var handle:=Art.instance(holder,mesh("grip"))
	var item:={"holder":holder,"shade":shade,"shaft":shaft,"handle":handle,"owner":null,"socket":null}
	umbrellas.append(item)
	return item

func update_rain(enabled:bool,detail:int)->void:
	for i in umbrellas_open:
		var owner_actor=umbrellas[i].owner
		if is_instance_valid(owner_actor):owner_actor.remove_meta(&"rain_canopy")
	umbrellas_open=0
	if enabled:
		var limit:int=[3,8,12][detail]
		for actor in m.visitors:
			if actor.is_queued_for_deletion() or not actor.is_visible_in_tree() or not game.camera.is_position_in_frustum(actor.position+Vector3.UP):continue
			if not actor.skin or not actor.skin.head_socket:continue
			if actor.has_node("Stroller") or actor.has_node("Puppy") or actor.has_node("Junior"):continue
			# Do not put an extra handle in the hand taking the order.
			if actor.skin.shopping_hand.bone_name=="hand.l" and (actor.purchased or actor.has_meta("choosing")):continue
			# The blue parasol is already attached to this visitor's wrist.
			if actor.outfit==5 and actor.skin.keepsake and actor.skin.keepsake.available():continue
			actor.set_meta(&"rain_canopy",true)
			var item:Dictionary=umbrellas[umbrellas_open] if umbrellas_open<umbrellas.size() else make_umbrella()
			if not is_instance_valid(item.owner) or item.owner!=actor:
				var rig:Skeleton3D=actor.skin.head_socket.get_parent()
				var wrist=rig.get_node_or_null("RainGrip")
				if not wrist:
					wrist=actor.skin.socket(rig,"hand.l")
					wrist.name="RainGrip"
				item.socket=wrist
				item.owner=actor
				item.shade.mesh=mesh("canopy",posmod(int(actor.outfit),COLORS.size()))
			item.holder.show()
			umbrellas_open+=1
			if umbrellas_open>=limit:break
	for i in range(umbrellas_open,umbrellas.size()):
		umbrellas[i].holder.hide()
		umbrellas[i].owner=null
		umbrellas[i].socket=null

# Keep the canopy above the actual haircut, with the pole outside
# the cheek on the carrying side, including when walking or turning.
static func rain_peak(person:Node3D)->Vector3:
	var head:Transform3D=person.face.global_transform
	var height:=maxf(person.global_position.y+1.79,head.origin.y+.434)
	var side:=person.global_basis.orthonormalized()*Vector3(.191,0,-.03)
	return Vector3(head.origin.x,height,head.origin.z)+side

func canopy_motion()->void:
	for i in umbrellas_open:
		var v:Dictionary=umbrellas[i]
		if not is_instance_valid(v.owner) or not is_instance_valid(v.socket):
			v.holder.hide()
			continue
		var actor=v.owner
		var wrist:Vector3=v.socket.global_position
		var peak:=rain_peak(actor.skin)+Vector3.UP*.014*sin(elapsed*3.+i)
		var axis:=peak-wrist
		v.handle.global_position=wrist
		v.shade.global_position=peak
		v.shade.rotation.x=-.115
		v.shaft.global_position=(peak+wrist)*.5
		v.shaft.basis=Basis(Quaternion(Vector3.UP,axis.normalized())) * Basis.from_scale(Vector3(1.,axis.length(),1.))

func _process(dt:float)->void:
	pending+=dt
	if pending>=.030:
		refresh(pending)
		pending=0.

func refresh(dt:float)->void:
	if game.estate.inside:
		hide()
		return
	show()
	var c=m.campaign
	var calm:bool=c.profile.calm
	var tier:=clampi(c.profile.get("detail",1),0,2)
	if game.living15.reduction>0 or c.profile.get("battery",false):tier=mini(tier,game.living15.quality)
	var rain:bool=c.weather=="Дождь" and c.region!=2
	if not calm:elapsed+=dt
	var changed:=rainy!=rain
	rainy=rain
	check_rain-=dt
	if check_rain<=0. or changed:
		check_rain=.22
		update_rain(rain,tier)
	if rain:canopy_motion()
	var radius:=11. if tier==0 else 17.
	park.visible=game.focus.distance_squared_to(BENCH)<radius*radius
	meadow.visible=park.visible and not rain and c.region!=2 and not c.evening()
	portraits.visible=c.fountain>0 and not rain and c.celebration<=0. and game.focus.distance_squared_to(portraits.position)<radius*radius
	if park.visible:bench_motion(elapsed)
	if meadow.visible:play_motion(elapsed)
	if portraits.visible:photo_motion(elapsed,calm)
	for actor in children:
		actor.animator.active=meadow.visible and not calm
	if photographer:
		photographer.animator.active=portraits.visible and not calm
		traveller.animator.active=portraits.visible and not calm
	if sitting:sitting.animator.active=park.visible and not calm
