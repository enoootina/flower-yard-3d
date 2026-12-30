extends "res://tests/input16.gd"
## Exercise the same native touch path as the joystick and camera.
func check_slot()->void:
	var button:Button=g.book.upgrades
	var rect:=button.get_global_rect()
	var safe:=root.get_visible_rect().grow_individual(-keys.inset.x,-keys.inset.y,-keys.end_inset.x,-keys.end_inset.y)
	check(button.is_visible_in_tree() and safe.encloses(rect),"Farm shortcut inside safe area "+str(root.size))
	check(button.text=="Улучшения" and button.icon!=null and button.size.x>=button.get_minimum_size().x,"Readable upgrade caption")
	for other in [g.book.launch,g.book.reset,g.pause_menu.pause_key,keys.zoom_button,keys.audio_button,keys.toggle,
			ui.heading,ui.progress,ui.nav,g.estate.actions,g.estate.mini,g.first17.banner,
			m.daylife.context,m.life.help_button,m.life.day_button]:
		check(not rect.intersects(other.get_global_rect()),"Shortcut covers "+str(other.name)+" at "+str(root.size))
	check(g.book.button_at(rect.get_center()),"Touch belongs to HUD")

func direct_tap()->void:
	check_slot()
	var at:Vector2=g.book.upgrades.get_global_rect().get_center()
	finger(at,true)
	await settle(2)
	check(keys.finger==-1 and nav.held<0 and g.book.fingers.is_empty(),"No joystick, long press or camera capture")
	finger(at,false)
	await settle()
	check(ui.modal.visible and ui.page=="Управление" and ui.trail.is_empty(),"Upgrades in one tap")
	check(not g.book.upgrades.is_visible_in_tree(),"Shortcut hidden behind menu")
	await tap(ui.return_button)
	check(not keys.modal_open() and g.book.upgrades.is_visible_in_tree(),"Return directly to the farm")

func layouts()->void:
	for scale in [0,1,2]:
		m.campaign.profile.ui15=scale
		nav.configure()
		for dims in [Vector2i(390,850),Vector2i(432,768),Vector2i(608,648),Vector2i(898,392)]:
			root.size=dims
			await settle(10)
			check(g.first17.banner.is_visible_in_tree(),"Next step is available")
			check(g.book.upgrades.get_global_rect().end.y<g.book.launch.position.y,"Shortcut above quick actions")
			await direct_tap()
	root.size=Vector2i(390,850)
	await settle()
	keys.inset.y=52.
	keys.end_inset.x=46.
	g.book.arrange()
	g.pause_menu.fit()
	await settle()
	check(g.book.upgrades.get_global_rect().end.x<g.book.launch.position.x,"Side cutout keeps the shortcut clear of the active goal")
	await direct_tap()
	await tap(g.book.launch)
	await settle(10)
	check(g.book.open and not g.book.upgrades.visible,"Shortcut never blocks the drawer on a narrow screen with a cutout")
	await tap(g.book.launch)
	keys.update_insets()
	g.book.arrange()
	g.pause_menu.fit()
	await settle()

func other_controls()->void:
	await tap(g.book.launch)
	await settle(10)
	check(g.book.open and g.book.tray.visible,"Quick actions still open")
	await direct_tap()
	check(not g.book.open and not g.book.tray.visible,"Direct shortcut also works from the open drawer")
	await tap(g.book.launch)
	await settle(10)
	await tap(g.book.tray.get_child(0).get_child(6))
	check(ui.page=="Дневник","Quick action still navigates")
	ui.close()
	await settle()
	g.book.zoom=13.
	await settle()
	check(g.book.reset.visible,"Camera reset is available")
	check_slot()
	await tap(g.book.reset)
	check(g.book.zoom==0.,"Camera reset still works")
	var at:=root.get_visible_rect().size*.54
	finger(at,true)
	drag(at,at+Vector2.RIGHT*68)
	await ticks(3)
	check(keys.finger!=-1 and p.motion_input.x>.3,"Stick still moves")
	finger(at+Vector2.RIGHT*68,false)
	await settle()
	p.position=m.desk(0)
	await ticks(55)
	at=g.camera.unproject_position(m.stall(0)+Vector3.UP*1.18)
	finger(at,true)
	await ticks(38)
	finger(at,false)
	check(ui.page=="Цены и спрос","Holding a shop still opens prices")
	ui.close()
	await settle()
	await tap(g.pause_menu.pause_key)
	check(paused and g.pause_menu.paused(),"Pause button still works")
	g.pause_menu.back()
	await settle()

func run()->void:
	root.size=Vector2i(390,850)
	await farm()
	current_scene=g
	m.campaign.guild.state.done=1
	await layouts()
	await other_controls()
	g.estate.enter()
	await settle()
	check(g.estate.inside and not g.book.upgrades.is_visible_in_tree(),"No farm shortcut at home")
	g.estate.leave()
	x.visit(8)
	await settle()
	check(w.active and not g.book.upgrades.is_visible_in_tree(),"No farm shortcut in a district")
	x.exit_world()
	await settle()
	check(g.book.upgrades.is_visible_in_tree(),"Shortcut returns with the farm")
	m.saving=false
	g.free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	await settle()
	if failures==0:print("PASS: direct farm upgrade shortcut, screen sizes, safe area and touch controls")
	quit(1 if failures else 0)
