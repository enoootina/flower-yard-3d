extends "res://tests/startup.gd"
# Exercise real title buttons, the shared pause save and two complete games.
# Every desktop and Android smoke run uses its own private test path.
const Start=preload("res://scripts/title.gd")
const Prefs=preload("res://scripts/start17_prefs.gd")
const Slots=preload("res://scripts/start17_slots.gd")
var sizes:=[Vector2i(432,768),Vector2i(390,850),Vector2i(608,648),Vector2i(898,392),Vector2i(832,832),Vector2i(360,900)]
func home()->void:
	var key=current_scene.pause_menu
	key.pause()
	await settle()
	check(paused and key.paused(),"game paused for save")
	if not key.paused():return
	await tap(key.menu.rows.get_child(4))
	await settle(12)
	check(current_scene.get_script()==Start and not paused,"back at title")
func title_bounds()->void:
	var t=current_scene
	for sz in sizes:
		root.size=sz
		await settle()
		var rect:=root.get_visible_rect()
		var card:Rect2=t.control_column.get_global_rect()
		check(rect.encloses(card),"title viewport "+str([sz,card]))
		var actions:=[t.play,t.settings,t.help,t.text]
		if t.has_save:actions.append(t.new_game)
		if t.games.visible:actions.append(t.games)
		var tested:=[]
		for box in actions:
			var bounds:Rect2=box.get_global_rect()
			check(box.is_visible_in_tree() and card.encloses(bounds),"button layout "+str([sz,box.text,bounds,card]))
			for other in tested:check(not bounds.intersects(other.get_global_rect()),"overlap "+str([sz,box.text,other.text]))
			tested.append(box)
		if sz==sizes[0]:
			for b in actions:
				print("Button ",b.text," ",root.get_final_transform()*b.get_global_rect().get_center())
	root.size=sizes[0]
	await settle()
func dialog_bounds(dialog)->void:
	for sz in sizes:
		root.size=sz
		await settle()
		var rect:=root.get_visible_rect()
		var card:Rect2=dialog.card.get_global_rect()
		check(rect.encloses(card),"dialog viewport "+str([dialog.mode,sz,rect,card]))
		for button in [dialog.cancel,dialog.primary]:
			if button:check(card.encloses(button.get_global_rect()),"action bounds "+str([dialog.mode,sz,button.text]))
		check(dialog.scroll.size.y>90. and dialog.body.size.x<=dialog.scroll.size.x+1.,"dialog content "+str([dialog.mode,sz,dialog.body.size,dialog.scroll.size]))
		if dialog.mode=="new" or dialog.mode=="restore":
			check(not dialog.scroll.get_v_scroll_bar().visible,"all confirmation text visible "+str([dialog.mode,sz]))
	root.size=sizes[0]
	await settle()
func run()->void:
	root.size=sizes[0]
	change_scene_to_file("res://scenes/title.tscn")
	await settle()
	var t=current_scene
	check(not t.has_save and t.play==t.new_game and not t.games.visible,"cold start")
	await title_bounds()
	await tap(t.settings)
	var box=t.popup
	await dialog_bounds(box)
	await tap(box.buttons.sound_on)
	await tap(box.buttons.calm)
	check(not box.options.sound_on and box.options.calm,"edit options")
	t.back()
	await settle()
	check(not FileAccess.file_exists(path+".options"),"back cancels")
	await tap(t.settings)
	box=t.popup
	check(box.options.sound_on and not box.options.calm,"cancelled options are unchanged")
	for k in ["sound_on","vibrate","detail","fps","calm","battery"]:await tap(box.buttons[k])
	check(box.options.battery and box.buttons.detail.disabled and box.buttons.fps.disabled,"battery limits")
	await tap(box.buttons.battery)
	await tap(box.primary)
	check(not is_instance_valid(t.popup) and not FileAccess.file_exists(path),"settings didn't start farm")
	check(Prefs.from_save(path).detail==2 and Prefs.from_save(path).fps==90,"saved settings")
	await tap(t.play)
	await settle(12)
	var g=current_scene
	check(g.get_script()!=Start and g.market.money==30 and g.market.campaign.guild.number()==1,"clean farm")
	var c=g.market.campaign
	check(not c.profile.sound_on and c.profile.calm and not c.profile.vibrate and g.frame_limit()==90 and g.graphics_level()==2,"settings applied")
	g.market.money=437
	c.profile.sound_on=true
	c.change_gems(9)
	await home()
	t=current_scene
	check(t.has_save and t.play.text=="Продолжить" and t.new_game.text=="Новая игра","cold and active choices")
	await title_bounds()
	var sha:=FileAccess.get_sha256(path)
	await tap(t.settings)
	check(t.popup.options.sound_on,"ingame change beats previously saved title choice")
	await tap(t.popup.cancel)
	await tap(t.new_game)
	await dialog_bounds(t.popup)
	await tap(t.popup.cancel)
	check(sha==FileAccess.get_sha256(path) and Slots.list_saves(path).is_empty(),"cancel didn't modify progress")
	await tap(t.new_game)
	await tap(t.popup.primary)
	await settle(12)
	g=current_scene
	if g.get_script()==Start:
		push_error("New game failed")
		quit(1)
		return
	check(g.market.money==30 and g.market.campaign.profile.gems==0,"start over without resources")
	check(g.market.campaign.profile.sound_on and g.graphics_level()==2,"new farm inherits settings")
	g.market.money=728
	var journal=g.market.region_menu
	journal.show_page("Настройки")
	await settle()
	var save_button:Button
	for option in journal.body.get_children():
		if option is Button and option.text.begins_with("Сохранить и на"):save_button=option
	check(save_button!=null,"save from scrollable settings")
	if save_button==null:
		quit(1)
		return
	journal.scroll.ensure_control_visible(save_button)
	await settle()
	await tap(save_button)
	await settle(12)
	check(current_scene.get_script()==Start and not paused,"back from settings")
	t=current_scene
	check(t.games.visible and t.archives.size()==1,"previous game retained")
	check(FileAccess.get_sha256(t.archives[0].file)==sha,"archive exact bytes")
	await title_bounds()
	await tap(t.games)
	await dialog_bounds(t.popup)
	await tap(t.popup.body.get_child(0))
	await dialog_bounds(t.popup)
	t.back()
	await settle()
	check(t.popup.mode=="list" and Slots.read(path).money==728,"back cancels switch")
	await tap(t.popup.body.get_child(0))
	await tap(t.popup.primary)
	await settle(12)
	g=current_scene
	check(g.market.money==437 and g.market.campaign.profile.gems==9,"old game restored")
	await home()
	t=current_scene
	check(t.archives.size()==1 and t.archives[0].money==728,"second game retained")
	await tap(t.games)
	await tap(t.popup.body.get_child(0))
	await tap(t.popup.primary)
	await settle(12)
	g=current_scene
	check(g.market.money==728 and g.market.campaign.profile.gems==0,"return to second game")
	await home()
	t=current_scene
	for entry in t.archives:DirAccess.remove_absolute(entry.file)
	DirAccess.remove_absolute(Slots.folder(path))
	DirAccess.remove_absolute(path+".options")
	DirAccess.remove_absolute(path)
	print("Start17 ",checks," checks, ",failures," failures")
	print("PASS: title actions, 6 screen sizes, cancellable settings, new game, exact archive and reversible restore" if failures==0 else "FAILED")
	quit(1 if failures else 0)
