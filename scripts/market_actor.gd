extends Node3D
const District=preload("res://scripts/district_art.gd")
const Visual=preload("res://scripts/character_visual.gd")
const Family=preload("res://scripts/companions.gd")
const CAPACITY:=8
var tray:MeshInstance3D
var shears:Array[MeshInstance3D]=[]
var snip:Tween
var _tool_bind:=Transform3D.IDENTITY
var _finger_bind: Array[Transform3D]=[]
var _grip_first:=-1
var carrying_arms:Array[SkeletonIK3D]=[]
var cart:=false:
	set(value):
		cart=value
		if tray:tray.visible=not cart
		for arm in carrying_arms:
			if cart:arm.stop()
			else:arm.start()
const Cart=preload("res://scripts/handcart.gd")
var cart_view:Cart
var delivering:=false
var outfit:=-1
var role: String
var skin:=Visual.new()
var nav:=NavigationAgent3D.new()
var badge:=Label3D.new()
var bubble:=MeshInstance3D.new()
var paper:=StandardMaterial3D.new()
var target:=Vector3.INF
var bag:Array=[]
var actions:=0
var rest:=""
var cooldown:=0.0
var job:Dictionary={}
var shop_id:=-1
var lane:=0
var order:=1
var leaving:=false
var entry_step:=0
var exit_step:=0
var patience:=0.
var vip:=false:
	set(value):
		vip=value
		if role=="customer":skin.vip_attire(value)
var order_seconds:Label3D
var patience_arc:MeshInstance3D
static var arcs:Dictionary={}

# Cache by time slice, independent of resolution, workshop and camera zoom.
static func time_arc(step:int,urgent:bool)->Mesh:
	var key:=step+(32 if urgent else 0)
	if arcs.has(key):return arcs[key]
	var arc:=ImmediateMesh.new()
	var ink:=StandardMaterial3D.new()
	ink.cull_mode=BaseMaterial3D.CULL_DISABLED
	ink.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	ink.albedo_color=Color("#d34f3d") if urgent else Color("#267967")
	arc.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP,ink)
	for i in step+1:
		var angle:=TAU*i/32.
		var dir:=Vector3(sin(angle),cos(angle),0)
		arc.surface_add_vertex(dir*.134)
		arc.surface_add_vertex(dir*.164)
	arc.surface_end()
	arcs[key]=arc
	return arc

