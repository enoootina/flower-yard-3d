extends SceneTree
# Exercise the old 0.10 layout on disk and verify a second load is a no-op.
const Roads=preload("res://scripts/avenues.gd")
var failed:=false
func check(ok:bool,message:String)->void:
	if not ok:
		failed=true
		push_error(message)
func _initialize()->void:call_deferred("run")
func old_save(path:String)->void:
	var cfg:=ConfigFile.new()
	cfg.set_value("farm","layout_version",2)
	cfg.set_value("farm","campaign",{"level":6,"sector":4,"structures":{"hive":true,"kettle":true,"perfume":true},"fountain":3})
	cfg.set_value("atlas","region",0)
	var shops:=[]
	for i in 8:shops.append([true,3,false,3])
	cfg.set_value("farm","shops",shops)
	cfg.set_value("farm","player",Vector3(23.98,0,6.74))
	cfg.set_value("farm","yard_day",{"decorations":[{"id":2,"at":Vector3(10,0,2.1),"turn":1}]})
	cfg.set_value("farm","guests",[
		{"shop_id":7,"entry_step":2,"position":Vector3(22.64,0,9.22),"lane":1,"order":1,"outfit":2},
		{"shop_id":6,"entry_step":2,"exit_step":4,"leaving":true,"purchased":true,"position":Vector3(.72,0,16.),"lane":1,"order":1,"outfit":4}])
	check(cfg.save(path)==OK,"Save fixture")

func connected(nav:RID,a:Vector3,b:Vector3)->void:
	var path:=NavigationServer3D.map_get_path(nav,a,b,true)
	check(not path.is_empty() and path[0].distance_to(a)<.39 and path[-1].distance_to(b)<.39,"Disconnected %s -> %s"%[a,b])

func geometry(m)->void:
	check(absf(Roads.BOUNDS.get_area()/(39.09*29.4)-1.64)<.001,"Farm area +64%")
	for i in range(1,5):check(Roads.EAST[i]>Roads.EAST[i-1],"Sectors must grow")
	for k in 8:
		if k>0:check(Roads.STALLS[k]-Roads.STALLS[k-1]>=5.34,"Spacing")
		var end:float=m.stall(k).z+1.65+m.LINE_GAP*(m.LANE_CAPACITY-1)
		check(end+.9<minf(Roads.arrival(k),Roads.departure(k)),"Queue clearance")
		check(Roads.exit_x(k)>m.stall(k).x+2.15,"Departure beside the last lane")
		check(Roads.reserved(Vector2(m.stall(k).x,end)),"Queue protected")
	var nav:RID=m.routes.get_navigation_map()
	var start:=Vector3(-8.,0,Roads.STAFF_Z)
	connected(nav,start,Vector3(32.,0,Roads.STAFF_Z))
	connected(nav,start,Vector3(-10.,0,Roads.HIGHWAY_Z))
	connected(nav,start,Vector3(24.,0,Roads.HIGHWAY_Z))
	connected(nav,start,Vector3(31.,0,-7.))
	for k in [0,7]:connected(nav,start,Roads.entry(k))
	for x in Roads.PASSAGES:connected(nav,Vector3(x,0,Roads.STAFF_Z),Vector3(x,0,Roads.arrival(4)))

func run()->void:
	var path:="user://avenues-%d.cfg"%Time.get_ticks_usec()
	old_save(path)
	for attempt in 2:
		var g=load("res://scenes/garden.tscn").instantiate()
		g.trade_save_path=path
		root.add_child(g)
		g.set_physics_process(false)
		g.player.set_physics_process(false)
		var m=g.market
		m.audio.set_enabled(false)
		for _s in 25:await process_frame
		check(g.player.position.is_equal_approx(m.desk(7)),"Cashier location")
		check(m.visitors.size()==2,"Customers")
		if m.visitors.size()==2:
			var guest=m.visitors[0]
			check(guest.position.is_equal_approx(m.queue_spot(guest,0)),"Visitor moved with queue")
			check(m.visitors[1].purchased and m.visitors[1].exit_step==5,"Visitor took the east exit")
		check(g.estate.data.rewards.count(2)==1 and m.daylife.state.decorations.is_empty(),"Recover blocked furniture once")
		geometry(m)
		m.save_game()
		m.saving=false
		g.free()
		for _s in 3:await physics_frame
	DirAccess.remove_absolute(path)
	if not failed:print("PASS: expanded lanes, access, 0.10 save migration and reload")
	quit(1 if failed else 0)
