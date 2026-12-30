extends "res://tests/lesson18.gd"
## Follow the same buttons as the player without buying stock or editing saves.
const Directory=preload("res://scripts/district19.gd")

func review()->void:
	ui.show_page("Районы")
	await settle()
	layout()
	check(not ui.scroll.get_v_scroll_bar().visible,"Directory should fit "+str(root.size))
	check(ui.body.get_child_count()<=5,"One suggestion and at most four links")

func lead()->Button:return ui.body.get_node_or_null("DistrictNext")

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
	var x=g.expansion
	var d:Dictionary=x.data
	var start:int=m.money
	root.size=Vector2i(432,768)
	await settle()
	await review()
	check(lead().get_meta("step")=="Кампания","A new farm still has a useful goal")
	await tap(lead())
	check(ui.page=="Кампания","Early game to level goals")
	ui.close()
	c.free=true
	c.level=6
	c.guild.state.done=0
	await review()
	var center:Vector2=root.get_final_transform()*lead().get_global_rect().get_center()
	print("Level 8 lead centre ",center," screen ",root.size)
	await tap(lead())
	check(ui.page=="Предприятие" and x.choice==8,"Visit the greenhouse")
	ui.close()
	c.guild.state.done=1
	d.seen.assign([8,9])
	d.made[8]=1
	await review()
	check(lead().get_meta("step")==8 and "саженец" in words(lead()),"Need one seedling")
	await tap(lead())
	check(ui.page=="Предприятие" and x.choice==8,"Reached the supplier")
	await tap(ui.back_button)
	d.orders[8]={"left":8.0,"amount":4,"variant":0}
	ui.refresh()
	check("8 с" in words(lead()),"Waiting on supplier")
	d.orders[8].left=0.
	ui.refresh()
	check("Саженцы готовы" in words(lead()),"Collect at supplier")
	d.orders.clear()
	d.stock[8]=4
	lead().pressed.emit()
	check(ui.page=="Районы","Ignore a stale touch when the supplier changes")
	await settle()
	check(lead().get_meta("step")==9 and "три ленты" in words(lead()),"Seedling available")
	await tap(lead())
	check(ui.page=="Предприятие" and x.choice==9,"Back to irrigation")
	await tap(ui.back_button)
	d.orders[9]={"left":3.0,"amount":3,"variant":0}
	ui.refresh()
	check("3 с" in words(lead()),"Waiting for irrigation")
	d.orders[9].left=0.
	ui.refresh()
	check("Партия готова" in words(lead()),"Ready for pickup")
	d.orders.clear()
	d.made[9]=1
	ui.refresh()
	check(lead().get_meta("step")=="Кампания","Follow remaining tasks")
	await visible_tap(named("Все районы"))
	check(x.section19=="map","Choose area")
	await visible_tap(named("Солнечные сады"))
	check(x.group==0,"First district")
	await visible_tap(named("Теплица"))
	check(ui.page=="Предприятие" and x.choice==8,"Choose any existing site")
	await tap(ui.back_button)
	check(ui.page=="Районы" and x.section19=="map" and x.group==0,"Preserve selected district")
	await tap(ui.back_button)
	check(ui.page=="Районы" and x.section19=="map" and x.group==-1,"Return to the list of districts")
	await tap(ui.back_button)
	check(ui.page=="Районы" and x.section19=="","Close chooser")
	await visible_tap(named("Заказы и управление"))
	layout()
	check(x.section19=="tools" and link(ui.body,"Автопарк")!=null,"Fleet is easy to find")
	await tap(ui.back_button)
	check(ui.page=="Районы" and x.section19=="","Close controls")
	c.guild.state.done=2
	d.made[10]=1
	ui.refresh()
	await tap(lead())
	check(ui.page=="Заказ главы","Hand in at chapter end")
	ui.close()
	check(m.money==start and d.stock[8]==4,"No charges or inventory changes during navigation")
	d.seen.clear()
	d.stock.clear()
	d.made.clear()
	for i in 3:
		c.region=i
		m.TYPES=c.GOODS[i]
		c.profile.ui15=i
		x.nav.configure()
		root.size=[Vector2i(390,850),Vector2i(608,648),Vector2i(898,392)][i]
		await settle()
		for n in range(8,31):
			c.guild.state.done=n-8
			await review()
			check(lead().get_meta("step")==n,"Unvisited enterprise "+str(n))
			d.seen.append(n)
			ui.refresh()
			await settle()
			layout()
			d.orders[n]={"left":0.0,"amount":x.works.ROWS[n-8][4],"variant":0}
			ui.refresh()
			await settle()
			layout()
			d.orders.clear()
			ui.close()
		d.seen.clear()
		c.guild.state.done=23
		await review()
		check(lead().get_meta("step")=="Империя","Post-season")
		Directory.show(x,"tools")
		await settle()
		layout()
		Directory.show(x,"map")
		await settle()
		layout()
		for z in x.world.ZONES.size():
			Directory.show(x,"map",z)
			await settle()
			layout()
		ui.close()
	g.free()
	print("District19 checks ",checks," taps ",taps," errors ",bad)
	if bad==0:print("PASS: live district guidance, back navigation, suppliers and all district levels")
	quit(1 if bad else 0)
