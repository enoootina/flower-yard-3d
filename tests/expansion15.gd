extends SceneTree
# Exercise the real world, production and shop controllers with an isolated save.
# Only chapter progression, cash and the raw flowers come from this fixture.
var path:="user://workshops-%d-%d.cfg"%[OS.get_process_id(),Time.get_ticks_usec()]
var bad:=0
var checks:=0
var actions:=0
var touches:=0
var g
var x
var w
var d
var m
var c
var ui

func _initialize()->void:
	call_deferred("run")

func check(ok:bool,what:String)->void:
	checks+=1
	if not ok:
		bad+=1
		if bad<20:push_error(what)

func spawn()->void:
	g=load("res://scenes/garden.tscn").instantiate()
	g.trade_save_path=path
	root.add_child(g)
	g.set_process(false)
	g.set_physics_process(false)
	g.player.set_physics_process(false)
	m=g.market
	m.audio.set_enabled(false)
	x=g.expansion
	w=x.works
	d=x.data
	c=m.campaign
	ui=m.region_menu
	ui.close()
	check(x.ready and m.saving,"isolated scene")

func reload_farm()->void:
	m.save_game()
	m.saving=false
	g.free()
	spawn()

func page(name:String)->void:
	ui.show_page(name)
	ui.refresh()
	check(ui.modal.visible and ui.page==name and ui.body.get_child_count()>0,"empty page "+name)

func button(prefix:String,index:=0)->Button:
	ui.refresh()
	for b in ui.body.get_children():
		if b is Button and b.text.begins_with(prefix):
			if index==0:return b
			index-=1
	return null

func press(prefix:String,index:=0)->void:
	var b:=button(prefix,index)
	check(b!=null and not b.disabled,"action "+prefix+" @ "+ui.page+" #"+str(x.choice))
	if b!=null and not b.disabled:
		actions+=1
		b.pressed.emit()

func touch(prefix:String)->void:
	for i in 4:await process_frame
	var b:=button(prefix)
	check(b!=null and not b.disabled,"touch target "+prefix)
	if b==null or b.disabled:return
	ui.scroll.ensure_control_visible(b)
	for i in 4:await process_frame
	var center:Vector2=b.get_global_rect().get_center()
	check(ui.scroll.get_global_rect().has_point(center),"visible touch target "+prefix)
	var screen:Vector2=root.get_final_transform()*center
	for down in [true,false]:
		var ev:=InputEventScreenTouch.new()
		ev.position=screen
		ev.pressed=down
		Input.parse_input_event(ev)
		Input.flush_buffered_events()
		await process_frame
	touches+=1

func enter(n:int)->void:
	x.visit(n)
	check(x.world.active and x.world.reached()==n and not ui.modal.visible,"arrived at "+str(n))
	x.world.use()
	check(n in d.seen and x.choice==n and ui.modal.visible and ui.page=="Предприятие" and ui.status.text==x.title(n),"used entrance "+str(n))

func production(n:int,buy:bool)->void:
	var row:Array=w.ROWS[n-8]
	var src:int=row[2]
	var raw:int=w.stock(src)
	var output:int=w.stock(n)
	var gems:int=c.profile.gems
	var money:int=m.money
	var made:int=d.made.get(n,0)
	var label:="level %d, purchased %s"%[n,str(buy)]
	var delta:int=w.input_cost(n) if buy else 0
	press("Купить сырьё" if buy else row[1])
	check(d.orders.has(n),"created job "+label)
	if not d.orders.has(n):return
	w.start(n,true)
	w.start(n,false)
	w.collect(n)
	check(m.money==money-delta and w.stock(src)==raw-(0 if buy else row[3]),"consumed once "+label)
	check(w.stock(n)==output and d.orders[n].left==float(row[5]),"no early product "+label)
	w.tick(2.)
	if n==14 and not buy:
		var job:Dictionary=d.orders[n].duplicate()
		reload_farm()
		check(not x.world.active and x.unlocked(n) and not x.unlocked(n+1),"farm spawn and gates on reload")
		check(d.orders.get(n,{})==job and w.stock(src)==raw-row[3] and n in d.seen,"saved running batch")
		x.open_site(n)
	w.tick(row[5]-2.)
	check(d.orders.has(n) and d.orders[n].left==0.,"finished "+label)
	press("Забрать")
	w.collect(n)
	check(w.stock(n)==output+row[4] and d.made.get(n,0)==made+1 and not d.orders.has(n),"one product batch "+label)
	var reward:int=(3 if n==22 else 1) if made==0 else 0
	check(c.profile.gems==gems+reward,"first batch reward "+label)

