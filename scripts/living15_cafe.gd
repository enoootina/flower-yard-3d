extends Node3D
## Reuse the two tables which are already reserved beside the village café.
## Neither patrons nor umbrellas take an extra tile on the path.
const Art=preload("res://scripts/heirloom.gd")
const Family=preload("res://scripts/companions.gd")
const Guest=preload("res://scripts/character_visual.gd")
const Town=preload("res://scripts/town_life.gd")
var patrons:=[]
var rain:=[]
var lights:Node3D
var clock:=0.
var tables:Node3D
var seated:=false

func build()->void:
	name="RiversideCafe"
	tables=Node3D.new()
	add_child(tables)
	for i in 2:
		var x:=4.01+2.49*i
		var place:=Art.new()
		place.shape("post",Vector3.ZERO,Vector3(.34,.029,.34),Art.PALE)
		place.soft(Vector3(0,.034,0),.209,.046,.179,.012,Art.GOLD)
		for j in 3:place.orb(Vector3(-.072+j*.071,.068,.015),.095,.079,.117,Color("#d3374a"))
		Art.instance(tables,place.finish(),Vector3(x-.243,.793,-1.334))
	# Lanterns illuminate the edge of each table without adding shadow maps.
	lights=Node3D.new()
	add_child(lights)
	var lamp:=Art.new()
	lamp.orb(Vector3(0,.088,0),.136,.174,.136,Art.PALE)
	var sphere:=lamp.finish()
	var color:=StandardMaterial3D.new()
	color.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	color.albedo_color=Color("#ffe186")
	color.emission_enabled=true
	color.emission=Color("#ffb05a")
	color.emission_energy_multiplier=1.48
	sphere.surface_set_material(0,color)
	for x in [4.01,6.50]:
		var at:=Vector3(x+.26,.791,-1.379)
		Art.instance(lights,sphere,at)
		var base:=Art.new()
		for y in [.01,.172]:base.shape("post",Vector3.UP*y,Vector3(.146,.034,.146),Art.DARK)
		base.orb(Vector3.UP*.203,.05,.083,.05,Art.GOLD)
		Art.instance(lights,base.finish(),at)

func seat()->void:
	seated=true
	for i in 3:
		var patron:=Guest.new()
		tables.add_child(patron)
		patron.dress("customer",[2,9,6][i])
		var child:=i==1
		var side:=1. if i==1 else -1.
		patron.scale=Vector3.ONE*(.635 if child else .818)
		patron.position=Vector3(4.01 if i<2 else 6.50,0.,-1.36+side*.710)
		patron.rotation.y=PI if side>0. else 0.
		patron.animator.seek(.2,true)
		patron.animator.advance(0.)
		patron.animator.pause()
		var sk:Skeleton3D=patron.head_socket.get_parent()
		patron.position.y=Town.seat_height(patron,.475)
		for suffix in [".r",".l"]:
			var foot:=sk.find_bone("foot"+suffix)
			var flat:=sk.get_bone_global_pose(foot).basis.get_rotation_quaternion()
			for part in ["upperleg","lowerleg"]:
				var id:=sk.find_bone(part+suffix)
				var pose:=sk.get_bone_global_pose(id).basis.get_rotation_quaternion()
				var axis:=Vector3(0,-.29,.957) if part=="upperleg" else Vector3(0,-.98,.202)
				var desired:=Quaternion(pose*Vector3.UP,axis.normalized())*pose
				var parent:=sk.get_bone_global_pose(sk.get_bone_parent(id)).basis.get_rotation_quaternion()
				sk.set_bone_pose_rotation(id,parent.inverse()*desired)
			var shin:=sk.get_bone_global_pose(sk.get_bone_parent(foot)).basis.get_rotation_quaternion()
			sk.set_bone_pose_rotation(foot,shin.inverse()*flat)
		var mug:=Art.instance(patron,Family.shape_for("snack" if child else "tea"))
		var tip:=Marker3D.new()
		mug.add_child(tip)
		mug.scale=Vector3.ONE*(.83 if child else .67)
		tip.position=Vector3(.132,.093,-.012)
		# The table is at y=.780. The drink and the child's snack use
		# the guest's scale, so convert the tabletop to the same space.
		var rest:=Vector3(.095,(.783-patron.position.y)/patron.scale.y,.312 if child else .264)
		mug.position=rest
		var arm:=SkeletonIK3D.new()
		arm.root_bone="upperarm.l"
		arm.tip_bone="hand.l"
		arm.override_tip_basis=false
		sk.add_child(arm)
		arm.target_node=arm.get_path_to(tip)
		arm.start()
		patrons.append({"guest":patron,"mug":mug,"arm":arm,"rest":rest})

