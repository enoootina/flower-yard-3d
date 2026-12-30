extends "res://scripts/campaign.gd"
## Regional seasonal objectives and supply policy. The campaign snapshot owns
## these counters so changing regions never transfers a pending order.
var guild:=preload("res://scripts/guild.gd").new()
var guild_save:Dictionary:
	get:return guild.state
	set(value):guild.state.merge(value,true)
func trail_event(key:String,units:=1)->void:
	guild.observe(key,units)
func ready_to_advance()->bool:
	return not guild.finished() and percent()==100
func percent()->int:
	return guild.percent() if free else super.percent()
var refunds:={}
var expired_slot:=-1
var fair_report:=""
var fair_goods:={}
var level_seconds:=0.
var revenue_wait:=0.
var stage_history:={}
var lots:={}
var family_clock:=50.
var family_need:={}
var family_total:={}
var shortage:={}
var idle:={}
var missed:=0
var yesterday:=""
var sold:=[0,0,0,0,0,0,0,0]
var shipments:=0
var meadow:=false
var reserve:=false
var reserve_order:=false
var alternate:=false
var shelves:={}
var policies:={}
var rush_left:=0.
var rush_sales:=0
var rush_shops:={}
var rush_won:=false
var rush_bonus:=0
var rush_time:=0
var visitor_clock:=110.
var visitor_count:=0
var visitor_sales:=0
var event_note:=""
var event_left:=0.
var fair_number:=0
var rush_attempts:=0
var royal:=[3,3,2]
var royal_priority:=true
var festival_orders:=0
var festival_priority:=false
var last_use:Dictionary={}
var freight_receipt:=""
const ROYAL_SKUS:=[3,5,7]
const FESTIVAL_BATCHES:=[[5,3,2],[4,2,3],[3,4,3]]
var legacy_choice:=0
var fair_clock:=240.
var fair_left:=0.
var fair_kind:=-1
var fair_income:=0
var fair_wins:=0
var heat:=0.
var focus:=Vector3.INF
var celebration:=0.
const FAIRS:=["Медовый фестиваль","Цветочный бум","Скоростной экспресс"]

func snapshot()->Dictionary:
	var d:=super.snapshot()
	for key in ["guild_save","rush_time","rush_bonus","visitor_clock","visitor_count","visitor_sales","fair_number","refunds","expired_slot","fair_report","fair_goods","level_seconds","revenue_wait","stage_history","lots","family_clock","family_need","family_total","shortage","idle","missed","yesterday","sold","shipments","meadow","reserve","reserve_order","alternate","shelves","policies","rush_left","rush_sales","rush_shops","rush_won","rush_attempts","royal_priority","festival_priority","festival_orders","last_use","freight_receipt","royal","legacy_choice","fair_clock","fair_left","fair_kind","fair_income","fair_wins","heat"]:d[key]=get(key)
	return d

func goal(rows:Array,label:String,ok:bool,at:Vector3)->void:
	rows.append({"label":label,"ok":ok,"at":at})

# Raw flowers, bouquet, jam, both honeys, perfume and honeycomb.
const COLLECTION_TARGETS:=[
	[12,8,0,0,0,0,0,0,0],
	[20,16,8,4,0,0,0,0,0],
	[24,20,18,6,5,0,0,0,0],
	[30,22,24,8,7,5,0,0,6],
	[36,30,30,12,8,8,4,5,12],
	[45,36,36,14,10,10,6,7,16],
	[60,48,48,20,15,14,10,10,24],
]

func record_collection(k:int,units:=1)->void:
	var limit:int=COLLECTION_TARGETS[level][k]
	if not free and collected[k]<limit:
		collected[k]=mini(limit,int(collected[k])+units)
		m.dirty=true

func collection_site(k:int)->Vector3:
	if k<3:
		for bush in m.game.bushes:
			if bush.kind==k and bush.visible and not m.protected_patch(bush):return bush.position
		return m.DOCK
	return m.workshop_location(["mill","jam","kettle","kettle","perfume","hive"][k-3])

