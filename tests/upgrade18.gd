extends "res://tests/menu17.gd"

func run()->void:
	g=load("res://scenes/garden.tscn").instantiate()
	g.persist_trade=false
	root.add_child(g)
	g.set_physics_process(false)
	g.player.set_physics_process(false)
	m=g.market
	m.audio.set_enabled(false)
	ui=m.region_menu
	c=m.campaign
	await settle()
	m.change_money(m.pads.open1.remaining-m.money)
	for dim in [Vector2i(390,850),Vector2i(608,648),Vector2i(898,392)]:
		root.size=dim
		c.profile.ui15=2
		g.expansion.nav.configure()
		ui.show_page("Управление")
		await settle()
		layout()
		var hint=ui.body.get_node("ShopTip")
		check("Фиалки" in words(hint) and "Где встать" in words(hint),"Shop marker when fully funded")
		var before:int=m.money
		await visible_tap(hint)
		check(not ui.modal.visible and c.focus==m.pads.open1.position and before==m.money and not g.expansion.nav.target.is_finite(),"Point to shop without buying or walking")
		c.focus=Vector3.INF
		m.change_money(-m.money)
		ui.show_page("Управление")
		await settle()
		hint=ui.body.get_node("ShopTip")
		layout()
		check("Не хватает %d"%m.pads.open1.remaining in words(hint),"Shop shortfall")
		await visible_tap(hint)
		check(ui.page=="Первые шаги","See how to earn")
		ui.show_page("Управление")
		m.treasury.amount=13
		ui.refresh()
		await settle()
		hint=ui.body.get_node("ShopTip")
		check("+13" in words(hint),"Live proceeds")
		await visible_tap(hint)
		check(not ui.modal.visible and c.focus==m.TREASURY and m.money==0 and m.treasury.amount==13,"Point to treasury")
		m.treasury.amount=0
		m.change_money(before)
		c.focus=Vector3.INF
	m.change_money(-m.money)
	var pad=m.pads.open1
	m.change_money(7)
	g.player.position=pad.position
	for i in 45:pad.tick(1./60.,g.player,m)
	ui.show_page("Управление")
	await settle()
	check(pad.remaining==pad.price-7 and "К оплате %d"%pad.remaining in words(ui.body.get_node("ShopTip")),"Partial payment")
	m.change_money(pad.remaining)
	for i in 240:
		if m.shops[1].open:break
		pad.tick(1./60.,g.player,m)
	ui.refresh()
	await settle()
	check(m.shops[1].open and not ui.body.get_node("ShopTip").visible,"Remove hint after payment")
	ui.close()
	g.free()
	print("Upgrade 18 checks ",checks," taps ",taps," failures ",bad)
	if bad==0:print("PASS: live second shop payment, directions and active earnings hint")
	quit(1 if bad else 0)