func cover(person:Node3D,i:int)->void:
	if i==rain.size():
		var holder:=Node3D.new()
		add_child(holder)
		var cloth:=Art.instance(holder,Town.mesh("canopy",i%Town.COLORS.size()))
		var stick:=Art.instance(holder,Town.mesh("shaft"))
		var grip:=Art.instance(holder,Town.mesh("grip"))
		rain.append({"holder":holder,"shade":cloth,"shaft":stick,"handle":grip,"socket":null})
	var item:Dictionary=rain[i]
	var rig:Skeleton3D=person.head_socket.get_parent()
	if not is_instance_valid(item.socket) or item.socket.get_parent()!=rig:
		var grip:BoneAttachment3D=rig.get_node_or_null("CafeGrip")
		if not grip:
			grip=person.socket(rig,"hand.l")
			grip.name="CafeGrip"
		item.socket=grip
	item.holder.show()
	var peak:=Town.rain_peak(person)
	var wrist:Vector3=item.socket.global_position
	if wrist.distance_squared_to(peak)>5.:wrist=person.global_position+Vector3(.26,.69,.19)
	var axis:=peak-wrist
	item.handle.global_position=wrist
	item.shade.global_position=peak
	item.shade.rotation.x=-.114
	item.shaft.global_position=(wrist+peak)*.5
	item.shaft.basis=Basis(Quaternion(Vector3.UP,axis.normalized()))*Basis.from_scale(Vector3(1.,axis.length(),1.))

func update(dt:float,g,detail:int,calm:bool)->void:
	if not calm:clock+=dt
	var town=g.valley.village
	var rain_count:=0
	var c=g.market.campaign
	if c.weather=="Дождь" and c.region!=2:
		for person in town.people:
			if person.node.visible and g.camera.is_position_in_frustum(person.node.global_position+Vector3.UP):
				cover(person.node,rain_count)
				rain_count+=1
				if rain_count>=[2,5,7,8][detail]:break
	for i in range(rain_count,rain.size()):rain[i].holder.hide()
	lights.visible=c.evening()
	var open:bool=detail>0 and town.clock()<192.
	tables.visible=open
	if open and not seated:seat()
	for i in patrons.size():
		var entry:Dictionary=patrons[i]
		var active:bool=open and (i<2 or detail>=2)
		entry.guest.visible=active
		if not active:
			if entry.arm.is_running():entry.arm.stop()
			continue
		if not entry.arm.is_running():entry.arm.start()
		var phase:=fposmod(clock+1.79*i,5.75)
		var lift:=0. if calm else smoothstep(0.,.71,phase)*(1.-smoothstep(1.41,2.1,phase))
		entry.guest.rotation.y=(PI if i==1 else 0.)+(.084*sin(phase*1.092) if not calm else 0.)
		entry.guest.expression("sip" if lift>.56 else "smile")
		if lift>.12:entry.guest.look_at_point(entry.mug.global_position,.18)
		var person:Node3D=entry.guest
		var mug:MeshInstance3D=entry.mug
		# Bring the near rim or bun edge to the lips in local space,
		# keeping it clear of the table as it moves toward the face.
		var sk:Skeleton3D=person.head_socket.get_parent()
		var head:=sk.global_transform*sk.get_bone_global_pose(sk.find_bone("head"))
		var mouth:=person.to_local(head*person.face.transform*Vector3(0,.059,.137))
		var rim:=Vector3(0,.102,-.108) if i==1 else Vector3(0,.19,-.102)
		mug.rotation.x=(-.1 if i==1 else -.43)*lift
		var rest:Vector3=entry.rest
		mug.position=rest.lerp(mouth-mug.basis*rim,lift)+Vector3.UP*(.055*sin(PI*lift))
