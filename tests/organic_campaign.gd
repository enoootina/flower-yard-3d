extends SceneTree
# Automated player, not a save editor. Run from an imported Godot project:
# godot --headless --fixed-fps 10 --script res://tests/organic_campaign.gd -- 0
# A different number selects a new empty farm in that region. World time,
# movement, harvest, pad payments, customers and crew use the normal game loop.
const HZ:=10
const CELL:=.2
const ORIGIN:=Vector2(-12.2,-11.2)
var g
var m
var c
var p
var ui
var clock:=0
var failed:=false
var nav:AStarGrid2D
var region:=0
var savepath:String
var paid:=0
var last_log:=0
func _initialize()->void:
	Engine.physics_ticks_per_second=HZ
	call_deferred("run")

func check(ok:bool,what:String)->void:
	if ok or failed:return
	failed=true
	push_error(what)
	print_status()

func print_status()->void:
	print("At ",clock/HZ," s L",c.level+1," cash=",m.money," till=",m.treasury.amount," revenue=",m.earned,"/",c.challenge(c.GOALS[c.level])," store=",m.goods," shelves=",m.shops.map(func(s):return s.stock)," collection=",c.collected," sales=",c.sold," crew=",m.workers.size()," unfulfilled=",c.goals().filter(func(r):return not r.ok).map(func(r):return r.label))

func steer(to:Vector3)->void:
	var axis:=to.normalized().rotated(Vector3.UP,-p.camera_yaw)
	axis*=minf(1.,to.length()*HZ/p.recalculate_player_speed())
	for pair in [["ui_right",axis.x],["ui_left",-axis.x],["ui_down",axis.z],["ui_up",-axis.z]]:
		if pair[1]>.0001:Input.action_press(pair[0],pair[1])
		else:Input.action_release(pair[0])

func step()->void:
	await physics_frame
	clock+=1
	check(m.money>=0 and m.goods.all(func(q):return q>=0),"Negative wallet or stock")
	if clock-last_log>180*HZ:
		print_status()
		last_log=clock
	if ui.modal.visible:ui.close()
	if m.daylife.short_buyer() and p.bundles.is_empty():m.daylife.interact()

func wait_here(seconds:float)->void:
	steer(Vector3.ZERO)
	for i in ceili(seconds*HZ):
		if failed:return
		await step()

func rebuild_grid()->void:
	nav=AStarGrid2D.new()
	nav.region=Rect2i(0,0,floori((c.EAST[c.sector]-.24-ORIGIN.x)/CELL)+1,floori((17.25-ORIGIN.y)/CELL)+1)
	nav.cell_size=Vector2.ONE*CELL
	nav.offset=ORIGIN
	nav.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	nav.update()
	var walls:Array=g.footprints.duplicate()
	if not m.daylife.state.gate:walls.append(Rect2(m.daylife.GATE.x-1.,m.daylife.GATE.z-.125,2.,.25))
	for block in walls:
		var padded:Rect2=block.grow(.35)
		var lower:=Vector2i(((padded.position-ORIGIN)/CELL).ceil())
		var upper:=Vector2i(((padded.end-ORIGIN)/CELL).floor())
		nav.fill_solid_region(Rect2i(lower,upper-lower+Vector2i.ONE).intersection(nav.region),true)

func cell(at:Vector3)->Vector2i:
	var center:=Vector2i(((Vector2(at.x,at.z)-ORIGIN)/CELL).round())
	for n in 8:
		for dx in range(-n,n+1):
			for dz in range(-n,n+1):
				var pos:=center+Vector2i(dx,dz)
				if nav.region.has_point(pos) and not nav.is_point_solid(pos):return pos
	return Vector2i(-1,-1)

func walk(goal:Vector3,tolerance:=.42)->void:
	if failed:return
	goal.y=0.
	if p.position.distance_to(goal)<tolerance:return
	var start:=cell(p.position)
	var dest:=cell(goal)
	check(start.x>=0 and dest.x>=0,"Outside farm: %s to %s"%[p.position,goal])
	if failed:return
	var track:=nav.get_point_path(start,dest)
	check(not track.is_empty(),"No route: %s to %s"%[p.position,goal])
	var idx:=0
	var ticks:=0
	while not failed and p.position.distance_to(goal)>=tolerance:
		var pos:=Vector2(p.position.x,p.position.z)
		while idx<track.size() and pos.distance_to(track[idx])<.27:idx+=1
		var waypoint:=goal
		if idx<track.size():
			var best:=idx
			while best+1<track.size() and pos.distance_to(track[best])<.55:best+=1
			idx=best
			waypoint=Vector3(track[best].x,0.,track[best].y)
		steer(waypoint-p.position)
		await step()
		ticks+=1
		if ticks>16*HZ:check(false,"Stuck: %s at %s on way to %s"%[p.position,waypoint,goal])
	steer(Vector3.ZERO)

