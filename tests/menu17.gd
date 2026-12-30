extends "res://tests/menus.gd"
## Real viewport touches, including scrollable cards. Only the isolated test
## farm's budget and level fixtures are set directly. Every purchase uses the
## in-game handler and every coin is accounted for.

func words(node:Node)->String:
	var line:=""
	if node is Label or node is Button:line=node.text
	for child in node.get_children():line+=" "+words(child)
	while "  " in line:line=line.replace("  "," ")
	return line.strip_edges()

func named(prefix:String)->Button:
	for child in ui.body.get_children():
		if child is Button and child.text.begins_with(prefix):return child
	return null

func offer(key:String)->Button:
	for b in ui.body.get_children():
		if b is Button and b.get_meta("offer","")==key:return b
	return null

func visible_tap(b:Button)->void:
	if not b:
		check(false,"Missing button in "+ui.page)
		return
	ui.scroll.ensure_control_visible(b)
	await settle()
	check(ui.scroll.get_global_rect().has_point(b.get_global_rect().get_center()),"Off-screen "+words(b))
	await tap(b)

func follow(prefix:String,page:String)->void:
	await visible_tap(named(prefix))
	check(ui.page==page,"Wanted "+page+" from "+prefix+", got "+ui.page)

func read_card(node:Node,b:Control=null)->void:
	if node is Button or node is PanelContainer:b=node
	if node is Button and not node.text.is_empty() and not node.icon:
		var usable:Vector2=node.size-node.get_theme_stylebox("normal").get_minimum_size()
		var face:Font=node.get_theme_font("font")
		var points:int=node.get_theme_font_size("font_size")
		var width:float=-1. if node.autowrap_mode==TextServer.AUTOWRAP_OFF else usable.x
		var text_size:=face.get_multiline_string_size(node.text,node.alignment,width,points)
		check(text_size.x<=usable.x+1. and text_size.y<=usable.y+1.,"Button text %s %s / %s"%[node.text,text_size,usable])
	if b and (node is Label or node is TextureRect):
		var bounds:=b.get_global_rect().grow(.5)
		check(bounds.encloses(node.get_global_rect()),"Overflow %s %s %s / %s"%[ui.page,words(b),node.get_global_rect(),bounds])
		if node is Label:
			check(node.get_visible_line_count()>=node.get_line_count(),"Clipped lines in "+words(b))
	for child in node.get_children():read_card(child,b)

func layout()->void:
	check(root.get_visible_rect().encloses(ui.modal.get_global_rect()),"Menu outside "+str(root.size))
	check(ui.body.size.x<=ui.scroll.size.x+1.,"Menu too wide "+ui.page)
	read_card(ui.body)
	if ui.page=="Меню" or ui.page in ui.Guide.GROUPS:
		var rows:Array=ui.Guide.home_rows(ui) if ui.page=="Меню" else ui.Guide.GROUPS[ui.page]
		for row in rows:
			var b:=link(ui.body,row[0])
			check(b!=null and row[1] in words(b),"Missing card "+str(row))
			if b:check(ui.scroll.get_global_rect().grow(.5).encloses(b.get_global_rect()),"Needs scrolling "+ui.page+" → "+row[0]+" "+str(root.size))

func routes(dim:Vector2i,scale:int)->void:
	root.size=dim
	c.profile["ui15"]=scale
	g.expansion.nav.configure()
	await settle()
	await tap(ui.nav.get_child(0))
	check(ui.page=="Меню" and ui.trail.is_empty(),"Menu root")
	layout()
	check(g.first17.heading() in words(link(ui.body,"Кампания")),"Live task in menu")
	check("Улучшения" in words(link(ui.body,"Управление")),"Plain upgrade title")
	await go("Первые шаги")
	layout()
	check(g.first17.heading() in words(ui.body) and g.first17.action() in words(ui.body),"Current action in first steps")
	check("Бег героя" in words(ui.body) and str(m.run_upgrade_cost())+" монет" in words(ui.body),"Upgrade guidance agrees with price")
	await follow("Открыть улучшения","Управление")
	layout()
	await tap(ui.back_button)
	check(ui.page=="Первые шаги","Return to first steps")
	await tap(ui.root_button)
	await tap(ui.root_button)
	check(ui.page=="Как играть","Help opens")
	layout()
	await follow("Показать мой следующий шаг","Первые шаги")
	await tap(ui.back_button)
	await follow("Выбрать улучшение","Управление")
	layout()
	await tap(ui.back_button)
	await follow("Открыть карту мира","Карта мира")
	layout()
	await tap(ui.root_button)
	for group in ui.Guide.GROUPS:
		# Advanced hub pages still support old direct routes. Early farms
		# get a shorter home page and access to every activity via search.
		ui.show_page(group)
		await settle()
		layout()
		if group=="Ферма":
			await go("Управление")
			await tap(ui.back_button)
			check(ui.page=="Ферма","Back to farm")
		await tap(ui.root_button)
	await go("Управление")
	layout()
	check(ui.status.text=="Улучшения","Upgrade header")
	await tap(ui.return_button)
	check(not g.controls.modal_open(),"Return to game")

