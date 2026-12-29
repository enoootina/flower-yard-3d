extends SceneTree
## Deterministic gameplay reel. Use temporary demo state; never read or write a farm save.
var garden
var route:Array[Vector3]=[]
var leg:=0
var elapsed:=0.
var at_till:=0.
var start_money:=0
var workshop_time:=0.
var workshop_shot:=false
var active:=false
var district_shot:=-1
var shot_time:=0.
var fixture:=""
var clean_reel:=OS.get_cmdline_user_args().has("--no-hud")
var closing:=0.

func _initialize()->void:
	call_deferred("start")

func start()->void:
	seed(824)
	garden=load("res://scenes/garden.tscn").instantiate()
	garden.persist_trade=false
	root.add_child(garden)
	var m=garden.market
	if clean_reel:
		garden.controls.get_parent().hide()
		garden.controls.modal_layer.hide()
		garden.set_meta("filming",true)
	start_money=m.money
	garden.player.position=garden.bushes[0].position+Vector3.LEFT*1.6
	garden.focus=garden.player.position+Vector3.UP*.6
	garden.position_camera()
	for i in 3:m.client_spawn(true)
	route=[garden.bushes[0].position,garden.bushes[2].position,garden.bushes[5].position,garden.bushes[3].position,m.desk(0),m.TREASURY]
	if clean_reel:
		for index in [6,8,9]:route.insert(route.size()-2,garden.bushes[index].position)
	active=true

func steer(delta:Vector3)->void:
	var input:=delta.normalized().rotated(Vector3.UP,-garden.player.camera_yaw)*(.86 if clean_reel else 1.)
	for pair in [["ui_right",input.x],["ui_left",-input.x],["ui_down",input.z],["ui_up",-input.z]]:
		if pair[1]>.005:Input.action_press(pair[0],pair[1])
		else:Input.action_release(pair[0])

func _physics_process(dt:float)->bool:
	if not active:return false
	elapsed+=dt
	var m=garden.market
	if clean_reel and district_shot<0 and leg==route.size()-1 and m.money>start_money:
		steer(Vector3.ZERO)
		closing+=dt
		if closing>1.4:
			print("PASS: continuous HUD-free harvest, sale and treasury collection")
			next_district()
		return false
	if district_shot>=0:
		shot_time+=dt
		if shot_time>(5.35 if district_shot==14 else (3.1 if district_shot in [0,2,4] else 2.45)):
			if clean_reel and district_shot==0 and m.campaign.profile.stats[8]!=1:
				push_error("Missing crystal flower reward")
				quit(1)
				return false
			next_district()
		return false
	if elapsed>(55. if clean_reel else 25.):
		push_error("Walkthrough did not finish")
		quit(1)
		return false
	if workshop_shot:
		workshop_time+=dt
		if workshop_time>3.2:
			if m.output<=0:
				push_error("No bouquet crafted during walkthrough")
				quit(1)
			else:
				print("PASS: harvest, retail sale, treasury collection and florist batch")
				next_district()
		return false
	var delta:Vector3=route[leg]-garden.player.position
	delta.y=0
	if delta.length()>.24:
		steer(delta)
		return false
	steer(Vector3.ZERO)
	if leg==route.size()-2:
		at_till+=dt
		if m.treasury.amount==0 or at_till<(3. if clean_reel else 1.6):return false
	if leg==route.size()-1:
		if m.money<=start_money:return false
		m.campaign.level=1
		m.campaign.sector=1
		m.apply_sector()
		m.florist=true
		m.refresh_facilities()
		m.inputs=[2,2]
		garden.player.position=m.MILL+Vector3(1.7,0,1.3)
		garden.focus=m.MILL+Vector3.UP*.7
		garden.position_camera()
		workshop_shot=true
	else:leg+=1
	return false

