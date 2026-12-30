extends "res://tests/menu17.gd"
## Real taps in a late farm. The headless suite also checks the physical pad,
## stale prices, scroll positions, closing/reopening, and persistent purchases.
var path:="user://upgrade23-%d-%d.cfg"%[OS.get_process_id(),Time.get_ticks_usec()]

func spawn()->void:
	g=load("res://scenes/garden.tscn").instantiate()
	g.trade_save_path=path
	root.add_child(g)
	g.set_physics_process(false)
	g.player.set_physics_process(false)
	m=g.market
	m.audio.set_enabled(false)
	ui=m.region_menu
	c=m.campaign
	ui.close()
	await settle()

func fixture()->void:
	seed(12923)
	var cfg:=ConfigFile.new()
	var shops:=[]
	for i in 8:shops.append([true,1,false,0])
	var stage:={"level":6,"sector":4,"day":71.,"free":true,"structures":{"hive":true,"kettle":true,"perfume":true}}
	var data:={"campaign":stage,"layout_version":2,"avenues_version":1,"shops":shops,"money":10430,"earned":3000,"florist":true,"jam":true,"coffee":true}
	for key in data:cfg.set_value("farm",key,data[key])
	cfg.set_value("atlas","profile",{"sound_on":false,"gems":100,"steps17":true,"detail":2})
	check(cfg.save(path)==OK,"fixture")
	await spawn()
	m.hire("porter")
	await settle()

func tab(id:String)->void:
	var history:Array=ui.trail.duplicate()
	await tap(link(ui.tabs,id))
	check(ui.modal.visible and ui.page==id and ui.status.text=="Улучшения","Tab "+id)
	check(ui.trail==history,"One shared history")
	for b in ui.tabs.get_children():
		check(b.is_visible_in_tree() and b.size.y<=91 and ui.modal.get_global_rect().encloses(b.get_global_rect()),"Readable tab "+b.text)
	read_card(ui.tabs)
	layout()

func capture(id:String)->void:
	await settle()
	await RenderingServer.frame_post_draw
	var pic:=root.get_texture().get_image()
	check(pic and pic.save_png("res://build/upgrades-"+id+".png")==OK,id)

func views()->void:
	await capture("hud")
	await tap(g.book.upgrades)
	await capture("farm")
	await tab("Постройки")
	await tap(ui.body.find_child("Upgrade_open0",true,false))
	m.growth.tick(1.7)
	ui.refresh()
	await capture("works")
	await tab("Лавки")
	await capture("shops")
	await tab("Таланты 💎")
	await capture("talents")
	await tap(ui.root_button)
	await capture("menu")

func repeat_storage()->void:
	var tile=m.pads.store
	var balance:int=m.money
	var total:int=tile.remaining
	g.player.position=m.STORE_PAD
	for t in 45:tile.tick(1./60.,g.player,m)
	var due:int=tile.remaining
	check(due>0 and due<total and m.money==balance-total+due,"Partial deposit")
	await tap(g.book.upgrades)
	check(ui.page=="Управление" and ui.trail.is_empty(),"HUD opens upgrades immediately")
	ui.scroll.scroll_vertical=145
	await settle()
	var pos:Vector2=offer("store").get_global_rect().get_center()
	var offset:int=ui.scroll.scroll_vertical
	check(offset>0 and str(due) in words(offer("store")),"Remaining cost in scrolled list")
	for i in 3:
		var price:int=m.pads.store.remaining
		var before:int=m.money
		await tap(offer("store"))
		check(m.storage_tier==i+1 and m.money==before-price and m.crew.room(0)+m.goods[0]==m.LIMIT[i+1],"Pay exact balance "+str(i))
		m.expand_storage(i,price)
		check(m.storage_tier==i+1 and m.money==before-price,"Reject stale tier")
		check(ui.modal.visible and ui.page=="Управление" and ui.scroll.scroll_vertical==offset and ui.current_detail.text.begins_with(str(m.money)),"Keep wallet and scroll")
		check(pos.distance_to(offer("store").get_global_rect().get_center())<1.,"Repeat under same finger")
		layout()
	await tab("Таланты 💎")
	await tab("Управление")
	check(ui.scroll.scroll_vertical==offset,"Per-tab list position")
	await tap(ui.return_button)
	var rest:int=m.money
	for i in 100:m.pads.store.tick(1./60.,g.player,m)
	check(m.money==rest and m.storage_tier==3,"Standing on the pad cannot silently pay another level")
	await tap(g.book.upgrades)
	check(ui.page=="Управление" and ui.scroll.scroll_vertical==offset,"Restore position on HUD")
	await tap(ui.root_button)
	await go("Запасы")
	for tier in [3,4]:
		var before:int=m.money
		var amount:int=m.pads.store.remaining
		await visible_tap(offer("store"))
		check(m.storage_tier==tier+1 and ui.page=="Запасы" and m.money==before-amount,"Expand from stock in place")
	check(not offer("store") and not m.pads.has("store") and "100 мест" in words(ui.body),"Maximum stock")
	await tap(ui.back_button)
	check(ui.page=="Меню","Stock opens directly")
	await go("Управление")
	await unavailable("store","Максимальный уровень")

