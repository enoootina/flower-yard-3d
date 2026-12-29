extends SceneTree

var failed:=false

func check(ok:bool, message:String)->void:
	if not ok:
		failed=true
		push_error(message)

func _initialize()->void:call_deferred("run")

func run()->void:
	var garden=load("res://scenes/garden.tscn").instantiate()
	garden.persist_trade=false
	root.add_child(garden)
	garden.set_physics_process(false)
	var m=garden.market
	var c=m.campaign
	var player=garden.player
	c.rare_clocks[1]=0.
	m.world_tick(.01)
	var blossom=m.rare_nodes[1]
	check(is_instance_valid(blossom),"Crystal flower spawns")
	if blossom:
		player.position=blossom.get_meta("origin")
		c.rare_hold=0.
		var gems:int=c.profile.gems
		m.world_tick(1.49)
		check(c.profile.gems==gems,"Hold must finish")
		m.world_tick(.02)
		check(c.profile.gems==gems+1 and m.rare_nodes[1]==null and c.rare_hold==0.,"Flower rewards once and resets hold")
	c.level=4
	while m.shops[0].lanes[0].size()<3:
		if not m.client_spawn(true):break
	var queue:Array=m.shops[0].lanes[0]
	check(queue.size()>=2,"Rear VIP test has a queue")
	if queue.size()>=2:
		var vip=queue.back()
		vip.vip=true
		vip.patience=1.
		m.clients(.5)
		check(is_equal_approx(vip.patience,.5),"VIP countdown runs at rear")
		m.clients(.6)
		check(vip.leaving and not queue.has(vip),"Expired VIP releases slot")
	c.level=6
	c.fountain=3
	c.royal=[2,2,2]
	c.royal_priority=true
	m.goods[5]=2
	check(c.available(5,true)==0 and c.available(5)==0,"Royal honey protected from crafting and sales")
	m.goods[3]=2
	m.goods[7]=2
	c.submit_royal()
	check(c.royal==[0,0,0] and m.goods[5]==0,"Royal delivery consumes protected batch")
	var batch:Array=c.festival_need().duplicate()
	for i in 3:m.goods[c.ROYAL_SKUS[i]]=batch[i]
	c.reserve=true
	c.festival_priority=true
	check(c.available(5,true)==0 and c.contract_stock(3)==0,"Protect requested festival stock from production and orders")
	check(c.festival_ready(),"Board can use its own reserved goods")
	c.ship_festival()
	check(not c.festival_priority,"A shipment releases priority")
	c.ship_festival()
	check(c.festival_orders==1,"Paid batch cannot be shipped twice")
	var snap:Dictionary=c.snapshot().duplicate(true)
	c.festival_orders=0
	c.restore(snap)
	check(c.festival_orders==1 and c.royal_priority,"Festival progress restored")
	print("FAILED" if failed else "PASS: rare flower, rear VIP, royal reserves and festival orders")
	m.audio.set_enabled(false)
	await process_frame
	await process_frame
	quit(1 if failed else 0)
