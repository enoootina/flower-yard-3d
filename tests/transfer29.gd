extends SceneTree
const Actor=preload("res://scripts/market_actor.gd")
var failures:=0
var checks:=0
func check(ok:bool,msg:String)->void:
	checks+=1
	if not ok:
		if failures<6:push_error(msg)
		failures+=1

func _initialize()->void:
	call_deferred("run")

func run()->void:
	var area:=Node3D.new()
	root.add_child(area)
	var guests:=[]
	for i in 12:
		var c:=Actor.new()
		area.add_child(c)
		c.setup("customer",Vector3(i*1.6,0.,0.),i)
		c.shop_id=i%6
		c.order=2
		c.set_meta("choosing",.0)
		c.skin.action(&"Interact")
		guests.append(c)
	for i in 22:await process_frame
	for c in guests:
		c.carry_purchase(c.shop_id)
		c.skin.locomotion(.8)
	var cane=guests[11].skin.keepsake
	var sk:Skeleton3D=cane.get_skeleton()
	var grip:BoneAttachment3D=guests[11].skin.socket(sk,"hand.r")
	var length:=.0
	var last_tip:=Vector3.INF
	var floor_contacts:=0
	var clearance:=.0
	var peak_slip:=.0
	var peak_hand:=.0
	for frame in 112:
		for c in guests:
			if frame<80:
				c.rotation.y=1.2*smoothstep(42.,66.,frame)
				c.position+=c.basis.z*.04
			else:c.skin.locomotion(0.)
		await process_frame
		for c in guests:
			check(c.skin.keepsake.object.visible and c.skin.keepsake.take>.999,"lost belongings on transfer")
			check(c.parcel.get_parent()==c.skin.shopping_hand and c.received==2,"missing purchase")
			check(c.parcel.global_position.distance_to(c.skin.shopping_hand.global_position)<.14,"detached purchase")
			var expected:="hand.l" if c.outfit in [0,3,4,5,9,11] else "hand.r"
			check(c.skin.shopping_hand.bone_name==expected,"incorrect receiving hand")
		# Use the actual, displayed bone attachments after the skeleton pass.
		var prop:Transform3D=cane.object.global_transform
		var point:=prop*Vector3(0,-.838,0)
		var hand:Vector3=grip.global_position
		peak_hand=maxf(peak_hand,hand.distance_to(prop.origin))
		if frame==0:length=point.distance_to(prop.origin)
		check(absf(point.distance_to(prop.origin)-length)<.00015,"shaft length")
		check(point.y>.005 and point.y<.13,"cane through floor "+str(point))
		if point.y<=.01 and last_tip.is_finite() and last_tip.y<=.01:
			floor_contacts+=1
			peak_slip=maxf(peak_slip,last_tip.distance_to(point))
		clearance=maxf(clearance,point.y)
		last_tip=point
		check(hand.is_finite() and peak_hand<.115,"palm off handle")
	print("Grip ",peak_hand," cane contact frames ",floor_contacts," clearance ",clearance," stance drift ",peak_slip)
	check(floor_contacts>=30 and clearance>.085 and peak_slip<.063,"planted tip during support")
	check(absf(last_tip.y-.009)<.0002,"plant on stop")
	# Both lane orientations for each companion type. Motion controllers
	# of the companions are disabled in this isolated queue fixture.
	for i in 12:
		var c=guests[i]
		c.lane=i%2
		var party=preload("res://scripts/companions.gd").new()
		party.join_party(c,(i/2)%3)
		party.set_process(false)
	for i in 12:await process_frame
	for c in guests:
		var hand:BoneAttachment3D=c.skin.shopping_hand
		var pos:Vector3=c.to_local(hand.global_position)
		check(hand.bone_name==("hand.r" if c.lane==0 else "hand.l"),"opposite arm reserved")
		check(absf(pos.x)>.16 and pos.z>.16 and pos.y>.48,"carrying in an outside lane "+str(pos))
		check(not c.skin.keepsake.object.visible and c.parcel.is_visible_in_tree(),"one parcel with companion")
	area.free()
	if failures==0:print("PASS: ",checks," checks, twelve transfers, gait, cane length and footfall")
	else:print("FAILED ",failures," of ",checks)
	quit(1 if failures>0 else 0)
