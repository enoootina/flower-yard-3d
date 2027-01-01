extends Node3D
## Companions share their adult's ticket. Only that adult owns a queue place
## and an order. Their position is on the outside of the adjacent lane.
const Visual=preload("res://scripts/character_visual.gd")
const Art=preload("res://scripts/heirloom.gd")
const INK:=Color("#4e3238")
const ROSE:=Color("#ed6380")
const TAN:=Color("#cf7838")
const WHITE:=Color("#fff0cf")
const MINT:=Color("#51beac")
const NAVY:=Color("#344765")
static var models:={}
var customer
var category:=0
var child:Visual
var pet:MeshInstance3D
var leash:MeshInstance3D
var wrist:BoneAttachment3D
var seat:MeshInstance3D
var wheels:Array[MeshInstance3D]=[]
var pose_time:=0.
var previous:=Vector3.ZERO
var step_phase:=0.
var clasp:SkeletonIK3D
var push:SkeletonIK3D
var grip:Marker3D
var side:=1.

static func hand_solver(actor,target:Node3D,suffix:String)->SkeletonIK3D:
	var skeleton:Skeleton3D=actor.skin.head_socket.get_parent()
	var ik:=SkeletonIK3D.new()
	ik.root_bone="upperarm."+suffix
	ik.tip_bone="hand."+suffix
	skeleton.add_child(ik)
	ik.override_tip_basis=false
	ik.target_node=ik.get_path_to(target)
	ik.start()
	return ik

func join_party(actor,kind:int)->void:
	customer=actor
	category=kind
	name=["Junior","Stroller","Puppy"][category]
	actor.add_child(self)
	side=1. if actor.lane==0 else -1.
	# Leave the hand nearest a companion on the lead or stroller.
	actor.skin.shopping_hand.bone_name="hand.r" if side>0. else "hand.l"
	position=Vector3(side*.678,.039,.096)
	match category:
		0:
			child=Visual.new()
			add_child(child)
			child.dress("customer",[2,6,7,9][posmod(actor.outfit,4)])
			# Match shoulder height across the four outfits and leave room
			# for both elbows to bend at the shared wrist target.
			var size:=Visual.CastRig.build("customer",child.variant)
			var parent_size:=Visual.CastRig.build("customer",actor.skin.variant)
			child.scale=Vector3(.566,.647/size.x,.566)
			position=Vector3(side*(.327+.272*parent_size.y),.008,.052)
			child.expression("smile")
			# Parent and child reach the same point until the shopping hand
			# is needed. Their ticket and queue spacing stay unchanged.
			grip=Marker3D.new()
			add_child(grip)
			grip.position=Vector3(-.143*side,.747+.198*parent_size.x,-.012)
			push=hand_solver(customer,grip,"l" if side>0. else "r")
			var rig:Skeleton3D=child.head_socket.get_parent()
			clasp=SkeletonIK3D.new()
			var suffix:=".r" if side>0. else ".l"
			clasp.root_bone="upperarm"+suffix
			clasp.tip_bone="hand"+suffix
			clasp.override_tip_basis=false
			rig.add_child(clasp)
			clasp.target_node=clasp.get_path_to(grip)
			clasp.start()
		1:
			var size:=Visual.CastRig.build("customer",actor.skin.variant)
			position=Vector3(side*(.367+.31*size.y),.012,.393)
			seat=Art.instance(self,shape_for("carriage"))
			seat.scale.y=.35+.65*size.x
			for j in 2:
				var axle:=Art.instance(seat,shape_for("axle"),Vector3(0,.122,.174 if j else -.174))
				wheels.append(axle)
			grip=Marker3D.new()
			seat.add_child(grip)
			grip.position=Vector3(-.183*side,1.006,-.381)
			push=hand_solver(customer,grip,"l" if side>0. else "r")
		2:
			pet=Art.instance(self,shape_for("pup"))
			Art.instance(pet,shape_for("tail"),Vector3(0,.248,-.192))
			for j in 2:Art.instance(pet,shape_for("paws"),Vector3(0,.16,.135 if j else -.13))
			leash=Art.instance(self,shape_for("lead"))
			if side>0.:
				wrist=customer.skin.socket(customer.skin.head_socket.get_parent(),"hand.l")
			else:wrist=customer.skin.socket(customer.skin.head_socket.get_parent(),"hand.r")
			hold_leash()
	previous=global_position