func collection_label(k:int)->String:
	return "%s · %s %d/%d"%["Получить" if k==8 else ("Собрать" if k<3 else "Изготовить"),"Соты" if k==8 else m.TYPES[k],collected[k],COLLECTION_TARGETS[level][k]]

func district_name(tier:int=-1)->String:
	if tier<0:tier=level
	if region==0:return NAMES[tier]
	var names:Array=[["Фруктовый сад","Островная лавка","Морской причал","Ванильная роща","Остров эликсиров","Рыночный марафон","Праздник лагуны"],["Зимний сад","Мастерская венков","Снежная доставка","Хвойная пасека","Дом бальзамов","Зимний марафон","Праздник огней"]]
	return names[region-1][tier]

func goals()->Array:
	var rows:Array=[]
	for i in [2,4,5,6,8,8,8][level]:
		goal(rows,"Открыть лавку · "+str(m.TYPES[i]),m.shops[i].open,m.stall(i))
		rows.back()["pad"]="open%d"%i
	if level>=1:goal(rows,"Мастерская · "+str(m.TYPES[3]),m.florist,m.MILL)
	if level>=2:goal(rows,"Мастерская · "+str(m.TYPES[4]),m.jam,m.KITCHEN)
	if level>=3:
		for id in ["hive","kettle"]:
			var title:String=("пасеку" if id=="hive" else "медоварню")
			if region==1:title="ванильную пасеку" if id=="hive" else "мастерскую нектара"
			goal(rows,"Открыть "+title,structures.has(id),m.facility_at(id))
			rows.back()["pad"]=id
	if level>=4:goal(rows,"Фабрика · "+str(m.TYPES[7]),structures.has("perfume"),m.facility_at("perfume"))
	if level==1 or level>=4:goal(rows,"Нанять сборщика · Бригада",m.workers.any(func(w):return w.role=="gatherer"),m.DOCK)
	if level>=4:goal(rows,"Нанять грузчика · Бригада",m.workers.any(func(w):return w.role=="porter"),m.DOCK)
	match level:
		1:goal(rows,("Продать · "+str(m.TYPES[3])+" · %d/3")%mini(sold[3],3),sold[3]>=3,m.desk(3))
		2:goal(rows,"Отправить полную поставку",shipments>0,m.loading_point())
		3:goal(rows,("Продать · "+str(m.TYPES[5])+" / "+str(m.TYPES[6])+" · %d/3")%mini(sold[5]+sold[6],3),sold[5]+sold[6]>=3,m.desk(5))
		4:goal(rows,("Продать · "+str(m.TYPES[7])+" · %d/5")%mini(sold[7],5),sold[7]>=5,m.desk(7))
		5:goal(rows,"Рыночный марафон · 12 клиентов в 3 лавках",rush_won,m.desk(3))
		6:
			goal(rows,"Построить фонтан · %d/3"%fountain,fountain==3,m.facility_at("fountain"))
			goal(rows,"Доставить королевский заказ",royal==[0,0,0],m.facility_at("fountain"))
	if level<4:
		goal(rows,"Расширить территорию",sector>level,Vector3(EAST[sector]-.88,0,12.77))
		rows.back()["pad"]="gate"
	for k in collected.size():
		var target:int=COLLECTION_TARGETS[level][k]
		if target>0:
			goal(rows,collection_label(k),collected[k]>=target,collection_site(k))
			rows.back().resource=k
	return rows

func requirements()->Array:return goals().map(func(row):return row.ok)

func gate_ready()->bool:
	if sector>=4 or sector>level:return false
	return [m.shops[0].open and m.shops[1].open,m.florist and m.shops[3].open and sold[3]>=3,m.jam and m.shops[4].open and shipments>0,structures.has("hive") and structures.has("kettle") and m.shops[5].open and sold[5]+sold[6]>=3][sector]