func workshops()->void:
	x.visit(8)
	w.start(8,true)
	w.branch(0)
	check(not x.world.active and d.seen.is_empty() and d.orders.is_empty() and d.branch==-1,"tutorial gates")
	c.level=6
	c.sector=4
	c.free=true
	c.profile.mastered[0]=true
	m.change_money(250000)
	c.policies.clear()
	for k in 3:m.goods[k]=12
	check(w.capacity()==3 and x.retail(1,100)==100,"initial capacity and price")
	for n in range(8,31):
		c.guild.state.done=n-8
		c.guild.remember()
		check(x.unlocked(n) and not x.unlocked(n+1),"chapter boundary "+str(n))
		x.open_site(n)
		w.start(n,true)
		check(n not in d.seen and not d.orders.has(n) and button("Купить сырьё")==null,"must visit first "+str(n))
		enter(n)
		if n==8:
			m.goods[0]=2
			c.policies[0]=1
			w.start(8,false)
			check(d.orders.is_empty() and m.goods[0]==2 and button(w.ROWS[0][1]).disabled,"protected supplies")
			c.policies.clear()
			m.goods[0]=12
		var feed:int=g.valley.ranch.data.stock[5]
		production(n,true)
		production(n,false)
		match n:
			9:
				ui.close()
				x.exit_world()
				var b=g.bushes[0]
				b.age=0.
				b.watered=false
				w.tick(4.)
				check(b.watered,"automatic watering")
				x.open_site(9)
				press("Полив двора")
				b.watered=false
				w.tick(4.)
				check(not b.watered and not d.water,"stop watering")
				press("Полив двора")
			15:check(g.valley.outlands.d.boat,"boat unlocked")
			16:check(g.valley.outlands.d.vehicle==0 and g.valley.outlands.d.tune[0]>=1,"car unlocked")
			17:check(g.valley.ranch.data.stock[5]==feed+8,"animal feed")
			18:check(x.retail(1,100)==104,"trading patent")
			22:check(w.capacity()==3 and d.breed==[0],"hybrid and crew before logistics")
			23:check(w.capacity()==5,"logistics crew")
			30:check(x.retail(1,100)==112,"collection price premium")
		ui.close()
		await process_frame
	check(d.seen.size()==23 and d.made.size()==23 and d.orders.is_empty(),"23 production sites")
	x.exit_world()

func events()->void:
	page("Праздник уровня")
	for i in 6:
		var step:=(i+1)*5
		var need:Dictionary=w.NEED[i]
		var money:int=m.money
		var gems:int=c.profile.gems
		for k in need:
			var before:int=w.stock(k)
			press(w.label(k)+"   ·")
			w.deliver(step,k)
			check(w.stock(k)==before-need[k],"cup delivery once %d / %d"%[step,k])
		check(step in d.cups and c.profile.gems==gems+5+i and m.money==money+step*100,"cup reward "+str(step))
	check(d.cups==[5,10,15,20,25,30],"all six cups")
	page("Заказы края")
	for i in 7:
		var need:Dictionary=w.DEALS[i]
		var before:Dictionary={}
		var money:int=m.money
		var gems:int=c.profile.gems
		var total:=0
		for k in need:
			before[k]=w.stock(k)
			total+=w.rate(k)*need[k]
		press("Сдать комплект",i)
		for k in need:check(w.stock(k)==before[k]-need[k],"regional shipment %d / %d"%[i,k])
		check(d.batch==i+1 and m.money==money+roundi(total*1.5) and c.profile.gems==gems+1,"shipment reward "+str(i))
	ui.close()

