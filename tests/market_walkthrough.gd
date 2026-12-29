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

func _initialize()->void:
	call_deferred("start")

func start()->void:
	seed(824)
	garden=load("res://scenes/garden.tscn").instantiate()
	garden.persist_trade=false
	root.add_child(garden)
	var m=garden.market
	start_money=m.money
	garden.player.position=garden.bushes[0].position+Vector3.LEFT*1.6
	garden.focus=garden.player.position+Vector3.UP*.6
	garden.position_camera()
	for i in 3:m.client_spawn(true)
	route=[garden.bushes[0].position,garden.bushes[2].position,garden.bushes[5].position,garden.bushes[3].position,m.desk(0),m.TREASURY]
	active=true

func steer(delta:Vector3)->void:
	var input:=delta.normalized().rotated(Vector3.UP,-garden.player.camera_yaw)
	for pair in [["ui_right",input.x],["ui_left",-input.x],["ui_down",input.z],["ui_up",-input.z]]:
		if pair[1]>.005:Input.action_press(pair[0],pair[1])
		else:Input.action_release(pair[0])

func _physics_process(dt:float)->bool:
	if not active:return false
	elapsed+=dt
	var m=garden.market
	if elapsed>25.:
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
				quit()
		return false
	var delta:Vector3=route[leg]-garden.player.position
	delta.y=0
	if delta.length()>.24:
		steer(delta)
		return false
	steer(Vector3.ZERO)
	if leg==4:
		at_till+=dt
		if m.treasury.amount==0 or at_till<1.6:return false
	if leg==5:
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
