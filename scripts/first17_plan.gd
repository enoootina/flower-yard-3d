extends RefCounted
## A read-only recommendation assembled from the real inventory and checks.
## A step is never recorded as complete merely because its button was tapped.
var g
var m
var c
var p
var kind:=""
var heading:=""
var body:=""
var here:=Vector3.INF
var page:=""
var icon:="route"
var pad:=""
var crop:=-1
var foot:=""
var context:=""
var label:=""

func setup(game)->void:
	g=game
	p=g.player
	m=g.market
	c=m.campaign

func step(id:String,title:String,detail:String,at:=Vector3.INF,glyph:="route",to:="")->void:
	kind=id
	heading=title
	body=detail
	here=at
	page=to
	icon=glyph
	label="Идти" if at.is_finite() else "Открыть"

func carried(k:int)->int:
	return p.count_kind(k)

func name_for(k:int)->String:
	return str(m.TYPES[k])

func full()->bool:
	return p.bundles.size()>=p.CAPACITY

func at(station:Vector3,radius:=1.)->bool:
	return p.position.distance_squared_to(station)<radius*radius

func nearest(k:int)->Vector3:
	var dist:=INF
	var match_at:=Vector3.INF
	var speed:float=p.recalculate_player_speed()
	for plant in g.bushes:
		if plant.kind!=k or not plant.visible or m.protected_patch(plant):continue
		var cost:float=p.position.distance_squared_to(plant.position)
		# Compare the remaining time until harvest with the walk across
		# the yard. A nearby bud can open sooner than a distant detour.
		var delay:float=.5 if plant.infested else maxf(0.,plant.REGROW-plant.age)/maxf(.1,plant.growth*(1.5 if plant.watered else 1.))
		cost+=pow(delay*speed,2.)
		if cost<dist:
			match_at=plant.position
			dist=cost
	return match_at

func gather(k:int,quantity:int,reason:="")->void:
	if full():
		make_room()
		return
	var spot:=nearest(k)
	if not spot.is_finite():
		step("map","Найти урожай","На карте видны грядки и мастерские.",Vector3.INF,"route","Карта двора")
		return
	crop=k
	var name:=name_for(k)
	var detail:=reason if reason!="" else "Идите к кустам. Сбор рядом с ними автоматический."
	if c.level==0 and c.sold[0]==0 and k==0 and c.region==0:
		detail="Нажмите «Идти». У розовых кустов герой сам соберёт цветы."
	if at(spot,1.35) and reason=="":detail="Остановитесь у куста. Герой сам соберёт урожай."
	var task:="Собрать · "+name
	if c.region==0 and k==0:task="Соберите пионы"
	elif c.region==0 and k==1:task="Соберите фиалки"
	elif c.region==0 and k==2:task="Соберите маки"
	step("gather","%s %d/%d"%[task,mini(carried(k),quantity),quantity],detail,spot,"flower")

func make_room()->void:
	# The basket is sorted by type. Always dropping its first item can
	# sell the single ingredient just collected for a workshop.
	var biggest:=-1
	var most:=0
	for k in m.shops.size():
		if not m.shops[k].open or m.shops[k].stock>=m.display_capacity(k):continue
		var amount:=carried(k)
		if amount>most:
			biggest=k
			most=amount
	if biggest>=0:
		sell(biggest)
		return
	for item in p.bundles:
		var k:int=item.get_meta("kind")
		if m.goods[k]<m.LIMIT[m.storage_tier]:
			if m.daylife.depot_lock and m.daylife.near(m.DOCK):
				step("return","Вернуть на склад","Нажмите, чтобы снова разгрузить корзину.",m.DOCK,"box")
				label="Вернуть"
			else:step("unload","Корзина полна","Остановитесь у склада. Товар перейдёт в запас.",m.DOCK,"box")
			return
	for item in p.bundles:
		var k:int=item.get_meta("kind")
		if m.shops[k].open:
			sell(k)
			return
	# A player can pick flowers for a locked stall before the first sale.
	# Help them use the harvest, even when today's daily reward is gone.
	for k in [1,2]:
		var id:="open"+str(k)
		if carried(k)==0 or not m.pads.has(id):continue
		var cost:int=m.pads[id].remaining
		if m.money>=cost:
			buy(id)
			return
		if m.treasury.amount>0 and m.money+m.treasury.amount>=cost:
			cash()
			return
		var e=g.estate
		if m.money+30>=cost and not e.data.claimed[0] and e.progress(0)>=e.TARGETS[0]:
			context="Корзина полна"
			step("daily","Заберите 30 монет","Награда «Собрать растения» поможет открыть лавку.",Vector3.INF,"star","Календарь")
			return
	if exchange_kind()>=0:
		context="Корзина полна"
		step("exchange","Обмен для продажи","Обменяйте 2 цветка на товар для первой лавки.",Vector3.INF,"box","Запасы")
		return
	step("supply","Проверьте запасы","Корзина и склад заполнены. Освободите место.",Vector3.INF,"box","Запасы")

