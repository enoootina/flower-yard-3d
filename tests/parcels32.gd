extends SceneTree
const Actor=preload("res://scripts/market_actor.gd")
var bad:=0
var checks:=0
func _initialize()->void:call_deferred("run")
func check(ok:bool,msg:String)->void:
	checks+=1
	if not ok:
		if bad<10:push_error(msg)
		bad+=1

func run()->void:
	var market:=Node3D.new()
	root.add_child(market)
	var guests:=[]
	for i in 12:
		var actor:=Actor.new()
		market.add_child(actor)
		actor.setup("customer",Vector3.RIGHT*i*2.,i)
		actor.order=2 if i<6 else 5
		actor.shop_id=i%3
		actor.carry_purchase(actor.shop_id)
		actor.skin.locomotion(.72)
		guests.append(actor)
		actor.skin.head_socket.get_parent().skeleton_updated.connect(sample.bind(actor))
		var penetration:=0
		var size:=1.13 if actor.order>3 else 1.
		for flower in actor.parcel.get_children():
			if flower.name=="Wrapping":continue
			var points:PackedVector3Array=flower.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
			for v in points:
				var p:Vector3=flower.transform*v/size
				if p.y>.32:continue
				var t:=clampf((p.y+.016)/.291,0.,1.)
				var wide:=lerpf(.071,.246,t)
				var deep:=lerpf(.071,.228,t)
				if Vector2(p.x/wide,p.z/deep).length()>.98:penetration+=1
		check(penetration==0,"Wrap "+str(actor.outfit)+" exterior vertices "+str(penetration))
	for step in 60:
		await process_frame
		if step<3:continue
		n=step
	check(checks>=600,"received poses")
	market.free()
	if bad==0:print("PASS: ",checks," parcel and elbow checks")
	quit(1 if bad else 0)

var n:=0
func sample(actor:Actor)->void:
	if n<3:return
	var sk:Skeleton3D=actor.skin.head_socket.get_parent()
	var suffix:=".l" if actor.skin.shopping_hand.bone_name=="hand.l" else ".r"
	var a:=sk.global_transform*sk.get_bone_global_pose(sk.find_bone("upperarm"+suffix)).origin
	var b:=sk.global_transform*sk.get_bone_global_pose(sk.find_bone("lowerarm"+suffix)).origin
	var c:=sk.global_transform*sk.get_bone_global_pose(sk.find_bone("hand"+suffix)).origin
	var angle:=rad_to_deg((c-b).angle_to(a-b))
	if n==18:print("Visitor ",actor.outfit," drop ",a.y-b.y," angle ",angle)
	check(a.y-b.y>.165 and b.distance_to(c)<.388 and angle>61. and angle<149.,"parcel elbow "+str(actor.outfit)+" "+str(angle))
