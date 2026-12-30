extends "res://tests/find24.gd"
## Render the actual game on a portrait viewport in the graphics job.
func capture(id:String)->void:
	await settle()
	await RenderingServer.frame_post_draw
	var pic:=root.get_texture().get_image()
	check(pic and pic.save_png("res://build/menu24-"+id+".png")==OK,id)

func run()->void:
	DirAccess.make_dir_recursive_absolute("res://build")
	await spawn()
	ui.home()
	await capture("home")
	await tap(ui.find_button)
	await capture("all")
	finder.query.text="мёд"
	finder.update_query(finder.query.text)
	await capture("search")
	for pair in [["Прилавки","shop"],["Настройки","settings"]]:
		ui.show_page(pair[0])
		await capture(pair[1])
	await cleanup()
	await spawn(true)
	ui.home()
	await capture("later")
	for pair in [["Команда","crew"],["Производство","recipes"],["Запасы","stock"],["Районы","district"],["Долина","valley"],["Автопарк","fleet"]]:
		ui.show_page(pair[0])
		await capture(pair[1])
	ui.close()
	var x=g.expansion
	var f=g.edition.cargo
	c.guild.state.done=1
	c.guild.remember()
	x.data.seen=[8,9]
	x.data.made[8]=1
	m.money=161300
	for j in 3:
		f.buy()
		f.hire(j)
		f.upgrade(j)
		f.upgrade(j)
	m.money=161300
	c.profile.gems=662
	m.hud.balance=m.money
	m.hud.queue_redraw()
	ui.home()
	ui.show_page("Районы")
	await capture("gardens")
	ui.show_page("Автопарк")
	await capture("drivers")
	await visible_tap(ui.body.find_child("TruckAction2",true,false))
	check(ui.page=="Автомаршруты" and f.destination==9,"Route preview")
	await capture("route")
	await cleanup()
	if not bad:print("PASS: guide views · 15 portrait screens")
	quit(1 if bad else 0)