func exchange_kind()->int:
	if c.level!=0 or not full() or ready_for_sale(0):return -1
	for k in [1,2]:
		if not m.shops[k].open and carried(k)>=2 and m.goods[k]>=m.LIMIT[m.storage_tier]:return k
	return -1

func exchange(k:int)->void:
	var ui=m.region_menu
	if ui.page!="Запасы" or not ui.modal.visible or k<1 or k!=exchange_kind():return
	for i in 2:
		if p.unload(k,p.position):p.collect(0,p.position)
	m.save_game()
	ui.close()

func cash()->void:
	var why:="Подойдите к казне. Выручка перейдёт в кошелёк."
	if c.level==0 and not m.shops[1].open:why="Продажа прошла! Заберите монеты на вторую лавку."
	step("cash","Казна · +%d"%m.treasury.amount,why,m.TREASURY,"cup")

func sell(k:int)->void:
	var desk:Vector3=m.desk(k)
	var detail:="Встаньте за прилавком. Продажа идёт автоматически."
	var title:="Лавка · "+name_for(k)
	if c.level==0 and c.sold[0]==0:
		title="Продайте урожай"
		detail="Встаньте за прилавок. Покупатель заплатит за товар."
	if at(desk,1.08):
		title="Стойте за прилавком"
		detail="Продажа идёт сама. Деньги поступят в казну."
	step("sell",title,detail,desk,"shop")

func demand(k:int)->int:
	if c.level==0 and k==0 and c.sold[0]==0:return 2
	var need:=999
	for lane in m.shops[k].lanes:
		if lane.is_empty():continue
		# The previous customer is still in the lane during the handoff.
		for visitor in lane:
			if visitor.leaving:continue
			need=mini(need,visitor.order)
			break
	return need if need<999 else 1

func ready_for_sale(k:int)->bool:
	return m.shops[k].open and m.shops[k].stock+carried(k)+m.retail_stock(k)>=demand(k)

func progress_text(what:String,amount:int,goal:int)->String:
	var line:="%s · %d/%d монет"%[what,amount,goal]
	if line.length()>34:line="%s · %d/%d"%[what,amount,goal]
	return line if line.length()<=34 else "Монеты · %d/%d"%[amount,goal]

