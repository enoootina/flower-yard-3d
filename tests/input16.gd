extends "res://tests/startup.gd"
# Exercise gestures using native touch events, including the preview controls
# inside the scrolling settings panel. Never write the player's real save.
var g
var x
var nav
var m
var ui
var ctrl
var keys
var w
var p
var origin:Vector3
var flowers:=[]

func farm()->void:
	g=load("res://scenes/garden.tscn").instantiate()
	g.trade_save_path=path
	root.add_child(g)
	x=g.expansion
	m=g.market
	m.audio.set_enabled(false)
	ui=m.region_menu
	ctrl=g.edition.touch
	keys=g.controls
	nav=x.nav
	w=x.world
	p=g.player
	var c=m.campaign
	c.sector=4
	c.level=6
	c.free=true
	c.guild.state.done=23
	c.guild.remember()
	ui.close()
	await settle(18)
	check(m.saving and x.ready and g.edition.ready,"running with isolated save")
	origin=p.position
	flowers=g.bushes.slice(0,6)

func finger(at:Vector2,pressed:bool,id:=0)->void:
	var e:=InputEventScreenTouch.new()
	e.position=root.get_final_transform()*at
	e.index=id
	e.pressed=pressed
	Input.parse_input_event(e)
	Input.flush_buffered_events()

func drag(a:Vector2,b:Vector2,id:=0)->void:
	var e:=InputEventScreenDrag.new()
	var transform:=root.get_final_transform()
	e.index=id
	e.position=transform*b
	e.relative=transform*b-transform*a
	Input.parse_input_event(e)
	Input.flush_buffered_events()

func ticks(count:int)->void:
	for i in count:await physics_frame

func restore_plot()->Vector2:
	for b in flowers:b.age=b.REGROW
	p.position=origin
	p.velocity=Vector3.ZERO
	await ticks(18)
	var pos:Vector2=g.camera.unproject_position(flowers[0].global_position+Vector3.UP*.56)
	check(root.get_visible_rect().has_point(pos) and ctrl.ripe(flowers[0]),"ripe flower on screen")
	return pos

func gather()->void:
	var at:Vector2=await restore_plot()
	finger(at,true)
	await ticks(17)
	check(ctrl.picking<0 and not nav.target.is_finite(),"short tap does not start harvest")
	await ticks(19)
	check(ctrl.picking==flowers[0].kind and nav.target.is_finite(),"hold starts collection")
	check(ctrl.trail.visible and ctrl.trail.multimesh.visible_instance_count>0,"dotted route to first flower")
	var walked:float=0.
	var before:Vector3=p.position
	for i in 120:
		await physics_frame
		walked+=p.position.distance_to(before)
		before=p.position
		if p.bundles.size()>=2:break
	check(p.bundles.size()>=2 and walked>.15,"walked and picked multiple flowers")
	check(ctrl.picking>=0,"route continues under same finger")
	finger(at,false)
	await ticks(4)
	check(ctrl.picking<0 and not nav.target.is_finite() and not ctrl.trail.visible,"lift stops route")
	check(p.motion_input.length()<.05,"lift returns stick to neutral")
	at=await restore_plot()
	finger(at,true)
	await ticks(35)
	check(ctrl.picking>=0,"second hold")
	var jitter:=at+Vector2.RIGHT*9.
	drag(at,jitter)
	await ticks(3)
	check(ctrl.picking>=0 and nav.target.is_finite(),"tolerate small finger movement")
	var moved:=at+Vector2.RIGHT*86.
	drag(jitter,moved)
	await ticks(5)
	check(ctrl.picking<0 and not nav.target.is_finite() and p.motion_input.x>.4,"stick overrides harvest")
	finger(moved,false)
	await ticks(3)
	at=await restore_plot()
	finger(at,true)
	drag(at,moved)
	await ticks(35)
	check(ctrl.picking<0,"drag before hold prevents harvest")
	finger(moved,false)
	await ticks(2)
	ctrl.change("pick")
	at=await restore_plot()
	finger(at,true)
	await ticks(39)
	check(ctrl.picking<0 and not nav.target.is_finite(),"disabled hold")
	finger(at,false)
	ui.close()
	ctrl.change("pick")
	await ticks(3)

func interrupted()->void:
	var at:Vector2=await restore_plot()
	m.campaign.profile.hold15=false
	finger(at,true)
	await ticks(36)
	check(ctrl.picking>=0,"harvest independent of hold on buildings")
	var other:=at+Vector2(184.,91.)
	finger(other,true,1)
	await ticks(5)
	check(g.book.gesture and ctrl.picking<0 and not nav.target.is_finite(),"two fingers switch to camera")
	finger(other,false,1)
	finger(at,false)
	await ticks(4)
	g.book.reset_view()
	m.campaign.profile.hold15=true
	at=await restore_plot()
	for b in flowers:b.age=0.
	finger(at,true)
	await ticks(38)
	check(ctrl.picking<0 and not nav.target.is_finite(),"empty plot cannot start a route")
	finger(at,false)
	await ticks(3)
	at=await restore_plot()
	finger(at,true)
	await ticks(35)
	ui.show_page("Здания")
	await ticks(3)
	check(ctrl.picking<0 and keys.finger==-1 and not ctrl.trail.visible,"modal cancels hold")
	finger(at,false)
	ui.close()
	await ticks(3)

func full_basket()->void:
	var at:Vector2=await restore_plot()
	for i in range(p.bundles.size(),p.CAPACITY):
		p.collect(0,p.position+Vector3.UP*.88)
	finger(at,true)
	await ticks(38)
	check(ctrl.picking<0 and not nav.target.is_finite() and p.bundles.size()==p.CAPACITY,"full basket blocks path")
	finger(at,false)
	await ticks(3)