func verify(key:String,state:String,enabled:bool)->void:
	var b:=offer(key)
	check(b!=null,"Missing "+key)
	if not b:return
	check(b.disabled!=enabled,"Availability "+key+" "+words(b))
	check(state in words(b),"Expected "+state+" on "+words(b))

func spend(key:String,price:int)->void:
	verify(key,"Купить за %d монет"%price,true)
	var before:int=m.money
	var earned:int=m.earned
	await visible_tap(offer(key))
	check(m.money==before-price and g.controls.balance==m.money,"Debit once for "+key)
	check(m.earned==earned,"Earned total must not decrease")
	check(ui.current_detail.text.begins_with(str(m.money)),"Balance in menu")
	layout()

func unavailable(key:String,reason:String)->void:
	verify(key,reason,false)
	var before:=[m.money,c.speed_tier,m.stride,g.planted_rows]
	await visible_tap(offer(key))
	check(before==[m.money,c.speed_tier,m.stride,g.planted_rows],"Disabled tap "+key)

func upgrade_links()->void:
	var history:Array=ui.trail.duplicate()
	for id in ["Лавки","Постройки","Таланты 💎","Управление"]:
		await tap(link(ui.tabs,id))
		check(ui.page==id and ui.body.get_child_count()>0,"Tab "+id)
		check(ui.trail==history,"Tab keeps one history entry")
	for id in ["Команда","Экономика","Двор"]:
		await visible_tap(link(ui.body,id))
		check(ui.page==id and ui.body.get_child_count()>0,"Nonempty "+id)
		await tap(ui.back_button)
		check(ui.page=="Управление","Return from "+id)

func upgrades()->void:
	await tap(ui.nav.get_child(0))
	await go("Управление")
	check("Сначала откройте вторую лавку" in words(ui.body),"Keep first savings for second shop")
	await upgrade_links()
	for key in ["run","rows","crew"]:
		var price:int={"run":m.run_upgrade_cost(),"rows":m.planting_cost(),"crew":m.STRIDE_COST[0]}[key]
		await unavailable(key,"%d монет · Не хватает %d"%[price,price-m.money])
	var base:float=g.player.recalculate_player_speed()
	var price:int=m.run_upgrade_cost()
	m.change_money(price-m.money)
	# Receipts must react even when funds changed without rebuilding the list.
	for frame in 20:await process_frame
	verify("run","100% → 125%",true)
	await spend("run",price)
	check(m.money==0 and c.speed_tier==1 and is_equal_approx(g.player.recalculate_player_speed(),base*1.25),"Hero speed +25%")
	verify("run","125% → 150%",false)
	m.change_money(95000)
	ui.refresh()
	await unavailable("run","Доступно с уровня 2")
	await tap(ui.root_button)
	await go("Первые шаги")
	check(not named("Открыть улучшения") and not "Бег героя" in words(ui.body),"Hide suggestion until level 2")
	await tap(ui.root_button)
	await go("Управление")
	for i in 2:
		var count:int=g.bushes.size()
		await spend("rows",m.planting_cost())
		check(g.planted_rows==i+1 and g.bushes.size()==count+3,"Three bushes per row")
		check(g.bushes[count].visible and g.bushes[count+1].visible and not g.bushes[count+2].visible,"Third flower waits for sector two")
	await unavailable("rows","Откройте сектор 2")
	await follow("Бонус действует после найма","Команда")
	await tap(ui.back_button)
	check(ui.page=="Управление","Return from workers")
	c.sector=1
	c.level=1
	m.apply_sector()
	m.buy_staff(0)
	await tap(ui.root_button)
	await go("Первые шаги")
	check("с 125% до 150%" in words(ui.body) and str(m.run_upgrade_cost())+" монет" in words(ui.body),"Next speed tier and price in first steps")
	await follow("Открыть улучшения","Управление")
	check(ui.body.get_child(0)==offer("run") and "Сначала откройте" not in words(ui.body),"Direct access once the second shop tip is no longer needed")
	check(not m.workers.is_empty() and not named("Бонус действует после найма"),"Hired worker")
	if m.workers.is_empty():return
	var worker=m.workers[0]
	var speed:float=m.crew.walk_rate(worker)
	var limit:int=m.crew.limit(worker)
	verify("crew","100 → 115% · До отдыха 55 → 70 дел",true)
	await spend("crew",m.STRIDE_COST[0])
	check(m.stride==1 and m.crew.limit(worker)==limit+15 and is_equal_approx(m.crew.walk_rate(worker),speed*1.15),"Training effect")
	verify("crew","115 → 130% · До отдыха 70 → 85 дел",true)
	await spend("rows",m.planting_cost())
	await unavailable("rows","Откройте сектор 4")
	await spend("run",m.run_upgrade_cost())
	await unavailable("run","Доступно с уровня 3")

