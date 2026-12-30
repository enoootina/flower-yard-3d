extends "res://tests/machines.gd"
## Run with godot --headless --fixed-fps 60 --script res://tests/belt_routes21.gd
## Reuse the isolated market fixture and purchase/reload helpers.
const INPUTS:=[0,2,0,3]
const OUTPUTS:=[3,4,5,7]
var routes:=0
var max_turn:=0.

func route(id:String,kind:int,back:bool)->PackedVector3Array:
	var context:="%s %s region %d"%[id,"return" if back else "supply",c.region]
	tech.dispatch(id,kind,back)
	check(tech.packages.size()==1,"Single tote "+context)
	if tech.packages.is_empty():return PackedVector3Array()
	var box:Dictionary=tech.packages[0]
	var points:PackedVector3Array=box.route
	var origin:Vector3=tech.branch(id if back else "store")
	var end:Vector3=tech.branch("store" if back else id)
	check(points.size()>12 and box.speed>0.,"Missing bend samples "+context)
	if points.size()<2 or box.speed<=0.:
		tech.animate_belts(10.)
		return points
	check(points[0].distance_to(origin)<.65 and points[-1].distance_to(end)<.65,"Wrong terminals "+context)
	check(box.node.position.is_equal_approx(points[0]),"Tote must spawn on the track "+context)
	var turn:=0.
	var valid:=true
	var distance:=0.
	# Check the actual animation at each segment midpoint. The time
	# comes from the accumulated distance, including any stagger.
	for i in range(1,points.size()):
		var delta:=points[i]-points[i-1]
		if not delta.is_finite() or delta.length()<.00001:
			valid=false
			break
		if i>=2:turn=maxf(turn,rad_to_deg(delta.angle_to(points[i-1]-points[i-2])))
		var midpoint:=distance+.5*delta.length()
		tech.animate_belts(midpoint/float(box.speed)-float(box.elapsed))
		if tech.packages.is_empty() or box.node.position.distance_to(points[i-1].lerp(points[i],.5))>.035:
			check(false,"Tote left route at segment %d "%i+context)
			break
		distance+=delta.length()
	check(valid,"Invalid segment "+context)
	max_turn=maxf(max_turn,turn)
	check(turn<25.,"Abrupt %.1f degree corner "%turn+context)
	tech.animate_belts(6.)
	check(tech.packages.is_empty(),"Arrival did not retire tote "+context)
	routes+=1
	return points

func combinations()->void:
	# All subsets include disconnected purchases and the two closest
	# neighbours (florist and jam). No shop must depend on purchase order.
	var inventory:Array=m.goods.duplicate()
	var wallet:int=m.money
	for mask in 16:
		tech.state.purchases.clear()
		for i in tech.LINES.size():
			if mask & (1<<i):tech.state.purchases[tech.LINES[i]]=true
		tech.refresh_tracks()
		if mask==0:
			check(not tech.rail and not tech.occupies(tech.branch("store")),"Orphan empty track")
			continue
		check(tech.rail and tech.rail.visible and tech.rail.mesh.get_surface_count()==1,"Shared track mesh")
		check(tech.occupies(tech.branch("store")),"Warehouse endpoint")
		for i in tech.LINES.size():
			var id:String=tech.LINES[i]
			if not tech.owned(id):continue
			check(tech.occupies(tech.branch(id)),"Missing terminal "+id)
			var outbound:=route(id,INPUTS[i],false)
			var inbound:=route(id,OUTPUTS[i],true)
			if outbound.size()<2 or inbound.size()<2:continue
			check(outbound[0].distance_to(inbound[-1])>.2 and outbound[-1].distance_to(inbound[0])>.2,"Merged lanes "+id)
		await process_frame
	check(m.goods==inventory and m.money==wallet,"Visual deliveries changed inventory")

func production()->void:
	purchase("mill")
	m.goods=[2,2,0,0,0,0,0,0]
	m.industry(.1)
	check(tech.packages.size()==2 and m.goods[0]==0 and m.goods[1]==0,"One charge per ingredient")
	tech.animate_belts(.2)
	var active:Array=tech.packages.duplicate()
	purchase("jam")
	check(tech.packages.size()==2,"Adding a spur must not replay or lose deliveries")
	for box in active:
		check(is_instance_valid(box.node) and not box.node.is_queued_for_deletion(),"Tote lost while extending belt")
	tech.animate_belts(6.)
	m.industry(3.)
	m.industry(.1)
	check(m.goods[3]==1 and tech.packages.size()==1 and tech.packages[0].back,"Single finished product")
	reopen()
	check(tech.packages.is_empty() and m.goods==[0,0,0,1,0,0,0,0],"Reload replayed a transfer")
	check(tech.toggle("mill") and not tech.enabled("mill"),"Disable florist")
	tech.dispatch("mill",0)
	check(tech.packages.is_empty(),"Stopped line dispatched")
	check(tech.toggle("mill") and tech.enabled("mill"),"Resume florist")
	tech.dispatch("mill",0)
	check(tech.packages.size()==1,"Restarted line idle")
	c.profile.calm=true
	tech.animate_belts(.01)
	tech.dispatch("mill",3,true)
	check(tech.packages.is_empty(),"Reduced motion left totes")
	m.goods[2]=3
	m.industry(3.)
	m.industry(.1)
	check(tech.packages.is_empty() and m.goods[2]==0 and m.goods[4]==1,"Reduced motion must retain production")
	c.profile.calm=false

func run()->void:
	for region in 3:
		setup_farm(region)
		production()
		await combinations()
		m.saving=false
		g.free()
		DirAccess.remove_absolute(file)
		await process_frame
	check(routes==192,"Every lane in every subset")
	print("Belt routes ",routes,", checks ",checks,", maximum heading change ",max_turn)
	print("FAILED" if failures else "PASS: 192 curved deliveries, 48 layouts, rebuild, toggles, reduced motion and reload")
	quit(1 if failures else 0)
