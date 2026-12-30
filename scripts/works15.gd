extends RefCounted
## Each row is a production or service run. An order holds inputs exactly once,
## persists the remaining simulation time, and can be collected once.
# output, verb, input site (0..7 = farm inventory), units, batch, seconds, wholesale value
const ROWS:=[
	["Саженцы","Посеять цветы",0,2,4,9,38],
	["Капельные ленты","Проложить полив",8,1,3,11,65],
	["Яблоки","Снять урожай",9,1,6,12,52],
	["Нектар","Отжать сок",10,2,3,13,105],
	["Молоко","Накормить стадо",10,1,4,14,92],
	["Сливки","Взбить сливки",12,2,3,13,155],
	["Свежая рыба","Поставить сети",1,3,4,15,113],
	["Морской улов","Выйти в бухту",14,2,3,16,194],
	["Путевые листы","Снарядить машину",11,1,4,14,150],
	["Племенные пары","Вырастить молодняк",12,2,2,19,285],
	["Торговые патенты","Открыть торговый ряд",16,1,3,18,235],
	["Круассаны","Испечь партию",13,1,4,15,203],
	["Обеды","Подать обед",15,1,4,17,250],
	["Путёвки","Заселить гостей",20,2,3,19,386],
	["Гибриды","Скрестить сорта",8,2,3,20,390],
	["Палеты","Упаковать груз",19,2,3,18,390],
	["Накладные","Оформить состав",23,1,3,16,443],
	["Вагоны","Отправить состав",24,2,3,22,590],
	["Контейнеры","Загрузить судно",25,1,3,22,675],
	["Экспортные лоты","Заключить сделку",26,1,3,25,815],
	["Коллекции","Подготовить экспозицию",22,2,3,21,841],
	["Авиагрузы","Отправить самолёт",27,2,3,24,1120],
	["Фирменные наборы","Выпустить коллекцию",28,2,3,26,1320]]
const NOTES:=[
	"Выращивайте рассаду из цветов со склада. Она нужна для полива и выведения новых сортов.",
	"Первый запуск подключит автоматический полив цветников во дворе. Воду можно отключить.",
	"Расширьте сад при помощи капельных лент. Яблоки идут на сок и корм.",
	"Делайте нектар для торговцев и водителей. Первую партию можно пустить на рейс в гараже.",
	"На ранчо выращивают коров. Поставляйте молоко в питомник и на переработку.",
	"Из двух бидонов молока получится три порции сливок. Их ждут в пекарне.",
	"Ставьте сети у причала. Часть улова пригодится для морской рыбалки.",
	"После первого выхода в бухту появится личный катер для рыбалки в Озёрном крае.",
	"Оформите первые путевые листы, чтобы получить собственную машину для поездок по долине.",
	"Выращивайте племенных животных. С первого заказа питомник даёт корм на пастбище.",
	"Первый торговый патент поднимает цены в киосках на 4%. Сочетается со специализацией.",
	"Здесь пекут круассаны из фермерских сливок. Выпечку можно отправить в другие города.",
	"Кухня принимает морской улов. Обеды нужны гостям гостиницы.",
	"Отправляйте туристов на отдых. Путёвки принимают на ярмарках и в турбюро.",
	"Меняйте родительскую пару, чтобы собрать коллекцию из шести собственных сортов.",
	"Логисты формируют груз для вокзала. Первый запуск расширяет очередь на предприятиях.",
	"Станция выдаёт накладные для поезда. Региональные грузы теперь можно отправлять по рельсам.",
	"Состав принимает две накладные. Вагоны с продукцией переезжают в порт.",
	"Здесь вагоны перегружают на суда. Готовые контейнеры нужны для экспорта.",
	"Обменивайте контейнеры на экспортные лоты. Отправляйте их по воздуху или продавайте.",
	"Выставляйте выведенные гибриды. Во дворце собирают фирменные цветочные коллекции.",
	"Соберите два экспортных лота для международного авиарейса.",
	"Завершите коллекцию. Первый выпуск добавит 8% к продажам киосков. Финал сезона открывает загородное поместье и торговую сеть."]
