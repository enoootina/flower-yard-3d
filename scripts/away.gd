extends RefCounted
## Active play only. Time-limited quests and the visible queue stay frozen.
## Run existing worker jobs and recipes rather than awarding an income estimate.
const INPUTS:=[15,16,19,12] # first flower, second flower, jam and comb
const CAP:=[4,3,2,2]
const STEP:=.10
const INTERVAL:=6.
var v
var m
var c
var g
var r
var state:Dictionary
var elapsed:=0.
var save_clock:=0.

func setup(owner_valley)->void:
	v=owner_valley
	m=v.m
	c=v.c
	g=v.g
	r=v.ranch
	# Keep inventory and settings tied to the selected farm. Stock can neither
	# turn into a different crop nor move between farms by changing regions.
	state=m.daylife.state.get("shift",{})
	m.daylife.state.shift=state
	state.merge({"active":false,"route":false,"sales":0,"units":0,"coins":0,
		"bin":{},"clock":0.,"courier":0.,"next":0,"source":0,"last":""})

func event(id:String,n:=1)->void:
	if c.has_method("trail_event"):c.trail_event(id,n)

func title()->String:
	return "Смена на ферме   ·   "+("Вкл" if state.active else "Выкл")+"     •     Доставка   ·   "+("Вкл" if state.route else "Выкл")

func toggle(field:String)->void:
	if field not in ["active","route"]:return
	state[field]=not state[field]
	v.e.save()
	v.ui.rebuild()

func bin_count(id:int)->int:
	return int(state.bin.get(id,0))

func consume(id:int,qty:int)->int:
	var n:=mini(bin_count(id),qty)
	if n>0:state.bin[id]-=n
	return qty-n

func available(id:int)->int:
	# Leave two free units for local use, in addition to protected quantities.
	if id==12:return maxi(0,c.comb-2) if c.structures.has("hive") else 0
	return maxi(0,m.retail_stock(id-r.FARM)-2)

func return_stock()->void:
	if state.route:return
	for id in INPUTS:
		var n:=bin_count(id)
		if id==12:
			if not c.structures.has("hive"):continue
			n=mini(n,12-int(c.comb))
			if n>0:c.comb+=n
		else:
			var k:int=id-r.FARM
			n=mini(n,m.LIMIT[m.storage_tier]-m.goods[k])
			if n>0:m.goods[k]+=n
		if n>0:state.bin[id]-=n
	v.e.save()
	v.ui.rebuild()

func deliver()->void:
	# Farm to workshop. Take and credit atomically, on a round robin.
	for offset in INPUTS.size():
		var idx:=posmod(int(state.source)+offset,INPUTS.size())
		var id:int=INPUTS[idx]
		var n:=mini(2,mini(available(id),int(CAP[idx])-bin_count(id)))
		if n<=0:continue
		if id==12:c.comb-=n
		else:
			var k:int=id-r.FARM
			m.goods[k]-=n
			m.record_use(k,"доставка в долину")
		state.bin[id]=bin_count(id)+n
		state.source=(idx+1)%INPUTS.size()
		note(id,n)
		break
	# Collect a single completed batch on the return trip. A ready batch
	# can be claimed either here or at the workstation, never both.
	for offset in 11:
		var i:=posmod(int(state.next)+offset,11)
		if i==r.FODDER or r.data.timers[i]!=0.:continue
		var units:int=r.collect_batch(i)
		if units==0:continue
		state.next=(i+1)%11
		if r.sites.has(i):r.refresh()
		note(i,units)
		break

func note(id:int,n:int)->void:
	state.last="%s   × %d"%[r.item(id),n]
	state.units+=n
	m.dirty=true
	event("delivery",n)

func sales()->void:
	for k in m.shops.size():
		if not m.shops[k].open:continue
		var seller=m.available_seller(k)
		if not seller:continue
		# Protect all orders in the physical queue. In-transit goods and the
		# player's bag are never touched. Only excess display stock is sold.
		var held:=0
		for customer in m.visitors:
			if customer.shop_id==k and not customer.leaving:held+=customer.order
		var stock_first:bool=m.shops[k].stock>held
		if stock_first:
			m.shops[k].stock-=1
			m.update_stock(k)
		elif m.retail_stock(k)>0:
			m.goods[k]-=1
			m.record_use(k,"выездная торговля")
		else:continue
		var value:int=m.PRICES[k]+m.daylife.premium(k,1,"sell" if stock_first else "store")
		value=g.climate.retail(k,value)
		if c.free or c.prestige>0:value+=roundi(value*.03*c.guild.reputation())
		value=m.growth.receipt(k,g.expansion.retail(k,g.expansion.economy.price(k,value)))
		var receipt:int=c.sale(value)
		g.expansion.economy.sale(k,receipt)
		# Avoid retail() and on_revenue(), which also score timed challenges.
		c.sold[k]+=1
		m.earned+=receipt
		c.income+=receipt
		c.record_stat(1)
		m.treasury.set_amount(m.treasury.amount+receipt)
		m.crew.record(seller)
		m.dirty=true
		state.sales+=1
		state.coins+=receipt
		event("remote")
		event("earn",receipt)
		event("buyer")

