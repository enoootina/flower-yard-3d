extends RefCounted
## Local shop prices, account and ledger are per-farm. The business network
## belongs to the passport. No worker takes goods from a different save slot.
const Pages=preload("res://scripts/economy15_pages.gd")
const PRICES:=[80,100,120,140]
const RATE:=[132,100,79,56]
const ACTIVE_PRICE:=1
const SCALE:=[100,250,400]
const PRIZES:=[1800,1100,650,300]
const GEMS:=[8,5,3,1]
const MANAGERS:=["Арина","Тимур","Снежана"]
const TEAMS:=["Сад Виктора","Пасека Риты","Дом орхидей"]
const ESTATE:=["Свободная земля","Фундамент","Дом с верандой","Зимний сад","Бельведер","Усадьба с фонтаном"]
const ESTATE_COST:=[2500,5000,9000,14000,22000]
const OFFERS:=["Лавка у вокзала","Семейный отель","Сеть универмагов"]
const TERMS:=[1,3,5]
const INTERVAL:=45.
const MAX_BANK:=100000
const CHAIN_TIME:=60.
const FAIR_TIME:=120.
const MAX_LAND:=3
const SHIFTS:=[-14,4,22,10,-8,-18,6,16]
const BUSINESS:=[31,32,33,34]
var pages=Pages.new()
var ready:=false
var g
var m
var c
var data:Dictionary
var group:Dictionary
var bank:Dictionary
var sku:=0
var office_region:=0
var last_balance:=0
var moving:=false
var quarter:=-1
var flash:=""
var flash_left:=0.
var saved_at:=0.
var open_pages:=["Экономика","Цены и спрос","Оптовики","Банк","Отчёт","Империя"]

func fresh(day:int)->Dictionary:
	return {"day":day,"inflow":0,"expense":0,"salary":0,"aid":0,"interest":0,
		"orders":0,"till":0,"bulk":0,"dividend":0,"bills":0}

func setup(game)->void:
	ready=false
	g=game
	m=g.market
	c=m.campaign
	var ex=g.expansion
	if not ex.data.get("economy") is Dictionary:ex.data["economy"]={}
	data=ex.data.economy
	var day:=int(m.daylife.state.days)
	data.merge({"prices":[1,1,1,1,1,1,1,1],"votes":[0,0,0,0,0,0,0,0],
		"counts":[0,0,0,0,0,0,0,0],"payroll":true,"premiums":false,"contract":{},"cooldown":0.,
		"record":fresh(day),"reports":[],"deals":0})
	for key in ["prices","votes","counts"]:
		var initial:int=1 if key=="prices" else 0
		if not data[key] is Array:data[key]=[]
		data[key].resize(8)
		for j in 8:
			if not data[key][j] is int:data[key][j]=initial
			data[key][j]=clampi(data[key][j],-40 if key=="votes" else 0,3 if key=="prices" else (50 if key=="votes" else 99999999))
	if not data.record is Dictionary:data.record={}
	data.record.merge(fresh(day))
	if not data.reports is Array:data.reports=[]
	if not data.contract is Dictionary or not data.contract.get("sku",-1) in range(8) or not data.contract.get("type",-1) in [1,2]:data.contract={}
	if not data.get("buyer_wait") is Dictionary:data["buyer_wait"]={}
	for kind in [1,2]:data.buyer_wait[kind]=clampf(float(data.buyer_wait.get(kind,0.)),0.,INTERVAL)
	if not data.contract.is_empty():
		data.contract.merge({"done":0,"left":0.})
		if not data.contract.done is int or data.contract.done<0 or data.contract.done>=TERMS[data.contract.type]:data.contract={}
	if not ex.shared.get("network") is Dictionary:ex.shared["network"]={}
	group=ex.shared.network
	group.merge({"house":0,"land":[0,0,0],"stores":[0,0,0],"manager":[false,false,false],
		"cash":[0,0,0],"remit":[false,false,false],"time":[0.,0.,0.],"bank":{},"contest":{},"cup":0,
		"won":0,"best":0,"visited":[],"reward":0})
	for key in ["land","stores","manager","cash","time","remit"]:
		if not group[key] is Array:group[key]=[]
		group[key].resize(3)
	for j in 3:
		group.land[j]=clampi(group.land[j],0,MAX_LAND) if group.land[j] is int else 0
		group.stores[j]=clampi(group.stores[j],0,group.land[j]) if group.stores[j] is int else 0
		group.manager[j]=group.manager[j]==true and group.stores[j]>0
		group.cash[j]=clampi(group.cash[j],0,capacity(j)) if group.cash[j] is int else 0
		group.remit[j]=group.remit[j]==true and group.manager[j]
		group.time[j]=clampf(group.time[j],0.,CHAIN_TIME) if group.time[j] is float else 0.
	group.house=clampi(group.house,0,ESTATE.size()-1) if group.house is int else 0
	if not group.bank is Dictionary:group.bank={}
	# Deposits survive prestige. Each region keeps its own currency.
	if not group.bank.get(c.region) is Dictionary:group.bank[c.region]={}
	bank=group.bank[c.region]
	bank.merge({"fund":0,"accrued":0.,"earned":0})
	bank.fund=maxi(0,bank.fund) if bank.fund is int else 0
	bank.accrued=clampf(bank.accrued,0.,MAX_BANK*.02) if bank.accrued is float else 0.
	if not group.contest is Dictionary or not valid_contest():group.contest={}
	if not group.visited is Array:group.visited=[]
	office_region=c.region
	last_balance=m.money
	quarter=int(c.day/60.)
	ready=true