func begin_rush()->void:
	if level!=5 or rush_won or rush_left>0:return
	rush_attempts+=1
	rush_left=90.
	rush_sales=0
	rush_shops.clear()
	m.save_game()

func fair_scoring()->bool:
	if fair_left<=0. or not free:return false
	# Destination earnings still count towards the farm, but the
	# exhibition is suspended whenever the farm clock is suspended.
	var g=m.game
	return not g.estate.inside and g.estate.chosen<0 and not g.expansion.world.active and not g.voyage.active and g.valley.zone<0 and not g.valley.kit.photo

func retail(k:int,n:int)->void:
	if fair_scoring():fair_goods[k]=int(fair_goods.get(k,0))+n
	sold[k]+=n
	trail_event("buyer")
	if rush_left>0:
		rush_sales+=1
		rush_shops[k]=true
		if rush_sales>=12 and rush_shops.size()>=3:
			rush_won=true
			rush_time=ceili(90.-rush_left)
			rush_bonus=3 if rush_time<=45 else (2 if rush_time<=60 else 1)
			change_gems(rush_bonus)
			announce("Марафон за %d с · +%d 💎"%[rush_time,rush_bonus])
			rush_left=0.
			m.dirty=true

func on_revenue(n:int)->void:
	trail_event("earn",n)
	m.earned+=n
	income+=n
	if fair_scoring():
		fair_income+=n
		if fair_income>=challenge(550):
			fair_left=0.
			fair_wins+=1
			fair_report=exhibition_report(true)
			change_gems(fair_prize())
			announce(fair_report)
			m.dirty=true

func tick(dt:float)->void:
	event_left=maxf(0.,event_left-dt)
	if level>=2:visitor_clock=maxf(0.,visitor_clock-dt)
	var prev:=day
	var prior_fair:=fair_left
	if not free:level_seconds+=dt
	super.tick(dt)
	if day<prev:
		yesterday=day_report()
		shortage.clear()
		idle.clear()
		missed=0
	rush_left=maxf(0.,rush_left-dt)
	celebration=maxf(0.,celebration-dt)
	heat=maxf(0.,heat-dt)
	if free:
		fair_clock-=dt
		fair_left=maxf(0.,fair_left-dt)
		if prior_fair>0 and fair_left<=0:
			fair_report=exhibition_report(false)
			announce(fair_report)
		if fair_clock<=0:
			fair_goods.clear()
			fair_clock=240.
			fair_left=90.
			fair_number+=1
			# Each cycle features all three events. Shift the order so that
			# the double-prize celebration rotates through the three themes.
			var jump:=2 if fair_number>1 and fair_number%3==1 else 1
			fair_kind=(fair_kind+jump)%FAIRS.size()
			fair_income=0
			announce(fair_name()+" · "+fair_effect()+" · +%d 💎"%fair_prize())
			m.dirty=true

func announce(message:String)->void:
	event_note=message
	event_left=7.

func fair_prize()->int:return 6 if fair_number>0 and fair_number%3==0 else 3
func fair_name()->String:
	if fair_kind<0:return "Ярмарка"
	if fair_prize()==6:return "Праздник двора · "+str(FAIRS[fair_kind])
	return FAIRS[fair_kind]
func fair_effect()->String:
	if fair_kind==0:return "%s и %s ×3"%[m.TYPES[5],m.TYPES[6]]
	if fair_kind==1:return "Рост и заказы ×2"
	return "Команда на 50% быстрее"

const GUESTS:=["Ботаник","Кондитер","Парфюмер"]
func guest_name()->String:return GUESTS[visitor_count%GUESTS.size()]
func guest_kind()->int:
	if level<2 or visitor_clock>0:return -1
	var priorities:Array=[[3,1,0],[4,2,1],[7,5,3]][visitor_count%GUESTS.size()]
	for k in priorities:
		if not m.shops[k].open:continue
		for i in m.shops[k].width:
			if m.shops[k].lanes[i].size()<m.LANE_CAPACITY:return k
	return -1