var order_fill:MeshInstance3D
var order_view:MeshInstance3D
var parcel:Node3D
var purchased:=false
var turn:=0
var pack:=Node3D.new()
var pack_key:=""
func setup(job_role:String,at:Vector3,saved_outfit:=-1) -> void:
	role=job_role
	position=at
	add_child(skin)
	if role=="customer":
		outfit=saved_outfit if saved_outfit>=0 and saved_outfit<Visual.CUSTOMER_COLORS.size() else randi_range(0,Visual.CUSTOMER_COLORS.size()-1)
	skin.dress(role,outfit)
	setup_footing()
	skin.greet()
	if role=="customer":preload("res://scripts/cast_travel.gd").mount(skin,self)
	add_child(nav)
	nav.path_desired_distance=.17
	nav.target_desired_distance=.15
	nav.path_postprocessing=NavigationPathQueryParameters3D.PATH_POSTPROCESSING_CORRIDORFUNNEL
	add_child(badge)
	badge.position.y=2.08
	badge.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	badge.pixel_size=.007
	badge.outline_size=9
	badge.outline_modulate=Color("#554451")
	badge.visible=false
	var card:=QuadMesh.new()
	card.size=Vector2(.94,.59) if role=="customer" else Vector2(1.58,.60)
	paper.albedo_texture=preload("res://art/trade_bubble.svg")
	paper.billboard_mode=BaseMaterial3D.BILLBOARD_ENABLED
	paper.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	paper.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	paper.render_priority=1
	card.material=paper
	bubble.mesh=card
	bubble.position.y=2.53 if role=="customer" else 2.04
	bubble.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	badge.render_priority=2
	if role=="customer":badge.position.y=2.60
	badge.font_size=48
	badge.pixel_size=.005
	add_child(bubble)
	bubble.hide()
	skin.add_child(pack)
	if role=="gatherer":
		var sk:Skeleton3D=skin.head_socket.get_parent()
		tray=Visual.Models.instance(skin,Visual.basket_model())
		# Flowers, wicker and both leather straps share one moving frame.
		pack.reparent(tray,false)
		var chest:=sk.find_bone("chest")
		var bind:Transform3D=(skin.global_transform.affine_inverse()*sk.global_transform*sk.get_bone_global_rest(chest)).affine_inverse()
		sk.skeleton_updated.connect(fit_willow.bind(sk,chest,bind))
		fit_willow(sk,chest,bind)
		# Place the pivot just beyond the thumb in the suit's rest pose.
		var mount:=Node3D.new()
		skin.socket(sk,"hand.r").add_child(mount)
		var hand:=sk.find_bone("hand.r")
		var hand_rest:=sk.get_bone_global_rest(hand)
		var pin:=Vector3(-.817,1.034+Visual.CastRig.LIFT,.145)
		var axes:=Basis(Vector3.BACK,.065).scaled(Vector3(.61,.75,.87))
		var yaw:=Basis(Vector3.UP,-.22)
		mount.transform=hand_rest.affine_inverse()*Transform3D(yaw*axes,pin+(yaw.z-Vector3.BACK)*pin.z)
		# Wrap the existing right finger controls around the two grips.
		# A private skin leaves other workers and the cup hand untouched.
		const Grip=preload("res://scripts/cast_grip.gd")
		var grasp:=skin.suit.skin.duplicate() as Skin
		var first:=Grip.first(sk,-1)
		var bend:=Grip.at(hand_rest.origin+Vector3(-.058,-.011,0.),Basis(Vector3.BACK,.375))
		var curl:=Grip.at(hand_rest.origin+Vector3(-.100,-.014,0.),Basis(Vector3.BACK,.68))
		grasp.set_bind_pose(first,grasp.get_bind_pose(hand)*bend)
		grasp.set_bind_pose(first+1,grasp.get_bind_pose(hand)*bend*curl)
		grasp.set_bind_pose(first+2,grasp.get_bind_pose(hand)*Grip.at(hand_rest.origin+Vector3(-.007,-.018,.044),Basis(Vector3.BACK,-.32)*Basis(Vector3.RIGHT,-.21)*Basis(Vector3.UP,.54)))
		skin.suit.skin=grasp
		_tool_bind=mount.transform
		_grip_first=first
		for i in 3:_finger_bind.append(grasp.get_bind_pose(first+i))
		for side in [-1,1]:
			shears.append(Visual.Models.instance(mount,Visual.shear_model(side)))
		set_shears(.035)
	elif role=="porter":
		pack.position=Vector3(0,.632,.484)
		tray=Visual.Models.instance(skin,Visual.basket_model(true),pack.position)
		tray.scale=Vector3(.61,.82,.78)
		pack.scale=tray.scale
		var bones:Skeleton3D=skin.head_socket.get_parent()
		for s in [-1,1]:
			var tip:=Marker3D.new()
			tray.add_child(tip)
			tip.position=Vector3(s*.54,.374,-.154)
			var suffix:=".l" if s==1 else ".r"
			var arm:=SkeletonIK3D.new()
			arm.root_bone="upperarm"+suffix
			arm.tip_bone="hand"+suffix
			bones.add_child(arm)
			arm.override_tip_basis=false
			arm.target_node=arm.get_path_to(tip)
			arm.start()
			carrying_arms.append(arm)
		preload("res://scripts/work_contact.gd").carry(self)

# The civilian rig has a different scale on each axis. Remove the shear
# of the animated chest before applying the fixed dimensions of the load.
func fit_willow(sk:Skeleton3D,chest:int,bind:Transform3D)->void:
	if not sk.is_inside_tree() or not is_instance_valid(tray):return
	var relative:=skin.global_transform.affine_inverse()*sk.global_transform*sk.get_bone_global_pose(chest)*bind
	var centre:=relative*Vector3(0,.885,-.339)
	tray.transform=Transform3D(relative.basis.orthonormalized()*Basis.from_scale(Vector3(.505,.68,.513)),centre)

func set_shears(angle:float)->void:
	# Opposing blades move at the same pivot. Follow the moving grips
	# from the original bind transforms, with no accumulation over cuts.
	shears[0].rotation.y=-angle
	shears[1].rotation.y=angle
	if _grip_first<0:return
	var grip:Skin=skin.suit.skin
	var change:=angle-.035
	var pivot:=_tool_bind.affine_inverse()
	for i in 3:
		var turn:=Transform3D(Basis(Vector3.UP,-change if i==2 else change),Vector3.ZERO)
		var pose:=_finger_bind[i]
		if not is_zero_approx(change):pose=_tool_bind*turn*pivot*pose
		grip.set_bind_pose(_grip_first+i,pose)