func valid_contest()->bool:
	var v:Dictionary=group.contest
	if v.is_empty():return true
	for key in ["clock","time","score","agents","paid","rank","tasks","target"]:
		if not v.has(key):return false
	if not v.agents is Array or v.agents.size()!=3 or not v.tasks is Array:return false
	for rival in v.agents:
		if not rival is Dictionary:return false
		for key in ["stock","focus","points","step"]:
			if not rival.get(key) is int:return false
	return true

func notice(msg:String)->void:
	flash=msg
	flash_left=4.
	c.announce(msg)
func commit(msg:="")->void:
	if msg!="":
		notice(msg)
		m.audio.cue("coin")
	m.dirty=true
	m.save_game()
	refresh()
func refresh()->void:
	if m.region_menu and m.region_menu.modal.visible:m.region_menu.rebuild()
func panel(ui,page:String)->void:
	if ready:pages.show_panel(g,ui,page)
func empire(ui,site:int)->void:
	if not ready or site not in BUSINESS:return
	if not unlocked():
		ui.info("Завершите 30 уровней хотя бы на одной ферме.")
		return
	if site not in group.visited:
		group.visited.append(site)
		m.dirty=true
	pages.site_page(g,ui,site)
func unlocked()->bool:
	return ready and g.expansion.unlocked(31)
func available()->bool:return ready and (c.level>=1 or c.free)
func rating(k:int)->int:return clampi(50+int(data.votes[k]),10,100)
func policy(k:int)->int:
	if not available() or k<0 or k>=8:return ACTIVE_PRICE
	return int(data.prices[k])
func price(k:int,base:int)->int:
	if not available() or k<0 or k>=8 or base<=0:return base
	return maxi(1,roundi(base*PRICES[policy(k)]*.01))
func demand(k:int)->int:
	if not available() or k<0 or k>=8:return 100
	var idx:=posmod(k*3+int(c.day/60.)+int(m.daylife.state.days)*4+int(c.region)*2,8)
	var mood:int=SHIFTS[idx]
	if k==m.daylife.state.feature:mood+=22
	if c.evening() and k>=3:mood+=6
	return clampi(roundi(RATE[policy(k)]*(100.+mood+(rating(k)-50)*.5)*.01),30,180)
func wait_scale(k:int)->float:
	if not available():return 1.
	return clampf(100./demand(k),.70,2.)*(.76 if salary_pct()>0 and data.premiums else 1.)
func choose(choices:Array,fallback:Vector2i)->Vector2i:
	if not available() or choices.size()<2:return fallback
	# Weight only tied, legal lanes. Never bypass a reserved or VIP queue.
	var sum:=0
	for v in choices:sum+=demand(v.x)
	var draw:=randi_range(0,maxi(0,sum-1))
	for v in choices:
		draw-=demand(v.x)
		if draw<0:return v
	return fallback
func change_policy(k:int,tier:int)->void:
	if not available() or k<0 or k>=8 or not m.shops[k].open or tier<0 or tier>=PRICES.size():return
	data.prices[k]=tier
	commit()
func select(k:int)->void:
	if k<0 or k>=8 or not m.shops[k].open:return
	sku=k
	refresh()
