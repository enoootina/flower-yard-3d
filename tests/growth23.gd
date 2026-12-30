extends "res://tests/menu17.gd"
## Buy from the bottom of a long list. Use real touches and let the game
## advance the construction clock while the journal stays open.

func fit(b:Button)->void:
	var font:=b.get_theme_font("font")
	var width:=b.size.x-b.get_theme_stylebox("normal").get_minimum_size().x
	for line in b.text.split("\n"):
		check(font.get_string_size(line,b.alignment,-1,b.get_theme_font_size("font_size")).x<=width+1.,"Unexpected wrap on "+line)

func run()->void:
	root.size=Vector2i(390,850)
	var path:="user://growth23-%d-%d.cfg"%[OS.get_process_id(),Time.get_ticks_usec()]
	var cfg:=ConfigFile.new()
	cfg.set_value("atlas","region",2)
	cfg.set_value("farm","layout_version",2)
	cfg.set_value("farm","florist",true)
	cfg.set_value("farm","coffee",true)
	cfg.set_value("farm","campaign",{"sector":4,"level":6})
	var shops:=[]
	for k in 8:shops.append([true,1,false,0])
	cfg.set_value("farm","shops",shops)
	cfg.set_value("farm","money",10430)
	check(cfg.save(path)==OK,"fixture")
	g=load("res://scenes/garden.tscn").instantiate()
	g.trade_save_path=path
	root.add_child(g)
	m=g.market
	m.audio.set_enabled(false)
	c=m.campaign
	ui=m.region_menu
	var growth=m.growth
	c.profile.ui15=2
	await settle()
	ui.home()
	ui.show_page("Постройки")
	await settle()
	layout()
	var btn:=ui.body.find_child("Upgrade_mill",true,false) as Button
	var other:=ui.body.find_child("Upgrade_coffee",true,false) as Button
	ui.scroll.ensure_control_visible(btn)
	await settle()
	var bounds:=btn.get_global_rect()
	var offset:int=ui.scroll.scroll_vertical
	var wallet:int=m.money
	var focus:Vector3=c.focus
	fit(btn)
	check(offset>0 and ui.scroll.get_global_rect().encloses(bounds),"scrolled to workshop")
	wallet-=growth.cost("mill")
	await tap(btn)
	check(m.money==wallet and growth.level("mill")==2,"touch debits exactly once")
	check(ui.modal.visible and ui.page=="Постройки" and ui.trail.size()==1,"same page and history")
	check(c.focus==focus and growth.preview==null,"no automatic travel or camera shift")
	check(btn.disabled and "2/5" in btn.text and "Стройка" in btn.text and "%d монет"%growth.cost("mill") in btn.text,"new rank, progress and next price")
	check(m.hud.balance==wallet and ui.current_detail.text.begins_with(str(wallet)),"both balances")
	check(bounds==btn.get_global_rect() and offset==ui.scroll.scroll_vertical,"construction keeps row and scroll")
	fit(btn)
	fit(ui.body.find_child("Show_mill",true,false))
	layout()
	var receipt:=btn.text
	await tap(btn)
	check(m.money==wallet and growth.level("mill")==2,"busy tap cannot purchase twice")
	for i in 50:await physics_frame
	check("Стройка" in btn.text and receipt!=btn.text,"live progress")
	for i in 260:
		if not growth.sites.has("mill"):break
		await physics_frame
	check(not growth.sites.has("mill") and not btn.disabled and "Купить" in btn.text,"next rank unlocks in open menu")
	check(bounds==btn.get_global_rect() and offset==ui.scroll.scroll_vertical,"finished work keeps position")
	fit(btn)
	wallet-=growth.cost("mill")
	await tap(btn)
	check(m.money==wallet and growth.level("mill")==3 and btn.disabled,"repeat on same button")
	c.profile.calm=true
	for i in 2:await physics_frame
	check(not btn.disabled,"calm mode finishes pending work immediately")
	for rank in [4,5]:
		wallet-=growth.cost("mill")
		await tap(btn)
		check(growth.level("mill")==rank and m.money==wallet,"instant construction %d"%rank)
		check(bounds==btn.get_global_rect() and offset==ui.scroll.scroll_vertical,"stable instant upgrade")
	check(btn.disabled and "5/5" in btn.text and "+20%" in btn.text and "Стройка" not in btn.text,"max rank")
	layout()
	root.size=Vector2i(898,392)
	await settle()
	layout()
	m.change_money(growth.cost("coffee")-m.money)
	ui.refresh()
	await visible_tap(other)
	check(m.money==0 and other.disabled and "Не хватает %d"%growth.cost("coffee") in other.text,"exact payment then shortfall")
	fit(other)
	check(ui.body.find_child("Upgrade_open0",true,false).disabled,"other purchases also disabled")
	await tap(ui.back_button)
	check(ui.page=="Меню","back stays one step from parent")
	c.free=true
	g.expansion.visit(8)
	await settle()
	ui.show_page("Постройки")
	c.profile.calm=false
	m.change_money(growth.cost("open0"))
	ui.refresh()
	await settle()
	await visible_tap(ui.body.find_child("Upgrade_open0",true,false))
	for i in 10:await physics_frame
	check(g.expansion.world.active and growth.sites.has("open0") and growth.sites.open0.time>0.,"work advances without leaving the district")
	await visible_tap(ui.body.find_child("Show_open0",true,false))
	check(not ui.modal.visible and not g.expansion.world.active and is_instance_valid(growth.preview) and c.focus==m.desk(0),"opt-in view")
	m.saving=false
	g.free()
	DirAccess.remove_absolute(path)
	await settle()
	print("Growth menu checks ",checks," taps ",taps," failures ",bad)
	if not bad:print("PASS: live upgrades, stable rows and scroll, opt-in camera")
	quit(1 if bad else 0)