func event_line()->String:
	if event_left>0:return event_note
	for v in m.visitors:
		if not v.leaving and v.has_meta("special_guest"):
			return "%s · %s × %d · %d с · +2 💎"%[v.get_meta("special_guest"),m.TYPES[v.shop_id],v.order,ceili(v.patience)]
	if fair_left>0:return change_fair_score()
	return ""

func exhibition(id:int)->bool:return free and fair_left>0 and fair_kind==id
func growth()->float:return super.growth()*(2. if exhibition(1) else 1.)
func traffic()->float:return super.traffic()*(1.4 if rush_left>0 else 1.)*(m.game.edition.story.traffic() if m and m.game and m.game.edition.ready else 1.)
func royal_reserve(k:int)->int:
	if level==6 and royal_priority and not free and ROYAL_SKUS.has(k):
		return int(royal[ROYAL_SKUS.find(k)])
	return 0

func delivery_reserve(k:int)->int:
	if free and m and m.game:return m.game.fair.need(k)
	if festival_priority and level==6 and not free and fountain==3 and royal==[0,0,0] and ROYAL_SKUS.has(k):
		return festival_need()[ROYAL_SKUS.find(k)]
	return royal_reserve(k)

func order_reserve(k:int)->int:
	if active<0 or not (reserve_order or policies.get(k,0)==2):return 0
	return int(deals[active].need.get(k,0))

func contract_stock(k:int)->int:
	# A timed order with an explicit reservation is packed first.
	# Royal and festival board stock retain their pre-endgame priority.
	if free and order_reserve(k)>0:return int(m.goods[k])
	return maxi(0,int(m.goods[k])-delivery_reserve(k))

func workshop_reserve(k:int)->int:
	return 2 if (reserve and k in [3,m.perfume_honey()]) or policies.get(k,0)==1 else 0

func free_for_fair(k:int)->int:
	return maxi(0,int(m.goods[k])-workshop_reserve(k)-order_reserve(k))

func available(k:int,for_production:=false)->int:
	var held:=delivery_reserve(k)
	# Count only stock the square can actually take, so a workshop
	# can still collect its own two reserved ingredients.
	if free and for_production:held=mini(held,free_for_fair(k))
	if not for_production:held+=workshop_reserve(k)
	return maxi(0,int(m.goods[k])-held-order_reserve(k))

func stock_note(k:int)->String:
	var uses:=PackedStringArray()
	var delivery:=delivery_reserve(k)
	var order:=order_reserve(k)
	var assigned:=mini(order,contract_stock(k))
	var production:=available(k,true)-available(k)
	if not free and delivery>0:
		var recipient:="Королевский заказ" if royal_reserve(k)>0 else "Фестиваль"
		uses.append("%s %d"%[recipient,mini(delivery,m.goods[k])])
	if order>0:uses.append("Заказ %d"%assigned)
	if production>0:uses.append("Цех %d"%production)
	if free and delivery>0:uses.append("Праздник %d"%mini(delivery,free_for_fair(k)))
	return " · ".join(uses)

func expire_offer()->void:
	var d:Dictionary=deals[active]
	expired_slot=active
	for k in d.get("initial",{}):
		var paid:=int(d.initial[k])-int(d.need.get(k,0))
		if paid>0:refunds[k]=int(refunds.get(k,0))+paid
		if k==7:m.daylife.move_jars(paid,"contract","refund")
	replace_offer(active)
	return_goods()
	m.dirty=true

func return_goods()->void:
	for k in refunds.keys():
		var n:=mini(refunds[k],maxi(0,m.LIMIT[m.storage_tier]-int(m.goods[k])))
		m.goods[k]+=n
		if k==7:m.daylife.move_jars(n,"refund","store")
		refunds[k]-=n
		if refunds[k]==0:refunds.erase(k)

