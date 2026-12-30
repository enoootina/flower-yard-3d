extends SceneTree
# Test isolated regional saves and payload ownership without touching player data.
var file:="user://cargo_%d_%d.cfg"%[OS.get_process_id(),Time.get_ticks_usec()]
var g
var m
var p
var tech
var d
var checks:=0
var bad:=0

func _initialize()->void:call_deferred("run")
func check(ok:bool,msg:String)->void:
	checks+=1
	if not ok:
		bad+=1
		push_error(msg)
func open()->void:
	g=load("res://scenes/garden.tscn").instantiate()
	g.trade_save_path=file
	root.add_child(g)
	g.set_physics_process(false)
	g.set_process(false)
	m=g.market
	p=g.player
	p.set_physics_process(false)
	m.audio.set_enabled(false)
	tech=g.machines
	d=m.daylife
func again()->void:
	m.save_game()
	check(not m.dirty,"save")
	m.saving=false
	g.free()
	open()
func fixture(region:int)->void:
	var cfg:=ConfigFile.new()
	cfg.set_value("atlas","region",region)
	cfg.set_value("farm","layout_version",2)
	cfg.set_value("farm","avenues_version",1)
	cfg.set_value("farm","money",3000)
	cfg.set_value("farm","shops",[[true,1,false,0],[true,1,false,0],[true,1,false,0]])
	cfg.set_value("farm","campaign",{"level":3,"sector":3})
	cfg.set_value("farm","goods",[10,10,0,0,0,0,0,0])
	cfg.set_value("farm","freight_goal",[6,4])
	cfg.set_value("farm","loaded",[0,0])
	cfg.set_value("farm","yard_day",{"cart":[-1,8,"bad"]})
	check(cfg.save(file)==OK,"fixture")
	open()
	check(m.freight_goal==[6,4,0,0,0,0,0,0] and m.loaded.size()==8 and d.state.cart.is_empty(),"old short order and cart")
func conserved()->void:
	for k in 2:
		var n:int=m.goods[k]+d.state.cart.count(k)+tech.state.load.count(k)+p.count_kind(k)+m.loaded[k]
		for w in m.workers:n+=w.bag.count(k)
		check(n==10,"inventory conservation "+str(k))
func deliveries()->void:
	p.position=m.DOCK
	d.load_cart()
	check(d.state.cart.size()==4 and m.freight_remaining(0)==2,"manual load")
	var w=m.hire("porter")
	w.position=m.DOCK
	d.towing=true
	d.send_porter("truck")
	check(d.dispatch.has(w) and d.dispatch[w].qty==2,"remaining quota")
	again()
	w=m.workers[0]
	check(d.dispatch.has(w) and not d.dispatch[w].taken,"dispatch before pickup")
	w.position=m.DOCK
	d.courier(w,.1)
	check(w.bag==[0,0] and m.goods[0]==4,"pickup once")
	again()
	w=m.workers[0]
	check(d.dispatch.has(w) and d.dispatch[w].taken,"dispatch after pickup")
	w.position=m.loading_point()
	d.courier(w,.1)
	check(m.loaded[0]==2 and w.bag.is_empty(),"courier committed")
	conserved()
	p.position=m.DOCK
	check(tech.buy("tractor") and tech.drive("tractor"),"drive tractor")
	check(tech.pack_order() and tech.state.load==[1,1,1,1],"do not take reserved goods")
	check(m.freight_remaining(0)==0 and m.freight_remaining(1)==0,"all reserved")
	conserved()
	tech.drive("")
	p.position=m.DOCK
	d.load_cart()
	check(d.state.cart.size()==4,"parked trailer counted")
	d.towing=true
	p.position=m.loading_point()
	p.collect(0,p.position)
	m.goods[0]-=1
	m.transfer()
	check(m.loaded[0]==2 and p.count_kind(0)==1,"automatic basket cannot displace cart")
	d.unload_cart()
	check(m.loaded[0]==6 and d.state.cart.is_empty(),"cart committed")
	conserved()
	tech.drive("tractor")
	p.position=m.loading_point()
	tech.transfer()
	check(m.loaded==m.freight_goal and tech.state.load.is_empty(),"trailer committed")
	conserved()
	var old:int=m.campaign.shipments
	m.industry(.1)
	again()
	m.industry(.1)
	check(m.campaign.shipments==old+1,"one reward after reload")