const HYBRIDS:=["Медовый рассвет","Розовый лёд","Ночная сирень","Летнее солнце","Коралловый риф","Лунная роса"]
const PAIRS:=["Пион × лилия","Роза × камелия","Ирис × фиалка","Лилия × бархатцы","Пион × мак","Камелия × ирис"]
const SPEC:=["Садовод","Мастер","Торговец"]
const HELP:=["Цветы в трёх первых лавках дороже на 18%.","Готовые товары дороже на 14%. Партии районов готовятся на 20% быстрее.","Все киоски получают 6%. Продажа продукции районов приносит на 25% больше."]
const EVENTS:=["Ярмарка трёх цветов","Праздник яблонь","Регата у маяка","Ужин для города","Первый экспресс","Всемирная выставка"]
const NEED:=[{0:4,1:4,2:4},{8:2,9:1,10:3},{11:2,14:2,15:1},{13:2,19:2,20:2},{21:1,23:2,25:1},{28:1,29:1,30:2}]
const STORES:=["Школа флористов","Яхт-клуб","Семейный пансион","Городской рынок","Отель у вокзала","Заморские гости","Королевский салон"]
const DEALS:=[{8:2,9:1},{11:2,14:2},{12:2,13:2,17:1},{16:2,18:1,19:2},{20:2,21:2,23:2},{24:1,26:2,27:1},{28:1,29:1,30:1}]
var g
var m
var c
var ui
var d:Dictionary
var clock:=0.
var total_time:=0.
var event_pick:=-1
func setup(game)->void:
	g=game
	m=g.market
	c=m.campaign
	d=g.expansion.data
	ui=m.region_menu
	d.merge({"water":true,"passive":0.,"event_id":0})
	d.variety=clampi(int(d.variety),0,5)
	d.branch=clampi(int(d.branch),-1,2)
	for key in d.orders.keys():
		var job=d.orders[key]
		if not key is int or key<8 or key>30 or not job is Dictionary or not job.has_all(["left","amount","variant"]):d.orders.erase(key)
func branch_text()->String:return "Выбрать" if d.branch<0 else SPEC[d.branch]
func note(n:int)->String:return NOTES[n-8]
func label(n:int)->String:return m.TYPES[n] if n<8 else ROWS[n-8][0]
func stock(n:int)->int:return c.available(n) if n<8 else int(d.stock.get(n,0))
func event_name(n:int)->String:return EVENTS[clampi(int(n/5)-1,0,5)]
func capacity()->int:return 5 if d.made.has(23) else 3
func base_rate(n:int)->int:return roundi(ROWS[n-8][6]*(1.25 if d.branch==2 else 1.)*[1.,2.5,4.][c.region])
func rate(n:int)->int:return roundi(base_rate(n)*g.edition.buildings.factor(n))
func input_cost(n:int)->int:
	var row:Array=ROWS[n-8]
	return ceili(base_rate(n)*int(row[4])*.66)
func tick(dt:float)->void:
	clock+=dt
	total_time+=dt
	if clock<.20:return
	var elapsed:=clock
	clock=0.
	if not d.orders.is_empty():
		for n in d.orders:
			var row:Dictionary=d.orders[n]
			if row.left<=0:continue
			row.left=maxf(0.,row.left-elapsed)
			m.dirty=true
			if row.left<=0:
				if ui.page=="Предприятие" and g.expansion.choice==n:ui.rebuild()
				elif not m.hud.modal_open():c.announce(label(n)+"   ·   Партия готова")
	if d.made.has(9) and d.water and not g.estate.inside and not g.expansion.world.active:
		d.passive+=elapsed
		if d.passive>=4.:
			d.passive=0.
			for b in g.bushes:
				if b.visible and b.age<b.REGROW and not b.watered:
					b.water()
					break
func spend(n:int,num:int)->void:
	if n<8:
		m.goods[n]-=num
	else:d.stock[n]=stock(n)-num
func save()->void:
	m.dirty=true
	m.save_game()
	ui.rebuild()
func start(n:int,buy:bool,silent:=false,delivered:=false)->void:
	if not g.expansion.unlocked(n) or not n in d.seen or d.orders.has(n) or d.orders.size()>=capacity() or n<8 or n>30:return
	var row:Array=ROWS[n-8]
	if buy:
		if m.money<input_cost(n):return
		m.change_money(-input_cost(n))
	elif not delivered:
		if stock(row[2])<row[3]:return
		spend(row[2],row[3])
	d.orders[n]={"left":float(row[5])*(.8 if d.branch==1 else 1.),"amount":row[4],"variant":d.variety}
	if silent:m.dirty=true
	else:
		m.audio.cue("wrap")
		save()
func collect(n:int,silent:=false)->void:
	if not d.orders.has(n) or d.orders[n].left>0:return
	var job:Dictionary=d.orders[n]
	d.orders.erase(n)
	d.stock[n]=stock(n)+int(job.amount)
	var first:bool=not d.made.has(n)
	d.made[n]=int(d.made.get(n,0))+1
	if n==22 and job.variant not in d.breed:
		d.breed.append(job.variant)
		c.change_gems(2)
	if n==17:g.valley.ranch.data.stock[5]+=4
	if first:
		c.change_gems(1)
		if n==15:g.valley.outlands.d.boat=true
		if n==16 and g.valley.outlands.d.vehicle<0:
			g.valley.outlands.d.vehicle=0
			g.valley.outlands.d.tune[0]=maxi(1,g.valley.outlands.d.tune[0])
		c.announce(g.expansion.title(n)+"   ·   Первая партия +1 💎")
	if silent:m.dirty=true
	else:
		m.audio.cue("coin")
		save()