func earn(goal:String="",cost:=0)->void:
	var target:int=c.challenge(c.GOALS[c.level])
	var pending:int=m.treasury.amount
	if cost>0:
		# The wallet updates only at withdrawal. Count the deposited
		# proceeds too so the savings counter moves after each sale.
		foot="%s · нужно %d. Кошелёк %d, казна %d."%[goal,cost,m.money,pending]
		context=progress_text(goal,mini(m.money+pending,cost),cost)
	else:
		foot="Выручка за уровень · %d из %d"%[m.earned,target]
		context=progress_text("Выручка",m.earned,target)
	# Sales count towards the level immediately. Only interrupt a sale to
	# teach the first withdrawal or when a particular purchase is funded.
	var first_shop:bool=c.level==0 and not m.shops[1].open
	if pending>0 and (first_shop or (cost>0 and pending+m.money>=cost)):
		cash()
		return
	# Finish the current queue before switching to another crop. Goods
	# picked up while walking past a bed should not redirect the player.
	var destination:Vector3=g.expansion.nav.target
	if pending>0 and destination==m.TREASURY:
		cash()
		return
	var best:=-1
	var score:=-INF
	for k in m.shops.size():
		if not ready_for_sale(k):continue
		var desk:Vector3=m.desk(k)
		if at(desk,1.08) or destination==desk:
			sell(k)
			return
		if m.available_seller(k) and carried(k)==0:continue
		var value:float=m.PRICES[k]*demand(k)+carried(k)*3.-p.position.distance_to(desk)
		if value>score:
			best=k
			score=value
	if best>=0:
		sell(best)
		return
	if full():
		make_room()
		return
	# Withdraw in batches between orders, not after every customer.
	if pending>=maxi(1,ceili(target*.25)):
		cash()
		return
	# Pick the closest viable source, including crops already in the basket.
	var amount:=0
	var distance:=INF
	for k in 3:
		if not m.shops[k].open:continue
		var need:int=demand(k)-m.shops[k].stock-m.retail_stock(k)
		if need<=0:continue
		var spot:=nearest(k)
		if not spot.is_finite():continue
		var travel:float=p.position.distance_to(spot)+spot.distance_to(m.desk(k))-carried(k)
		if travel<distance:
			distance=travel
			amount=need
			best=k
	if best>=0:
		gather(best,amount,"Соберите товар для покупателя и идите в лавку.")
	elif pending>0:cash()
	else:sell(0)

func buy(id:String)->bool:
	if not m.pads.has(id):return false
	var tile=m.pads[id]
	var price:int=tile.remaining
	var title:String=tile.title
	if id.begins_with("open"):title="Лавка «"+title+"»"
	if m.money<price:
		earn(title,price)
		return true
	pad=id
	if id=="gate":
		context="Новый участок · бесплатно"
		var next_place:String=["стола для «%s»"%name_for(3),"кухни","пасеки и медоварни","фабрики"][clampi(c.sector,0,3)]
		step("gate","Расширьте ферму","Встаньте на стрелку у ворот. Откроется место для "+next_place+".",tile.position,"up")
	else:
		context="В кошельке · %d монет"%m.money
		var effect:="Стойте на площадке до полной оплаты."
		if id.begins_with("open"):
			effect="Оплатите лавку на площадке, чтобы продавать «%s»."%tile.title
			if id=="open1":effect="Оплатите лавку на площадке. Откроются ворота на новый участок."
		elif id=="mill":effect="На столе из двух сортов урожая получатся «%s»."%name_for(3)
		elif id=="jam":effect="На кухне из трёх единиц урожая получится «%s»."%name_for(4)
		elif id=="hive":effect="Пчёлы будут приносить соты для медоварни."
		elif id=="kettle":effect="Из сот и урожая здесь делают «%s»."%name_for(5)
		elif id=="perfume":effect="Для производства нужны «%s» и «%s»."%[name_for(3),name_for(m.perfume_honey())]
		elif id=="fountain" and tile.wait_exit:effect="Сойдите с площадки и вернитесь для следующей оплаты."
		step("buy",title+" · "+str(price),effect,tile.position,"up")
		label="К месту"
	return true

func hire(role:int)->bool:
	if m.workers.any(func(worker):return worker.role==["gatherer","porter"][role]):return false
	var cost:int=m.hire_cost(role)
	if cost<=0:return false
	var title:String=["Нанять сборщика","Нанять грузчика"][role]
	if m.money<cost:earn(title,cost)
	else:
		context="В кошельке · %d монет"%m.money
		var reason:String=["Сборщик сам соберёт урожай и отнесёт на склад.","Грузчик доставит товар со склада в лавки."][role]
		step("hire",title+" · "+str(cost),reason,Vector3.INF,"crew","Бригада")
		label="Бригада"
	return true

func crop_goal()->bool:
	for k in 3:
		var n:int=c.COLLECTION_TARGETS[c.level][k]-c.collected[k]
		if n>0:
			context="Урожай за уровень %d"%(c.level+1)
			gather(k,carried(k)+n,"Продажа урожая не сбрасывает этот счётчик.")
			if kind=="gather":heading="Собрать · %s %d/%d"%[name_for(k),c.collected[k],c.COLLECTION_TARGETS[c.level][k]]
			return true
	return false