func exhibition_report(won:bool)->String:
	var top:=-1
	for k in fair_goods:
		if top<0 or fair_goods[k]>fair_goods[top]:top=k
	return "%s · %s%s"%[fair_name(),"+%d 💎"%fair_prize() if won else "не хватило %d монет"%maxi(0,challenge(550)-fair_income)," · хит: "+str(m.TYPES[top]) if top>=0 else ""]

func advance()->void:
	if free:
		guild.resolve()
		return
	if percent()<100:return
	stage_history[level]=[roundi(level_seconds),roundi(revenue_wait)]
	level_seconds=0.
	revenue_wait=0.
	if level==4 and m.game and m.game.edition.ready:
		var prize:=500*(region+1)
		m.change_money(prize)
		announce("Глава 1   ·   Образцы приняты   ·   +%d монет"%prize)
	super.advance()
	guild.remember()

func festival_need()->Array:return FESTIVAL_BATCHES[festival_orders%FESTIVAL_BATCHES.size()]
func festival_stock(k:int)->int:
	return int(m.goods[k]) if festival_priority else available(k)

func festival_ready()->bool:
	if level!=6 or free or royal!=[0,0,0] or fountain<3:return false
	for i in 3:
		if festival_stock(ROYAL_SKUS[i])<festival_need()[i]:return false
	return true

func ship_festival()->void:
	if not festival_ready():return
	var value:=0
	for i in 3:
		var k:int=ROYAL_SKUS[i]
		var n:int=festival_need()[i]
		m.goods[k]-=n
		if k==7:value+=m.daylife.premium(7,n)
		m.record_use(k,"фестиваль")
		value+=n*int(m.PRICES[k])
	festival_orders+=1
	festival_priority=false
	m.drop_cash(m.facility_at("fountain"),value*6)
	m.save_game()

func submit_royal()->void:
	if level!=6 or free:return
	for i in 3:
		var k:int=ROYAL_SKUS[i]
		var moved:=mini(royal[i],m.goods[k])
		m.goods[k]-=moved
		if k==7:m.daylife.move_jars(moved,"store","")
		if moved>0:m.record_use(k,"королевский заказ")
		royal[i]-=moved
	m.save_game()

func replace_offer(i:int)->void:
	if i==3:
		if deals.size()<4:deals.append({})
		var pool:Array=[]
		for k in m.shops.size():
			if m.shops[k].open:pool.append(k)
		if pool.size()<2:pool=[0,1]
		pool.shuffle()
		deals[i]={"need":{pool[0]:18,pool[1]:12}}
		active=-1
		remaining=0.
	else:super.replace_offer(i)
	var d:Dictionary=deals[i]
	d.initial=d.need.duplicate()
	var value:=0
	for k in d.need:value+=int(d.need[k])*int(m.PRICES[k])
	d.gold=roundi(value*(1.25+.15*i)*(1.+.25*(starting_difficulty+prestige))*[1.,2.5,4.][region])
	d.gems=2+i+mini(4,floori(value/350.))

func on_contract_paid(amount:int)->void:
	trail_event("contract")
	on_revenue(amount)
	record_stat(6,amount)

func offer_count()->int:return 4 if prestige>0 and legacy_choice==2 else 3
func change_fair_score()->String:
	return "%s · %d с · %d/%d · +%d 💎"%[fair_name(),ceili(fair_left),fair_income,challenge(550),fair_prize()] if fair_left>0 else "Выставки 🏆 %d"%fair_wins

func day_report()->String:
	var top=-1
	for k in shortage:
		if top==-1 or shortage[k]>shortage[top]:top=k
	var station:=""
	for id in idle:
		if station=="" or idle[id]>idle[station]:station=id
	var names:={"mill":"Флорист","jam":"Варщик","kettle":"Медовар","perfume":"Парфюмер"}
	if top==-1 and station=="":return "Товара хватает. Ушли без покупки: %d"%missed
	return "Дефицит: %s\nОжидание сырья: %s\nУшли без покупки: %d"%[str(m.TYPES[top]) if top!=-1 else "—",("%s · %d с"%[names[station],roundi(idle[station])]) if station!="" else "—",missed]
