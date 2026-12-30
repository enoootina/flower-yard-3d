extends SceneTree
var g
var v
var o
var u
var m
var bad:=0
var count:=0
var file:="user://outlands_%d.cfg"%OS.get_process_id()
func _initialize()->void:call_deferred("run")
func check(ok:bool,what:String)->void:
	count+=1
	if not ok:
		bad+=1
		push_error(what)
func spawn()->void:
	g=load("res://scenes/garden.tscn").instantiate()
	g.trade_save_path=file
	root.add_child(g)
	g.set_physics_process(false)
	g.set_process(false)
	g.player.set_physics_process(false)
	v=g.valley
	o=v.outlands
	u=v.ui
	m=g.market
	m.audio.set_enabled(false)
func approach(id:String)->void:
	g.player.position=v.ORIGIN+o.points[id]
	v.tick(.016)
	v.animate(.016)
	check(o.here(id),"Reach "+id)
func step(dt:float)->void:
	v.passive(dt)
	v.tick(dt)
	v.animate(dt)
func paths()->void:
	var grid:=AStarGrid2D.new()
	grid.region=Rect2i(-80,-60,161,121)
	grid.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_NEVER
	grid.update()
	for item in o.find_children("*","CollisionShape3D",true,false):
		var s:Vector3=item.shape.size
		var point:Vector3=item.global_position-v.ORIGIN
		var half:=Vector2(s.x,s.z)*.5+Vector2(.4,.4)
		var a:=Vector2i(((Vector2(point.x,point.z)-half)*4.).floor())
		var b:=Vector2i(((Vector2(point.x,point.z)+half)*4.).ceil())
		grid.fill_solid_region(Rect2i(a,b-a+Vector2i.ONE),true)
	for i in range(-80,81):
		for j in range(-60,61):
			var q:=Vector3(.25*i,0,.25*j)
			if o.project(q).distance_to(q)>.001:grid.set_point_solid(Vector2i(i,j),true)
	for key in o.points:
		var at:Vector3=o.points[key]
		var dest:=Vector2i((Vector2(at.x,at.z)*4.).round())
		check(grid.get_id_path(Vector2i(0,34),dest).size()>0,"Route "+key)
func run()->void:
	spawn()
	m.money=2000
	var farm:Vector3=g.player.position
	u.show_page("Окрестности")
	v.start(3)
	paths()
	for i in 9:
		approach("tree%d"%i)
		v.use()
		v.use()
	check(o.d.stock==[6,6,6,0,0],"Orchard cool-down")
	approach("glass")
	v.use()
	approach("press")
	v.use()
	v.use()
	check(o.d.stock==[5,5,5,0,0],"Once per pressing")
	step(8.15)
	v.use()
	check(o.d.stock[3]==1,"Juice")
	step(10.)
	approach("glass")
	v.use()
	check(o.d.stock[4]==1,"Flower harvest")
	v.start(4)
	paths()
	approach("fish")
	v.use()
	v.use()
	check(o.fishing and v.data.fish==0,"No early catch")
	step(1.47)
	v.use()
	check(not o.fishing and v.data.fish==1,"Lake catch")
	approach("cabin0")
	v.use()
	check(u.page=="Прокат","Cabin menu")
	o.rent(0)
	o.rent(0)
	check(o.d.rent[0]>0 and o.d.stock[3]==1 and v.data.fish==0,"No double booking")
	approach("pier")
	v.use()
	check(o.afloat,"Board")
	for k in 6:
		g.player.position=v.ORIGIN+o.chest_at()
		step(.073)
		check(o.moving.treasure.visible,"Near treasure")
		v.use()
		check(o.d.finds==k+1,"One chest")
	o.moor()
	check(not o.afloat and g.player.look.visible,"Return boat")
	v.start(5)
	paths()
	approach("auction")
	v.use()
	check(u.page=="Аукцион","Auction")
	o.advance_bid()
	o.lot()
	check(o.d.lots==1 and o.d.stock[4]==0,"Auction cleared")
	approach("caravan")
	v.use()
	o.barter()
	check(o.fruits()==12,"Caravan took exactly three")
	approach("shop")
	v.use()
	o.expand()
	o.expand()
	o.set_price(0)
	o.supply(0)
	o.supply(3)
	var before:int=m.money
	o.set_price(0)
	check(o.d.price[0]==2 and o.d.shops==3,"Price fixed while on shelf, three branches")
	u.close()
	step(13.1)
	step(7.1)
	step(15.)
	check(m.money==before+10+46 and o.d.sold==2,"Exactly two sales")
	approach("garage")
	v.use()
	o.buy_auto(0)
	o.customize(false)
	o.customize(true)
	o.buy_auto(1)
	o.buy_auto(0)
	o.go(3)
	check(o.riding and not g.player.look.visible,"Car ready")
	u.show_page("Долина")
	step(.6)
	check(o.progress==0.,"Driving pauses")
	u.close()
	for i in 162:step(.061)
	check(v.zone==3 and o.d.road==1 and not o.riding and g.player.look.visible,"Finished trip")
	check(o.d.trees.count(0.)==9,"Regrowth away")
	v.start(1)
	o.go(0)
	step(.61)
	v.leave()
	check(g.player.position.is_equal_approx(farm) and g.player.look.visible and o.get_child_count()==0,"Cancel returns home")
	m.save_game()
	g.free()
	spawn()
	check(o.d.tune==[2,1] and o.d.color==[1,1] and o.d.vehicle==0,"Kept garage")
	check(o.d.lots==1 and o.d.sold==2 and o.d.finds==6 and v.data.visits.size()==6,"Kept towns and collection")
	for i in 6:
		v.start(i)
		check(v.editor.overlay.visible==(i<3),"Decoration isolation")
		await process_frame
		u.show_page("Долина")
		u.show_page("Окрестности")
		u.close()
		v.animate(.017)
		v.leave()
		check(o.get_child_count()==0 and g.player.look.visible,"Clean district "+str(i))
	m.saving=false
	g.free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(file))
	print("Outlands checks ",count," failures ",bad)
	print("PASS: orchards, glasshouse, lake, fish, treasures, rentals, sale prices, auction, rides and saved progress" if bad==0 else "FAILED")
	quit(0 if bad==0 else 1)
