extends RefCounted
signal rewards_changed

const NAMES:=["Садовый дворик","Логистический узел","Оптовый рынок","Медовая пасека","Парфюмерный дом","Рыночный марафон","Королевский фестиваль"]
const GOALS:=[200,600,1400,3000,6500,12000,25000]
const RATE:=[1.,1.2,1.35,1.5,1.65,2.4,2.6]
const COST:=[1.,1.,1.,1.15,1.4,1.75,2.]
const FRONT:=[200,600,1500,4000]
const EAST:=preload("res://scripts/avenues.gd").EAST
const REGIONS:=["Цветочный дворик","Тропический остров","Зимняя оранжерея"]
const GOODS:=[["Пионы","Фиалки","Маки","Букеты","Варенье","Цветочный мёд","Маковый мёд","Духи"],["Манго","Кокосы","Ананасы","Фруктовый микс","Смузи","Ваниль","Кокосовый нектар","Эликсир"],["Ель","Остролист","Зимняя роза","Венки","Пряный джем","Хвойный мёд","Зимний настой","Бальзам"]]
const TALENTS:=["Магнит денег","Стартовый капитал","Двойной урожай","Золотые руки"]
const AWARDS:=["Садовод","Торговец","Логист","Защитник сада","Начальник смены","Пчеловод","Магнат","Ловец удачи","Кристальный сад","Парфюмер"]
const RANKS:=[[100,500,2000],[50,250,1000],[5,20,50],[10,40,100],[10,50,150],[30,150,500],[5000,25000,100000],[3,15,50],[3,12,40],[10,60,200]]
var region:=0
var profile:={"overview":false,"wide_view":false,"sound_on":true,"vibrate":true,"calm":false,"gems":0,"talents":[0,0,0,0],"stats":[0,0,0,0,0,0,0,0,0,0],"ranks":[0,0,0,0,0,0,0,0,0,0],"unlocked":[true,false,false],"mastered":[false,false,false],"pet":false}
var slots:={}
var speed_tier:=0
var starting_difficulty:=1
var prestige:=0
var level:=0
var collected:=[0,0,0,0,0,0,0,0,0]
var sector:=0
var income:=0
const Climate=preload("res://scripts/farm_climate.gd")
var day:=0.
var forecast:=200.
var weather:="Ясно"
var duration:=0.
var remainder:=0.
var free:=false
var structures:={}
var hired_artisans:={}
var fountain:=0
var comb:=0
var perfume_reserved:=false
var industry_clocks:=[0.,0.,0.]
var recipe:=0
var deals:Array=[]
var active:=-1
var remaining:=0.
var rare_clocks:=[106.,155.]
var rare_hold:=0.
const BOOST_NAMES:=["⚡ Турбо-ноги","🌱 Супер-рост","🧲 Гипер-магнит"]
var victory_dismissed:=false
var boost:=0.
var boost_kind:=0
var m

func change_gems(delta:int)->void:
	profile.gems+=delta
	rewards_changed.emit()

func record_stat(index:int,amount:=1)->void:
	profile.stats[index]+=amount
	rewards_changed.emit()

func has_unclaimed()->bool:
	if "guild" in self and get("guild").claimable():return true
	for i in AWARDS.size():
		var rank:int=profile.ranks[i]
		if rank<3 and profile.stats[i]>=RANKS[i][rank]:return true
	return false

# Keep the introductory and first prestige seasons identical. Future seasons
# add one starting season's prices instead of compounding every unlock.
func season_price(n:int,season:int)->int:
	return roundi(n*pow(2.,starting_difficulty)*(1+season)*(2.5 if region==1 else 1.))
func challenge(n:int)->int:return season_price(n,prestige)
func next_challenge(n:int)->int:return season_price(n,prestige+1)
func evening()->bool:return day>=150.

# Visual override is deliberately separate from sale, sleep and crop clocks.
var porch_light:=false
func light_time26()->float:
	return 184. if porch_light or profile.get("dusk26",false)==true else day

func stone_wet26(actual:float)->float:
	if region==2:return 0.
	return maxf(.89,actual) if porch_light or profile.get("dusk26",false)==true else actual
func growth()->float:return (.75 if region==2 else 1.)*(2. if weather=="Дождь" else (.75 if weather=="Зной" else 1.))*(3. if boost>0 and boost_kind==1 else 1.)
func traffic()->float:return RATE[level]*(1.5 if evening() else 1.)*(.75 if weather=="Дождь" else (1.4 if weather=="Зной" else 1.))
func sale(n:int)->int:
	var exact:float=n*(1.+(starting_difficulty+prestige)*.25)*[1.,2.5,4.][region]*(1.25 if evening() else 1.)+remainder
	var result:=floori(exact)
	remainder=exact-result
	record_stat(6,result)
	return result
