extends "res://tests/find24.gd"
## Marginal retail proceeds from one batch, compared with selling the same
## inputs directly. This is not a forecast of throughput or net profit.
## A one-unit ordinary customer really checks out via Market.clients(). Use
## equal initial rounding ledgers and include the fractional sale carry.
const Recipes=preload("res://scripts/chain25.gd")
const GOODS:=[3,4,5,6,7,7]
const CASES:=["day","upgraded evening","honey fair","dear crops","dear inputs"]
var receipts:=0
var losses:=0

func receipt(k:int,spiced:=false)->float:
	var buyer=m.Actor.new()
	m.add_child(buyer)
	buyer.setup("customer",m.ENTRY)
	buyer.shop_id=k
	buyer.order=1
	buyer.lane=0
	buyer.patience=30.
	buyer.vip=false
	buyer.entry_step=2
	buyer.position=m.queue_spot(buyer,0)
	m.visitors.append(buyer)
	m.shops[k].lanes[0].append(buyer)
	m.shops[k].stock=1
	m.update_stock(k)
	g.player.position=m.desk(k)
	m.spawn_clock=1000.
	m.daylife.state.jars={"sell":1} if spiced else {}
	m.daylife.state.special_jars=1 if spiced else 0
	m.daylife.state.growth_tips.clear()
	c.remainder=0.
	# Quote all options inside the same fair window, independently of
	# revenue from earlier samples that could end the festival.
	if c.free:
		c.fair_income=0
		c.fair_left=90.
		check(c.exhibition(0),"Same fair for both quotes")
	var old_tips:Dictionary=m.daylife.state.growth_tips.duplicate()
	var old_jars:Dictionary=m.daylife.state.jars.duplicate()
	var quote:int=m.checkout_price(k,1,1,m.daylife.SPICED_TIP if spiced else 0,true)
	check(m.daylife.state.growth_tips==old_tips and m.daylife.state.jars==old_jars and c.remainder==0.,"Preview preserves fractions and bottles")
	var before:int=m.treasury.amount
	for tick in 32:
		m.clients(.05)
		if buyer.purchased:break
	var cash:float=m.treasury.amount-before+c.remainder
	var factor:float=1.25*[1.,2.5,4.][c.region]*(1.25 if c.evening() else 1.)
	check(is_equal_approx(cash,quote*factor),"Match actual receipt "+str(k))
	check(buyer.purchased and m.shops[k].stock==0 and cash>0,"Checkout SKU %d"%k)
	if spiced:check(m.daylife.state.special_jars==0,"Spicy bottle sold")
	receipts+=1
	m.visitors.erase(buyer)
	m.shops[k].lanes[0].erase(buyer)
	buyer.queue_free()
	return cash

func margins()->Array:
	var coin:=[]
	for k in 8:coin.append(receipt(k))
	coin.append(receipt(7,true))
	var out:=[]
	for i in GOODS.size():
		var sku:int=GOODS[i]
		var station:String=Recipes.SOURCES[sku]
		m.daylife.state.spicy=i==5
		if sku in [5,6]:c.recipe=sku-5
		var used:=0.
		for index in (1 if station=="jam" else 2):
			var part:=Recipes.ingredient(m,station,index)
			if part!=Recipes.COMB:used+=coin[part]*Recipes.quantity(station)
		var gain:float=coin[8 if i==5 else sku]-used
		if gain<0:losses+=1
		out.append(gain)
	return out

func run()->void:
	await spawn(true)
	g.set_process(false)
	m.saving=false
	c.starting_difficulty=1
	c.prestige=0
	for v in m.visitors:v.queue_free()
	m.visitors.clear()
	for booth in m.shops:
		for lane in booth.lanes:lane.clear()
	var e=g.expansion.economy
	for region in 3:
		c.region=region
		m.TYPES=c.GOODS[region]
		for mode in CASES:
			c.free=mode=="honey fair"
			c.level=6 if c.free else 4
			c.fair_kind=0 if c.free else -1
			c.fair_left=90. if c.free else 0.
			c.day=160. if mode=="upgraded evening" else 20.
			g.expansion.data.branch=1 if mode=="upgraded evening" else -1
			for k in 8:
				m.daylife.state.buildings["open%d"%k]=5 if mode=="upgraded evening" else 1
				e.data.prices[k]=e.ACTIVE_PRICE
				if mode=="dear crops":e.data.prices[k]=3 if k<3 else 0
				if mode=="dear inputs":e.data.prices[k]=3 if k!=7 else 0
			var low:Array=[]
			var high:Array=[]
			for season in 4:
				m.daylife.state.days=season
				var batch:=margins()
				if c.free:check("Медовый фестиваль" in Recipes.sales_tip(m,"perfume"),"Honey event hint")
				if season==0:
					low=batch.duplicate()
					high=batch.duplicate()
				for i in batch.size():
					low[i]=minf(low[i],batch[i])
					high[i]=maxf(high[i],batch[i])
					if mode in ["day","upgraded evening"]:check(batch[i]>0,"Default margin %d / %s / %d / %d"%[region,mode,season,i])
				await process_frame
			print("Margin ",region," ",mode," min ",low," max ",high)
	await cleanup()
	print("Balance25 ",receipts," customer receipts, ",losses," negative SKU/season cases, ",checks," checks, ",bad," errors")
	if not bad:print("PASS: live checkout, five processed products plus spicy perfume in three regions")
	quit(1 if bad else 0)
