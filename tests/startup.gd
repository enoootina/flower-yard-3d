extends SceneTree
# Cold boot and pause tests never use the active player's save.
var failures:=0
var checks:=0
var path:="user://title-%s-%s.cfg"%[OS.get_process_id(),Time.get_ticks_usec()]
func redirect(n:Node)->void:
	if n.get_script()==preload("res://scripts/garden.gd"):n.trade_save_path=path
	if n.get_script()==preload("res://scripts/title.gd"):n.file=path
func _initialize():
	node_added.connect(redirect)
	call_deferred("run")
func check(b:bool,label:String):
	checks+=1
	if not b:
		failures+=1
		push_error(label)
func settle(n:=6)->void:
	for i in n:await process_frame
func tap(b:Control)->void:
	if not b.text in ["Как играть","Понятно"]:print("Startup tap ",b.text)
	var at:Vector2=root.get_final_transform()*b.get_global_rect().get_center()
	for down in [true,false]:
		var e:=InputEventScreenTouch.new()
		e.pressed=down
		e.position=at
		Input.parse_input_event(e)
		Input.flush_buffered_events()
		await process_frame
	await settle()
func dimensions(title)->void:
	for sz in [Vector2i(432,768),Vector2i(390,850),Vector2i(608,648),Vector2i(898,392),Vector2i(832,832),Vector2i(360,900)]:
		root.size=sz
		await settle()
		var rect:=root.get_visible_rect()
		for b in [title.play,title.help]:
			check(rect.encloses(b.get_global_rect()),"title button "+b.text+" "+str([sz,b.get_global_rect(),rect,title.play.get_global_rect()]))
		check(not title.play.get_global_rect().intersects(title.help.get_global_rect()),"title layout")
		var pos:Vector2=root.get_final_transform()*title.play.get_global_rect().get_center()
		print("Start ",sz," ",title.play.text," center ",pos.round()," width ",title.play.size.x)
		await tap(title.help)
		check(is_instance_valid(title.popup),"open help")
		if is_instance_valid(title.popup):
			var card:Control=title.popup.card
			check(rect.encloses(card.get_global_rect()),"help bounds "+str([rect,card.get_global_rect()]))
			check(card.get_global_rect().encloses(title.popup.primary.get_global_rect()),"help bounds")
			await tap(title.popup.primary)
			check(not is_instance_valid(title.popup),"dismiss help")
	root.size=Vector2i(432,768)
	await settle()
func run()->void:
	var main=ProjectSettings.get_setting("application/run/main_scene")
	check(main=="res://scenes/title.tscn","main scene")
	change_scene_to_file(main)
	await settle()
	var title=current_scene
	check(not title.has_save and title.play.text=="Новая игра","cold start")
	await dimensions(title)
	check(not FileAccess.file_exists(path),"must not simulate or save while waiting")
	await tap(title.play)
	await settle()
	var g=current_scene
	if g==null or g.get_script()!=preload("res://scripts/garden.gd"):
		push_error("Game did not start")
		quit(1)
		return
	var ui=g.market.region_menu
	var key=g.pause_menu
	check(g.market.save_path==path,"test isolation")
	g.market.audio.set_enabled(false)
	g.market.money=437
	root.size=Vector2i(390,850)
	await settle()
	g.book.toggle()
	key.back()
	check(not g.book.open and not paused,"back closes shortcuts")
	await tap(ui.nav.get_child(0))
	check(ui.modal.visible and ui.page=="Меню","open menu")
	ui.show_page("Доставка")
	ui.show_page("Моя тележка")
	key.back()
	check(ui.page=="Доставка","back to delivery")
	key.back()
	check(ui.page=="Меню","back to home")
	key.back()
	check(not ui.modal.visible and not paused,"dismiss menu")
	await tap(g.controls.toggle)
	key.back()
	check(not g.controls.modal_open(),"dismiss crew")
	await tap(key.pause_key)
	check(paused and key.paused(),"pause via button")
	if not key.paused():
		quit(1)
		return
	var time:float=g.market.campaign.day
	var pos:Vector3=g.player.position
	var wallet:int=g.market.money
	await settle(12)
	check(g.market.campaign.day==time and pos==g.player.position and wallet==g.market.money,"simulation stopped")
	for dim in [Vector2i(608,648),Vector2i(898,392),Vector2i(432,768)]:
		root.size=dim
		await settle()
		check(root.get_visible_rect().encloses(key.menu.card.get_global_rect()),"pause "+str(dim))
		await tap(key.menu.rows.get_child(3))
		check(key.menu.help_mode and root.get_visible_rect().encloses(key.menu.card.get_global_rect()),"help on pause")
		key.back()
		await settle()
		check(paused and not key.menu.help_mode,"help back")
	await tap(key.menu.primary)
	check(not paused and not key.paused(),"resume")
	key.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	await settle()
	check(paused,"system back pauses")
	if not paused:
		quit(1)
		return
	await tap(key.menu.rows.get_child(4))
	await settle()
	title=current_scene
	check(title.has_save and title.play.text=="Продолжить" and "1/30" in title.text.text,"return to title")
	var hash1=FileAccess.get_sha256(path)
	await dimensions(title)
	check(FileAccess.get_sha256(path)==hash1 and not paused,"no changes in menu")
	await tap(title.play)
	await settle()
	check(current_scene.market.money==wallet and not paused,"continue restores save")
	current_scene.market.saving=false
	current_scene.free()
	var cfg:=ConfigFile.new()
	cfg.set_value("farm","money",740)
	cfg.set_value("farm","campaign",{"level":6,"free":true,"guild_save":{"done":20}})
	cfg.set_value("atlas","region",2)
	cfg.save(path)
	change_scene_to_file(main)
	await settle()
	check("28/30" in current_scene.text.text and "Зимняя" in current_scene.text.text,"late-stage preview")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	print("Startup checks ",checks," failures ",failures)
	if failures==0:print("PASS: title layout, help, pause, Back, cart navigation, save and continue")
	quit(1 if failures else 0)
