extends "res://tests/chapter16.gd"
func run()->void:
	open()
	var a=g.edition.company
	for title in g.edition.BUSINESS:
		ui.show_page(title)
		check(ui.body.get_child_count()>0,"locked screen "+title)
	a.acquire(0)
	check(a.d.firms.is_empty(),"prerequisites")
	ui.close()
	c.sector=4
	c.level=6
	c.free=true
	c.guild.state.done=23
	c.guild.remember()
	m.change_money(1700000)
	for n in range(8,31):x.data.seen.append(n)
	x.economy.group.house=2
	x.economy.group.stores[0]=1
	x.economy.group.land[0]=1
	for title in g.edition.BUSINESS:
		ui.show_page(title)
		check(ui.page==title and ui.body.get_child_count()>2,"business page "+title)
		ui.refresh()
	ui.show_page("Мой бренд")
	a.draft.text="  Василёк  "
	a.found()
	a.cycle("logo")
	a.cycle("color")
	check(a.d.brand=="Василёк" and a.d.logo==1 and a.d.color==1,"logo and name")
	ui.close()
	x.visit(31)
	var site=x.world.tile.get_node("Site31")
	for i in 3:
		a.garden(i)
		var before:int=m.money
		a.garden(i)
		check(m.money==before and a.d.garden==i+1,"one garden step")
	check(site.get_node("Company").get_child_count()==9,"six beds, lamps and sign")
	x.visit(33)
	check(x.world.tile.get_node("Site33/Company").get_child_count()==1,"store sign")
	x.exit_world()
	for i in 3:
		a.branch(i)
		check(i not in a.d.cities,"must acquire first")
		var before:int=m.money
		a.acquire(i)
		a.acquire(i)
		a.branch(i)
		a.branch(i)
		check(m.money==before-a.PRICES[i]-a.ABROAD[i],"no double purchases")
	a.tick(59.)
	check(a.d.vault==0 and a.rate()==1.05,"benefit and clock")
	reopen()
	a=g.edition.company
	a.tick(1.05)
	check(a.d.vault==a.dividend() and a.d.vault>0,"accumulated profit")
	var cash:int=m.money
	a.withdraw()
	a.withdraw()
	check(m.money==cash+a.dividend() and a.d.vault==0,"single withdrawal")
	for num in 9:
		var old:int=a.price()
		for i in 3:
			var n:int=a.order()[i]
			var count:=0
			while count<6 and a.local.done==num and a.due(i)>0:
				if works.stock(n)==0:make_batch(n)
				var available:int=works.stock(n)
				var sent:=mini(available,a.due(i))
				var before:int=m.money
				a.ship(num,i)
				check(works.stock(n)==available-sent,"exact shipment")
				if a.local.done==num:check(m.money==before,"no early payment")
				else:check(m.money==before+old,"payout")
				count+=1
			if i==0 and num%3==0:
				reopen()
				a=g.edition.company
				check(a.due(0)==0 and a.local.done==num,"partial handoff reload")
		check(a.local.done==num+1 and a.d.rare.size()==mini(6,num+1),"contracts and collection")
		cash=m.money
		a.ship(num,2)
		check(m.money==cash,"stale button after payout")
		await process_frame
	reopen()
	a=g.edition.company
	check(a.d.brand=="Василёк" and a.d.rare.size()==6 and a.d.cities.size()==3 and a.d.garden==3,"shared collection")
	check(a.local.done==9 and a.amount(0)==5,"increasing requirements")
	x.visit(31)
	check(x.world.tile.get_node("Site31/Company").get_child_count()==21,"rare bulbs visible")
	discard()
	await process_frame
	DirAccess.remove_absolute(ProjectSettings.globalize_path(file))
	print("Business checks ",checks," failures ",bad)
	print("PASS: international network, garden, custom signs, payments and nine repeat contracts" if not bad else "FAILED")
	quit(1 if bad else 0)
