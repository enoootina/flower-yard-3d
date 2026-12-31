extends "res://tests/find24.gd"
## Follow the same controls as the mobile build. No scripted position,
## pose, stock, framing, time of day or visibility changes.
func run()->void:
	seed(4567)
	await spawn(false)
	g.set_physics_process(true)
	g.player.set_physics_process(true)
	print("Reel begins ",Engine.get_process_frames())
	for i in 28:await process_frame
	await tap(g.book.launch)
	check(g.book.open,"Open quick access")
	for i in 25:await process_frame
	var settings:=link(g.book.tray,"Настройки")
	await tap(settings)
	check(ui.page=="Настройки","Settings")
	for i in 13:await process_frame
	var visit:=named("Вечер у склада")
	if not visit:
		print("FAIL: shortcut missing")
		quit(1)
		return
	var diff:float=visit.get_global_rect().get_center().y-ui.scroll.get_global_rect().get_center().y
	var start:int=ui.scroll.scroll_vertical
	for i in 19:
		ui.scroll.scroll_vertical=roundi(start+diff*smoothstep(0.,18.,i))
		await process_frame
	for i in 26:await process_frame
	await tap(visit)
	check(c.porch_light,"Dusk from Settings")
	for i in 186:
		if i in [51,110,185]:print("Visit ",i," ",g.player.position," dock ",m.DOCK," camera ",g.camera.size," tabby ",g.wildlife.tabby.position)
		await process_frame
	check(g.book.porch_arrived and not g.controls.get_parent().visible,"Live evening view")
	check(g.wildlife.tabby.visible and g.wildlife.tabby.position.distance_to(g.player.position)<1.65 and g.porch27.front.visible,"Cat and local light")
	check(g.player.bundles.size()==0,"No unscheduled flower picks")
	for pressed in [true,false]:
		var event:=InputEventScreenTouch.new()
		event.position=Vector2(root.size)/2.
		event.pressed=pressed
		Input.parse_input_event(event)
		Input.flush_buffered_events()
		await process_frame
	for i in 33:await process_frame
	check(g.controls.get_parent().visible and not c.porch_light and not g.controls.modal_open(),"Tap back to play")
	print("Reel ends ",Engine.get_process_frames()," checks ",checks," failures ",bad)
	if bad==0:print("PASS: live farm reel")
	quit(1 if bad else 0)
