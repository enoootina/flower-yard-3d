extends SceneTree
# Isolated room fixture. Never alter the user's shared profile.
var g
var e
var r
var m
var ui
var checks:=0
var errors:=0
var file:="user://rooms_qa_%d.cfg"%OS.get_process_id()
func check(ok:bool,what:String)->void:
	checks+=1
	if not ok:
		errors+=1
		push_error(what)
func _initialize()->void:call_deferred("run")
func start()->void:
	g=load("res://scenes/garden.tscn").instantiate()
	g.trade_save_path=file
	root.add_child(g)
	g.set_physics_process(false)
	g.player.set_physics_process(false)
	e=g.estate
	m=g.market
	r=e.rooms
	ui=m.region_menu
	m.audio.set_enabled(false)
func tap_at(p:Vector2)->void:
	for down in [true,false]:
		var event:=InputEventScreenTouch.new()
		event.index=0
		event.pressed=down
		event.position=root.get_final_transform()*p
		Input.parse_input_event(event)
		Input.flush_buffered_events()
		await process_frame
func tap(b:Control)->void:
	for i in 4:await process_frame
	await tap_at(b.get_global_rect().get_center())
func run()->void:
	start()
	root.size=Vector2i(392,898)
	var farm:Vector3=g.player.position
	var time:float=m.campaign.day
	ui.show_page("Дом и одежда")
	await tap(ui.body.get_child(1))
	check(e.inside and r.active and not e.mini.visible and not e.garden.visible,"enter directly")
	if not r.active:r.enter()
	check(r.current==0 and r.items().size()==4 and e.props.size()==4 and r.pieces.get_child_count()>=3,"tea room")
	r.open_room(4)
	r.adopt(1)
	r.apply_finish(1,2)
	r.toggle_award(1)
	check(m.money==30 and r.current==0 and r.state.awards.is_empty() and not r.state.pets[1],"no overdraft, locked room and trophy")
	for screen in [Vector2i(392,898),Vector2i(880,940),Vector2i(432,768)]:
		root.size=screen
		for i in 3:await process_frame
		e.animate(.1)
		for p in [Vector3(-3.77,2.95,-3.59),Vector3(3.77,2.95,-3.59),Vector3(-3.8,0,3.8),Vector3(3.8,0,3.8)]:
			check(root.get_visible_rect().has_point(g.camera.unproject_position(r.to_global(p))),"house fits viewport "+str(screen))
		await tap(e.hub)
		check(ui.modal.visible and ui.page=="Мой дом","interior home tab")
		ui.close()
		await tap(r.doorway)
		check(ui.modal.visible and ui.page=="Комнаты","rooms tab")
		ui.close()
	await tap(e.back)
	check(e.inside and not r.active and e.garden.visible and e.mini.visible and r.inventory_colliders.get_child_count()==0,"exit to garden and release collisions")
	g.player.position=e.ORIGIN+Vector3(0,0,-3.67)
	e.tick(.1)
	check(r.doorway.visible,"near door")
	await tap(r.doorway)
	check(r.active,"enter at door")
	g.player.position=r.to_global(Vector3(4.5,0,-4.5))
	e.tick(.1)
	check(r.to_local(g.player.position).is_equal_approx(Vector3(3.33,0,-3.03)),"solid boundaries")
	g.player.position=r.to_global(r.HALL)
	m.money=5000
	r.adopt(0)
	r.adopt(1)
	r.adopt(0)
	check(m.money==4820 and r.state.pets==[true,true] and r.animal_root.get_child_count()==2,"single payment for cat and dog")
	for i in 45:e.tick(.033)
	check(r.animals[0].get_child(5).visible and r.animals[1].get_child(5).visible,"pets receive affection")
	for channel in 2:
		for id in range(1,4):
			r.apply_finish(channel,id)
			var paid:int=m.money
			r.apply_finish(channel,0)
			r.apply_finish(channel,id)
			check(m.money==paid and r.finish_owned(channel,id),"finish retained")
	check(m.money==4457,"prices")
	for i in r.ITEMS.size():
		var mesh:Mesh=r.Art.part("piece",i)
		var aabb:=mesh.get_aabb()
		check(aabb.size.x<r.SIZE[i].x+.12 and aabb.size.z<r.SIZE[i].y+.12 and aabb.size.y>.24,"model bounds "+str(i))
	var wallet:int=m.money
	ui.show_page("Мебель")
	e.begin_place(1)
	for i in 4:await process_frame
	var free:Vector3=e.cursor
	check(e.can_place(),"cushion slot")
	await tap_at(g.camera.unproject_position(r.to_global(Vector3.ZERO)))
	check(not e.can_place() and e.confirm.disabled and m.money==wallet,"central aisle and preview")
	await tap_at(g.camera.unproject_position(r.to_global(free)))
	await tap(e.spin)
	await tap(e.confirm)
	check(m.money==wallet-15 and r.items().size()==5 and r.items().back().turn==1 and e.chosen==-1,"paid touch placement")
	e.cancel_edit()
	e.begin_place(1,2)
	e.cursor=Vector3(0,0,0)
	e.place()
	e.cancel_edit()
	check(r.items()[2].at==r.FIRST_SPOTS[2],"cancel leaves old item")
	ui.show_page("Расстановка")
	e.store_item(2)
	check(r.state.stock.count(1)==1 and r.items().size()==4,"shared furniture inventory")
	ui.close()
	r.leave()
	for i in 4:e.home_upgrade()
	r.enter()
	for i in 5:
		r.open_room(i)
		check(r.current==i and r.items().size()==4,"unlocked room "+str(i))
		var before:int=m.money
		r.apply_finish(0,1)
		check(m.money==before,"no double finish payment")
	m.campaign.profile.mastered.fill(true)
	e.data.known[6]=true
	m.campaign.profile.ranks[0]=1
	ui.show_page("Витрина наград")
	for i in 5:r.toggle_award(i)
	check(r.state.awards==[0,1,2],"three trophy spots")
	r.toggle_award(0)
	r.toggle_award(3)
	r.toggle_award(1)
	r.toggle_award(4)
	check(r.state.awards==[2,3,4],"switch trophy")
	e.begin_place(1)
	check(e.can_place(),"shared cushion fits")
	e.place()
	check(r.state.stock.is_empty() and r.items().size()==5 and e.data.rewards.is_empty(),"inventory is independent")
	check(m.campaign.day==time and e.remember()==farm,"farm suspended")
	var balance:int=m.money
	e.save()
	g.free()
	start()
	check(not e.inside and not r.active and g.player.position.is_equal_approx(farm) and balance==m.money,"farm resumes")
	r.enter()
	r.open_room(4)
	check(r.state.pets==[true,true] and r.state.awards==[2,3,4] and r.items().size()==5 and r.state.rooms[0].floor==3,"room reload")
	e.leave()
	check(not r.active and not e.inside and g.player.position.is_equal_approx(farm),"direct exit")
	g.free()
	DirAccess.remove_absolute(file)
	print("Interior checks ",checks)
	print("FAILED" if errors else "PASS: five rooms, furniture, wall and floor finishes, pets, awards, touch controls and reload")
	quit(1 if errors else 0)
