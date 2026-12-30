extends SceneTree
var failed:=false

func check(ok:bool,message:String)->void:
	if not ok:
		failed=true
		push_error(message)

func _initialize()->void:call_deferred("run")

func run()->void:
	seed(773)
	var path:="user://wildlife-%d.cfg"%Time.get_ticks_usec()
	var cfg:=ConfigFile.new()
	cfg.set_value("atlas","profile",{"outfit":2,"sound_on":false})
	check(cfg.save(path)==OK,"fixture")
	var g=load("res://scenes/garden.tscn").instantiate()
	g.trade_save_path=path
	root.add_child(g)
	g.set_physics_process(false)
	g.player.set_physics_process(false)
	var m=g.market
	var c=m.campaign
	var w=g.wildlife
	w.set_process(false)
	m.saving=false
	var body=g.player.body
	var bones=body.head_socket.get_parent()
	check(body.outfit_index==2,"wardrobe restored")
	var caps:={}
	var suits:={}
	for j in body.WARDROBE.size():
		body.change_outfit(j)
		caps[body.cap.mesh.get_instance_id()]=true
		suits[body.suit.mesh.get_instance_id()]=true
	check(caps.size()==4 and suits.size()==4 and bones==body.head_socket.get_parent(),"four outfits share one animated rig")
	body.change_outfit(999)
	check(body.outfit_index==0,"invalid outfit falls back to default")
	c.day=16.
	c.profile["detail"]=1
	c.weather="Ясно"
	g.focus=g.bushes[0].position
	w.update_world(.4)
	var start=w.bugs[0].position
	w.update_world(.3)
	check(w.bugs[0].visible and w.bugs[1].visible and w.bugs[0].position!=start,"butterfly and bee flight")
	check(w.birds.any(func(b):return b.visible) and not w.lamps.visible,"daylight birds")
	g.player.position=w.SPOTS[0]
	w.update_world(.6)
	check(w.birds[0].position.y>1.5,"finch takes off as farmer approaches")
	c.weather="Дождь"
	m.daylife.dampness=.81
	w.update_world(.4)
	var wet=g.showers.get_child(0)
	var wet_size=wet.scale.x
	check(not w.bugs[0].visible and w.wind>1. and g.showers.visible and wet.material_override==w.water,"storm and reflections")
	c.weather="Ясно"
	c.day=174.
	m.daylife.dampness=.41
	w.update_world(.4)
	check(w.lamps.visible and w.lamp_roots.has(0),"windows, lanterns and stall lights")
	check(g.showers.visible and wet.scale.x<wet_size and not wet.get_child(0).visible,"pools shrink after showers")
	c.profile["detail"]=0
	c.profile.calm=true
	w.update_world(.4)
	check(not wet.material_override and w.wind==0. and not w.bugs[0].visible,"economy and reduced motion")
	c.profile["detail"]=1
	c.profile.calm=false
	c.day=18.
	m.daylife.dampness=0.
	while m.visitors.size()<6:
		if not m.client_spawn(true):break
	var before=m.visitors.size()
	w.update_world(.4)
	check(not g.showers.visible,"dry paving")
	check(w.people.size()>=3 and m.visitors.size()==before,"companions never take queue slots")
	if w.people.size()>=3:
		for companion in w.people:
			companion.customer.skin.animator.active=true
			companion._process(.05)
		check(w.people[0].child and w.people[1].push.is_running() and w.people[2].leash,"child, stroller and puppy")
	var v=m.visitors[0]
	v.skin.animator.active=true
	v.patience=2.
	v.wait_in_line(0,.1)
	v._process(.01)
	check(v.emotion and v.emotion.visible and v.skin.mood=="sad","late order reaction")
	v.carry_purchase(0)
	v._process(.04)
	check(v.emotion and v.emotion.mesh==w.Family.shape_for("happy") and v.skin.mood=="joy","sale reaction")
	var a=m.hire("porter")
	var b=m.hire("gatherer")
	a.position=m.CAFE+Vector3.RIGHT*.32
	b.position=m.CAFE-Vector3.RIGHT*.32
	for worker in [a,b]:
		worker.rest="coffee"
		worker.cooldown=.4
		worker.skin.animator.active=true
		worker.watch_break(.14)
	check(a.coffee_cup and a.coffee_cup.visible and a.sip_arm.is_running() and a.chatting and b.chatting,"coffee break with companion")
	a.rest=""
	a.job={"verb":"pick"}
	a.watch_break(.1)
	check(not a.drinking and not a.chatting and not a.coffee_cup.visible and not a.sip_arm.is_running(),"return to work")
	g.free()
	DirAccess.remove_absolute(path)
	for _t in 3:await process_frame
	print("FAIL: wildlife" if failed else "PASS: wildlife, weather, lighting, companions, reactions, staff and wardrobe")
	quit(1 if failed else 0)