func _process(dt:float)->void:
	if not is_instance_valid(customer):return
	var m=customer.get_parent()
	if not m:return
	var reduced:bool=m.campaign.profile.calm
	var running:bool=customer.skin.animator.active and not reduced
	var width:int=m.shops[customer.shop_id].width
	visible=not (width==3 and customer.lane==1)
	if push:
		var interaction:bool=customer.skin.acting and not customer.purchased
		var enabled:bool=visible and running and not interaction and not (child and (customer.purchased or child.acting))
		if enabled and not push.is_running():push.start()
		elif not enabled and push.is_running():push.stop()
	if child:
		if push.is_running() and not clasp.is_running():clasp.start()
		elif not push.is_running() and clasp.is_running():clasp.stop()
		# Reduced effects silence gestures, but a visible child must still walk.
		child.animator.active=visible and customer.skin.animator.active
		if child.distant!=customer.skin.distant:child.distance_detail(customer.skin.distant)
	var d:=global_position.distance_to(previous)
	previous=global_position
	if not visible:return
	if child and child.animator.active:
		child.locomotion(d/(maxf(.0001,dt)*3.*child.global_basis.z.length()) if customer.skin.moving else 0.)
	if not running:
		if pet and customer.skin.animator.active:hold_leash()
		return
	d=minf(.17,d)
	pose_time+=dt
	step_phase+=d*13.
	if child:
		child.rotation.y=.27*sin(pose_time*2.7) if customer.skin.moving else -.58*side+.16*cos(pose_time*2.3)
		child.rotation.x=-.025-.029*cos(pose_time*2.4)
		if customer.purchased and not child.has_meta("happy"):
			child.set_meta("happy",true)
			child.expression("joy")
			child.action(&"Cheer")
	elif seat:
		for axle in wheels:axle.rotation.x+=d/.106
		seat.position.y=.006*(seat.scale.y-1.)+(.007*sin(step_phase*1.72) if customer.skin.moving else .003*cos(pose_time*1.4))
	elif pet:
		pet.position.y=absf(sin(step_phase))*.054 if customer.skin.moving else .009*cos(pose_time*3.)
		pet.rotation.y=.21*sin(pose_time*2.7)
		pet.get_child(0).rotation.z=.62*sin(pose_time*11.)
		for j in 2:pet.get_child(j+1).rotation.x=.59*sin(step_phase+j*PI) if customer.skin.moving else 0.
		hold_leash()

func hold_leash()->void:
	var collar:=pet.position+Vector3(0,.325,.056)
	var hand:=to_local(wrist.global_position)
	var path:=hand-collar
	if path.length_squared()>2. or path.length_squared()<.001:
		hand=Vector3(-.376*side,.592,-.006)
		path=hand-collar
	leash.transform=Transform3D(Basis(Quaternion(Vector3.UP,path.normalized()))*Basis.from_scale(Vector3(1.,path.length(),1.)),(collar+hand)*.5)