func revenue(value:int)->void:
	m.change_money(value)
	c.on_revenue(value)
	m.audio.cue("coin")
func sell(n:int,qty:int)->void:
	if n<8 or n>30 or qty<1 or qty>stock(n):return
	spend(n,qty)
	revenue(rate(n)*qty)
	save()
func site(n:int)->void:
	var r:Array=ROWS[n-8]
	ui.info("Запас   ·   %s × %d     ·     %d монет за 1"%[label(n),stock(n),rate(n)],28)
	if n==9 and d.made.has(9):
		ui.button(ui.body,"Полив двора   ·   "+("Вкл" if d.water else "Выкл"),func():d.water=not d.water;save())
	if n==22:ui.button(ui.body,"Родители   ·   "+PAIRS[d.variety]+"   ›",ui.show_page.bind("Селекция"))
	if d.orders.has(n):
		var job:Dictionary=d.orders[n]
		if job.left>0:
			var text:Label=ui.info("",30)
			ui.task_readouts.append(func():text.text="Готовится   ·   %s × %d   ·   %d с"%[label(n),job.amount,ceili(job.left)])
		else:ui.button(ui.body,"Забрать   ·   "+label(n)+" × "+str(job.amount),collect.bind(n))
	elif d.orders.size()>=capacity():
		ui.info("Заняты все бригады. Заберите готовую продукцию в разделе «Все производства».",25)
	else:
		var action:Button=ui.button(ui.body,"",start.bind(n,false))
		var buy:Button=ui.button(ui.body,"",start.bind(n,true))
		ui.task_readouts.append(func():
			action.text="%s   ·   %s %d/%d\n%s × %d   ·   %d с"%[r[1],label(r[2]),stock(r[2]),r[3],label(n),r[4],ceili(r[5]*(.8 if d.branch==1 else 1.))]
			action.disabled=stock(r[2])<r[3]
			buy.text="Купить сырьё и запустить   ·   %d монет"%input_cost(n)
			buy.disabled=m.money<input_cost(n))
		if r[2]>=8:ui.button(ui.body,"К поставщику   ·   "+g.expansion.title(r[2]),g.expansion.open_site.bind(r[2]))
		else:ui.button(ui.body,"Проверить склад",ui.show_page.bind("Запасы"))
	if stock(n)>0:
		var story=g.edition.story
		var idx:int=story.chapter()
		if not c.guild.finished() and story.NEED[idx].has(n) and not story.needs_run(n):
			var due:int=story.NEED[idx][n]-story.sent(idx,n)
			if due>0:
				ui.button(ui.body,"Передать в заказ главы   ·   "+label(n)+" × "+str(mini(due,stock(n))),story.deliver.bind(idx,n))
				ui.button(ui.body,"Проверить весь заказ",story.open.bind(idx))
		ui.button(ui.body,"Продать 1   ·   %d монет"%rate(n),sell.bind(n,1))
		if stock(n)>1:ui.button(ui.body,"Продать все   ·   %d монет"%(rate(n)*stock(n)),sell.bind(n,stock(n)))
	if n in [15,16,17]:ui.button(ui.body,["К пирсу","В гараж","На пастбище"][n-15],go_valley.bind(n))
	if n==18:ui.button(ui.body,"Цены и спрос",ui.show_page.bind("Цены и спрос"))
	if n in [23,24,25,26,27,29]:ui.button(ui.body,"Заказы края",ui.show_page.bind("Заказы края"))
func go_valley(n:int)->void:
	g.expansion.exit_world()
	g.valley.start(4 if n==15 else (5 if n==16 else 1))
	if n!=17:g.valley.aim(g.valley.outlands.points["pier" if n==15 else "garage"])
func branch(i:int)->void:
	if not c.free or i<0 or i>2 or i==d.branch:return
	if d.branch>=0:
		if m.money<500:return
		m.change_money(-500)
	d.branch=i
	save()
func can(need:Dictionary)->bool:
	for k in need:
		if stock(k)<need[k]:return false
	return true
func offer(need:Dictionary)->int:
	var value:=0
	for k in need:value+=rate(k)*need[k]
	return roundi(value*1.50)
func ship(i:int)->void:
	var need:Dictionary=DEALS[i]
	if not g.expansion.unlocked(need.keys().max()) or not can(need):return
	for k in need:spend(k,need[k])
	revenue(offer(need))
	d.batch+=1
	c.change_gems(1)
	save()