func tabs_and_return()->void:
	await tab("Лавки")
	var last:=ui.body.get_node("Shelf7") as Button
	ui.scroll.ensure_control_visible(last)
	await settle()
	var before:int=m.money
	var offset:int=ui.scroll.scroll_vertical
	var price:int=c.challenge(95)
	await tap(last)
	check(c.shelves.has(7) and m.money==before-price and ui.page=="Лавки" and ui.scroll.scroll_vertical==offset,"Shelf bought in place")
	await tap(ui.body.get_node("Shelf7"))
	check(m.money==before-price,"No second payment")
	await tab("Постройки")
	ui.scroll.ensure_control_visible(ui.body.find_child("Upgrade_coffee",true,false))
	await settle()
	offset=ui.scroll.scroll_vertical
	check(offset>0,"Long construction list")
	await tap(ui.return_button)
	await tap(g.book.upgrades)
	check(ui.page=="Постройки" and ui.scroll.scroll_vertical==offset,"HUD restores last tab and offset")
	await tab("Здания")
	await tab("Таланты 💎")
	for rank in 5:
		var gems:int=c.profile.gems
		await visible_tap(named(c.TALENTS[0]))
		check(c.profile.gems==gems-rank-2 and c.profile.talents[0]==rank+1 and ui.page=="Таланты 💎","Gem purchase "+str(rank))
	check(named(c.TALENTS[0]).disabled,"No overspend at maximum")
	await tap(ui.root_button)
	await go("Управление")
	await tab("Постройки")
	await tab("Лавки")
	await tap(ui.back_button)
	check(ui.page=="Меню" and ui.trail.is_empty(),"Back returns directly to entry")
	await go("Автопарк")
	await tap(ui.back_button)
	check(ui.page=="Меню","Fleet shortcut")

func run()->void:
	var render:bool="--views" in OS.get_cmdline_user_args()
	if not render:root.size=Vector2i(390,850)
	await fixture()
	if render:await views()
	else:
		c.profile.ui15=2
		await repeat_storage()
		await tabs_and_return()
		for dim in [Vector2i(608,648),Vector2i(898,392),Vector2i(390,850)]:
			root.size=dim
			g.expansion.nav.configure()
			await settle()
			await go("Управление")
			for id in ["Лавки","Постройки","Здания","Таланты 💎","Управление"]:await tab(id)
			await tap(ui.back_button)
		var coins:int=m.money
		var gems:int=c.profile.gems
		m.saving=false
		g.free()
		await spawn()
		check(m.money==coins and c.profile.gems==gems and c.profile.talents[0]==5 and m.storage_tier==5 and c.shelves.has(7),"Reload purchases and balances")
	m.saving=false
	g.free()
	DirAccess.remove_absolute(path)
	await settle()
	print("Upgrade 23 checks ",checks," taps ",taps," failures ",bad)
	if not bad:print("PASS: upgrade tabs, HUD, payment and return")
	quit(1 if bad else 0)