func specialities()->void:
	page("Специализация")
	var cash:int=m.money
	var original:int=w.rate(8)
	press("Садовод")
	check(d.branch==0 and m.money==cash and x.retail(0,100)==130 and x.retail(4,100)==112,"free gardener")
	press("Мастер")
	check(m.money==cash-500 and x.retail(0,100)==112 and x.retail(4,100)==126,"master price")
	for n in range(8,13):w.start(n,true)
	var before:int=m.money
	w.start(13,true)
	check(d.orders.size()==5 and not d.orders.has(13) and m.money==before,"five crews, full queue")
	check(is_equal_approx(d.orders[8].left,7.2),"master speed")
	w.tick(15.)
	for n in range(8,13):w.collect(n)
	check(d.orders.is_empty(),"crew turnover")
	cash=m.money
	press("Торговец")
	check(m.money==cash-500 and x.retail(0,100)==118 and x.retail(4,100)==118 and w.rate(8)==roundi(original*1.25),"trader price")
	x.open_site(8)
	before=m.money
	var stock:int=w.stock(8)
	press("Ещё")
	press("Продать 1")
	check(m.money==before+w.rate(8) and w.stock(8)==stock-1,"single sale")
	w.sell(8,stock)
	check(m.money==before+w.rate(8),"no oversell")
	x.open_site(22)
	for i in range(1,6):
		var gems:int=c.profile.gems
		press("Родители")
		press(w.PAIRS[i])
		check(d.variety==i and ui.page=="Предприятие" and x.choice==22,"parent pair "+str(i))
		press("Купить сырьё")
		if i==5:
			d.variety=0
			reload_farm()
			x.open_site(22)
		w.tick(21.)
		press("Забрать")
		check(i in d.breed and c.profile.gems==gems+2,"new hybrid "+str(i))
	check(d.breed.size()==6,"six distinct varieties")
	ui.close()

func final_chapter()->void:
	x.visit(31)
	check(not x.world.active and not x.unlocked(31),"empire requires completion")
	c.guild.state.done=23
	c.guild.remember()
	for n in range(31,35):
		enter(n)
		check(n in x.economy.group.visited and ui.body.get_child_count()>1,"postgame site "+str(n))
		match n:
			31:press("Построить")
			32:press("Купить участок")
			33:
				press("Открыть магазин")
				press("Нанять управляющего")
			34:
				press("Начать кубок")
				check(x.economy.running(),"competition starts")
				press("К лавкам на ферме")
				check(not x.world.active and not ui.modal.visible,"competition return to farm")
	var network:Dictionary=x.economy.group
	check(network.land[0]==1 and network.house==1 and network.stores[0]==1 and network.manager[0],"empire buttons")
	enter(31)
	for name in x.LOCAL+x.MONEY:page(name)
	root.size=Vector2i(390,850)
	page("Районы")
	await touch("Мои производства")
	check(ui.page=="Производства","directory linked to orders")
	await touch(x.title(8))
	check(x.choice==8 and ui.page=="Предприятие","remote workshop")
	var cost:int=w.input_cost(8)
	var before:int=m.money
	var initial:int=w.stock(8)
	await touch("Купить сырьё")
	check(d.orders.has(8) and m.money==before-cost,"single charge on touch")
	x.tick(10.)
	await touch("Забрать")
	check(w.stock(8)==initial+4 and not d.orders.has(8),"touch pickup")
	await touch("Ещё")
	await touch("Продать 1")
	check(w.stock(8)==initial+3 and m.money==before-cost+w.rate(8),"touch sale")
	ui.close()
	x.exit_world()
	var stock:Dictionary=d.stock.duplicate()
	var money:int=m.money
	var gems:int=c.profile.gems
	reload_farm()
	check(c.guild.finished() and x.unlocked(34) and d.seen.size()==27 and x.economy.group.visited.size()==4,"empire access restored")
	check(x.economy.running() and x.economy.group.manager[0] and x.economy.group.house==1,"estate and contest restored")
	check(d.breed.size()==6 and d.cups.size()==6 and d.batch==7 and d.branch==2 and d.made.size()==23,"collections restored")
	check(d.stock==stock and m.money==money and c.profile.gems==gems,"resources restored")

func run()->void:
	spawn()
	await workshops()
	events()
	specialities()
	await final_chapter()
	m.saving=false
	g.free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	await process_frame
	print("Expansion checks ",checks," button presses ",actions," touch taps ",touches," failures ",bad)
	if bad==0:print("PASS: 23 workshops, purchased and local inputs, production chains, save and reload, 6 cups, 7 shipments, 6 hybrids, 3 specialities, 4 postgame sites, menus")
	quit(1 if bad else 0)
