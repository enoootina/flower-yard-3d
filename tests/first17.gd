extends "res://tests/startup.gd"

func farm():
	var g=load("res://scenes/garden.tscn").instantiate()
	g.trade_save_path=path
	root.add_child(g)
	g.market.audio.set_enabled(false)
	return g

func run()->void:
	root.size=Vector2i(432,768)
	var g=farm()
	var m=g.market
	var c=m.campaign
	var ui=m.region_menu
	var guide=g.first17
	await settle(12)
	check(guide.banner.is_visible_in_tree() and not ui.modal.visible,"Guide is non-blocking")
	check(guide.plan.kind=="gather" and guide.plan.crop==0,"First move to peonies")
	check(guide.contains(guide.banner.get_global_rect().get_center()),"Hit region")
	for dim in [Vector2i(360,900),Vector2i(898,392),Vector2i(432,768)]:
		root.size=dim
		await settle()
		var rect:Rect2=guide.banner.get_global_rect()
		check(root.get_visible_rect().encloses(rect),"Guide within screen "+str(dim))
		for element in [ui.progress,ui.heading,g.book.launch,g.controls.toggle,g.pause_menu.pause_key]:
			check(not rect.intersects(element.get_global_rect()),"Clear of "+str(element.name))
		for element in [guide.title,guide.detail,guide.cta]:
			check(rect.encloses(element.get_global_rect()),"Guide text stays inside")
		check(not guide.title.get_rect().intersects(guide.detail.get_rect()),"Guide text separated "+str([guide.title.get_rect(),guide.detail.get_rect()]))
	await tap(guide.banner)
	check(g.expansion.nav.target.is_finite() or g.player.bundles.size()>0,"Touch starts route")
	check(g.controls.finger==-1,"No joystick capture")
	var stages:=[]
	for t in 3600:
		await physics_frame
		if t%18!=0:continue
		if c.sector>=1:break
		if not stages.has(guide.plan.kind):stages.append(guide.plan.kind)
		if guide.banner.visible and not g.expansion.nav.target.is_finite() and not guide.approach.is_finite():guide.pressed()
	check(c.sold[0]>0 and stages.has("sell") and stages.has("cash"),"First sale and proceeds")
	check(m.shops[1].open and stages.has("buy"),"Open second stall")
	check(c.sector>=1 and stages.has("gate"),"First gate")
	ui.show_page("Первые шаги")
	await settle()
	check(not guide.banner.visible and ui.modal.visible,"Never above menu")
	var balance:int=m.money
	guide.toggle()
	check(not guide.enabled(),"Hide guidance")
	m.saving=false
	g.free()
	await settle()
	g=farm()
	m=g.market
	c=m.campaign
	ui=m.region_menu
	guide=g.first17
	await settle()
	check(not guide.enabled() and not guide.banner.visible,"Remember preference")
	check(m.money==balance and m.shops[1].open and c.sector>=1,"Restore progress")
	ui.show_page("Первые шаги")
	guide.toggle()
	check(guide.enabled(),"Resume guidance")
	ui.close()
	await settle(14)
	check(guide.banner.visible and guide.plan.kind=="gather" and "12" in guide.heading(),"Continue current objective")
	c.profile["auto15"]=false
	guide.go()
	check(not g.expansion.nav.target.is_finite() and c.focus.is_finite(),"Manual marker without auto-walk")
	c.focus=Vector3.INF
	c.profile.erase("steps17")
	c.profile["auto15"]=true
	m.saving=false
	m.money=999999
	for i in range(1,7):
		c.level=i
		m.refresh_pads()
		check(guide.enabled(),"Guidance stays available after the first level")
		check(guide.heading()!="" and guide.action()!="" and guide.milestone()!="","Level guidance")
		ui.show_page("Первые шаги")
		if i==1:
			check(guide.plan.kind=="hire","Hire a gatherer first")
			guide.go()
			check(g.controls.panel.visible,"Open hiring choices")
			g.controls.panel.hide()
			g.controls.sync_modal()
			m.buy_staff(0)
			guide.plan.update()
			check(guide.plan.pad=="mill","Flower table after hiring")
		elif i==2:
			guide.plan.update()
			check(guide.plan.kind=="gather" and "рейса" in guide.action(),"First freight")
		elif i==4:m.buy_staff(1)
		elif i==5:check(guide.plan.kind=="rush","Market challenge")
		elif i==6:check(guide.plan.page=="Щит фестиваля","Royal delivery")
		ui.close()
	c.free=true
	for n in range(8,31):
		c.guild.state.done=n-8
		check(guide.heading()!="" and guide.action()!="","Later objective %d"%n)
	c.guild.state.done=23
	check("компанию" in guide.heading(),"After level 30")
	g.free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	print("Guide checks ",checks," failures ",failures)
	if not failures:print("PASS: live objectives, harvest, shop expansion, saved preferences and late progression")
	quit(1 if failures else 0)