func buy(id:String)->void:
	if not m.pads.has(id) or failed:return
	var pad=m.pads[id]
	if pad.wait_exit:await walk(pad.position+Vector3.BACK*1.6)
	var price:int=pad.remaining
	check(m.money>=price,"Unaffordable "+id)
	await walk(pad.position,.31)
	for i in 4*HZ:
		if failed or not m.pads.has(id) or pad.wait_exit:break
		await step()
	check(not m.pads.has(id) or pad.wait_exit,"Purchase failed: %s at %s vs %s"%[id,p.position,pad.position])
	paid+=price
	rebuild_grid()
	print("  ",clock/HZ," s ",id," −",price," left ",m.money)

func collect_field(k:int,limit:=15)->void:
	for repeat in 5:
		if failed or p.bundles.size()==p.CAPACITY or p.count_kind(k)>=limit:return
		var best
		var score:=INF
		for b in g.bushes:
			if not b.visible or b.kind!=k or m.protected_patch(b):continue
			if b.age<b.REGROW and not b.infested:continue
			var distance:float=b.position.distance_to(p.position)
			if distance<score:
				best=b
				score=distance
		if not best:return
		await walk(best.position,.87)
		await wait_here(.7 if best.infested else .1)

func unload()->void:
	if p.bundles.is_empty():return
	await walk(m.DOCK,.73)
	for tick in 5*HZ:
		if failed or p.bundles.is_empty():return
		if not p.bundles.any(func(item):return m.goods[item.get_meta("kind")]<m.LIMIT[m.storage_tier]):return
		await step()

func serve(k:int,seconds:float)->void:
	await walk(m.desk(k),.52)
	await wait_here(seconds)

func wallet()->void:
	if m.treasury.amount>0:
		await walk(m.TREASURY,.76)
		await wait_here(.2)

func freight_trip()->void:
	# Leave room for both crops. A full basket of one kind can outlast the
	# departure window when both the warehouse and the kiosk are full.
	if p.bundles.size()>=12:
		await unload()
		for k in [0,1,2]:
			if p.count_kind(k)>m.freight_goal[k]-m.loaded[k]:await serve(k,4.)
	for k in [1,0]:
		await collect_field(k,m.freight_goal[k]-m.loaded[k])
	await walk(m.loading_point(),.68)
	await wait_here(3.)
	if m.truck_pause>0 and c.shipments==0:await wait_here(minf(5.,m.truck_pause+.3))
	print("  ",clock/HZ," s freight ",m.loaded," bag=",[p.count_kind(0),p.count_kind(1),p.count_kind(2)]," remaining=",m.freight_clock," pause=",m.truck_pause)

func market_round()->void:
	if c.level==0 or not c.hired_artisans.has("mill"):
		await collect_field(0)
		if m.shops[1].open:await collect_field(1)
		if m.shops[1].open:await serve(1,5.)
		await serve(0,5.)
		await wallet()
		return
	if m.freight_open() and c.shipments==0:
		await freight_trip()
		return
	await collect_field(0)
	await collect_field(1)
	if c.level>=2:await collect_field(2)
	await unload()
	for k in [3,4,5,6,7]:
		if not m.shops[k].open or m.shops[k].seller:continue
		if m.goods[k]+m.shops[k].stock>0:await serve(k,4.)
	if not m.shops[3].open:
		await serve(1,5.)
		await serve(0,5.)
	if p.bundles.size()>=12:
		for k in [0,1,2]:
			if p.count_kind(k)>=4 and m.shops[k].open:await serve(k,3.)
	await wallet()

func hire(role:int)->void:
	var cost:int=m.hire_cost(role)
	var budget:int=m.money
	var crew:int=m.workers.size()
	m.buy_staff(role)
	check(m.workers.size()==crew+1 and m.money==budget-cost,"Staff payment")
	print("  ",clock/HZ," s ",["gatherer","porter"][role]," −",cost," left ",m.money)

func upgrade()->bool:
	for i in c.RANKS.size():
		if ui.rank_ready(i):ui.claim(i)
	for k in [2,3]:
		while c.profile.talents[k]<5 and c.profile.gems>=c.profile.talents[k]+2:ui.buy(k)
	if c.level>0 and not m.workers.any(func(w):return w.role=="gatherer") and m.money>=m.hire_cost(0) and m.hire_cost(0)>0:
		hire(0)
		return true
	if c.level>=4 and not m.workers.any(func(w):return w.role=="porter") and m.money>=m.hire_cost(1) and m.hire_cost(1)>0:
		hire(1)
		return true
	if c.level>=4 and m.workers.filter(func(w):return w.role=="gatherer").size()<3 and m.money>=m.hire_cost(0) and m.hire_cost(0)>0:
		hire(0)
		return true
	var plan:Array=[["open1"],["mill","hire_mill","open2","open3","seller3"],["seller3","jam","hire_jam","open4","seller4","coffee"],["coffee","seller4","hive","kettle","open5","hire_kettle","seller5"],["seller5","hire_kettle","open6","seller6","perfume","open7","hire_perfume","seller7"],["seller7","seller6","hire_perfume","seller4","seller3"],["fountain"]][c.level]
	for id in plan:
		if not m.pads.has(id):continue
		if m.money>=m.pads[id].remaining:
			await buy(id)
			return true
		break
	if m.pads.has("gate") and c.level==c.sector and c.collected==c.COLLECTION_TARGETS[c.level] and m.earned>=c.challenge(c.GOALS[c.level]):
		await buy("gate")
		return true
	return false

