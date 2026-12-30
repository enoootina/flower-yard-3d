extends SceneTree
var g
var v
var m
var ui
var file:="user://valley_test_%d.cfg"%OS.get_process_id()
var bad:=false
var n:=0
func _initialize()->void:call_deferred("run")
func check(ok:bool,what:String)->void:
	n+=1
	if not ok:
		bad=true
		push_error(what)
func spawn()->void:
	g=load("res://scenes/garden.tscn").instantiate()
	g.trade_save_path=file
	root.add_child(g)
	g.set_physics_process(false)
	g.set_process(false)
	g.player.set_physics_process(false)
	v=g.valley
	m=g.market
	m.audio.set_enabled(false)
	ui=v.ui
func reopen()->void:
	m.saving=false
	g.free()
	spawn()
func run()->void:
	spawn()
	var home:Vector3=g.player.position
	m.money=1700
	var w=m.hire("gatherer")
	v.kit.zone_shift(w)
	m.daylife.state.collect_till=true
	m.treasury.set_amount(39)
	v.passive(3.2)
	check(m.money==1739 and m.treasury.amount==0,"Auto treasury")
	check(w.get_meta("assignment")==1 and m.crew.gather(w).at.x<-.5,"Field restriction")
	v.start(0)
	var j=v.village
	check(v.zone==0 and v.subjects.size()==6 and j.people.size()==8,"Loaded village")
	for i in 8:
		check(j.people[i].node.get_parent()==j,"Actor connected")
	for i in 5:
		var old:Vector3=j.people[2].node.position
		j.town.clock=[17.,67.,105.,149.,191.][i]
		for k in 130:v.tick(.071)
		if i>0:check(old.distance_to(j.people[2].node.position)>.3,"Resident moved")
	g.player.position=v.ORIGIN+Vector3(-4.12,0,-1.)
	for f in 2:
		v.use()
		v.tick(2.12)
		v.use()
		check(v.data.fish==f+1,"Fishing")
	var coins:int=m.money
	v.reward("fish")
	v.reward("fish")
	check(m.money==coins+45,"Daily reward once")
	g.player.position=v.ORIGIN+j.berries[0].position
	v.use()
	v.use()
	check(v.data.forage==2,"Fresh berries once")
	g.player.position=v.ORIGIN+j.door(2)
	v.use()
	check(ui.page=="Местный рынок","Cafe open")
	j.lunch()
	check(m.money==coins+87 and v.data.forage==1 and v.data.fish==1,"Lunch paid")
	ui.close()
	g.player.position=v.ORIGIN+j.door(3)
	v.use()
	check(ui.page=="Ателье","Boutique open")
	for i in 5:v.kit.dress(i,i%4)
	check(g.player.body.custom==[0,1,2,3,0] and v.data.owned.size()==5,"Wardrobe")
	ui.close()
	g.player.position=v.ORIGIN+v.START
	for region in 3:
		if region!=0:v.start(region)
		var editor=v.editor
		var ids:Array=v.subjects.keys()
		for key in ids:
			var count:=0
			editor.begin(key,-1)
			for x in range(-18,19):
				for z in range(-13,14):
					editor.cursor=Vector3(x,0,z)
					if editor.test_place()=="" and editor.cursor.distance_to(v.subjects[key].at)>.45:count+=1
			check(count>0,"Moving "+str(key))
			editor.stop()
		var pt:Vector3=v.subjects[ids[0]].at
		editor.swap(ids[0])
		editor.swap(ids[1])
		check(v.subjects[ids[1]].at.is_equal_approx(pt),"Swap retained")
		if region==0:
			editor.begin("",2)
			editor.cursor=Vector3(-7.,0,4.)
			editor.commit()
			check(editor.tiles().is_empty(),"No planting in river")
			editor.stop()
	v.leave()
	check(g.player.position.is_equal_approx(home),"Return")
	m.shops[1].open=true
	m.open_booth(1)
	m.shops[1].stock=4
	for i in 7:m.client_spawn(true)
	var shoppers:int=m.visitors.size()
	var a:Vector3=m.stall(0)
	check(v.kit.exchange(0,1),"Exchange")
	reopen()
	check(m.shops[1].stock==4 and m.stall(1).is_equal_approx(a) and m.visitors.size()==shoppers,"Reopen booths with guests and sales")
	check(v.data.fish==1 and v.data.forage==1 and g.player.body.custom==[0,1,2,3,0],"Profile saved")
	check(m.workers[0].get_meta("assignment")==1,"Saved staff")
	var funds:int=m.money
	check(v.kit.backup(),"Manual backup")
	m.change_money(120)
	v.kit.pick=0
	check(v.kit.restore(),"Restore")
	reopen()
	check(m.money==funds and v.kit.valid(v.kit.path(2)),"Restored prior wallet")
	v.kit.pick=2
	check(v.kit.restore(),"Safety restore")
	reopen()
	check(m.money==funds+120,"Original wallet recovered")
	m.saving=false
	for i in 4:
		if FileAccess.file_exists(v.kit.path(i)):DirAccess.remove_absolute(v.kit.path(i))
	g.free()
	DirAccess.remove_absolute(file)
	print("Valley checks ",n)
	if not bad:print("PASS: village, fishing, daily reward, clothing, all 18 sites, kiosk swap, staff and two-way save restore")
	quit(1 if bad else 0)