func harvest_pose()->void:
	skin.action(&"Interact")
	if snip and snip.is_valid():snip.kill()
	skin.rotation.x=0.
	if not shears.is_empty():set_shears(.035)
	if not skin.animator.active or get_parent().campaign.profile.calm:return
	var style:int=get_meta("personality",0)
	var reach:=.116+.012*style
	snip=skin.create_tween().set_trans(Tween.TRANS_SINE)
	snip.tween_property(skin,"rotation:x",.33+.022*style,reach)
	if not shears.is_empty():
		snip.parallel().tween_method(set_shears,.035,.33,reach)
		snip.tween_method(set_shears,.33,.035,.066)
	snip.tween_property(skin,"rotation:x",0.,.18)

func fit_cart()->void:
	if cart_view:return
	cart_view=Cart.new()
	add_child(cart_view)
	cart_view.build(true)
	cart_view.position=Vector3.BACK*Cart.OFFSET
	pack.reparent(cart_view,false)
	pack.scale=Vector3(.83,.82,.83)
	pack.show()
	pack.position=Vector3(0,.485,0)
	# Reuse the two box-carrying solvers, docking each wrist to its handle.
	for i in carrying_arms.size():
		var arm:=carrying_arms[i]
		var grip:=Marker3D.new()
		cart_view.add_child(grip)
		grip.position=Cart.GRIP*Vector3(-1 if i==0 else 1,1,1)-Vector3.BACK*Cart.OFFSET
		arm.target_node=arm.get_path_to(grip)
		if not drinking:arm.start()
	preload("res://scripts/work_contact.gd").cart(self)

var idle_time:=0.
var sleep_lean:=.0
var queue_worry:=0.
func wait_in_line(index:int,dt:float)->void:
	idle_time+=dt
	var beat:=fmod(idle_time+outfit*.9,6.8)
	var glance:=.42*sin(PI*clampf((beat-1.2)/2.2,0.,1.))
	rotation.y=lerp_angle(rotation.y,PI+glance*(1. if index%2 else -.65),1.-exp(-4.*dt))
	var impatient:=(patience>0. and patience<5.) or (patience<=0. and idle_time>9. and beat<2.6)
	queue_worry=.38 if impatient else 0.
	var nod:=maxf(0.,sin(beat*2.9))*.05 if index==0 else 0.
	var front_lean:=(.074+nod*.6 if index==0 else .015)+(.048 if impatient else 0.)
	if beat<dt or (beat>3.1 and beat-dt<=3.1):
		var side:=.39 if lane%2==0 else -.39
		skin.look_at_point(global_position+Vector3(side if index>0 else .0,1.05 if index==0 else 1.33,-1.34),.75)
	skin.expression("sad" if impatient else "smile")
	skin.rotation.x=lerpf(skin.rotation.x,front_lean,1.-exp(-5.*dt))
	var peek:=.122*(1. if lane%2==0 else -1.) if index==1 else 0.
	if impatient:peek+=.069*sin(beat*7.)
	skin.rotation.z=lerpf(skin.rotation.z,peek+.016*sin(idle_time*1.6+outfit),1.-exp(-5.*dt))
	if index==0 and beat<dt:skin.action(&"Interact")

# Keep the brisk pace of the marketplace without forcing a short stride
# into a sprint. Staff use their own work and upgrade rates.
func staff_speed()->float:
	var travel:=float(skin.animator.get_animation(&"Running_A").get_meta(&"travel"))
	return minf(2.2,travel*1.63)

func visitor_speed(requested:float)->float:
	var travel:=float(skin.animator.get_animation(&"market/Walk").get_meta(&"travel"))
	var rate:=1.52
	if outfit in [3,11]:rate=1.38
	elif outfit==7:rate=1.65
	elif outfit==2:rate=1.44
	return minf(requested,travel*rate*(requested/2.6))