func flowers()->void:
	if c.sold[0]==0:
		context="Заказ · %s × 2"%name_for(0)
		if ready_for_sale(0):sell(0)
		else:gather(0,maxi(1,2-int(m.shops[0].stock)-m.retail_stock(0)))
		return
	if not m.shops[1].open and buy("open1"):
		if kind=="gather":body="Продайте ещё один заказ, чтобы накопить на вторую лавку."
		return
	if c.sector==0 and buy("gate"):return
	if crop_goal():return
	earn()

func produce(k:int)->void:
	if k in [3,4]:
		var place:Vector3=m.MILL if k==3 else m.KITCHEN
		if full():
			for i in ([0,1] if k==3 else [2]):
				if carried(i)>0 and (m.inputs[i]<2 if k==3 else m.jam_input<3):
					step("make","Изготовить · "+name_for(k),"Оставьте сырьё в мастерской, чтобы освободить место.",place,"flower")
					return
			make_room()
			return
		var held:int=m.output if k==3 else m.jam_output
		if held>0:
			step("take","Заберите · "+name_for(k),"Подойдите к мастерской за готовым товаром.",place,"box")
			return
		if (m.crafting if k==3 else m.jam_time)<0.:
			for i in ([0,1] if k==3 else [2]):
				var need:int=(2-int(m.inputs[i]) if k==3 else 3-m.jam_input)-c.available(i,true)
				if carried(i)<need:
					gather(i,need,"Нужен урожай для мастерской · "+name_for(k))
					return
		var detail:="%s × 2 и %s × 2. Стойте у стола."%[name_for(0),name_for(1)] if k==3 else "Для варки нужны %s × 3. Стойте у котла."%name_for(2)
		step("make","Изготовить · "+name_for(k),detail,place,"flower")
		return
	if k in [5,6,8]:
		if k==8 and c.comb>=12:
			produce(5+c.recipe)
			return
		if k==8 or c.comb==0:
			step("bees","Дождитесь сот","Оставьте 5 зрелых кустов. Пчёлы соберут нектар.",m.facility_at("hive"),"flower")
			return
		var plant:=0 if k==5 else 2
		if c.recipe!=k-5 and not c.alternate:
			step("recipe","Смените рецепт","Выберите в медоварне «%s» или чередование."%name_for(k),Vector3.INF,"flower","Производство")
			return
		if m.daylife.amount(plant)==0 and carried(plant)==0:
			gather(plant,1,"Медоварне нужны соты и цветы.")
			return
		step("brew","Произвести · "+name_for(k),"Отнесите %s к медоварне. Соты поступят с пасеки."%name_for(plant),m.facility_at("kettle"),"flower")
		return
	if k==7:
		if not c.perfume_reserved:
			for i in [3,m.perfume_honey()]:
				if m.daylife.amount(i)>0:continue
				if carried(i)>0:
					step("bring","Фабрика · "+name_for(7),"Доставьте ингредиент · "+name_for(i),m.facility_at("perfume"),"box")
				else:produce(i)
				return
		step("perfume","Фабрика · "+name_for(7),"На склад · %s и %s."%[name_for(3),name_for(m.perfume_honey())],m.facility_at("perfume"),"flower")

func freight()->void:
	context="Первый рейс · %d/%d · %d с"%[m.loaded.reduce(func(a,b):return a+b,0),m.freight_goal.reduce(func(a,b):return a+b,0),ceili(m.freight_clock)]
	if m.truck_pause>0:
		context="Первый рейс"
		var note:String=c.freight_receipt if c.freight_receipt!="" else "Подготовьте груз к следующему рейсу."
		step("wait","Следующий рейс · %d с"%ceili(m.truck_pause),note,Vector3.INF,"cart","Поставки")
		return
	foot="%s. Таймер на паузе. Неполный груз уедет без оплаты."%context
	# Load a complete stack, or unload the goods we already have if
	# out of space. The player can always approach the truck sooner.
	for k in m.freight_goal.size():
		var amount:int=m.freight_remaining(k,p)
		if amount<=0 or carried(k)==0:continue
		if carried(k)>=amount or full() or k>=3 or at(m.loading_point(),1.1):
			step("load","Погрузка · "+name_for(k),"Подойдите к машине. Осталось загрузить %d шт."%amount,m.loading_point(),"cart")
			return
	for k in m.freight_goal.size():
		var amount:int=m.freight_remaining(k,p)
		if amount<=0:continue
		var room:int=p.CAPACITY-p.bundles.size()+carried(k)
		if k<3:gather(k,mini(amount,room),"Соберите цветы для рейса. Грузить можно частями.")
		else:step("freight","Заполните кузов","Проверьте список недостающих товаров.",Vector3.INF,"cart","Поставки")
		return
	step("freight","Отправьте груз","Проверьте готовность рейса.",Vector3.INF,"cart","Поставки")