func district()->void:
	x.visit(8)
	await settle(6)
	w.aim(10)
	await ticks(7)
	var trail:MultiMesh=ctrl.trail.multimesh
	check(ctrl.trail.visible and trail.visible_instance_count>3,"path in district")
	# The dummy rendering server cannot read back multimesh transforms.
	var dot:Vector3=ctrl.trail.global_position
	check(ctrl.marks.size()==trail.visible_instance_count,"marker batch size")
	for i in range(1,ctrl.marks.size()):
		check(ctrl.marks[i].distance_to(ctrl.marks[i-1])<=.581 and absf(ctrl.marks[i].y-.115)<.01,"continuous path")
	check(dot.distance_to(p.position)<1.5 and absf(dot.y-.115)<.01,"district route starts on ground")
	ctrl.change("line")
	await ticks(6)
	check(not ctrl.trail.visible and w.target==10,"hide markers without cancelling route")
	ctrl.change("line")
	await ticks(8)
	check(ctrl.trail.visible,"live marker toggle")
	var at:=root.get_visible_rect().size*.54
	finger(at,true)
	drag(at,at+Vector2(71,0))
	await ticks(5)
	check(w.target<0 and not ctrl.trail.visible,"manual control clears district path")
	finger(at+Vector2(71,0),false)
	x.exit_world()
	await settle(12)

func find_button(prefix:String)->Button:
	for b in ui.body.get_children():
		if b is Button and b.text.begins_with(prefix):return b
	return null

func preview()->Panel:
	for n in ui.body.get_children():
		if n is Panel:return n
	return null

func move_preview(which:int,d:Vector2)->void:
	var panel:=preview()
	if not panel:
		check(false,"missing preview")
		return
	var chip:Control=panel.get_child(which)
	var start:=chip.get_global_rect().get_center()
	finger(start,true)
	await settle(2)
	for i in 7:
		drag(start+d*(i/7.),start+d*((i+1)/7.))
		await settle(1)
	finger(start+d,false)
	await settle(7)

func positions(name:String,expected:Array)->void:
	var rect:=root.get_visible_rect()
	var men:Rect2=ui.nav.get_global_rect()
	var crew:Rect2=keys.toggle.get_global_rect()
	check(rect.encloses(men) and rect.encloses(crew) and not men.intersects(crew),"bounds "+name)
	check((men.position.x<crew.position.x)==expected[2],"sides "+name)
	check(absf(rect.end.y-men.end.y-40.-105.*expected[0]-keys.end_inset.y)<2. and absf(rect.end.y-crew.end.y-40.-105.*expected[1]-keys.end_inset.y)<2.,"height %s at %s viewport %s menu %s crew %s saved %s"%[name,root.size,rect,men,crew,expected])
	check(ctrl.layout==name and ctrl.pref[name]==expected,"settings "+name+" "+str(ctrl.pref[name]))

func placement()->void:
	positions("phone",[0,0,false])
	ui.show_page("Камера и сбор")
	await settle(5)
	var z:=find_button("Камера")
	if z:await tap(z)
	check(is_equal_approx(ctrl.zoom(),1.14),"change zoom")
	var config:=find_button("Расположение кнопок")
	if config:await tap(config)
	check(ui.page=="Расположение кнопок","settings page")
	await move_preview(0,Vector2(-485,-205))
	positions("phone",[3,0,true])
	await move_preview(1,Vector2(0,-139))
	positions("phone",[3,2,true])
	root.size=Vector2i(832,832)
	await settle(14)
	positions("wide",[0,0,false])
	var menu:=find_button("Меню")
	if menu:await tap(menu)
	positions("wide",[1,0,false])
	var crew:=find_button("Бригада")
	if crew:await tap(crew)
	positions("wide",[1,1,false])
	var revert:=find_button("Вернуть исходное")
	if revert:await tap(revert)
	positions("wide",[0,0,false])
	await move_preview(1,Vector2(0,-69))
	positions("wide",[0,1,false])
	ui.close()
	for sz in [Vector2i(390,850),Vector2i(608,648),Vector2i(898,392),Vector2i(360,900)]:
		root.size=sz
		await settle(12)
		if sz.x<450:positions("phone",[3,2,true])
		else:positions("wide",[0,1,false])

func hit_positions()->void:
	await tap(ui.nav.get_child(0))
	check(ui.page=="Меню" and ui.modal.visible and keys.finger==-1,"moved menu responds")
	ui.close()
	await settle()
	await tap(keys.toggle)
	check(keys.panel.visible and keys.finger==-1,"moved staff responds")
	keys.panel.hide()
	keys.sync_modal()
	await settle()

func run()->void:
	root.size=Vector2i(390,850)
	await farm()
	await gather()
	await interrupted()
	await district()
	await placement()
	await hit_positions()
	ctrl.change("line")
	m.save_game()
	m.saving=false
	g.free()
	await settle()
	await farm()
	positions("phone",[3,2,true])
	check(not ctrl.pref.line and ctrl.pref.pick and is_equal_approx(ctrl.zoom(),1.14),"saved camera and controls")
	root.size=Vector2i(832,832)
	await settle(12)
	positions("wide",[0,1,false])
	await hit_positions()
	await full_basket()
	m.saving=false
	g.free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	await settle()
	print("Input ",checks," checks, ",failures," failures")
	if failures==0:print("PASS: held harvest, stick cancellation, ground route, zoom, touch rearrangement, foldable profiles and reload")
	quit(1 if failures else 0)
