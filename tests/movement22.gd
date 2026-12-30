extends "res://tests/machines.gd"
var nav
const DT:=1./60.
func walk_to(from:Vector3,dest:Vector3)->float:
	p.position=from
	p.velocity=Vector3.ZERO
	nav.go(dest)
	for i in 1150:
		p.motion_input=Vector2.ZERO
		nav.steer(DT)
		if not nav.target.is_finite():break
		p._physics_process(DT)
		p.position.x=clampf(p.position.x,-12.24,c.EAST[c.sector]-.24)
		p.position.z=clampf(p.position.z,-15.23,22.25)
	return p.position.distance_to(dest)
func run()->void:
	seed(706)
	setup_farm(0)
	ui.close()
	nav=g.expansion.nav
	# Send the first command before the navigation server has synced.
	var graph=m.routes.get_navigation_map()
	nav.go(m.desk(3))
	for tick in 120:
		await physics_frame
		p.motion_input=Vector2.ZERO
		nav.steer(DT)
		if NavigationServer3D.map_get_iteration_id(graph)>0 and NavigationServer3D.map_get_path(graph,Vector3(0,0,21),m.desk(3),true).size()>=2:break
	check(nav.target.is_finite(),"keep early navigation command during graph sync")
	nav.stop()
	for i in [3,4]:
		for x in range(-4,5):
			for z in range(-4,5):
				var origin:=Vector3(.25*x,0,21.+.25*z)
				check(walk_to(origin,m.desk(i))<=1.10,"reach desk %d from %s"%[i,origin])
	for id in ["mill","jam"]:purchase(id)
	await physics_frame
	var minimum:=INF
	for lag in range(0,125):
		m.goods=[2,2,0,0,0,0,0,0]
		m.inputs=[0,0]
		m.jam_input=0
		m.crafting=-1.
		m.jam_time=-1.
		m.output=0
		m.jam_output=0
		m.freight_clock=60.
		var best:=INF
		for f in 255:
			if f==lag:m.goods[2]=3
			tech.animate_belts(DT)
			m.industry(DT)
			for a in tech.packages:
				if not a.node.visible or a.id!="mill" or not a.back:continue
				for b in tech.packages:
					if not b.node.visible or b.id!="jam" or b.back:continue
					var d:float=a.node.position.distance_to(b.node.position)
					best=minf(best,d)
		minimum=minf(minimum,best)
		tech.animate_belts(10.)
		if lag%10==0:await process_frame
	check(is_finite(minimum) and minimum>=.387,"crate clearance at junction, min=%s"%minimum)
	m.saving=false
	g.free()
	DirAccess.remove_absolute(file)
	if failures==0:print("PASS: market entry from 162 starts and concurrent conveyors at 125 offsets")
	quit(1 if failures else 0)
