extends "res://tests/menu17.gd"
func run()->void:
	var old:bool=OS.has_environment("SOURCE_GAME")
	var path:="user://legacy_cross.cfg"
	g=load("res://scenes/garden.tscn").instantiate()
	g.trade_save_path=path
	root.add_child(g)
	g.set_physics_process(false)
	g.player.set_physics_process(false)
	m=g.market
	m.audio.set_enabled(false)
	ui=m.region_menu
	c=m.campaign
	await settle()
	if old:
		m.money=54327
		c.profile.gems=67
		c.level=6
		c.sector=4
		c.free=true
		m.goods[0]=4
		m.goods[1]=2
		c.profile["detail"]=2
		c.profile["sound_on"]=false
		c.profile["steps17"]=true
		check(m.save_game(),"saved in previous game")
	else:
		var cycle:int=int(OS.get_environment("ROUND"))
		for dim in [Vector2i(1080,2520),Vector2i(1968,2184),Vector2i(432,768)]:
			root.size=dim
			c.profile.ui15=2
			g.expansion.nav.configure()
			ui.show_page("Настройки")
			await settle()
			var b:=named("Освещение")
			check(is_instance_valid(b),"touch control")
			check(b!=null and b.text.ends_with(["Мягкий свет","Золотой сад","Классика"][cycle]),"restored previous choice")
			check(ui.body.size.x<=ui.scroll.size.x+1.,"width")
			ui.close()
			await settle()
		ui.show_page("Настройки")
		await settle()
		await visible_tap(named("Освещение"))
		check(c.profile.get("light33",-1)==[2,0,1][cycle],"button updated mode")
	check(m.money==54327 and c.profile.gems==67 and c.level==6 and c.sector==4,"cash, gems, level, sector")
	check(m.goods[0]==4 and m.goods[1]==2 and c.profile.detail==2,"stock, quality")
	print("cross version ",old," ",c.profile.get("light33",-1)," ",m.money," ",c.profile.gems," ",c.level," ",c.sector," ",m.goods)
	m.saving=false
	g.free()
	for i in 4:await process_frame
	if bad==0:print("PASS: cross-version save and menu ",checks)
	quit(1 if bad else 0)
