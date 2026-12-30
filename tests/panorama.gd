extends SceneTree
# Headless tests use generated input and visual state. They make no claims
# about the actual refresh rate or device thermals.
var g
var c
var m
var ui
var pad
var stage
var failures:=0
var checks:=0
var path:="user://panorama-%s.cfg"%str(Time.get_ticks_usec())

func _initialize()->void:call_deferred("run")
func check(ok:bool,what:String)->void:
	checks+=1
	if not ok:
		failures+=1
		push_error(what)
func spawn()->void:
	g=load("res://scenes/garden.tscn").instantiate()
	g.trade_save_path=path
	root.add_child(g)
	g.set_physics_process(false)
	g.set_process(false)
	g.player.set_physics_process(false)
	m=g.market
	m.audio.set_enabled(false)
	c=m.campaign
	ui=m.region_menu
	pad=g.book
	stage=g.panorama
func wait_ui():
	for i in 12:await process_frame
func finger(id:int,pos:Vector2,phase:int)->void:
	var press=InputEventScreenDrag.new() if phase==0 else InputEventScreenTouch.new()
	press.index=id
	press.position=pos
	if phase!=0:press.pressed=phase>0
	g.controls._input(press)
func frames(k:int):
	for i in k:g._process(1./30.)
func view_controls():
	var p:Vector2=pad.size*.5
	var yaw0:float=deg_to_rad(g.YAW)
	var z:float=g.camera.size
	finger(0,p-Vector2(122,0),1)
	finger(1,p+Vector2(122,0),1)
	finger(1,p+Vector2(177,145),0)
	finger(0,p-Vector2(177,145),0)
	frames(1)
	check(g.camera.size<z and g.camera.size>pad.zoom,"damped pinch")
	check(pad.bearing>.29 and pad.orbit>0 and pad.orbit<pad.bearing,"damped twist")
	frames(18)
	var right:Vector3=Vector3.RIGHT.rotated(Vector3.UP,g.player.camera_yaw)
	check(g.camera.global_basis.x.dot(right)>.999 and g.player.camera_yaw>yaw0+.28,"joystick aligned")
	finger(0,p,-1)
	finger(1,p,-1)
	check(not pad.gesture and g.controls.finger==-1,"joystick clean")
	pad.reset_view()
	frames(22)
	check(is_equal_approx(g.player.camera_yaw,yaw0),"reset camera yaw")
	finger(2,p,1)
	finger(3,p+Vector2(66,0),1)
	check(pad.gesture,"begin pinch")
func cases()->void:
	var area=g.valley
	for district in [0,2]:
		area.start(district)
		await wait_ui()
		c.day=173.
		frames(2)
		check(stage.shops.size()==6,"six shop facades")
		for view in stage.shops.values():
			check(view.glass.visible,"golden windows")
			var key:int=view.key
			if key in [0,1,5]:continue
			var before:Vector3=view.facade.global_position
			g.player.position=before+Vector3.BACK*(2.63 if key<6 else 3.2)
			frames(12)
			check(view.phase>0 and view.phase<1 and view.inside.visible,"roof lift "+str(key))
			frames(15)
			check(view.phase==1. and not view.facade.visible and view.inside.visible,"opened "+str(key))
			check(view.inside.mesh.get_surface_count()==1 and view.inside.mesh.get_aabb().size.y>1.46,"room mesh "+str(key))
			check(view.inside.global_position.is_equal_approx(before),"anchor")
			if district==0:check(area.village.near(area.local())==key,"front door")
			else:check(area.ranch.nearest(area.local())==key,"counter")
			check(stage.light.visible,"nearby lamp")
			g.player.position=area.ORIGIN+area.START
			frames(20)
			check(not view.inside.visible and view.facade.visible,"closed")
		area.refresh_area()
		check(stage.shops.size()==6,"discard old views on relocation")
		area.leave()
		check(stage.shops.is_empty(),"no stale views")
		await wait_ui()
func run():
	spawn()
	await wait_ui()
	frames(1)
	for dim in [Vector2i(392,898),Vector2i(608,648),Vector2i(898,392),Vector2i(390,850),Vector2i(432,768)]:
		root.size=dim
		await wait_ui()
		check(not pad.gesture and g.controls.finger==-1,"cancelled capture after resize")
		pad.toggle()
		pad._process(.34)
		await wait_ui()
		print("Tray ",dim," viewport ",root.get_visible_rect()," bounds ",pad.tray.get_global_rect()," open ",pad.open)
		check(pad.open and root.get_visible_rect().encloses(pad.tray.get_global_rect()),"tray fits "+str(dim))
		pad.clear_panel()
		ui.show_page("Настройки")
		await wait_ui()
		check(root.get_visible_rect().encloses(ui.modal.get_global_rect()) and ui.return_button.is_visible_in_tree(),"settings on screen")
		ui.close()
		view_controls()
	pad.reset_view()
	ui.show_page("Настройки")
	ui.toggle_ultra()
	check(g.graphics_level()==3 and g.sun.directional_shadow_max_distance>60.,"ultra quality")
	for cap in [90,120,30,60,90]:
		ui.cycle_fps()
		check(g.frame_limit()==cap,"fps "+str(cap))
	ui.toggle_battery()
	check(g.graphics_level()==0 and g.frame_limit()==30 and not g.sun.shadow_enabled,"battery override")
	m.save_game()
	m.saving=false
	g.free()
	spawn()
	await wait_ui()
	check(g.graphics_level()==0 and g.frame_limit()==30 and c.profile.fps==90,"saved battery with previous settings")
	ui.show_page("Настройки")
	ui.toggle_battery()
	ui.close()
	check(g.graphics_level()==3 and g.frame_limit()==90 and g.sun.shadow_enabled,"restored requested settings")
	await cases()
	g.valley.start(1)
	var r=g.valley.ranch
	g.player.position=g.valley.ORIGIN+r.sites[0].at+Vector3.BACK*3.2
	r.interact(0)
	check(g.player.working==0 and g.player.harvest_arms[1].is_running(),"feed motion")
	check(stage.serving>0.,"feed animation")
	g.valley.start(2)
	r.data.stock[0]=1
	r.data.stock[1]=1
	g.player.position=g.valley.ORIGIN+r.sites[6].at+Vector3.BACK*3.2
	r.interact(6)
	check(g.player.working==6 and g.player.reach_time>0.,"workshop motion")
	g.valley.leave()
	c.weather="Дождь"
	g.showers.visible=true
	for puddle in g.showers.get_children():puddle.visible=true
	g.focus=g.showers.get_child(0).position
	stage.draw_world(.1)
	check(stage.batch.visible_instance_count>0,"splashes")
	c.profile.calm=true
	stage.draw_world(.1)
	check(stage.batch.visible_instance_count==0,"calm mode")
	m.saving=false
	g.free()
	DirAccess.remove_absolute(path)
	print("Panorama checks ",checks," failures ",failures)
	print("PASS: twist, smooth pinch, joystick yaw, fold layout, graphics, battery settings and nine shop interiors" if failures==0 else "FAILED")
	quit(0 if failures==0 else 1)