func tick(dt:float)->void:
	var old:=day
	day=fmod(day+dt,240.)
	boost=maxf(0,boost-dt)
	if duration>0:
		duration-=dt
		if duration<=0:weather="Ясно"
	var quarter:int=posmod(int(m.daylife.state.days),4) if m else 0
	if day<old:quarter=(quarter+1)%4
	forecast-=dt
	if forecast<=0:
		forecast=randf_range(180,240)
		if duration<=0 and randf()<Climate.RAIN_CHANCE[quarter]:
			weather="Снег" if region==2 or (quarter==3 and region==0) else "Дождь"
			duration=60.
	elif old<75 and day>=75 and duration<=0 and randf()<Climate.HEAT_CHANCE[quarter]:
		weather="Мороз" if quarter==3 and region!=1 else "Зной"
		duration=45.
	if active>=0:
		remaining-=dt
		if remaining<=0:expire_offer()
func expire_offer()->void:
	replace_offer(active)

func requirements()->Array:
	var out:Array=[]
	for i in [2,4,5,6,8,8,8][level]:out.append(m.shops[i].open)
	if level>=1:out.append(m.florist)
	if level>=2:out.append(m.jam)
	if level>=3:out.append(structures.has("hive") and structures.has("kettle"))
	if level>=4:out.append(structures.has("perfume"))
	if level==1 or level>=4:out.append(m.workers.any(func(w):return w.role=="gatherer"))
	if level>=4:out.append(m.workers.any(func(w):return w.role=="porter"))
	if level<4:out.append(sector>level)
	if level==6:out.append(fountain==3)
	return out
func percent()->int:
	if free:return 100
	var req:=requirements()
	return floori(50.*(float(req.count(true))/req.size()+minf(1.,float(m.earned)/challenge(GOALS[level]))))
func advance()->void:
	if free or percent()<100:return
	victory_dismissed=false
	m.earned=0
	change_gems(5)
	m.audio.cue("win")
	if level==6:
		m.change_money(50*profile.talents[1])
		free=true
		profile.mastered[region]=true
	else:
		level+=1
		collected.fill(0)
		m.change_money(50*profile.talents[1])
	m.refresh_pads()
	m.save_game()
func gate_ready()->bool:
	if sector==4 or income<challenge(FRONT[sector]):return false
	return [m.shops[0].open and m.shops[1].open,m.florist and m.shops[3].open,m.jam and m.shops[4].open,structures.has("hive") and structures.has("kettle") and m.shops[5].open][sector]
func replace_offer(i:int)->void:
	while deals.size()<3:deals.append({})
	var available:Array=[0,1]
	for k in range(2,8):
		if m.shops[k].open:available.append(k)
	available.shuffle()
	var need:Dictionary={available[0]:[8,12,15][i]}
	if i>0:need[available[1]]=5+i*2
	deals[i]={"need":need,"gold":[160,400,900][i],"gems":[2,3,6][i]}
	active=-1
	remaining=0.
func transact(i:int)->void:
	if level<1:return
	if active<0:
		active=i
		remaining=180.+60*i
	elif active==i:
		var need:Dictionary=deals[i].need
		for k in need.keys():
			var n:=mini(need[k],contract_stock(k))
			m.goods[k]-=n
			if k==7:m.daylife.move_jars(n,"store","contract")
			if n>0:m.record_use(k,"заказ")
			need[k]-=n
			if need[k]==0:need.erase(k)
		if need.is_empty():
			m.daylife.clear_jars("contract")
			m.change_money(deals[i].gold)
			on_contract_paid(deals[i].gold)
			change_gems(deals[i].gems)
			replace_offer(i)
	m.save_game()
func snapshot()->Dictionary:
	var d:={}
	for key in ["victory_dismissed","speed_tier","starting_difficulty","prestige","level","collected","sector","income","day","weather","forecast","duration","free","structures","hired_artisans","fountain","comb","perfume_reserved","industry_clocks","recipe","deals","active","remaining","remainder","rare_clocks","boost","boost_kind"]:d[key]=get(key)
	return d
func restore(d:Dictionary)->void:
	for key in snapshot():
		if d.has(key):set(key,d[key])

func contract_stock(k:int)->int:return m.goods[k]

func on_contract_paid(_amount:int)->void:pass