func miss(k:int)->void:
	if not available() or k<0 or k>=8:return
	data.votes[k]=maxi(-40,int(data.votes[k])-4)
	m.dirty=true
func salary_pct()->int:
	if not ready or not c.free or m.workers.is_empty():return 0
	var base:=mini(5,1+floori(m.workers.size()/3.)) if data.payroll else 0
	return base+(6 if data.premiums else 0)
func toggle_payroll()->void:
	if not ready or not c.free or m.workers.is_empty():return
	data.payroll=not data.payroll
	commit()
func toggle_bonus()->void:
	if not ready or not c.free or m.workers.is_empty():return
	data.premiums=not data.premiums
	commit()
func sale(k:int,paid:int)->void:
	if not ready or paid<=0 or k<0 or k>=8:return
	var row:Dictionary=data.record
	row.orders+=1
	row.till+=paid
	row.bills+=paid*salary_pct()
	data.counts[k]+=1
	if available():data.votes[k]=mini(50,int(data.votes[k])+(2 if policy(k)<=1 else 1))
	score_order(k,false)
	m.dirty=true
func change(n:int)->void:
	if not ready:return
	# Keep grant/level payouts that still write the wallet directly.
	var other:int=m.money-last_balance-n
	record_delta(other)
	if not moving:record_delta(n)
	last_balance=m.money
func record_delta(n:int)->void:
	if n>0:data.record.inflow+=n
	elif n<0:data.record.expense-=n
func move_bank(n:int)->void:
	if not available() or n==0:return
	if n>0 and (m.money<n or n+bank.fund>MAX_BANK):return
	if n<0 and bank.fund<(-n):return
	moving=true
	m.change_money(-n)
	moving=false
	bank.fund+=n
	commit(("На вклад  ·  +%d" if n>0 else "В кошелёк  ·  +%d")%absi(n))
func deposit_max()->int:
	return maxi(0,mini(m.money-30,MAX_BANK-int(bank.fund)))
func close_day(next:int)->void:
	var day:Dictionary=data.record
	if day.day>=next:return
	# Fund only a percentage of turnover; aid protects the next morning's cash.
	var pay:=floori(day.bills*.01)
	var actual:=mini(pay,maxi(0,m.money-500))
	if actual>0:m.change_money(-actual)
	day.salary=actual
	day.aid=pay-actual
	day.interest=floori(bank.accrued+.0000001)
	bank.accrued=maxf(0.,bank.accrued-day.interest)
	bank.fund+=day.interest
	bank.earned+=day.interest
	data.reports.push_front(day)
	while data.reports.size()>7:data.reports.pop_back()
	data.record=fresh(next)
	m.dirty=true
func tick(dt:float)->void:
	if not ready or dt<=0.:return
	if flash_left>0.:
		flash_left=maxf(0.,flash_left-dt)
		if flash_left==0.:flash=""
	if m.money!=last_balance:change(0)
	var today:=int(m.daylife.state.days)
	if data.record.day!=today:close_day(today)
	# Count farm time only. Waiting on the title screen or in town adds nothing.
	var phase:=int(c.day/60.)
	if phase!=quarter:
		quarter=phase
		m.dirty=true
	if bank.fund>0 and not g.estate.inside and g.estate.chosen<0 and not g.voyage.active and not g.expansion.world.active and g.valley.zone<0 and not g.valley.kit.photo:
		bank.accrued=minf(MAX_BANK*.02,bank.accrued+mini(bank.fund,MAX_BANK)*dt/12000.)
	if data.cooldown>0.:data.cooldown=maxf(0.,data.cooldown-dt)
	for kind in [1,2]:
		if data.buyer_wait[kind]>0.:
			data.buyer_wait[kind]=maxf(0.,data.buyer_wait[kind]-dt)
			m.dirty=true
	if not data.contract.is_empty() and data.contract.left>0.:
		data.contract.left=maxf(0.,data.contract.left-dt)
		if data.contract.left==0.:notice("Оптовик ждёт следующую партию")
	if group.stores.count(0)<3:chain_tick(dt)
	if running():play_round(dt)
	saved_at+=dt
	if saved_at>=5.:
		saved_at=0.
		if bank.fund>0 or not data.contract.is_empty() or running() or group.stores.count(0)<3:m.dirty=true

# Each delivery is a single stock transaction. No escrow or hidden stock.
func amount(k:int,kind:int)->int:
	return (6 if k<3 else 3)+kind