func level()->void:
	var start:=clock
	var target:int=c.level
	var budget:int=m.money+m.treasury.amount
	var prior:=paid
	while not failed and c.percent()<100:
		check(clock-start<3000*HZ,"Level timeout")
		if failed:break
		if c.level>=1 and not m.coffee:
			for worker in m.workers:
				if worker.rest=="sleep":
					await walk(worker.position,.83)
					await wait_here(.2)
		if c.level>=4 and m.mode!=2:m.set_mode(2)
		if c.level>=4 and not c.alternate:ui.recipe()
		if c.level==5 and not c.rush_won and c.rush_left<=0:c.begin_rush()
		if c.level==6 and c.royal!=[0,0,0] and m.goods[3]>=c.royal[0] and m.goods[5]>=c.royal[1] and m.goods[7]>=c.royal[2]:c.submit_royal()
		if c.level==6 and c.royal==[0,0,0] and c.fountain==3:
			if not c.festival_priority:ui.toggle_policy("festival_priority")
			if c.festival_ready():c.ship_festival()
		var before:=clock
		if await upgrade():
			await wait_here(.1)
		else:await market_round()
		# Full storage and an empty treasury can leave no actions this turn.
		if clock==before:await wait_here(1.)
	if failed:return
	check(c.requirements().all(func(ok):return ok) and m.earned>=c.challenge(c.GOALS[target]),"Skipped requirement")
	print("FINISH region=",region," level=",target+1," seconds=",(clock-start)/float(HZ)," earned=",m.earned," collected=",c.collected," sales=",c.sold," wallet+till=",m.money+m.treasury.amount," pads=",paid-prior," net=",m.money+m.treasury.amount-budget," orders=",c.shipments," rush=",c.rush_won," attempts=",c.rush_attempts," festival=",c.festival_orders," wait=",roundi(c.revenue_wait))
	ui.show_page("Кампания")
	ui.advance()
	check(c.free if target==6 else c.level==target+1,"Level transition")
	rebuild_grid()
	await wait_here(.4)

func load_farm()->void:
	g=load("res://scenes/garden.tscn").instantiate()
	g.trade_save_path=savepath
	root.add_child(g)
	m=g.market
	p=g.player
	c=m.campaign
	ui=m.region_menu
	m.audio.set_enabled(false)
	g.set_process(false)
	rebuild_grid()

func verify_reload()->void:
	m.save_game()
	var balance:int=m.money+m.treasury.amount
	var goods:Array=m.goods.duplicate()
	var stages:Dictionary=c.stage_history.duplicate(true)
	var workers:int=m.workers.size()
	m.saving=false
	g.free()
	load_farm()
	check(c.region==region and c.free and c.profile.mastered[region] and c.stage_history==stages,"Progress after reload")
	check(m.money+m.treasury.amount==balance and m.goods==goods and m.workers.size()==workers,"Economy after reload")
	check(c.fountain==3 and c.royal==[0,0,0] and c.rush_won and c.shipments>0,"Objectives after reload")
	print("RELOAD region=",region," history [seconds, waiting for revenue]=",stages," crew=",workers," wallet+till=",balance)

func run()->void:
	var args:=OS.get_cmdline_user_args()
	if not args.is_empty():region=int(args[0])
	if region<0 or region>=preload("res://scripts/campaign.gd").REGIONS.size():
		printerr("Unknown campaign region ",region)
		quit(2)
		return
	seed(635)
	savepath="user://organic-%d-%d-%d.cfg"%[OS.get_process_id(),region,Time.get_ticks_usec()]
	for action in ["ui_left","ui_right","ui_up","ui_down"]:InputMap.action_set_deadzone(action,0.)
	if region!=0:
		# Deliberately isolate each economy, without the travel unlock, existing
		# talents, or income a player would normally bring from a first campaign.
		var config:=ConfigFile.new()
		config.set_value("atlas","region",region)
		if config.save(savepath)!=OK:
			printerr("Test profile unavailable")
			quit(2)
			return
	load_farm()
	await wait_here(.5)
	print("START region=",region," wallet=",m.money," earnings=",m.earned," level=",c.level+1," items=",m.goods," gems=",c.profile.gems)
	check(c.region==region and c.level==0 and m.earned==0 and m.money==30 and c.profile.gems==0 and m.goods.all(func(n):return n==0),"Expected fresh farm")
	for i in 7:
		if failed:break
		await level()
	check(c.free and c.profile.mastered[region] and c.stage_history.size()==7,"Campaign not completed")
	if not failed:
		await process_frame
		verify_reload()
		await wait_here(.2)
	if failed:print("FAILED")
	else:print("PASS: ",c.REGIONS[region]," | 7 stages, sales, staff, freight, rush, festival, reload | ",clock/float(HZ)," s")
	m.saving=false
	g.free()
	if FileAccess.file_exists(savepath):DirAccess.remove_absolute(savepath)
	quit(1 if failed else 0)
