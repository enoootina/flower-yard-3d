extends "res://tests/guided19.gd"
## Follow the single highlighted action from an empty supplier to irrigation.
func finish_batch(n:int,seconds:int)->void:
	if film:
		g.set_physics_process(true)
		for tick in (seconds+1)*24:
			if x.data.orders[n].left<=0:break
			await process_frame
		g.set_physics_process(false)
	else:x.works.tick(float(seconds)+1.)
	check(x.data.orders[n].left<=0,"A batch is ready at "+str(n))

func tour()->void:
	prefix+="Manual"
	ui.show_page("Районы")
	await frame("district")
	await press(ui.body.get_node_or_null("DistrictNext"))
	check(ui.page=="Предприятие" and x.choice==8,"The district opens the missing supplier")
	await frame("greenhouse")
	await press(named("Посеять цветы"))
	check(x.data.orders.has(8) and m.goods[0]==0 and m.money==161300,"Two peonies, no purchase")
	await frame("sowing")
	await finish_batch(8,9)
	await frame("seedlings")
	await press(named("Забрать"))
	check(x.works.stock(8)==4,"4 seedlings ready")
	await frame("next")
	await press(named("К автополиву"))
	check(ui.page=="Предприятие" and x.choice==9,"Shortcut to irrigation")
	await frame("irrigation")
	await press(named("Проложить полив"))
	check(x.data.orders.has(9) and x.works.stock(8)==3,"Only one seedling used")
	await frame("install")
	await finish_batch(9,11)
	await frame("tapes")
	await press(named("Забрать"))
	check(x.works.stock(9)==3 and x.data.water and x.data.made.has(9),"Manual irrigation enabled")
	for t in f.d.fleet:check(not t.on and t.phase==f.DEPOT,"No driver required")
	check(m.money==161300,"No coins charged")
	await frame("done")
	if bad==0:print("PASS: manual watering, 3 tapes, no shipment or fee")
