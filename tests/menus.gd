extends SceneTree
# Taps are delivered through the viewport. No pinned screen coordinates.
var g
var m
var c
var ui
var bad:=0
var checks:=0
var taps:=0
func _initialize():call_deferred("run")
func check(ok:bool,msg:String)->void:
	checks+=1
	if not ok:
		bad+=1
		if bad<16:push_error(msg)
func settle()->void:
	for tick in 5:await process_frame
func tap(b:Control)->void:
	if not is_instance_valid(b):check(false,"missing button");return
	taps+=1
	var at:Vector2=root.get_final_transform()*b.get_global_rect().get_center()
	if root.size==Vector2i(432,768):print("Tap ",ui.page," → ",b.get_meta("target",b.text)," ",at.round())
	for pressed in [true,false]:
		var event:=InputEventScreenTouch.new()
		event.position=at
		event.pressed=pressed
		Input.parse_input_event(event)
		Input.flush_buffered_events()
		await process_frame
	await settle()
func link(parent:Node,key:String)->Button:
	for n in parent.get_children():
		if n is Button and n.get_meta("target","")==key:return n
		var nested:=link(n,key)
		if nested:return nested
	return null
func go(to:String)->void:
	var b:=link(ui.body,to)
	check(b!=null,"missing "+to+" on "+ui.page)
	if not b:return
	await tap(b)
	check(ui.page==to,"wanted "+to+" instead got "+ui.page)
func layout()->void:
	check(root.get_visible_rect().encloses(ui.modal.get_global_rect()),"outside menu "+str(root.size))
	check(ui.return_button.is_visible_in_tree() and ui.body.size.x<=ui.scroll.size.x+1.,"page width "+ui.page)
	if ui.page=="Меню" or ui.page in ui.Guide.GROUPS:
		check(not ui.scroll.get_v_scroll_bar().visible,"scrollbar on "+ui.page+" "+str(ui.body.size)+" "+str(ui.scroll.size))
		for row in (ui.Guide.home_rows(ui) if ui.page=="Меню" else ui.Guide.GROUPS[ui.page]):
			var b:=link(ui.body,row[0])
			check(b!=null and ui.scroll.get_global_rect().encloses(b.get_global_rect()),"missing tile "+str(row))
			if b:
				for x in b.get_child(0).get_child(1).get_children():
					check(b.get_global_rect().encloses(x.get_global_rect()),"overflow "+x.text+" "+str(x.get_global_rect()))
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
	for dim in [Vector2i(432,768),Vector2i(392,898),Vector2i(608,648),Vector2i(898,392)]:
		root.size=dim
		await settle()
		await tap(ui.nav.get_child(0))
		check(ui.page=="Меню" and ui.trail.is_empty(),"menu home")
		layout()
		await tap(ui.root_button)
		check(ui.page=="Как играть","help")
		await tap(ui.back_button)
		await go("Кампания")
		await tap(ui.back_button)
		check(ui.page=="Меню","back from goals")
		for pair in [["Ферма","Техника"],["Доставка","Моя тележка"],["Доставка","Люди и доставка"],["Награды","Достижения 🏆"],["Задания","Заказы 📜"],["Карта мира","Долина"]]:
			if link(ui.body,pair[0]):await go(pair[0])
			else:
				ui.show_page(pair[0])
				await settle()
			layout()
			await go(pair[1])
			layout()
			await tap(ui.back_button)
			check(ui.page==pair[0],"parent "+pair[0])
			await tap(ui.root_button)
			check(ui.page=="Меню" and ui.trail.is_empty(),"clear trail")
		for to in ["Настройки","Копии","Усадьба","Долина","Прилавки","Запасы","Управление","Первые шаги"]:
			await go(to)
			layout()
			ui.back()
			await settle()
			check(ui.page=="Меню","hardware back")
		await tap(ui.return_button)
		check(not ui.modal.visible and not g.controls.modal_open(),"return to game")
		if bad>0:break
	if bad==0:
		c.level=2
		c.sector=2
		m.shops[2].open=true
		m.goods[0]=6
		m.freight_goal[0]=6
		g.player.position=m.DOCK
		ui.show_page("Моя тележка")
		await settle()
		var d=m.daylife
		check(d.cart!=null and ui.body.get_child_count()>=6,"open cart")
		await tap(ui.body.get_child(3))
		check(d.state.cart.size()==4 and m.goods[0]==2,"load goods")
		await tap(ui.body.get_child(2))
		check(d.towing and not ui.modal.visible,"take cart")
		g.player.position=m.loading_point()
		ui.show_page("Моя тележка")
		await settle()
		await tap(ui.body.get_child(4))
		check(d.state.cart.is_empty() and m.loaded[0]==4,"unload")
		ui.close()
		ui.show_page("Меню")
		for group in ui.Guide.GROUPS:
			ui.show_page(group)
			for row in ui.Guide.GROUPS[group]:
				ui.show_page(row[0])
				await settle()
				check(ui.body.get_child_count()>0,"empty "+row[0])
				layout()
				ui.back()
			ui.home()
	g.free()
	print("Menu checks ",checks," taps ",taps," failures ",bad)
	print("PASS: farm menu, back stack, every category, goal and reward links, cart controls and four screen layouts" if not bad else "FAILED")
	quit(1 if bad else 0)