func walk(goal:Vector3,dt:float,speed:float) -> bool:
	# Queue marks are exact. Cover the last few centimetres with a real
	# step, including the final partial frame, before reporting arrival.
	var queue_mark:=role=="customer" and not leaving
	var remaining:=position.distance_to(goal)
	var settle:=queue_mark and remaining<.235
	if remaining<(.00001 if queue_mark else .23):
		if role!="customer":position=get_parent().routes.separated_step(self,position,dt)
		skin.locomotion(0)
		return true
	if NavigationServer3D.map_get_iteration_id(nav.get_navigation_map())==0: return false
	if not target.is_finite() or target.distance_squared_to(goal)>.015:
		target=goal
		nav.target_position=goal
	skin.rotation.x=lerpf(skin.rotation.x,.084 if cart else 0.,minf(1.,dt*7.))
	skin.rotation.z=lerpf(skin.rotation.z,0.,minf(1.,dt*7.))
	var next:=goal if settle else nav.get_next_path_position()
	var step:=next-position
	if settle or step.length()>.012:
		var old:=position
		var goal_yaw:=atan2(step.x,step.z)
		if absf(angle_difference(rotation.y,goal_yaw))>.47:
			skin.look_at_point(global_position+step.normalized()*1.46+Vector3.UP*1.14,.24)
		if cart_view:
			var turn_delta:=clampf(angle_difference(rotation.y,goal_yaw),-17.*dt,17.*dt)
			rotation.y+=turn_delta
			if absf(angle_difference(rotation.y,goal_yaw))>.21:
				cart_view.roll(0.,turn_delta)
				skin.locomotion(0.)
				return false
			# Reach the navigation waypoint before taking the next bend.
			position=get_parent().routes.separated_step(self,position.move_toward(next,dt*speed),dt)
			cart_view.roll((position-old).dot(basis.z),turn_delta)
		else:
			var turn:=angle_difference(rotation.y,goal_yaw)
			var budget:=dt*speed
			# Face into the new aisle before pushing off. A reversal should
			# not carry the actor backwards for the first half of a step.
			if not settle:
				budget*=1.-smoothstep(.31,1.18,absf(turn))
			var proposed:=position.move_toward(next,budget)
			if not settle and budget>.0:
				proposed=get_parent().routes.separated_step(self,proposed,dt)
				proposed=position+(proposed-position).limit_length(budget)
			var delta:=proposed-position
			if delta.length_squared()>.000001:
				var avoid:=angle_difference(goal_yaw,atan2(delta.x,delta.z))
				goal_yaw+=clampf(avoid,-.63,.63)
			var change:=angle_difference(rotation.y,goal_yaw)
			rotation.y+=clampf(change,-8.7*dt,8.7*dt)
			position=proposed
		var actual:=position-old
		skin.locomotion(Vector2(actual.x,actual.z).length()/(maxf(.00001,dt)*3.))
	else: skin.locomotion(0)
	return position==goal if queue_mark else position.distance_to(goal)<.23

