extends "res://tests/find24.gd"

var nav
var ctx

func aim(spot:Vector3)->Vector2:
	g.focus=spot
	g.position_camera()
	g.camera.reset_physics_interpolation()
	await settle()
	return g.camera.unproject_position(spot)

func finger(at:Vector2,down:bool,id:=0,abort:=false)->void:
	var e:=InputEventScreenTouch.new()
	e.position=root.get_final_transform()*at
	e.index=id
	e.pressed=down
	e.canceled=abort
	Input.parse_input_event(e)
	Input.flush_buffered_events()
	await process_frame

func inspect(spot:Vector3,expected:String,item=null)->bool:
	if ui.modal.visible:ui.close()
	var money:int=m.money
	var at:=await aim(spot)
	await finger(at,true)
	check(not ui.modal.visible and g.controls.finger!=-1,"No card on press")
	await finger(at,false)
	await settle()
	taps+=1
	check(ui.page=="На ферме" and ctx.kind==expected and (item==null or ctx.selected==item),"Tap "+expected+" got "+str([ui.page,ctx.kind,ctx.selected,at]))
	check(g.controls.finger==-1 and g.book.fingers.is_empty() and not nav.target.is_finite(),"Released all controls")
	check(m.money==money,"Inspection is free")
	if not ui.modal.visible or ctx.kind!=expected:return false
	layout()
	return true

func gestures()->void:
	var here:=await aim(m.stall(0)+Vector3.UP)
	await finger(here,true)
	var e:=InputEventScreenDrag.new()
	e.position=root.get_final_transform()*(here+Vector2(56,0))
	e.index=0
	Input.parse_input_event(e)
	Input.flush_buffered_events()
	await settle()
	check(g.controls.offset.length()>19.,"Manual movement wins")
	await finger(here,false)
	check(not ui.modal.visible and not g.book.gesture,"No popup on drag")
	await finger(here,true)
	await finger(here,false,0,true)
	check(not ui.modal.visible,"No popup on cancellation")
	await finger(here,true)
	await finger(here+Vector2(100,50),true,1)
	check(g.book.gesture,"Two finger camera")
	await finger(here,false)
	await finger(here+Vector2(100,50),false,1)
	check(not ui.modal.visible and not g.book.gesture,"No popup after pinch")
	g.book.reset_view()

func early()->void:
	await gestures()
	if await inspect(m.stall(0)+Vector3.UP,"shop",0):
		check(ui.body.get_node("Hire").disabled and ui.body.find_child("Upgrade_open0",true,false).disabled,"Disabled paid actions with 30 coins")
		await tap(ui.body.get_node("Walk"))
		check(not ui.modal.visible and nav.target.is_finite(),"Gather direct")
		nav.stop()
	var b=g.bushes.filter(func(it):return it.visible and it.kind==0)[0]
	if await inspect(b.position+Vector3.UP*.43,"bush",b):
		check(offer("rows")!=null,"Flower rows")
		await tap(ui.body.get_node("Walk"))
		check(not ui.modal.visible and nav.target==b.position,"Direct gather")
		nav.stop()
	if await inspect(m.TREASURY+Vector3.UP*.88,"treasury"):
		await tap(ui.body.get_node("Walk"))
		check(not ui.modal.visible and nav.target==m.TREASURY,"Direct cash")
		nav.stop()
	if await inspect(m.pads.open1.position+Vector3.UP*.29,"pad","open1"):
		check("оплат" in words(ui.body) and m.money==30,"Site previews the charge")
		await tap(ui.return_button)

func harvest(w)->void:
	var bush=g.bushes.filter(func(it):return it.visible and it.kind==0)[0]
	var origin:Vector3=w.position
	w.position=bush.position
	bush.age=bush.REGROW
	bush.infested=false
	w.job=m.crew.job("pick",bush.kind,bush.position,g.bushes.find(bush))
	w.cooldown=0.
	var calm:bool=c.profile.calm
	c.profile.calm=false
	w.skin.animator.active=true
	m.crew.tick(w,.016)
	check(w.bag.size()==2 and w.actions==1,"Actual harvest still adds two flowers")
	check(w.shears.size()==2 and w.shears[0].get_parent().get_parent().bone_name=="hand.r","Shears follow wrist")
	check(w.snip!=null,"Harvest triggers snip")
	if w.snip:
		w.snip.custom_step(.11)
		check(w.skin.rotation.x>.16 and w.shears[0].rotation.y<-.17 and w.shears[1].rotation.y>.17,"Open blades on reach")
		w.snip.custom_step(.4)
		check(absf(w.skin.rotation.x)<.001 and is_equal_approx(w.shears[1].rotation.y,.035),"Close blades and straighten")
		c.profile.calm=true
		w.harvest_pose()
		check(not w.snip.is_running(),"Reduced motion")
	c.profile.calm=calm
	w.position=origin