func porter_reserve()->void:
	m.truck_pause=0.
	m.freight_goal=[3,0,0,0,0,0,0,0]
	m.goods[0]=10
	var w=m.workers[0]
	w.position=m.DOCK
	w.job={"verb":"take","k":0,"units":3,"at":m.DOCK,"dest":"truck"}
	check(m.freight_remaining(0)==0 and m.freight_remaining(0,w)==3,"pickup reserved")
	m.crew.tick(w,.1)
	check(w.bag.size()==3 and m.freight_remaining(0)==0,"pickup still reserved during cooldown")
	again()
	w=m.workers[0]
	check(w.delivering and m.crew.porter(w).verb=="truck","ordinary porter keeps its destination")
	w.job=m.crew.porter(w)
	again()
	w=m.workers[0]
	check(w.job.get("verb")=="truck" and w.job.get("k")==0,"truck job after reload")
	w.position=m.loading_point()
	m.crew.tick(w,.1)
	check(m.loaded[0]==1 and w.bag.size()==2 and m.freight_remaining(0)==0,"porter unloads only its order")
	m.loaded[0]=0
	w.bag.clear()
	w.delivering=false
func full_store()->void:
	p.position=m.DOCK
	m.freight_goal=[6,4,0,0,0,0,0,0]
	m.goods=[10,10,0,0,0,0,0,0]
	tech.state.load=[0,0,0,0,0,0,1,1,1,1]
	check(tech.pack_order() and tech.state.shipping and tech.state.load.size()==10,"preloaded order")
	check(not tech.empty_trailer() and tech.state.shipping,"blocked return keeps order")
	m.goods[0]=8
	check(tech.empty_trailer() and tech.state.shipping and tech.state.load.size()==8 and m.goods[0]==10,"partial return")
	tech.cancel_order()
	check(not tech.state.shipping and tech.state.load.size()==8,"cancel keeps trailer goods")
	again()
	check(not tech.state.shipping and tech.state.load.size()==8,"cancel persisted")
func road()->void:
	var valley=g.valley
	var o=valley.outlands
	valley.start(5)
	p.position=valley.ORIGIN+o.points.garage
	o.buy_auto(0)
	o.go(3)
	var before:int=m.money
	o.motor(5.)
	check(o.riding and o.last_bag==2 and o.bonus==1 and o.moving.pickup1.get_parent()==o.moving.vehicle,"swept crates and rear rack")
	o.motor(5.)
	check(not o.riding and o.d.road==1 and m.money==before+10,"road payout")
	o.motor(1.)
	check(m.money==before+10 and o.d.road==1,"no duplicate on late tick")
	o.go(1)
	o.motor(2.)
	valley.leave()
	check(m.money==before+10 and o.d.road==1 and p.look.visible,"cancel road")
	again()
	check(m.money==before+10 and g.valley.outlands.d.road==1 and tech.state.load.size()==8,"persistent ride and trailer")
func run()->void:
	for i in 3:
		fixture(i)
		deliveries()
		porter_reserve()
		full_store()
		if i==0:road()
		m.saving=false
		g.free()
		await process_frame
	DirAccess.remove_absolute(ProjectSettings.globalize_path(file))
	print("Cargo checks ",checks," failures ",bad)
	print("PASS: warehouse reservations, dispatch reloads, basket, cart, trailer, partial returns and road pickups" if not bad else "FAILED")
	quit(1 if bad else 0)