# The projected lane pitch is 1.015 world units at a 28 degree yaw.
# Keep front cards below that width and second-row cards below the row pitch.
func order_goods(k:int,stock:int,width:=1)->void:
	var cam:=get_viewport().get_camera_3d()
	if not cam:return
	var w:=1.29 if width==1 else .94
	var timed:=patience>0.
	var h:=.78 if timed else .63
	var anchor:=global_position+Vector3.UP*(2.63 if timed else 2.54)
	var right:=cam.global_basis.x
	var up:=cam.global_basis.y
	var out:=cam.global_basis.z
	bubble.global_position=anchor
	var face:=bubble.mesh as QuadMesh
	var box:=Vector2(w,h)
	if face.size!=box:face.size=box
	var y:=.175 if timed else .091
	badge.global_position=anchor+right*w*.165+up*y+out*.047
	badge.pixel_size=.00564 if order>=10 else .0067
	if not order_view:
		order_view=MeshInstance3D.new()
		order_view.mesh=District.goods(self,k)
		add_child(order_view)
		order_view.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var rail:=QuadMesh.new()
		rail.size=Vector2(.69,.047)
		var ink:=StandardMaterial3D.new()
		ink.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		ink.albedo_color=Color("#419970")
		rail.material=ink
		order_fill=MeshInstance3D.new()
		order_fill.mesh=rail
		order_fill.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(order_fill)
	if timed:
		if not order_seconds:
			patience_arc=MeshInstance3D.new()
			patience_arc.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(patience_arc)
			order_seconds=Label3D.new()
			order_seconds.billboard=BaseMaterial3D.BILLBOARD_ENABLED
			order_seconds.font_size=42
			order_seconds.pixel_size=.0052
			order_seconds.outline_size=0
			order_seconds.render_priority=3
			add_child(order_seconds)
		order_seconds.global_position=anchor-up*.104+out*.052
		order_seconds.text="%d с"%ceili(patience)
		order_seconds.modulate=Color("#b43425") if patience<5. else Color("#573e30")
		order_seconds.show()
		var duration:=60. if has_meta("special_guest") else (25. if vip or get_parent().campaign.level==4 else 18.)
		var step:=clampi(ceili(32.*patience/duration),1,32)
		var arc:=time_arc(step,patience<5.)
		if patience_arc.mesh!=arc:patience_arc.mesh=arc
		patience_arc.global_transform=Transform3D(cam.global_basis,anchor-right*w*.221+up*y+out*.056)
		patience_arc.show()
	elif order_seconds:
		order_seconds.hide()
		patience_arc.hide()
	var fill:=clampf(float(stock)/maxi(1,order),0.,1.)
	order_fill.visible=fill>0.
	order_fill.global_basis=cam.global_basis*Basis.from_scale(Vector3(maxf(.01,w*fill),1,1))
	order_fill.global_position=anchor+right*(fill-1.)*.345*w-up*(.001 if timed else .096)+out*.079
	order_view.show()
	var bounds:=order_view.mesh.get_aabb()
	var scale_factor:=minf((.254 if timed else .339)/maxf(.04,bounds.size.x),(.226 if timed else .261)/maxf(.04,(bounds.size.y+bounds.size.z)*.707))
	order_view.global_basis=cam.global_basis.scaled(Vector3.ONE*scale_factor)
	order_view.global_position=anchor-right*w*.221+up*y+out*.26-order_view.global_basis*bounds.get_center()

func tag(value:String,tint:Color,show_order:=false)->void:
	if not show_order:
		if order_view:
			order_view.hide()
			order_fill.hide()
		if order_seconds:
			order_seconds.hide()
			patience_arc.hide()
		if role=="customer" and not value.is_empty():
			badge.position=Vector3.UP*2.623
			badge.pixel_size=.00472
			bubble.position=Vector3.UP*2.55
			(bubble.mesh as QuadMesh).size=Vector2(.91,.514)
	if value==badge.text and badge.visible==not value.is_empty():return
	badge.text=value
	bubble.visible=not value.is_empty()
	paper.albedo_color=Color("#b099fc") if value=="Zzz!" else (Color("#89f5dc") if has_meta("special_guest") else (Color("#ffdb84") if vip else Color.WHITE))
	badge.modulate=Color("#423228") if role=="customer" else Color("#382952")
	badge.outline_size=0 if role=="customer" else 2
	badge.outline_modulate=Color("#fff7dd")
	badge.visible=not value.is_empty()

# A restored paid order already left the display. Rebuild exactly the same
# number of pieces and the same wrapping, without triggering a second sale.
func carry_purchase(kind:int)->void:
	purchased=true
	for i in order:
		var item:=Visual.Models.instance(self,District.goods(self,kind,true))
		receive_item(item)

static var wrapping:Dictionary={}
var received:=0
var parcel_swing:=0.
var reaction:=0.

func paper_wrap(flowers:bool)->Mesh:
	if wrapping.has(flowers):return wrapping[flowers]
	var a:=Visual.Tailor.new()
	var paper_color:=Color("#ffe9b0")
	if flowers:
		a.form(Vector3.ZERO,[[-.145,.093,.092],[-.016,.071,.071],[.275,.246,.228],[.32,.26,.24]],paper_color)
		a.shape("post",Vector3.UP*.021,Vector3(.191,.069,.179),Visual.TOMATO)
		a.bow(Vector3(0,.026,.097),.397,Visual.TOMATO)
	else:
		a.slab(Vector3.UP*.183,.461,.36,.359,.039,paper_color,Color("#d99248"))
		a.slab(Vector3.UP*.206,.479,.372,.062,.047,Visual.IVORY,Color("#f9c477"))
		a.puff(Vector3(0,.037,.179),Vector3(.189,.16,.031),Visual.TOMATO)
		for j in 8:
			var t:=TAU*j/8.
			a.puff(Vector3(.092*sin(t),.037+.081*cos(t),.194),Vector3(.056,.055,.021),Visual.IVORY)
		a.puff(Vector3(0,.037,.201),Vector3(.078,.08,.019),Visual.GOLD)
	wrapping[flowers]=a.finish()
	return wrapping[flowers]

