extends "res://tests/find24.gd"
## Follow real input buttons and verify displayed quantities against gameplay.
const Chain=preload("res://scripts/chain25.gd")

func control(id:String)->Button:
	var b:Button=ui.body.find_child(id,true,false)
	check(b!=null,"Missing control "+id)
	return b

func on_screen(id:String)->void:
	var panel:Control=ui.body.get_node_or_null("Chain_"+id)
	check(panel!=null and ui.scroll.get_global_rect().encloses(panel.get_global_rect()),"Reveal full recipe "+id)

func ingredients()->void:
	var wallet:int=m.money
	ui.FarmPages.open_recipe(ui,"perfume")
	await settle()
	on_screen("perfume")
	var depth:int=ui.trail.size()
	await visible_tap(control("Source_perfume_0"))
	on_screen("mill")
	check(ui.page=="Производство" and ui.trail.size()==depth and m.money==wallet,"No intermediate screens")
	m.inputs[0]=1
	ui.refresh()
	check("1 / 2" in words(control("Source_mill_0")) and "Собрать" in words(control("Source_mill_0")),"Loaded petals")
	m.goods[0]=1
	ui.refresh()
	check("2 / 2" in words(control("Source_mill_0")) and "Хватает" in words(control("Source_mill_0")),"Warehouse and table")
	var spot:Vector3=g.first17.plan.nearest(1)
	await visible_tap(control("Source_mill_1"))
	check(not ui.modal.visible and spot.is_finite() and g.expansion.nav.target==spot,"Go to missing flower")
	g.expansion.nav.stop()
	m.jam_input=1
	m.goods[2]=1
	ui.FarmPages.open_recipe(ui,"jam")
	await settle()
	check("2 / 3" in words(control("Source_jam_0")),"Kitchen takes its own tray into account")
	m.daylife.state.spicy=true
	m.daylife.state.supplies={3:1}
	ui.FarmPages.open_recipe(ui,"perfume")
	ui.refresh()
	await settle()
	check("Хватает" in words(control("Source_perfume_0")) and m.TYPES[6] in words(control("Source_perfume_1")),"Porter stock and alternate recipe")
	await visible_tap(control("Source_perfume_1"))
	on_screen("kettle")
	check(c.recipe==0,"Preview does not change mode")
	await visible_tap(control("BrewMode1"))
	check(c.recipe==1 and not c.alternate and m.TYPES[2] in words(control("Source_kettle_1")) and m.TYPES[6] in words(control("Recipe_kettle")),"Switch recipe in place")
	await visible_tap(control("BrewMode2"))
	check(c.alternate and ui.page==Chain.PAGE,"Alternate in place")
	await visible_tap(control("BrewMode0"))
	check(c.recipe==0 and not c.alternate,"Restore recipe")
	await visible_tap(control("Source_kettle_0"))
	on_screen("hive")
	m.blooms_now=3
	c.comb=1
	ui.refresh()
	check("3 / 5" in words(control("Source_hive_0")) and "Хватает" in words(control("Source_kettle_0")),"Mature bushes and real comb")
	m.output=1
	m.daylife.state.supplies={}
	ui.refresh()
	check("Забрать" in words(control("Source_perfume_0")),"Pick up finished bouquet")
	await visible_tap(control("Source_perfume_0"))
	check(g.expansion.nav.target==m.MILL and m.output==1 and wallet==m.money,"Pickup route does not take inventory")
	g.expansion.nav.stop()
	g.expansion.data.seen=[8]
	m.goods[0]=0
	g.expansion.open_site(8)
	await settle()
	var flowers:Vector3=g.first17.plan.nearest(0)
	await visible_tap(control("FarmSource"))
	check(g.expansion.nav.target==flowers and not ui.modal.visible and m.money==wallet and not g.expansion.data.orders.has(8),"Harvest district goods without spending")
	g.expansion.nav.stop()

func dimensions()->void:
	for size in [Vector2i(390,850),Vector2i(608,648),Vector2i(898,392)]:
		root.size=size
		c.profile.ui15=2
		g.expansion.nav.configure()
		for r in 3:
			c.region=r
			m.TYPES=c.GOODS[r]
			ui.show_page(Chain.PAGE)
			await settle()
			layout()
			for id in Chain.STATIONS:
				var station:Button=control("Recipe_"+id)
				check(Chain.item(m,Chain.product(m,id)) in words(station),"Regional recipe "+id)
				var panel:Control=ui.body.get_node("Chain_"+id)
				for b in panel.find_children("*","Button",true,false):
					for t in b.find_children("*","Label",true,false):
						check(b.get_global_rect().grow(1).encloses(t.get_global_rect()),"Text fits "+str(b.name)+" "+t.text)
		ui.close()

func run()->void:
	root.size=Vector2i(390,850)
	await spawn(false)
	ui.FarmPages.open_recipe(ui,"kettle")
	await settle()
	check("четвёртом" in words(ui.body) and not control("Recipe_kettle").disabled,"Locked recipe teaches how to unlock it")
	await visible_tap(control("Recipe_kettle"))
	check(ui.page=="Кампания" and not c.structures.has("kettle"),"No shortcut through level gate")
	await cleanup()
	await spawn(true)
	await ingredients()
	await dimensions()
	await cleanup()
	print("Chain25 checks ",checks," taps ",taps," errors ",bad)
	if bad==0:print("PASS: recipe links, cupboard, ingredients, deliveries, variants, districts and regional labels")
	quit(1 if bad else 0)
