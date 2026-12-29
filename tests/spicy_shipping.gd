extends SceneTree
var failed:=false

func check(ok:bool,msg:String)->void:
	if not ok:
		failed=true
		push_error(msg)

func _initialize()->void:call_deferred("run")

func run()->void:
	var g=load("res://scenes/garden.tscn").instantiate()
	g.persist_trade=false
	root.add_child(g)
	g.set_physics_process(false)
	var m=g.market
	var c=m.campaign
	c.sector=4
	c.level=6
	c.shipments=1
	c.structures={"perfume":true}
	m.jam=true
	m.shops[2].open=true
	m.shops[6].open=true
	m.open_booth(6)
	m.daylife.state.spicy=true
	c.royal_priority=false
	m.mode=2
	var w=m.hire("porter")
	w.bag.append(6)
	check(m.crew.porter(w).verb=="store","Spicy recipe should store its honey before retail")
	var ui=m.region_menu
	ui.show_page("Поставки")
	ui.refresh()
	var premium=ui.body.get_children().filter(func(b):return b is Button and "Смешанная" in b.text)
	check(premium.size()==1,"Chooser label")
	if premium.size()==1:
		var text_before:String=premium.front().text
		premium.front().pressed.emit()
		print(text_before," | ",m.manifest())
		check(m.freight_goal[7]==3 and m.TYPES[7] in text_before,"Spicy manifest not jam")
	m.loaded[7]=1
	ui.refresh()

	check(ui.body.get_children().all(func(b):return not (b is Button and ("Быстрая" in b.text or "Смешанная" in b.text)) or b.disabled),"Manifest locked once cargo loaded")
	m.freight_clock=.01
	var before:int=m.earned
	m.industry(.05)
	ui.refresh()
	check("без оплаты" in c.freight_receipt and "1/5" in c.freight_receipt and m.earned==before,"Partial load receipt and no payment")
	check(ui.body.get_children().any(func(b):return b is Label and c.freight_receipt in b.text),"Receipt visible after departure")
	print("FAILED" if failed else "PASS: spicy shipping, partial load and porter")
	quit(1 if failed else 0)