func receive_item(item:Node3D)->void:
	var flowers:=District.region_of(self)==0 and shop_id<=3
	if not parcel:
		parcel=Node3D.new()
		parcel.name="Purchase"
		skin.shopping_hand.add_child(parcel)
		skin.has_package=true
		if not skin.acting:skin.locomotion(skin.speed_hint)
		if order>1:
			var wrap:=Visual.Models.instance(parcel,paper_wrap(flowers))
			wrap.name="Wrapping"
			wrap.scale=Vector3.ONE*(1.13 if order>3 else 1.)
		skin.expression("joy")
		reaction=.96
		skin.look_at_point(skin.shopping_hand.global_position+global_basis.z*.21,.48)
	# Keep every unit in the order. The first row rests at the rim, larger
	# purchases fill the centre as well. A single item needs no wrapping.
	item.reparent(parcel,false)
	item.rotation=Vector3.ZERO
	item.scale=Vector3.ONE*.92
	item.position=Vector3.ZERO
	if order>1:
		var ring:=mini(order,7)
		var a:=TAU*received/ring
		var r:=.089 if order<4 else (.125 if received<ring else .057)
		if flowers:
			# Start the leafy part in the flared mouth, inside the paper.
			# The stems stay down in the narrow section gripped by the hand.
			var flare:=1.13 if order>3 else 1.
			item.position=Vector3(.024*cos(a),.183 if received<ring else .234,.024*sin(a))*flare
			item.rotation=Vector3(.157*sin(a),0,-.157*cos(a))
			item.scale=Vector3(.565,.817,.565)*flare
		else:
			item.position=Vector3(r*cos(a),.061 if received<ring else .129,r*sin(a))
			item.scale=Vector3.ONE*(.64 if order<4 else .504)
	elif not flowers:item.position.y=-.087
	received+=1
	parcel.set_meta("units",received)
	pose_parcel()

func pose_parcel()->void:
	var flowers:=District.region_of(self)==0 and shop_id<=3
	var swing:=sin(parcel_swing)
	var side:=1. if skin.shopping_hand.bone_name=="hand.l" else -1.
	parcel.global_basis=global_basis*Basis.from_euler(Vector3(.11+swing*.05,-side*.14,-side*(.29 if flowers else .064)))
	parcel.global_position=skin.shopping_hand.global_position+global_basis*Vector3(side*.053,.012,.064)

var emotion:MeshInstance3D
var coffee_cup:MeshInstance3D
var sip_target:Marker3D
var sip_arm:SkeletonIK3D
var social_time:=0.
var chatting:=false
var talk_target:=Vector3.ZERO
var my_turn:=false
var drinking:=false

func emote(id:String,at:Vector3,size:float)->void:
	var art:=Family.shape_for(id)
	if not emotion:
		emotion=Visual.Models.instance(self,art)
		emotion.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if emotion.mesh!=art:emotion.mesh=art
	var cam:=get_viewport().get_camera_3d()
	if cam:
		emotion.global_transform=Transform3D(cam.global_basis.scaled(Vector3.ONE*size),global_position+cam.global_basis*at)
		emotion.visible=true

func end_break()->void:
	if drinking:
		coffee_cup.hide()
		preload("res://scripts/work_contact.gd").release(self)
		sip_arm.stop()
		if role=="porter" and tray and not cart:
			tray.show()
			pack.show()
		for solver in carrying_arms:solver.start()
		drinking=false
	if chatting:
		skin.rotation.y=0.
		chatting=false
	skin.expression("smile")

func coffee_pose(progress:float,lunch:=false)->void:
	if not coffee_cup:
		coffee_cup=Visual.Models.instance(self,Family.shape_for("tea"))
		sip_target=Marker3D.new()
		coffee_cup.add_child(sip_target)
		sip_target.position=Vector3(.158,.082,0)
		sip_arm=Family.hand_solver(self,sip_target,"l")
	# Place the cup in the left hand and lift it to the mouth.
	if not drinking:
		coffee_cup.mesh=Family.shape_for("snack" if lunch else "tea")
		coffee_cup.scale=Vector3.ONE*(.83 if lunch else .67)
		if role=="porter" and tray:
			tray.hide()
			if not cart:pack.hide()
		for solver in carrying_arms:solver.stop()
		sip_arm.start()
		coffee_cup.show()
		drinking=true
	var lift:=smoothstep(.0,.32,progress)*(1.-smoothstep(.65,.97,progress))
	skin.expression("sip" if lift>.53 else "smile")
	if lift<.66:skin.look_at_point(coffee_cup.global_position+Vector3.UP*.1,.14)
	preload("res://scripts/work_contact.gd").drink(self,lift,lunch)