# Load representative saved farms through the production loader. These are
# visual QA stops, deliberately separate from the playable opening sequence.
func next_district()->void:
	district_shot+=1
	shot_time=0.
	if district_shot==15:
		if FileAccess.file_exists(fixture):DirAccess.remove_absolute(fixture)
		garden.market.audio.set_enabled(false)
		print("PASS: loaded campaign levels 3–7 and both expeditions for render")
		quit()
		return
	var level:=mini(6,district_shot+2)
	var region:int=[0,0,0,0,0,1,2,0,0,0,0,0,0,1,0][district_shot]
	var sector:=mini(4,level)
	var g=load("res://scenes/garden.tscn").instantiate()
	var config:=ConfigFile.new()
	fixture="user://walkthrough_%s.cfg"%OS.get_process_id()
	var state:Dictionary={"level":level,"sector":sector,"day":172. if district_shot in [3,4,6,11] else 36.,"fountain":3 if level==6 else 0,"structures":{},"comb":6}
	if clean_reel and district_shot in [1,2,9,10]:
		state["hired_artisans"]={"kettle":true,"perfume":true,"mill":true,"jam":true}
	if district_shot==13:state["weather"]="Дождь"
	state["shelves"]={3:true} if level>=4 else {}
	config.set_value("farm","storage",mini(5,level))
	if level>=3:state.structures={"hive":true,"kettle":true}
	if level>=4:state.structures["perfume"]=true
	config.set_value("atlas","region",region)
	if district_shot==14:
		config.set_value("atlas","profile",{"train":[6,6,6],"train_rewarded":true,"mastered":[true,true,true]})
	config.set_value("farm","layout_version",2)
	config.set_value("farm","campaign",state)
	config.set_value("farm","florist",true)
	config.set_value("farm","jam",true)
	config.set_value("farm","goods",[5,4,6,4,2,4,0,1])
	config.set_value("farm","loaded",[3,2,0,0,0,0,0,0])
	var shops:Array=[]
	for k in 8:shops.append([k<mini(8,level+3),2,false,13 if k==3 and level>=4 else 4])
	config.set_value("farm","shops",shops)
	if config.save(fixture)!=OK:
		push_error("Cannot prepare isolated regional save")
		quit(1)
		return
	g.trade_save_path=fixture
	garden.free()
	garden=g
	root.add_child(g)
	var m=g.market
	m.saving=false
	if clean_reel:
		g.controls.get_parent().hide()
		g.controls.modal_layer.hide()
		g.set_meta("filming",true)
		g.camera.size=12.8
	var targets:Array=[m.FREIGHT,m.facility_at("kettle"),m.facility_at("perfume"),m.stall(3),g.fountain_view.position,m.loading_point(),m.stall(0),m.DOCK,m.facility_at("hive"),m.MILL,m.KITCHEN,m.stall(5),m.stall(7),m.stall(1),Vector3(-5.65,0,15.85)]
	var at:Vector3=targets[district_shot]
	g.player.position=at+Vector3(.80,0,1.30)
	if clean_reel:
		match district_shot:
			0:
				m.campaign.rare_clocks[1]=0.
				m.world_tick(.01)
				if not m.rare_nodes[1]:
					push_error("No crystal flower in the meadow")
					quit(1)
					return
				at=m.rare_nodes[1].get_meta("origin")
				g.player.position=at+Vector3(.96,0,.26)
			3:
				g.player.position=m.desk(3)
				for i in 22:m.client_spawn(true)
				for customer in m.shops[3].lanes[0]:
					customer.vip=true
					customer.order=1
					customer.patience=25.
			4:m.campaign.celebration=5.8
			5:
				m.loaded=m.freight_goal.duplicate()
				m.freight_clock=1.
			6:
				at=m.stall(0)
				g.player.position=m.desk(0)
				for i in 20:m.client_spawn(true)
			9:m.inputs=[2,2]
			10:m.jam_input=3
			11,12,13:
				var stall:int=[5,7,1][district_shot-11]
				g.player.position=m.desk(stall)
				for i in 23:m.client_spawn(true)
				if district_shot==13:m.campaign.weather="Дождь"
			14:
				g.player.position=at+Vector3(-2.06,0,-1.)
				m.daylife.play_departure()
	g.focus=at+Vector3.UP*.8
	if clean_reel and district_shot not in [0,4,5]:
		g.focus=at+Vector3(0,.84,-.63 if district_shot in [7,8,9,10,1,2] else .24)
		g.camera.size=10.4 if district_shot in [3,6,7,11,12,13] else 8.6
		if district_shot==14:
			g.camera.size=16.95
			g.focus=at+Vector3.UP*.78
		g.set_meta("shot_size",g.camera.size)
		g.set_meta("shot_focus",g.focus)
	g.position_camera()
	if m.campaign.level!=level or m.campaign.region!=region:
		push_error("Demo loaded wrong campaign slot")
		quit(1)
