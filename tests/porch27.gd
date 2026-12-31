extends "res://tests/find24.gd"

func run()->void:
	for late in [false,true]:
		await spawn(late)
		g.set_physics_process(true)
		g.player.set_physics_process(true)
		for k in 10:await process_frame
		var d:Vector3=m.DOCK
		ui.show_page("Настройки")
		for k in 9:await process_frame
		var which=named("Вечер у склада")
		check(which!=null,"Walking shortcut")
		var pref:bool=c.profile.get("dusk26",false)
		var time:float=c.day
		print("Start ",g.player.position-d," button ",which)
		var bag:int=g.player.bundles.size()
		var crop:int=c.collected[0]
		if which:which.pressed.emit()
		await physics_frame
		check(c.porch_light and c.light_time26()==184.,"Dusk without changing market clock")
		for i in 550:
			await physics_frame
			if i%70==0:print("Step ",i," pos ",g.player.position-d," target ",g.expansion.nav.target," zoom ",g.camera.size," walk ",g.book.porch_arrived)
			if not c.porch_light or g.book.porch_arrived:break
		for k in 65:await process_frame
		print("End ",g.player.position-d," zoom ",g.camera.size," focus ",g.focus+g.book.drag_draw-d," active ",c.porch_light," day ",c.day," price ",m.money," cat ",g.wildlife.tabby.position-d)
		check(c.day!=time and c.light_time26()==184. and c.porch_light,"Farm time and lamp time independent")
		check(c.profile.get("dusk26",false)==pref,"Do not store walk lighting")
		check(g.book.porch_arrived and g.camera.size<11. and g.player.position.distance_to(d)<2.54,"Framed on foot")
		check(g.player.position.distance_to(d)>1.05,"No unintended warehouse drop")
		check(not g.controls.get_parent().visible,"Hide the HUD after the walk")
		check(g.player.bundles.size()==bag and c.collected[0]==crop,"No incidental harvest on photo walk")
		g.living15.quality=0
		g.living15.reduction=2
		g.climate.light()
		for j in 145:g.wildlife.update_world(.05)
		check(g.wildlife.tabby.visible and g.wildlife.tabby.position.distance_to(g.player.position)<1.7,"Keep cat under adaptive load")
		check(g.porch27.front.visible and g.climate.lighting26.lamps[0].visible,"Keep key lights")
		check(not g.porch27.glass.visible and not g.porch27.shelf.visible,"Still save extra lights")
		c.profile.battery=true
		g.climate.light()
		g.wildlife.update_world(.03)
		check(not g.porch27.front.visible and not g.wildlife.tabby.visible,"Battery takes priority")
		c.profile.battery=false
		g.living15.reduction=0
		g.living15.quality=g.graphics_level()
		g.climate.light()
		if late:g.pause_menu.back()
		else:
			# Android can deliver press, mouse emulation and release before
			# the camera moves. Hit the doorway directly, as in the emulator.
			for pressed in [true,false]:
				var contact:=InputEventScreenTouch.new()
				contact.index=0
				contact.position=Vector2(root.size)*Vector2(209./432.,364./768.)
				contact.pressed=pressed
				Input.parse_input_event(contact)
				Input.flush_buffered_events()
				var mouse:=InputEventMouseButton.new()
				mouse.device=-1
				mouse.button_index=MOUSE_BUTTON_LEFT
				mouse.position=contact.position
				mouse.pressed=pressed
				Input.parse_input_event(mouse)
				Input.flush_buffered_events()
				if pressed:check(g.book.porch_arrived and g.controls.finger==-1,"No duplicate press")
			check(not g.controls.modal_open() and g.controls.finger==-1,"No tap through the hidden controls")
		check(g.controls.get_parent().visible,"Restore controls on tap or Back")
		for k in 50:await process_frame
		check(not c.porch_light and not g.book.free and g.book.zoom==0. and g.camera.size>14.,"Return to normal view")
		c.profile.auto15=false
		check(not g.book.can_visit_porch(),"Do not bypass disabled automatic movement")
		await cleanup()
	print("Porch camera ",checks," checks, ",bad," failures")
	if bad==0:print("PASS: sunset from settings, real walking, temporary view, return")
	quit(1 if bad else 0)