func watch_break(dt:float)->void:
	var m=get_parent()
	if not m or not m.get("campaign"):return
	var coffee:bool=rest=="coffee" and cooldown>.001 and position.distance_squared_to(m.CAFE)<.31
	var quiet:bool=not skin.animator.active or m.campaign.profile.calm
	var idle:bool=not cart and rest=="" and job.is_empty() and not skin.moving and not skin.acting and role!="seller"
	if quiet or (not coffee and not idle):
		if drinking or chatting:end_break()
		return
	if drinking and not coffee:end_break()
	if coffee:coffee_pose(clampf(cooldown/.82,0.,1.),m.campaign.day>=70. and m.campaign.day<125.)
	social_time-=dt
	if social_time<=0.:
		social_time=.32
		var distance:=3.24
		var partner=null
		for worker in m.workers:
			if worker==self or worker.rest=="sleep" or worker.skin.moving or not worker.job.is_empty():continue
			var d:=position.distance_squared_to(worker.position)
			if d<distance and d>.015:
				distance=d
				partner=worker
		if partner:
			talk_target=partner.position
			my_turn=get_index()<partner.get_index()
			chatting=true
		elif chatting:
			chatting=false
			skin.rotation.y=0.
			if not coffee:skin.expression("smile")
	if not chatting:return
	var cycle:=fposmod(m.campaign.day*.69+(0. if my_turn else 1.),2.)
	var other:=talk_target-position
	if not coffee:
		skin.look_at_point(global_position+other+Vector3.UP*1.34,.22)
		skin.rotation.y=lerp_angle(skin.rotation.y,atan2(other.x,other.z)-rotation.y,1.-exp(-dt*7.))
		skin.expression("joy" if cycle<.9 else "smile")
	# Offset away from the work status badge.
	if cycle<.94:
		emote("talk",Vector3(.455 if my_turn else -.455,1.16 if coffee else 1.3,1.58),.71+.30*sin(cycle*PI))

const Ground=preload("res://scripts/field_ground.gd")
static var contact_plane:PlaneMesh
var paving:MeshInstance3D
var shadow:MeshInstance3D
var contact:ShaderMaterial
var left_foot:int
var right_foot:int
var last_floor_point:=Vector2.INF
var last_mesh:=0
var ground_height:=.0
var standing_height:=.0
var support:Array
var lean_lift:=.0

func setup_footing()->void:
	# Only actors in the farm have a physical flagstone mesh. Portraits,
	# standalone rigs and other stages keep their own floor and lighting.
	paving=get_node_or_null("../../GardenFlagstones") as MeshInstance3D
	if not paving:return
	if not contact_plane:
		contact_plane=PlaneMesh.new()
		contact_plane.size=Vector2(1.09,1.66)
	shadow=skin.get_node("ContactShadow")
	shadow.mesh=contact_plane
	contact=ShaderMaterial.new()
	contact.shader=preload("res://shaders/market_contact.gdshader")
	shadow.material_override=contact
	var sk:Skeleton3D=skin.head_socket.get_parent()
	left_foot=sk.find_bone("foot.l")
	right_foot=sk.find_bone("foot.r")
	support=skin.animator.get_animation(&"market/Walk" if role=="customer" else &"Running_A").get_meta(&"support")
	sk.skeleton_updated.connect(shade_feet.bind(sk))
	align_floor(1.)

func align_floor(dt:float)->void:
	var floor_mesh:=paving.mesh
	if not floor_mesh or not floor_mesh.has_meta(&"walk_bounds"):return
	var at:=Vector2(position.x,position.z)
	if last_mesh!=floor_mesh.get_instance_id() or at!=last_floor_point:
		last_mesh=floor_mesh.get_instance_id()
		last_floor_point=at
		ground_height=Ground.level(paving,at)
	# Ease the small step over the kerb without affecting navigation, cart
	# steering, or the actor coordinates saved with the current transaction.
	standing_height=move_toward(standing_height,ground_height-.002,.64*dt)
	seat_feet(standing_height+lean_lift)

