extends SceneTree
# Inspect the actual displayed purchase, including the first skeleton pass.
const Actor=preload("res://scripts/market_actor.gd")
const Ground=preload("res://scripts/field_ground.gd")
var failures:=0
var checks:=0
var first:=0

func _initialize()->void:
	call_deferred("run")

func check(ok:bool,msg:String)->void:
	checks+=1
	if not ok:
		if failures<6:push_error(msg)
		failures+=1

func restored(c)->void:
	first+=1
	var basis:Basis=c.parcel.global_basis
	check(c.skin.keepsake.take>.999,"restored order needs no second pickup")
	check(basis.get_scale().distance_to(Vector3.ONE)<.001,"first frame distorts order")
	check(basis.y.angle_to(Vector3.UP)<.36,"first frame turns order over")

func run()->void:
	var area:=Node3D.new()
	root.add_child(area)
	var guests:=[]
	for i in 12:
		var c:=Actor.new()
		area.add_child(c)
		c.setup("customer",Vector3.ZERO,i)
		c.shop_id=i%6
		c.order=2
		c.carry_purchase(c.shop_id)
		c.skin.locomotion(.8)
		c.skin.keepsake.get_skeleton().skeleton_updated.connect(restored.bind(c),CONNECT_ONE_SHOT)
		guests.append(c)
	for i in 4:await process_frame
	check(first==12,"sampled every restored order")
	var guest=guests.pop_back()
	for c in guests:c.free()
	var cane=guest.skin.keepsake
	var sk:Skeleton3D=cane.get_skeleton()
	var shoulder:BoneAttachment3D=guest.skin.socket(sk,"upperarm.r")
	var elbow:BoneAttachment3D=guest.skin.socket(sk,"lowerarm.r")
	var last:=Vector3.INF
	var peak:=.0
	var planted:=0
	# Sample the same walk with long and short per-frame displacements.
	# Crossing the wrap in one frame must not resurrect the last foothold.
	for hz in [15,24,30,60]:
		for i in 80:
			guest.position+=guest.basis.z*(2.35/hz)
			await process_frame
			var tip:Vector3=cane.object.global_transform*Vector3(0,-.838,0)
			if last.is_finite() and last.y<.010 and tip.y<.010:
				peak=maxf(peak,last.distance_to(tip))
				planted+=1
			check(tip.distance_to(guest.position)<.86,"cane beyond reach")
			check(elbow.global_position.distance_to(shoulder.global_position)<.335,"stretched arm")
			last=tip
	check(planted>=24 and peak<.065,"slipping at contact")
	# Turn in place, then stop before the end of the swing.
	for i in 17:
		guest.rotation.y+=.13
		await process_frame
	guest.skin.locomotion(0.)
	for i in 20:await process_frame
	var tip:Vector3=cane.object.global_transform*Vector3(0,-.838,0)
	check(absf(tip.y-.009)<.0002,"plant on stop")
	check(guest.to_local(tip).x<-.10,"tip remains on handle side after turn")
	# The stick may be on grass even though the actor is on stone.
	var paving:=MeshInstance3D.new()
	paving.name="GardenFlagstones"
	paving.mesh=PlaneMesh.new()
	paving.mesh.set_meta(&"walk_bounds",[PackedVector2Array([Vector2(-.1,-2.),Vector2(3.,-2.),Vector2(3.,2.),Vector2(-.1,2.)])])
	root.add_child(paving)
	guest.setup_footing()
	guest.rotation.y=.0
	for x in [.0,1.]:
		guest.position=Vector3(x,0.,0.)
		for i in 12:await process_frame
		tip=cane.object.global_transform*Vector3(0,-.838,0)
		var floor_y:=Ground.LAWN if x==.0 else Ground.Paths.LEVEL
		check(absf(tip.y-floor_y-.003)<.0002,"off-path or on-path ferrule "+str(tip))
	paving.queue_free()
	print("Near-floor pairs ",planted,", peak movement ",peak)
	# Deterministically exercise a late skeleton notification when leaving
	# the live scene. No transform may be sampled once the visitor is gone.
	var planted_at:Vector3=cane.step_anchor
	area.remove_child(guest)
	cane._process_modification()
	check(cane.step_anchor==planted_at,"late cane callback on exit")
	guest.free()
	area.free()
	print("PASS" if failures==0 else "FAILED",": ",checks," carry checks, ",failures," failures")
	quit(1 if failures>0 else 0)