func work(dt:float)->void:
	g.fair.pack()
	m.patrol(dt)
	# Never call market.tick() here. It repositions the player and advances
	# orders and customers. The same workers and inventories keep their jobs.
	for patch in g.bushes:
		if patch.visible and patch.age<patch.REGROW and not patch.infested:
			patch.advance(dt,g.player,false)
	for display in m.stocks:
		if display:display.restock_pause=maxf(0.,display.restock_pause-dt)
	m.routes.index_actors(m.workers,m.visitors)
	for w in m.workers:
		if not m.daylife.courier(w,dt):m.crew.tick(w,dt)
	m.process_late(dt,true)
	m.industry(dt,true)
	state.clock+=dt
	if state.clock>=INTERVAL-.00001:
		state.clock=maxf(0.,state.clock-INTERVAL)
		sales()
	m.dirty=true

func tick(dt:float)->void:
	if dt<=0 or (not state.route and not state.active):return
	if state.route:
		state.courier+=dt
		if state.courier>=INTERVAL-.00001:
			state.courier=fmod(maxf(float(state.courier),INTERVAL),INTERVAL)
			deliver()
	if not v.e.inside and not g.expansion.world.active:return
	if state.active:
		# Long OS suspensions have their own bounded offline payout.
		elapsed+=minf(dt,.50)
		while elapsed>=STEP-.00001:
			elapsed=maxf(0.,elapsed-STEP)
			work(STEP)
	save_clock+=dt
	if m.dirty and save_clock>=10.:
		save_clock=0.
		m.save_game()

func menu()->void:
	v.ui.info("Смена   ·   "+c.REGIONS[c.region],30)
	v.option("Работа в отъезде   ·   "+("Вкл" if state.active else "Выкл"),toggle.bind("active"))
	var workers:=[0,0,0]
	for w in m.workers:
		var role:int=["gatherer","porter","seller"].find(w.role)
		if role>=0:workers[role]+=1
	v.ui.info("Сборщики %d   ·   Грузчики %d   ·   Продавцы %d"%workers,24)
	v.ui.info("Пока вы в долине, усадьбе или путешествии, наёмные работники собирают урожай и развозят товары. Мастерские перерабатывают сырьё. Продавец раз в 6 с продаёт одну свободную единицу. Деньги идут в казну.",23)
	v.ui.info("Очередь и таймеры срочных заданий ждут вашего возвращения. Продажи в отъезде в марафон не входят. Сотрудники без кофейни могут уснуть.",23)
	v.ui.info("Продажи в отъезде   ·   %d шт. на %d монет"%[state.sales,state.coins],25)
	v.option("Доставка в долину   ·   "+("Вкл" if state.route else "Выкл"),toggle.bind("route"))
	v.ui.info("Каждые 6 с курьер доставляет до двух свободных ингредиентов в мастерские. На ферме остаются резервы и ещё две единицы. В обратный рейс курьер забирает готовую партию из загона или мастерской. За кормом и счётом ресторана приходите сами.",23)
	v.ui.info("Перевезено   ·   %d шт."%state.units+("     "+state.last if state.last!="" else ""),24)
	var pieces:=PackedStringArray()
	var total:=0
	for i in INPUTS.size():
		var n:=bin_count(INPUTS[i])
		total+=n
		pieces.append("%s   %d/%d"%[r.item(INPUTS[i]),n,CAP[i]])
	v.ui.info("Полка мастерских\n"+"\n".join(pieces),25)
	v.ui.info("Рецепты сначала расходуют товары с полки. Она сохраняется отдельно для каждой фермы. Для возврата отключите доставку и освободите место на складе.",23)
	v.option("Вернуть на склад",return_stock,total>0 and not state.route)
	v.option("Долина",v.ui.show_page.bind("Долина"))