func seat_feet(next:float)->void:
	if skin.position.y!=next:skin.position.y=next
	# Counter any lean around the feet while reaching or pushing a cart.
	var level:=skin.basis.inverse()*Basis(Vector3.UP,skin.rotation.y)
	var pose:=Transform3D(level,level.y*(ground_height+.004-next))
	if shadow.transform!=pose:shadow.transform=pose

func shade_feet(sk:Skeleton3D)->void:
	# A final skeleton update can arrive while switching back to the
	# title, after the shadow quad has already left the scene.
	if not sk.is_inside_tree() or not is_instance_valid(shadow) or not shadow.is_inside_tree():return
	if not skin.animator.active or not is_visible_in_tree():return
	# Read the final pose after the walking and carrying modifiers. Both
	# soles share the original one-quad shadow draw, including on mobile.
	var local:=shadow.global_transform.affine_inverse()*sk.global_transform
	var binds:=skin.suit.skin
	var left:=local*sk.get_bone_global_pose(left_foot)*binds.get_bind_pose(left_foot)
	var right:=local*sk.get_bone_global_pose(right_foot)*binds.get_bind_pose(right_foot)
	# Harvest tweens can change the tilt after _process. Use the actual
	# post-IK soles to pivot around the lower boot on this same frame.
	var lift:=.0
	if absf(skin.basis.z.y)+absf(skin.basis.x.y)>.001:
		var low:=INF
		for point:Vector3 in support[0]:low=minf(low,(left*point).y)
		for point:Vector3 in support[1]:low=minf(low,(right*point).y)
		var residual:=low+ground_height+.004-skin.position.y
		var amount:=smoothstep(.001,.036,absf(skin.basis.z.y)+absf(skin.basis.x.y))
		lift=clampf(.003-residual,-.012,.063)*amount
	if lean_lift!=lift:
		lean_lift=lift
		seat_feet(standing_height+lean_lift)
		local=shadow.global_transform.affine_inverse()*sk.global_transform
		left=local*sk.get_bone_global_pose(left_foot)*binds.get_bind_pose(left_foot)
		right=local*sk.get_bone_global_pose(right_foot)*binds.get_bind_pose(right_foot)
	contact.set_shader_parameter(&"left_heel",left*Vector3(.15,.004,-.077))
	contact.set_shader_parameter(&"left_toe",left*Vector3(.193,.011,.197))
	contact.set_shader_parameter(&"right_heel",right*Vector3(-.15,.004,-.077))
	contact.set_shader_parameter(&"right_toe",right*Vector3(-.193,.011,.197))

func _process(dt:float)->void:
	if paving and skin.animator.active:align_floor(dt)
	if emotion and emotion.visible:emotion.hide()
	if role!="customer":
		if role in ["mill","jam","kettle","perfume"]:return
		if role!="":watch_break(dt)
		if rest=="sleep" or sleep_lean>.0001:
			var before:=sleep_lean
			sleep_lean=lerpf(before,.108 if rest=="sleep" else .0,1.-exp(-dt*5.))
			if rest=="sleep":skin.rotation.x=sleep_lean
			elif not skin.moving:skin.rotation.x=move_toward(skin.rotation.x,0.,before-sleep_lean)
		return
	if queue_worry>0:queue_worry=maxf(0.,queue_worry-dt)
	if skin.animator.active and (reaction>0. or queue_worry>0.) and get_parent() and get_parent().get("campaign") and not get_parent().campaign.profile.calm:
		if reaction>.10:
			var p:=clampf(1.-(reaction-.10)/.86,0.,1.)
			emote("happy",Vector3(.442-.276*p,1.32+.528*p,1.59),1.+.418*sin(PI*p))
		elif queue_worry>0. and not leaving:
			emote("waiting",Vector3(.462+.037*sin(idle_time*8.),1.221,1.59),1.)
	if is_instance_valid(parcel):
		if reaction>0:
			reaction=maxf(0.,reaction-dt)
			if reaction==0.:skin.expression("smile")
		if skin.animator.active:
			parcel_swing=fmod(parcel_swing+dt*(6. if skin.moving else 2.8),TAU)
			pose_parcel()

func admire_purchase()->void:
	if parcel:
		reaction=.96
		skin.look_at_point(parcel.global_position,.58)
		skin.expression("joy")
		skin.action(&"Interact")