func deliver(step:int,k:int)->void:
	if not g.expansion.unlocked(step) or step in d.cups:return
	var task:Dictionary=NEED[int(step/5)-1]
	if not task.has(k):return
	if not d.events.has(step):d.events[step]=[]
	if k in d.events[step] or stock(k)<task[k]:return
	spend(k,task[k])
	d.events[step].append(k)
	if d.events[step].size()==task.size():
		d.cups.append(step)
		c.change_gems(4+int(step/5))
		revenue(step*100*(c.region+1))
		c.celebration=5.
		c.announce(event_name(step)+"   ·   Кубок получен!")
	save()
func cross(i:int)->void:
	if i<0 or i>=HYBRIDS.size():return
	d.variety=i
	m.dirty=true
	m.save_game()
	ui.back()
func inventory_line(need:Dictionary)->String:
	var result:=PackedStringArray()
	for k in need:result.append("%s %d/%d"%[label(k),stock(k),need[k]])
	return "  ·  ".join(result)
func page(name:String)->void:
	match name:
		"Селекция":
			ui.info("Питомник сортов   ·   %d/6"%d.breed.size(),30)
			ui.info("Выберите пару и вырастите партию. Каждый новый сорт появится у лаборатории и дворца и принесёт 2 кристалла.")
			for i in HYBRIDS.size():
				ui.button(ui.body,PAIRS[i]+"\n"+(HYBRIDS[i]+"   ✓" if i in d.breed else "Новый сорт"),cross.bind(i))
		"Специализация":
			ui.info("Текущая   ·   "+branch_text(),30)
			ui.info("Первая специализация бесплатна. Смена стоит 500 монет. Выбор действует только на этой ферме.")
			for i in SPEC.size():
				ui.button(ui.body,SPEC[i]+"\n"+HELP[i],branch.bind(i)).disabled=d.branch==i or (d.branch!=-1 and m.money<500)
		"Производства":
			ui.info("Бригады районов   ·   %d/%d занято"%[d.orders.size(),capacity()],30)
			ui.button(ui.body,"Заказы края   ·   Готово %d"%d.batch,ui.show_page.bind("Заказы края"))
			var ids:Array=d.orders.keys()
			for i in range(8,31):
				if g.expansion.unlocked(i) and i not in ids:ids.append(i)
			for n in ids:order_button(n)
		"Заказы края":
			ui.info("Соберите набор и получите в полтора раза больше обычной цены и 1 кристалл. Нажмите на название товара, чтобы открыть предприятие.",25)
			for i in DEALS.size():
				var bill:Dictionary=DEALS[i]
				if not g.expansion.unlocked(bill.keys().max()):continue
				ui.info(STORES[i]+"   ·   %d монет"%offer(bill),29)
				for k in bill:ui.button(ui.body,"%s    %d/%d   ›"%[label(k),stock(k),bill[k]],g.expansion.open_site.bind(k))
				ui.button(ui.body,"Сдать комплект",ship.bind(i)).disabled=not can(bill)
			if not g.expansion.unlocked(9):ui.info("Первый заказ откроется на 9 уровне.")
		"Праздник уровня":
			ui.info("Кубки   ·   %d/6"%d.cups.size(),30)
			ui.info("Для каждого праздника подготовьте три поставки. Срока нет. Награду можно получить один раз за сезон.",24)
			for i in 6:
				var step:=(i+1)*5
				ui.info("%d   ·   %s"%( [step,event_name(step)] ),28)
				if step in d.cups:ui.info("Кубок получен   ✓",23);continue
				if not g.expansion.unlocked(step):ui.info("Откроется на уровне %d"%step,23);continue
				var bill:Dictionary=NEED[i]
				ui.info("Награда   ·   %d монет   ·   %d 💎"%[step*100*(c.region+1),5+i])
				for k in bill:
					var done:bool=k in d.events.get(step,[])
					var btn:Button=ui.button(ui.body,"",deliver.bind(step,k))
					event_row(btn,done,k,bill[k],step)
					if not done and k>=8:ui.button(ui.body,"Открыть   ·   "+g.expansion.title(k),g.expansion.open_site.bind(k))
func event_row(b:Button,done:bool,k:int,qty:int,step:int)->void:
	ui.task_readouts.append(func():
		b.text=label(k)+("   ✓" if done else "   ·   Сдать %d/%d"%[stock(k),qty])
		b.disabled=done or stock(k)<qty)
func order_button(n:int)->void:
	var b:Button=ui.button(ui.body,"",g.expansion.open_site.bind(n))
	ui.task_readouts.append(func():
		var status:="На складе %d"%stock(n)
		if d.orders.has(n):status="Готово" if d.orders[n].left<=0 else "%d с"%ceili(d.orders[n].left)
		b.text="%s   ·   %s\n%s"%[g.expansion.title(n),label(n),status])
