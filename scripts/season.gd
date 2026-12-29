extends "res://scripts/campaign.gd"
## Regional seasonal objectives and supply policy. The campaign snapshot owns
## these counters so changing regions never transfers a pending order.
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
var royal:=[3,3,2]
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
	for key in ["lots","family_clock","family_need","family_total","shortage","idle","missed","yesterday","sold","shipments","meadow","reserve","reserve_order","alternate","shelves","policies","rush_left","rush_sales","rush_shops","rush_won","royal","legacy_choice","fair_clock","fair_left","fair_kind","fair_income","fair_wins","heat"]:d[key]=get(key)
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
	return "%s · %s %d/%d"%["Собрать" if k<3 or k==8 else "Изготовить","Соты" if k==8 else m.TYPES[k],collected[k],COLLECTION_TARGETS[level][k]]

func goals()->Array:
	var rows:Array=[]
	for i in [2,4,5,6,8,8,8][level]:
		goal(rows,"Открыть лавку · "+str(m.TYPES[i]),m.shops[i].open,m.stall(i))
	if level>=1:goal(rows,"Построить стол флориста",m.florist,m.MILL)
	if level>=2:goal(rows,"Открыть варку варенья",m.jam,m.KITCHEN)
	if level>=3:
		for id in ["hive","kettle"]:
			goal(rows,"Открыть "+("пасеку" if id=="hive" else "медоварню"),structures.has(id),m.facility_at(id))
	if level>=4:goal(rows,"Построить парфюмерию",structures.has("perfume"),m.facility_at("perfume"))
	if level==1 or level>=4:goal(rows,"Нанять сборщика · Бригада",m.workers.any(func(w):return w.role=="gatherer"),m.DOCK)
	if level>=4:goal(rows,"Нанять грузчика · Бригада",m.workers.any(func(w):return w.role=="porter"),m.DOCK)
	match level:
		1:goal(rows,"Продать букеты · %d/3"%mini(sold[3],3),sold[3]>=3,m.stall(3))
		2:goal(rows,"Отправить полную поставку",shipments>0,m.FREIGHT)
		3:goal(rows,"Продать мёд · %d/3"%mini(sold[5]+sold[6],3),sold[5]+sold[6]>=3,m.stall(5))
		4:goal(rows,"Продать духи · %d/5"%mini(sold[7],5),sold[7]>=5,m.stall(7))
		5:goal(rows,"Час пик · 12 клиентов в 3 лавках",rush_won,m.stall(3))
		6:
			goal(rows,"Построить фонтан · %d/3"%fountain,fountain==3,m.facility_at("fountain"))
			goal(rows,"Доставить королевский заказ",royal==[0,0,0],m.facility_at("fountain"))
	if level<4:goal(rows,"Расширить территорию",sector>level,Vector3(EAST[sector]-.88,0,12.77))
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
	rush_left=90.
	rush_sales=0
	rush_shops.clear()
	m.save_game()

func retail(k:int,n:int)->void:
	sold[k]+=n
	if rush_left>0:
		rush_sales+=1
		rush_shops[k]=true
		if rush_sales>=12 and rush_shops.size()>=3:
			rush_won=true
			rush_left=0.
			m.dirty=true

func on_revenue(n:int)->void:
	m.earned+=n
	income+=n
	if fair_left>0:
		fair_income+=n
		if fair_income>=challenge(550):
			fair_left=0.
			fair_wins+=1
			change_gems(3)

func tick(dt:float)->void:
	var prev:=day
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
		if fair_clock<=0:
			fair_clock=240.
			fair_left=90.
			fair_kind=(fair_kind+randi_range(1,2))%3
			fair_income=0

func exhibition(id:int)->bool:return free and fair_left>0 and fair_kind==id
func growth()->float:return super.growth()*(2. if exhibition(1) else 1.)
func traffic()->float:return super.traffic()*(1.4 if rush_left>0 else 1.)
func available(k:int,for_production:=false)->int:
	var held:=0
	if not for_production and ((reserve and k in [3,5]) or policies.get(k,0)==1):held=2
	if (reserve_order or policies.get(k,0)==2) and active>=0:held+=int(deals[active].need.get(k,0))
	return maxi(0,int(m.goods[k])-held)

func submit_royal()->void:
	if level!=6 or free:return
	for i in 3:
		var k:int=[3,5,7][i]
		var moved:=mini(royal[i],m.goods[k])
		m.goods[k]-=moved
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
	on_revenue(amount)
	record_stat(6,amount)

func offer_count()->int:return 4 if prestige>0 and legacy_choice==2 else 3
func change_fair_score()->String:
	return "%s · %d с · %d/%d"%[FAIRS[fair_kind],ceili(fair_left),fair_income,challenge(550)] if fair_left>0 else "Выставки 🏆 %d"%fair_wins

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