func later()->void:
	var level:int=c.level
	if level in [1,4,5,6] and hire(0):return
	if level>=4 and hire(1):return
	var plan:Array=[[],["mill","open2","open3"],["jam","open4"],["hive","kettle","open5"],["open6","perfume","open7"],[],[]][level]
	for id in plan:
		if buy(id):return
	if level==2 and c.shipments==0:
		freight()
		return
	var product:int=[-1,3,-1,5,7,-1,-1][level]
	if product>=0:
		var sold:int=c.sold[product]+(c.sold[6] if product==5 else 0)
		if sold<(5 if level==4 else 3):
			var item:String=name_for(product) if product!=5 else ["Мёд","Ваниль и нектар","Мёд и настой"][c.region]
			context="Продажи · %s %d/%d"%[item,sold,5 if level==4 else 3]
			if ready_for_sale(product):sell(product)
			else:produce(product)
			return
	if level<4 and c.sector<=level and buy("gate"):return
	if level==5 and not c.rush_won:
		step("rush","Рыночный марафон","За 90 секунд обслужите 12 покупателей в 3 лавках.",Vector3.INF,"cup","Кампания")
		return
	if level==6:
		if c.fountain<3 and buy("fountain"):return
		if c.royal!=[0,0,0]:
			step("royal","Королевский заказ","Сдавайте товары со склада на щите фестиваля.",Vector3.INF,"cup","Щит фестиваля")
			return
	if crop_goal():return
	for k in range(3,9):
		if c.collected[k]<c.COLLECTION_TARGETS[c.level][k]:
			context="%s за уровень · %d/%d"%["Соты" if k==8 else name_for(k),c.collected[k],c.COLLECTION_TARGETS[c.level][k]]
			produce(k)
			return
	earn()

func update()->void:
	crop=-1
	pad=""
	foot=""
	context="Уровень %d · %s"%[c.guild.number(),c.guild.title()]
	if context.length()>34:context="Уровень %d из 30"%c.guild.number()
	if c.guild.finished():
		step("end","Развивайте компанию","Создайте бренд или возьмите международный заказ.",Vector3.INF,"cup","Компания")
	elif c.ready_to_advance():
		step("victory","Заберите награду","Все цели выполнены. Откройте итоги уровня.",Vector3.INF,"star","Кампания")
	elif c.free:
		var n:int=c.guild.number()
		if g.edition.story.needs_run(n):
			var fleet=g.edition.cargo
			var driver:int=fleet.incoming(n)
			if g.expansion.data.orders.has(n):
				var job:Dictionary=g.expansion.data.orders[n]
				var detail:String="Готово. Заберите партию." if job.left<=0 else "До готовности %d с."%ceili(job.left)
				if job.has("carrier"):detail+=" Водитель заберёт груз."
				step("enterprise",g.expansion.title(n),detail,Vector3.INF,"shop","Районы")
			elif driver>=0:step("enterprise",g.expansion.title(n),fleet.shipment(driver),Vector3.INF,"cart","Районы")
			else:step("enterprise",g.expansion.title(n),g.expansion.works.note(n).get_slice(".",0)+".",Vector3.INF,"shop","Районы")
		elif n%5==0 and not g.edition.story.complete(g.edition.story.chapter()):step("order","Заказ главы","Сдайте товары в разделе «Шесть глав».",Vector3.INF,"box","Заказ главы")
		else:step("guild","Цель уровня",c.guild.next_hint(),Vector3.INF,"check","Кампания")
	elif c.level==0:flowers()
	else:later()
	if not c.profile.get("auto15",true) and "«Идти»" in body:
		body="Ведите пальцем к метке. Сбор автоматический."