func quote(k:int,kind:int)->int:
	var unit:int=m.PRICES[k]
	return roundi(amount(k,kind)*unit*(1.60+kind*.30)*SCALE[c.region]*.01)
func start_contract(k:int,kind:int)->void:
	if not available() or k<0 or k>=8 or not m.shops[k].open:return
	if not data.contract.is_empty() or data.cooldown>0 or kind not in [1,2]:return
	data.contract={"sku":k,"type":kind,"left":data.buyer_wait[kind],"done":0}
	data.buyer_wait[kind]=0.
	commit("Договор подписан  ·  "+OFFERS[kind])
func cancel()->void:
	if data.contract.is_empty():return
	# Cancelling a shipment does not make the buyer ready any sooner.
	data.buyer_wait[data.contract.type]=data.contract.left
	data.contract={}
	commit("Будущие поставки отменены")
func send(k:int,kind:int)->void:
	if not available() or k<0 or k>=8 or kind not in [0,1,2] or not m.shops[k].open:return
	var deal:Dictionary=data.contract
	if data.cooldown>0.:return
	if kind==0:
		if not deal.is_empty():return
	elif deal.is_empty() or deal.type!=kind or deal.sku!=k or deal.left>0.:return
	var qty:=amount(k,kind)
	if m.retail_stock(k)<qty:return
	m.goods[k]-=qty
	m.record_use(k,"оптовая партия")
	var total:int=quote(k,kind)+m.daylife.premium(k,qty,"store")
	var complete:=false
	if kind==0:data.cooldown=25.
	else:
		deal.done+=1
		deal.left=INTERVAL
		if deal.done>=TERMS[kind]:
			complete=true
			total+=quote(k,kind)
			data.buyer_wait[kind]=INTERVAL
			data.contract={}
			c.change_gems(kind)
	data.deals+=1
	data.record.bulk+=total
	m.change_money(total)
	c.on_revenue(total)
	c.record_stat(6,total)
	score_order(k,true)
	commit(("Договор выполнен  ·  +" if complete else "Партия отправлена  ·  +")+str(total)+" ●")

# The separate sales network owns inventory contracts, not the physical
# shelves of a parked farm. Settlements use a single shared clock per region.
func target(id:int)->bool:
	return id>=0 and id<3 and c.profile.unlocked[id]
func set_office(id:int)->void:
	if not target(id):return
	office_region=id
	refresh()
func realty_cost(id:int,site:int)->int:
	if not target(id):return 0
	match site:
		31:return 0 if group.house>=5 else ESTATE_COST[group.house]
		32:return 0 if group.land[id]>=MAX_LAND else 1500+1100*int(group.land[id])
		33:
			if group.stores[id]<group.land[id]:return 2200+950*int(group.stores[id])
		35:
			if group.stores[id]>0 and not group.manager[id]:return 3750
	return 0
func buy(id:int,site:int)->void:
	if not unlocked() or not target(id):return
	var cost:=realty_cost(id,site)
	if cost<=0 or m.money<cost:return
	var name:=""
	match site:
		31:
			group.house+=1
			name=ESTATE[group.house]
		32:
			group.land[id]+=1
			name="Земля в собственности"
		33:
			group.stores[id]+=1
			name="Магазин открыт"
		35:
			group.manager[id]=true
			name="Управляющий  ·  "+MANAGERS[id]
		_:return
	m.change_money(-cost)
	commit(name)
func dividend(id:int)->int:
	if not target(id) or group.stores[id]==0:return 0
	if id!=c.region and not group.manager[id]:return 0
	var gross:=int(group.stores[id])*(260+id*40)
	return roundi(gross*(1.+.05*group.house+(.4 if group.manager[id] else 0.)))
func capacity(id:int)->int:return int(group.stores[id])*3600
func chain_tick(dt:float)->void:
	for id in 3:
		if group.stores[id]==0:continue
		if group.remit[id] and group.cash[id]>0:remit(id)
		if group.cash[id]>=capacity(id):continue
		var amount:=dividend(id)
		if amount<=0:continue
		group.time[id]+=dt
		while group.time[id]>=CHAIN_TIME:
			group.time[id]-=CHAIN_TIME
			group.cash[id]=mini(capacity(id),group.cash[id]+amount)
			if group.remit[id]:remit(id)
			m.dirty=true