static func shape_for(key:String)->Mesh:
	if models.has(key):return models[key]
	var a:=Art.new()
	match key:
		"carriage":
			for s in [-1,1]:
				for j in [-1,1]:a.rod(Vector3(s*.159,.121,j*.18),Vector3(s*.159,.41,-j*.14),.036,NAVY)
				a.rod(Vector3(.17*s,.39,-.17),Vector3(.193*s,1.006,-.381),.038,NAVY)
			a.rod(Vector3(-.214,1.006,-.381),Vector3(.214,1.006,-.381),.063,INK)
			a.soft(Vector3(0,.354,0),.415,.195,.546,.071,ROSE)
			a.orb(Vector3(0,.455,-.048),.364,.164,.366,MINT)
			a.orb(Vector3(0,.551,-.104),.259,.251,.251,Color("#ffc494"))
			for s in [-1,1]:a.orb(Vector3(s*.045,.607,-.008),.044,.027,.039,INK)
			a.soft(Vector3(0,.485,.127),.372,.121,.254,.049,WHITE)
			a.soft(Vector3(0,.544,.133),.349,.014,.025,.006,MINT)
			for i in 6:
				var t:=i*.334
				a.soft(Vector3(0,.483+.217*sin(t),-.114-.171*cos(t)),.452,.098,.077,.027,WHITE if i%2 else ROSE,Vector3(t,0,0))
		"axle":
			for s in [-1,1]:
				var p:=Vector3(s*.21,0,0)
				a.orb(p,.105,.232,.232,NAVY)
				a.orb(p+Vector3(s*.039,0,0),.052,.152,.152,WHITE)
				for k in 3:
					var t:=TAU*k/3.
					a.orb(p+Vector3(.069*s,.041*cos(t),.042*sin(t)),.021,.031,.031,ROSE)
		"pup":
			a.orb(Vector3(0,.215,-.029),.277,.265,.418,TAN)
			a.orb(Vector3(0,.269,.121),.307,.104,.213,MINT)
			a.orb(Vector3(0,.389,.166),.389,.326,.298,TAN.lightened(.13))
			a.orb(Vector3(0,.358,.273),.241,.156,.179,WHITE)
			a.orb(Vector3(0,.371,.36),.086,.066,.059,INK)
			a.orb(Vector3(0,.315,.346),.069,.085,.043,ROSE)
			for s in [-1,1]:
				a.orb(Vector3(s*.073,.435,.291),.048,.062,.047,INK)
				a.orb(Vector3(s*.073,.449,.309),.019,.021,.019,WHITE)
				a.orb(Vector3(s*.093,.48,.266),.056,.031,.044,WHITE)
				a.orb(Vector3(s*.155,.491,.143),.119,.247,.111,INK,Vector3(0,0,-.54*s))
		"tail":
			a.orb(Vector3(0,.085,-.067),.086,.214,.097,TAN,Vector3(-.521,0,0))
			a.orb(Vector3(0,.178,-.083),.091,.102,.107,WHITE)
		"paws":
			for s in [-1,1]:
				a.orb(Vector3(s*.078,-.051,0),.109,.162,.126,TAN)
				a.orb(Vector3(s*.078,-.126,.022),.121,.071,.138,WHITE)
		"lead":a.shape("post",Vector3.ZERO,Vector3(.023,1.,.023),ROSE)
		"happy":
			for s in [-1,1]:
				a.orb(Vector3(s*.049,.04,0),.134,.148,.088,ROSE)
				a.orb(Vector3(s*.038,-.014,0),.115,.197,.082,ROSE,Vector3(0,0,-s*.54))
			a.orb(Vector3(-.057,.068,.035),.048,.042,.032,WHITE)
		"waiting":
			a.orb(Vector3(0,.046,0),.064,.215,.071,Color("#e54836"))
			a.orb(Vector3(0,-.094,0),.073,.078,.073,INK)
		"snack":
			# Cut bun with a ruffled lettuce leaf and tomato.
			a.orb(Vector3(0,.041,0),.319,.086,.213,TAN)
			for s in [-1,0,1]:
				a.orb(Vector3(.092*s,.084,.013),.149,.043,.223,Color("#76bc43"))
			a.orb(Vector3(0,.109,0),.277,.044,.219,Color("#f15c3e"))
			a.orb(Vector3(0,.157,0),.303,.094,.211,Color("#ffb554"))
			for j in 4:a.orb(Vector3(.044*(j-1.5),.202,.021*sin(j)),.016,.009,.031,WHITE)
		"tea":
			# A hollow loop for the fingers and a rolled glazed rim. The near
			# edge of the lip is the contact used by WorkContact and the cafe.
			var cream:=Color("#fff0d6")
			var jade:=Color("#319787")
			var glaze:=Color("#f1ac4a")
			var profile:=[[.0,.0,cream],[.061,.0,cream],[.079,.007,cream],[.085,.019,jade],[.089,.031,MINT],[.090,.035,cream],[.099,.148,cream],[.101,.162,jade],[.101,.171,MINT],[.102,.182,glaze],[.102,.19,cream],[.093,.19,cream],[.091,.161,INK],[.0,.161,INK]]
			for i in 28:
				var u:=Vector3(sin(TAU*i/28.),0.,cos(TAU*i/28.))
				var v:=Vector3(sin(TAU*(i+1)/28.),0.,cos(TAU*(i+1)/28.))
				for k in range(1,profile.size()):
					var a0:Array=profile[k-1]
					var a1:Array=profile[k]
					var left:Vector3=u*a0[0]+Vector3.UP*a0[1]
					var right:Vector3=v*a0[0]+Vector3.UP*a0[1]
					var far:Vector3=v*a1[0]+Vector3.UP*a1[1]
					var near:Vector3=u*a1[0]+Vector3.UP*a1[1]
					if k>1:a.triangle(left,near,right,a1[2])
					if k<profile.size()-1:a.triangle(right,near,far,a1[2])
			var root:=Vector3(.09,.042,.0)
			for k in 15:
				var t:=PI*(k+1)/15.
				var q:=Vector3(.09+.088*sin(t),.096-.054*cos(t),0.)
				a.rod(root,q,.032,cream)
				a.orb(q,.032,.032,.032,cream)
				root=q
			for i in 7:
				var t:=TAU*i/7.
				a.orb(Vector3(.023*sin(t),.096+.023*cos(t),.094-.003*absf(sin(t))),.018,.034,.009,jade,Vector3(0.,0.,-t))
			a.orb(Vector3(.0,.096,.095),.028,.028,.011,glaze)
		"talk":
			a.orb(Vector3.ZERO,.431,.229,.109,WHITE)
			a.orb(Vector3(-.099,-.078,0),.08,.12,.08,WHITE,Vector3(0,0,-.45))
			for j in 3:a.orb(Vector3(.089*(j-1),0,.058),.047,.048,.041,NAVY)
	var shape:=a.finish()
	models[key]=shape
	return shape
