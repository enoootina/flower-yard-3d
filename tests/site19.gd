extends "res://tests/expansion15.gd"

func ribbon(prefix:String)->void:
	ui.refresh()
	var count:=0
	for b in ui.body.get_children():
		if not b is Button or not b.visible:continue
		if b.get_theme_stylebox("normal").bg_color.is_equal_approx(Color("#ffcf61")):
			check(not b.disabled and b.text.begins_with(prefix),"Unexpected primary "+b.text+" expected "+prefix)
			count+=1
	check(count==1,"One primary for "+prefix)

func run()->void:
	root.size=Vector2i(390,850)
	spawn()
	c.free=true
	c.level=6
	c.sector=4
	c.guild.state.done=1
	c.guild.remember()
	c.policies.clear()
	d.seen.assign([8,9])
	d.made[8]=1
	m.money=161300
	ui.show_page("Районы")
	x.open_site(9)
	ribbon("К поставщику")
	await touch("К поставщику")
	check(x.choice==8 and m.money==161300,"Follow supplier without paying")
	ribbon("Купить сырьё")
	m.goods[0]=2
	ribbon("Посеять цветы")
	await touch("Посеять цветы")
	check(m.money==161300 and m.goods[0]==0 and d.orders.has(8),"No purchase for available stock")
	w.tick(10.)
	ribbon("Забрать")
	await touch("Забрать")
	ribbon("К автополиву")
	await touch("К автополиву")
	check(x.choice==9 and w.stock(8)==4 and d.orders.is_empty(),"Return to irrigation without consuming stock")
	ribbon("Проложить полив")
	await touch("Проложить полив")
	check(w.stock(8)==3 and d.orders.has(9),"One seedling consumed")
	w.tick(12.)
	await touch("Забрать")
	ribbon("К цели уровня")
	check(w.stock(9)==3 and d.water and d.made.has(9) and m.money==161300,"Irrigation enabled")
	await touch("К цели уровня")
	check(ui.page=="Кампания","Back to remaining objectives")
	ui.close()
	root.size=Vector2i(608,648)
	var f=g.edition.cargo
	f.buy()
	f.hire(0)
	d.stock[8]=0
	f.edit(0,9)
	press("Открыть теплицу")
	check(x.choice==8,"Opened route supplier")
	var balance:int=m.money
	await touch("Купить сырьё")
	check(m.money==balance-w.input_cost(8),"Paid only the quoted amount")
	w.tick(10.)
	press("Забрать")
	ribbon("Вернуться к маршруту")
	await touch("Вернуться к маршруту")
	check(ui.page=="Автомаршруты" and f.destination==9 and not f.d.fleet[0].on and w.stock(8)==4,"Restored draft without dispatch")
	m.saving=false
	g.free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	await process_frame
	print("Site19 checks ",checks," touch taps ",touches," failures ",bad)
	if bad==0:print("PASS: stock changes, free and paid supplies, supplier return, level goal and route return")
	quit(1 if bad else 0)