func balance(id:int)->int:
	if not target(id):return -1
	if id==c.region:return m.money
	var slot=c.slots.get(id)
	if not slot is Dictionary or not slot.get("money") is int:return -1
	return slot.money
func automatic(id:int)->void:
	if not unlocked() or balance(id)<0 or not group.manager[id]:return
	group.remit[id]=not group.remit[id]
	if group.remit[id]:remit(id)
	commit("Доход идёт на местную ферму" if group.remit[id] else "Доход остаётся в кассе")
func remit(id:int)->void:
	if not target(id) or not group.manager[id] or not group.remit[id] or balance(id)<0:return
	var value:=mini(capacity(id),group.cash[id])
	if value<=0:return
	if id==c.region:
		data.record.dividend+=value
		m.change_money(value)
	else:
		# Commit both sides in the same profile. No edits to paused markets,
		# jobs, goods, quest timers, cultivation or customer queues.
		var slot:Dictionary=c.slots[id]
		slot.money+=value
		var ledger=slot.get("expansion15",{})
		if ledger is Dictionary and ledger.get("economy") is Dictionary:
			var record=ledger.economy.get("record")
			if record is Dictionary and record.get("inflow") is int and record.get("dividend") is int:
				record.inflow+=value
				record.dividend+=value
	group.cash[id]=0
	m.dirty=true
func collect(id:int)->void:
	if not unlocked() or not target(id):return
	var total:=mini(capacity(id),group.cash[id])
	if total<=0:return
	group.cash[id]=0
	data.record.dividend+=total
	m.change_money(total)
	commit("Прибыль сети  ·  +%d ●"%total)

# The three rival shops choose a product using current demand. They deplete
# and replenish stock; more specialised rivals take longer between batches.
func running()->bool:
	return ready and not group.contest.is_empty() and group.contest.time>0.
func start_contest()->void:
	if not unlocked() or running() or (not group.contest.is_empty() and not group.contest.paid):return
	var target_kind:int=2 if m.shops[2].open else 0
	var teams:=[]
	for i in 3:teams.append({"focus":i,"stock":3+i,"points":0,"step":0})
	group.cup+=1
	group.contest={"clock":0.,"time":FAIR_TIME,"score":0,"agents":teams,"paid":false,"rank":0,
		"tasks":[],"target":target_kind}
	commit("Кубок начался  ·  120 с")
func score_order(k:int,bulk:bool)->void:
	if not running():return
	var round_data:Dictionary=group.contest
	var points:=4 if bulk else 1
	if k not in round_data.tasks:
		round_data.tasks.append(k)
		points+=4
	if k==round_data.target:points+=1
	round_data.score+=points
func play_round(dt:float)->void:
	var cup:Dictionary=group.contest
	var actual:=minf(dt,cup.time)
	cup.clock+=actual
	cup.time=maxf(0.,cup.time-dt)
	while cup.clock>=2.:
		cup.clock-=2.
		for id in 3:
			var team:Dictionary=cup.agents[id]
			team.step+=1
			if team.stock<=0:
				team.stock=4+id
				var best:=-1
				var pick:=0
				for k in range(id*2,mini(8,id*2+4)):
					var appeal:=demand(k)+(24 if k==cup.target else 0)
					if appeal>best:
						best=appeal
						pick=k
				team.focus=pick
				continue
			team.stock-=1
			var boost:int=int(group.cup)+team.step*7
			var margin:=clampi(demand(team.focus)-65+id*4,5,80)
			team.points+=1+int(posmod(boost*11,100)<margin)+int(team.focus==cup.target)
	if cup.time==0.:
		cup.rank=1
		for team in cup.agents:
			if team.points>cup.score:cup.rank+=1
		if cup.rank==1:group.won+=1
		group.best=maxi(group.best,cup.score)
		if cup.score==0:cup.paid=true
		m.dirty=true
		notice("Кубок  ·  место %d из 4"%cup.rank)
func claim_contest()->void:
	var cup:Dictionary=group.contest
	if cup.is_empty() or cup.time>0. or cup.paid or cup.score<=0 or cup.rank not in [1,2,3,4]:return
	var i:int=cup.rank-1
	cup.paid=true
	m.change_money(PRIZES[i])
	c.change_gems(GEMS[i])
	commit("Приз кубка  ·  +%d ●  ·  +%d 💎"%[PRIZES[i],GEMS[i]])
