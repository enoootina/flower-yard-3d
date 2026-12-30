extends "res://tests/organic_campaign.gd"
# Supply the test save path before each reloaded scene enters the tree.
func redirect(node:Node)->void:
	if node.get_script()==preload("res://scripts/garden.gd"):node.trade_save_path=savepath
func visit(next:int)->void:
	var old:int=c.region
	var current_gems:int=c.profile.gems
	var house:int=g.estate.data.home
	var outfit:int=p.body.outfit_index
	current_scene=g
	var prior:int=g.get_instance_id()
	m.travel(next)
	check(not m.saving,"travel not available")
	for i in 12:
		await process_frame
		if current_scene and current_scene.get_instance_id()!=prior:break
	check(current_scene!=null and current_scene.get_instance_id()!=prior,"scene transition")
	if failed:return
	g=current_scene
	m=g.market
	p=g.player
	c=m.campaign
	ui=m.region_menu
	m.audio.set_enabled(false)
	g.set_process(false)
	rebuild_grid()
	region=next
	check(c.region==next and c.profile.unlocked[next],"next region not loaded")
	check(c.profile.gems==current_gems and g.estate.data.home==house and p.body.outfit_index==outfit,"passport changed in transit")
	print("TRAVEL ",old," -> ",next," gems=",current_gems," house=",house," outfit=",outfit," money=",m.money," free=",c.free)
	if ui.page=="С возвращением":
		m.claim_offline()
		ui.close()
	await wait_here(.6)

func run()->void:
	node_added.connect(redirect)
	seed(635)
	savepath="user://itinerary-%d-%d.cfg"%[OS.get_process_id(),Time.get_ticks_usec()]
	for action in ["ui_left","ui_right","ui_up","ui_down"]:InputMap.action_set_deadzone(action,0.)
	load_farm()
	await wait_here(.5)
	var histories:=[]
	var original_money:int=m.money
	check(original_money==30 and c.profile.gems==0 and c.profile.unlocked==[true,false,false],"fresh game")
	for i in 3:
		if i>0:await visit(i)
		if failed:break
		print("START ",region," at ",clock/float(HZ)," s, wallet=",m.money," inventory=",m.goods)
		for j in 7:
			if failed:break
			await level()
		if failed:break
		check(c.free and c.profile.mastered[region] and c.stage_history.size()==7,"Campaign not completed")
		await process_frame
		verify_reload()
		histories.append(c.stage_history.duplicate(true))
		g.estate.enter()
		g.estate.home_upgrade()
		ui.show_page("Дом и одежда")
		g.estate.pages.outfit(i+1)
		g.estate.leave()
		check(g.estate.data.home==i+2 and p.body.outfit_index==i+1,"paid home upgrade and outfit")
	if not failed:
		await visit(0)
		check(c.profile.mastered==[true,true,true] and c.free and c.stage_history==histories[0],"Return to first farm")
		check(g.estate.data.home==4 and p.body.outfit_index==3,"estate persisted over three farms")
		for i in [2,1,0]:
			await visit(i)
			check(c.stage_history==histories[i],"History changed over return visit")
	print("FAILED" if failed else "PASS: one profile, all 21 stages, three paid home upgrades, six trips and return home | "+str(clock/float(HZ))+" game seconds")
	m.saving=false
	g.free()
	if FileAccess.file_exists(savepath):DirAccess.remove_absolute(savepath)
	quit(1 if failed else 0)
