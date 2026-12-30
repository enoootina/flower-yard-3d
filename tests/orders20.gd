extends "res://tests/guided19.gd"
## Keep each order open through an actual driver's delivery, then tap to ship.
## Later chapters start with earlier items credited and objectives fulfilled.
var story
var works

func advance_route(seconds:int)->void:
	for tick in seconds*10:
		works.tick(.1)
		f.tick(.1)
	ui.refresh()
	await settle()

func live_orders()->void:
	x.data.stock[8]=4
	f.assign(2,9,false,2,false)
	await advance_route(1)
	check(f.d.fleet[2].load==2 and works.stock(8)==2,"Two seedlings riding, two reserved")
	story.open(1)
	await settle()
	var send:=named("Сдать   ·   Капельные")
	check(send and send.disabled and "На складе 0" in send.text,"Empty chapter order")
	check(named("Доставка сырья")!=null,"No manual start prompt during a delivery")
	ui.scroll.ensure_control_visible(send)
	await settle()
	var position:int=ui.scroll.scroll_vertical
	await advance_route(8)
	check(named("Первая партия в работе")!=null,"Driver started production")
	await advance_route(11)
	check(works.stock(9)==3 and x.data.water and not story.needs_run(9),"Driver collected first batch")
	check(is_instance_valid(send) and not send.disabled and "На складе 3" in send.text,"Chapter delivery enabled in place")
	check(named("Первая партия засчитана")!=null and position==ui.scroll.scroll_vertical,"Keep order scroll and retire first-batch hint")
	check("На складе 2" in named("Сдать   ·   Саженцы").text,"Independent count per item")
	if bad:return
	await visible_tap(send)
	check(story.sent(1,9)==2 and works.stock(9)==1,"Send exactly two tapes")
	works.sell(9,1)
	ui.show_page("Заказы края")
	await settle()
	var submit:=named("Сдать комплект")
	check(submit and submit.disabled and "0/1" in named("Капельные").text,"Empty regional order")
	await advance_route(13)
	check(is_instance_valid(submit) and not submit.disabled,"Regional delivery enabled in place")
	check("3/1" in named("Капельные").text and "2/2" in named("Саженцы").text,"Regional stock updated")
	if bad:return
	var value:int=works.offer(works.DEALS[0])
	var wallet:int=m.money
	var gems:int=c.profile.gems
	await visible_tap(submit)
	check(works.stock(8)==0 and works.stock(9)==2 and m.money-wallet==value and c.profile.gems==gems+1,"Regional payment and stock")
	check(named("Сдать комплект").disabled,"Incomplete set disabled again")
	ui.close()

func chapter_ranges()->void:
	var h=c.guild
	for n in range(1,31):
		c.free=n>=8
		c.level=mini(n-1,6)
		h.state.done=maxi(0,n-8)
		var ch:=int((n-1)/5)
		check(h.number()==n and story.chapter()==ch and h.Book.chapter(n)==ch,"Same chapter for level "+str(n))
		if n not in [1,6,9,11,16,21,26]:continue
		var title:String=story.TITLES[ch]
		var span:="%d–%d"%[ch*5+1,ch*5+5]
		ui.show_page("Путь фермы")
		await settle()
		var route:=named("Глава %d "%[ch+1])
		check(route and title in route.text and span in route.text and "→ "+str(n)+" " in words(ui.body),"Farm path "+str(n))
		ui.show_page("История")
		await settle()
		var history:=named(span)
		check(history and title in history.text,"Chapter overview "+str(n))
		ui.close()

func highlighted(b:Button)->bool:
	return b and b.is_visible_in_tree() and not b.disabled and b.get_theme_stylebox("normal").bg_color.is_equal_approx(Color("#ffcf61"))

func finale(n:int)->void:
	var h=c.guild
	h.state.done=n-8
	h.state.progress={}
	h.remember()
	var ch:int=story.chapter()
	var row:Array=works.ROWS[n-8]
	var amount:int=story.NEED[ch][n]
	var count:=ceili(float(amount)/row[4])
	for k in story.NEED[ch]:
		if k<n:
			story.d.loads[k]=story.NEED[ch][k]
			if k not in x.data.seen:x.data.seen.append(k)
			x.data.made[k]=1
	for slot in [0,2]:c.trail_event(h.entry(slot),h.required(slot))
	c.on_revenue(h.income())
	x.data.stock[row[2]]=count*row[3]
	x.visit(n)
	x.world.use()
	await settle()
	var wallet:int=m.money
	for cycle in count:
		var action:=named(row[1])
		var done:int=cycle*row[4]
		var note:=words(ui.body)
		check(highlighted(action) and named("К цели уровня")==null,"Start next batch instead of an empty trip at "+str(n))
		check("Передано %d из %d"%[done,amount] in note and "Осталось изготовить %d шт."%(amount-done) in note,"Quantity remaining "+str(n))
		if n==30 and cycle==1:check("2 партии" in note,"Two batches left after 3/9")
		if bad:return
		await visible_tap(action)
		check(x.data.orders.has(n) and m.money==wallet,"Free batch "+str(n))
		works.tick(35.)
		await settle()
		await visible_tap(named("Забрать"))
		var ship:=named("Передать в заказ главы")
		check(highlighted(ship) and named("К цели уровня")==null,"Deliver collected batch "+str(n))
		if bad:return
		await visible_tap(ship)
		check(story.sent(ch,n)==mini(amount,done+row[4]),"Correct partial credit "+str(n))
		if cycle<count-1:
			check(works.stock(n)==0 and not c.ready_to_advance() and m.money==wallet,"No early payment "+str(n))
			if cycle==0:
				# Lose the supplier stock while this order is partially filled.
				var raw:int=works.stock(row[2])
				x.data.stock[row[2]]=0
				ui.refresh()
				await settle()
				check(highlighted(named("К поставщику")) and named("К цели уровня")==null,"Get missing raw materials "+str(n))
				x.data.stock[row[2]]=raw
				ui.refresh()
				await settle()
	story.deliver(ch,n)
	check(c.ready_to_advance() and m.money==wallet+story.payout(ch),"Single chapter reward "+str(n))
	check(highlighted(named("К цели уровня")) and works.stock(n)==count*row[4]-amount,"Return after last delivery "+str(n))
	ui.close()

func prices()->void:
	var region:int=c.region
	var branch:int=x.data.branch
	for zone in 3:
		c.region=zone
		for n in range(8,31):
			x.data.branch=-1
			var cost:int=works.input_cost(n)
			var sale:int=works.rate(n)
			x.data.branch=2
			var expected:=roundi(works.ROWS[n-8][6]*1.25*[1.,2.5,4.][zone])
			check(works.input_cost(n)==cost and works.rate(n)>sale and works.base_rate(n)==expected,"Merchant price "+str([zone,n]))
	c.region=region
	check(works.input_cost(8)==101 and works.input_cost(9)==129 and works.input_cost(30)==2614,"Merchant quote in first farm")
	x.data.branch=branch

func run()->void:
	root.size=Vector2i(658,1536)
	await prepare()
	g.set_process(false)
	story=g.edition.story
	works=x.works
	await live_orders()
	x.exit_world()
	if not bad:await chapter_ranges()
	for n in [10,15,20,25,30]:
		if bad:break
		await finale(n)
	prices()
	ui.close()
	spot.free()
	g.free()
	print("Orders20 checks ",checks," taps ",taps," failures ",bad)
	if not bad:print("PASS: live orders, matching chapters, partial deliveries and merchant prices")
	quit(1 if bad else 0)