func advanced()->void:
	if await inspect(m.stall(0)+Vector3.UP,"shop",0):
		var cash:int=m.money
		var amount:int=m.pads.seller0.remaining
		var prior:int=m.workers.size()
		await visible_tap(ui.body.get_node("Hire"))
		check(ui.page=="На ферме" and m.money==cash-amount and m.shops[0].seller and m.workers.size()==prior+1,"One tap seller")
		var price:int=m.growth.cost("open0")
		await visible_tap(ui.body.find_child("Upgrade_open0",true,false))
		check(m.money==cash-amount-price and m.growth.level("open0")==2 and ui.page=="На ферме","Upgrade in place")
	if await inspect(m.pads.lane0.position+Vector3.UP*.29,"pad","lane0"):
		var cash:int=m.money
		var amount:int=m.pads.lane0.remaining
		await visible_tap(ui.body.get_node("Lane"))
		check(m.shops[0].width==2 and ui.page=="На ферме" and m.money==cash-amount,"Unlock second queue directly")
	if await inspect(m.DOCK+Vector3(0,1.18,-1.3),"warehouse"):
		var level:int=m.storage_tier
		await visible_tap(offer("store"))
		check(ui.page=="На ферме" and m.storage_tier==level+1,"Expand in place")
		await visible_tap(link(ui.body,"Запасы"))
		check(ui.page=="Запасы","Stock link")
		await tap(ui.back_button)
		check(ui.page=="На ферме","Return to card")
	for id in ["mill","jam","hive","kettle","perfume"]:
		if await inspect(m.workshop_location(id)+Vector3(0,1.,-.53),"production",id):
			var panel:Control=ui.body.get_node_or_null("Chain_"+id)
			check(panel and ui.scroll.get_global_rect().encloses(panel.get_global_rect()),"Full recipe immediately visible "+id)
			if id=="kettle":
				await visible_tap(ui.body.find_child("BrewMode1",true,false))
				check(c.recipe==1 and not c.alternate and ui.page=="На ферме","Change honey on the card")
				await visible_tap(ui.body.find_child("BrewMode0",true,false))
			if id=="perfume":
				await visible_tap(ui.body.find_child("Source_perfume_0",true,false))
				check(ui.page=="Производство" and ui.body.has_node("Chain_mill"),"Missing bouquet opens florist")
				await tap(ui.back_button)
				check(ui.page=="На ферме" and ctx.selected==id,"Return to selected workshop")
			if id=="mill":
				await visible_tap(ui.body.find_child("Source_mill_0",true,false))
				check(not ui.modal.visible and nav.target.is_finite(),"One tap on missing flower navigates")
				nav.stop()
	if await inspect(m.pads.hire_mill.position+Vector3.UP*.29,"pad","hire_mill"):
		await visible_tap(ui.body.get_node("Hire"))
		check(m.artisans.has("mill"),"Direct hire from workplace")
		if m.artisans.has("mill"):await inspect(m.artisans.mill.global_position+Vector3.UP*.82,"production","mill")
	if await inspect(m.loading_point()+Vector3.UP*.55,"truck"):
		check(link(ui.body,"Автомаршруты")!=null and link(ui.body,"Поставки")!=null,"Routes and freight")
	var gatherer=m.hire("gatherer")
	gatherer.position=Vector3(0,0,1)
	gatherer.set_meta("xp",14)
	if await inspect(gatherer.position+Vector3.UP*.82,"worker",gatherer):
		await visible_tap(ui.body.get_node("Area").get_child(1))
		check(gatherer.get_meta("assignment")==1 and ui.page=="На ферме","Worker assignment")
		await visible_tap(named("Повысить"))
		check(gatherer.get_meta("grade")==1 and ui.page=="На ферме","Worker promotion")
		await visible_tap(ui.body.get_node("Details"))
		check(ui.page=="Команда" and m.workers[g.edition.town.selected]==gatherer,"Selected staff member")
	ui.close()
	harvest(gatherer)
	for size in [Vector2i(344,882),Vector2i(608,648),Vector2i(898,392)]:
		root.size=size
		c.profile.ui15=2
		nav.configure()
		g.book.orbit=.77
		await settle()
		await inspect(m.stall(1)+Vector3.UP,"shop",1)
		await inspect(m.DOCK+Vector3(0,1.18,-1.3),"warehouse")
		await inspect(gatherer.position+Vector3.UP*.82,"worker",gatherer)

func run()->void:
	root.size=Vector2i(390,850)
	for late in [false,true]:
		await spawn(late)
		g.set_process(false)
		nav=g.expansion.nav
		ctx=nav.context
		if late:await advanced()
		else:await early()
		await cleanup()
	print("Context25 ",checks," checks, ",taps," taps, ",bad," failures")
	if not bad:print("PASS: farm object actions, direct upgrades, sales, staffing, harvest animation, workshop links, touch gestures and layouts")
	quit(1 if bad else 0)