func storage()->void:
	var wallet:int=m.money
	var cost:int=m.pads.store.remaining
	check("10 → 20 мест на каждый товар" in words(ui.body),"Storage per item")
	await visible_tap(named("Где расширить склад"))
	check(not ui.modal.visible and c.focus==m.STORE_PAD,"Storage marker")
	var away:Vector3=g.player.position
	g.player.position=m.STORE_PAD
	for t in 45:m.pads.store.tick(1./60.,g.player,m)
	var due:int=m.pads.store.remaining
	check(due>0 and due<cost and wallet-m.money==cost-due and m.storage_tier==0,"Partial deposit")
	g.player.position=away
	m.pads.store.tick(1./60.,g.player,m)
	ui.show_page("Управление")
	await settle()
	check("Осталось %d монет"%due in words(ui.body),"Outstanding deposit")
	ui.close()
	for tier in 5:
		if not m.pads.has("store"):
			check(false,"Missing storage pad")
			return
		var tile=m.pads.store
		var price:int=tile.remaining
		var balance:int=m.money
		g.player.position=m.STORE_PAD
		for t in 300:
			tile.tick(1./60.,g.player,m)
			if m.storage_tier>tier:break
		check(m.storage_tier==tier+1 and m.money==balance-price,"Pay outstanding balance once")
		check(m.crew.room(0)+m.goods[0]==m.LIMIT[tier+1],"Actual warehouse capacity")
		g.player.position=away
		if m.pads.has("store"):m.pads.store.tick(1./60.,g.player,m)
		ui.show_page("Управление")
		await settle()
		if tier<4:check("%d → %d мест"%[m.LIMIT[tier+1],m.LIMIT[tier+2]] in words(ui.body),"Next storage size")
		else:check("100 мест" in words(ui.body) and not named("Где расширить склад") and not m.pads.has("store"),"Full warehouse")
		ui.close()

func limits()->void:
	c.level=4
	c.sector=4
	m.apply_sector()
	m.buy_staff(1)
	ui.show_page("Управление")
	await settle()
	var count:int=g.bushes.size()
	await spend("poppies",c.challenge(350))
	check(g.bushes.size()==count+6 and not offer("poppies"),"New plot")
	await spend("ramp",c.challenge(350))
	check(m.fixtures.has("ramp") and not offer("ramp"),"New ramp")
	await spend("porter",c.challenge(400))
	check(m.workers.back().cart and not offer("porter"),"Porter cart")
	for i in range(c.speed_tier,5):await spend("run",m.run_upgrade_cost())
	for i in range(g.planted_rows,5):await spend("rows",m.planting_cost())
	for i in range(m.stride,5):await spend("crew",m.STRIDE_COST[i])
	for key in ["run","rows","crew"]:
		verify(key,"5/5",false)
		await unavailable(key,"Максимальный уровень")
	await tap(ui.root_button)
	await go("Первые шаги")
	check(not named("Открыть улучшения"),"No running upgrade suggestion at maximum")
	ui.close()

func districts()->void:
	c.free=true
	c.level=6
	for done in [0,2,22,23]:
		c.guild.state.done=done
		var n:int=c.guild.number()
		ui.home()
		await settle()
		layout()
		var title:String="Все уровни пройдены" if c.guild.finished() else g.first17.heading()
		var card:=words(link(ui.body,"Кампания"))
		check(title in card and "Цель уровня %d"%n in card,"District objective "+str(n))
		await follow("Районы","Районы")
		await tap(ui.back_button)
		await go("Первые шаги")
		if c.guild.finished():
			await follow("Открыть · Компания","Компания")
		else:
			await follow("Открыть · Районы","Предприятие")
			check(g.expansion.choice==n,"First steps selects correct district")
		ui.close()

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
	for scale in [1,2]:
		for dim in [Vector2i(432,768),Vector2i(832,832)]:await routes(dim,scale)
	await upgrades()
	await storage()
	await limits()
	await districts()
	g.free()
	print("Menu 17 checks ",checks," taps ",taps," failures ",bad)
	if bad==0:print("PASS: live prices, disabled offers, hero, crew, rows, storage, districts and four menu layouts")
	quit(1 if bad else 0)
