extends SceneTree
# Launch with --fixed-fps 60. Sample the displayed boot vertices after
# skinning, independent of navigation height and the contact solver.
const Actor=preload("res://scripts/market_actor.gd")
const Rig=preload("res://scripts/cast_rig.gd")
var failures:=0
func _initialize():call_deferred("go")
func scan(x):
	var sk=x.head_socket.get_parent()
	var arr=x.suit.mesh.surface_get_arrays(0)
	var pts=arr[Mesh.ARRAY_VERTEX]
	var ids=arr[Mesh.ARRAY_BONES]
	var weights=arr[Mesh.ARRAY_WEIGHTS]
	var data={}
	for side in [".r",".l"]:
		var foot=sk.find_bone("foot"+side)
		var sole=PackedVector3Array()
		for i in pts.size():
			if pts[i].y>=.085:continue
			for k in range(i*4,i*4+4):
				if ids[k]==foot and weights[k]>.999:sole.append(pts[i])
		data[foot]=sole
	return data
func bottom(x,data):
	var sk=x.head_socket.get_parent()
	var y=INF
	for foot in data:
		var pose=sk.global_transform*sk.get_bone_global_pose(foot)*x.suit.skin.get_bind_pose(foot)
		for p in data[foot]:y=minf(y,(pose*p).y)
	return y
func check(ok:bool,msg:String)->void:
	if not ok:
		push_error(msg)
		failures+=1
func go():
	seed(2932)
	var g=load("res://scenes/garden.tscn").instantiate()
	g.persist_trade=false
	root.add_child(g)
	g.set_process(false)
	g.set_physics_process(false)
	var p=g.player
	p.set_physics_process(false)
	g.market.audio.set_enabled(false)
	g.market.set_process(false)
	g.market.set_physics_process(false)
	g.market.campaign.profile.calm=false
	for i in 12:await process_frame
	var data=scan(p.body)
	var s=g.land.get_node("GardenSteps").mesh.get_faces()[0]
	var crowd:=[]
	for i in 20:
		var a=Actor.new()
		g.market.add_child(a)
		a.setup("customer" if i<12 else Rig.ROLES[i-12],Vector3(-8.6,0,18.05),i)
		crowd.append([a,scan(a.skin)])
	for test in [[Vector3(-8.6,0.,18.05),.029],[Vector3(-4.0,0.,-3.1),-.026],[Vector3(s.x,0.,s.z),s.y]]:
		p.position=test[0]
		for pair in crowd:pair[0].position=test[0]
		for i in 21:
			p._physics_process(1./60.)
			await process_frame
		var hy=bottom(p.body,data)-test[1]
		var shadow=p.body.get_node("ContactShadow").global_position.y-test[1]
		check(absf(hy)<.003 and absf(shadow-.004)<.0001,"Player or shadow offset")
		var low=INF
		var high=-INF
		for pair in crowd:
			var y=bottom(pair[0].skin,pair[1])-test[1]
			low=minf(y,low)
			high=maxf(y,high)
			check(absf(y)<.007,"Boot "+str([pair[0].role,pair[0].outfit,y]))
		print("TEST ",test[0]," hero ",hy," NPC ",low," .. ",high," shadow ",shadow)
		var worker=crowd[12][0]
		worker.harvest_pose()
		var ymin=INF
		var ymax=-INF
		for i in 32:
			await process_frame
			var y=bottom(worker.skin,crowd[12][1])-test[1]
			ymin=minf(ymin,y)
			ymax=maxf(ymax,y)
		print("HARVEST ",ymin," .. ",ymax)
		check(ymin>-.010 and ymax<.012,"Harvest lean")
	# Follow the garden path across the joints, then cross the verge.
	var max_step:=.0
	for row in g.land.get_node("GardenSteps").get_meta("rows"):
		for i in range(1,row.size()):
			var mid:Vector2=row[i].lerp(row[i-1],.5)
			check(absf(p.Ground.level(g.paving,mid)-s.y)<.001,"Dip between garden slabs")
		p.position=Vector3(row[0].x,.0,row[0].y)
		p._physics_process(1./60.)
		for i in 25:
			var before:float=p.look.position.y
			p.position.x+=.06
			p.look.rotation.y+=.10
			p._physics_process(1./60.)
			max_step=maxf(max_step,absf(p.look.position.y-before))
	print("KERB max vertical delta ",max_step)
	check(max_step>.001 and max_step<.011,"Kerb rise at 60 fps")
	g.free()
	if failures==0:print("PASS: hero and 20 costumes on three surfaces, harvest, shadows, slab joints and kerbs")
	quit(1 if failures>0 else 0)
