extends RefCounted
const Shortcuts=preload("res://scripts/business_links24.gd")
## Compact cards built with the same touch targets as the campaign menu.
const TRADE:={"Экономика":"Обзор","Цены и спрос":"Цены","Оптовики":"Опт","Банк":"Банк","Отчёт":"Отчёт"}
const CREAM:=Color("#1c463c")
const MUTED:=Color("#506454")
const GOLD:=Color("#73411f")
const MINT:=Color("#28705a")
const ROSE:=Color("#ffb9aa")
const REGIONS:=["Дворик","Остров","Оранжерея"]
const ADJUST:=["−20%","База","+20%","+40%"]
const AMOUNTS:=[100,1000,5000]
var g
var ui
var e:
	get:return g.expansion.economy
var m:
	get:return g.market
var d:
	get:return e.data
var net:
	get:return e.group

func text(s:String,points:=26,col:=CREAM)->Label:
	var t:Label=ui.info(s,points)
	t.add_theme_color_override("font_color",col)
	return t
func note(s:String)->Label:return text(s,24,MUTED)
func title(s:String)->Label:return text(s,32,GOLD)
func watch(node,update:Callable)->void:
	var cb:=func():
		if is_instance_valid(node):update.call(node)
	cb.call()
	ui.task_readouts.append(cb)
func row()->HBoxContainer:
	var bar:=HBoxContainer.new()
	bar.add_theme_constant_override("separation",10)
	ui.body.add_child(bar)
	return bar
func link(label:String,to:String)->Button:
	return ui.button(ui.body,label,ui.show_page.bind(to))
func chip(parent:Control,s:String,action:Callable,on:=false)->Button:
	var b:=Shortcuts.action(ui,parent,s,action,on)
	b.custom_minimum_size.y=106.
	return b
func live_message()->void:
	watch(text("",26,MINT),func(t):
		t.visible=not e.flash.is_empty()
		t.text=e.flash)
func wallet(with_notice:=true)->void:
	watch(text("",27,GOLD),func(t):
		t.text="Кошелёк   %d ●     ·     В казне   %d ●"%[m.money,m.treasury.amount])
	if with_notice:live_message()
func reset_selection()->void:
	if m.shops[e.sku].open:return
	for i in m.shops.size():
		if m.shops[i].open:
			e.sku=i
			return

func show_panel(game,host,page:String)->void:
	g=game
	ui=host
	reset_selection()
	if page=="Империя":
		hub()
		return
	if page!="Экономика":
		Shortcuts.peers(ui,TRADE if e.available() else {"Экономика":"Обзор","Отчёт":"Отчёт"})
	wallet(false)
	if page in ["Банк","Цены и спрос","Оптовики"] and not e.available():
		ui.tip17("Откроется на уровне 2","Сейчас собирайте цветы и продавайте их в лавке. Заработанные монеты ждут вас в казне.","shop")
		link("Цель уровня","Кампания")
		return
	match page:
		"Экономика":overview()
		"Цены и спрос":shop()
		"Оптовики":trade()
		"Банк":savings()
		"Отчёт":report()
	# Notices must not shift a payment or withdrawal button mid-tap.
	live_message()
func overview()->void:
	if not e.available():
		ui.tip17("Заработок на ферме","Продавайте цветы у прилавка. Чтобы получить монеты, подойдите к казне. Цены, опт и вклад откроются на втором уровне.","shop")
		ui.primary17("Моя цель",ui.show_page.bind("Кампания"))
		var reports:=Shortcuts.row(ui.body)
		Shortcuts.peer(ui,reports,"Отчёт о доходах","Отчёт",TRADE)
		Shortcuts.link(ui,reports,"Итоги дня","Сводка дня")
		return
	watch(text("",29),func(t):
		var today:Dictionary=d.record
		t.text="Сегодня   ·   Получено %d монет   ·   Расходы %d"%[today.inflow,today.expense])
	var top:=Shortcuts.row(ui.body)
	Shortcuts.peer(ui,top,"Цены и спрос\nНастроить лавки","Цены и спрос",TRADE)
	Shortcuts.peer(ui,top,"Оптовики\nПродать со склада","Оптовики",TRADE)
	var more:=Shortcuts.row(ui.body)
	Shortcuts.peer(ui,more,"Банк\nВклад под 2% в день","Банк",TRADE)
	Shortcuts.peer(ui,more,"Отчёт\nДоходы и расходы","Отчёт",TRADE)
	if e.unlocked():link("Империя   ·   Земля и магазины","Империя")
	var balance:=text("",27,MINT)
	watch(balance,func(t):
		var deal:Dictionary=d.contract
		t.text="На вкладе %d монет"%e.bank.fund
		if not deal.is_empty():t.text+="   ·   Опт   %s %d/%d"%[m.TYPES[deal.sku],deal.done,e.TERMS[deal.type]])
	if not m.campaign.free:
		note("До уровня 8 город платит зарплату работникам. Потом вы сможете назначить премии.")
		return
	title("Оплата труда")
	if m.workers.is_empty():
		note("Наймите первого работника, чтобы выбрать условия оплаты.")
		link("Управление бригадой","Команда")
		return
	watch(text(""),func(t):
		t.text="Команда   %d чел.    ·    Ставка   %d%%\nК утру начислено   %d ●"%[m.workers.size(),e.salary_pct(),floori(d.record.bills*.01)])
	ui.button(ui.body,"Зарплату платит   ·   "+("Ферма" if d.payroll else "Город"),e.toggle_payroll)
	note("Если платит город, ферма покрывает только выбранные премии. Переключение не меняет уже начисленную сумму.")
	ui.button(ui.body,"Премии   ·   "+("Вкл" if d.premiums else "Выкл"),e.toggle_bonus)
	note("Премии сокращают время выбора покупки на 24% и прибавляют 6 п. п. к ставке. Новая ставка действует только на будущие продажи.")
	note("Расчёт на рассвете. Списываются только деньги сверх 500 монет. Остаток зарплаты платит город.")

func shop()->void:
	var k:int=e.sku
	ui.tip17("Цена в лавке «%s»"%m.TYPES[k],"Скидка привлекает больше гостей. Наценка приносит больше монет за товар, но гостей может стать меньше.","shop")
	var band:=row()
	for i in 4:chip(band,ADJUST[i],e.change_policy.bind(k,i),e.policy(k)==i)
	watch(text(""),func(t):
		t.text="Цена за 1 шт.   %d → %d мон.   ·   Спрос %d%%\nРейтинг %d/100   ·   Покупок %d"%[m.PRICES[k],e.price(k,m.PRICES[k]),e.demand(k),e.rating(k),d.counts[k]])
	title("Выберите лавку")
	var shops:HBoxContainer
	var count:=0
	for i in 8:
		if not m.shops[i].open:continue
		if count%2==0:shops=row()
		var b:=chip(shops,"",e.select.bind(i),i==k)
		var j:int=i
		watch(b,func(bttn):
			bttn.text="%s   ·   %s\nСпрос %d%%   ·   ★ %d"%[m.TYPES[j],ADJUST[e.policy(j)],e.demand(j),e.rating(j)])
		count+=1
	note("Спрос меняется четыре раза в день. Если гость ушёл без покупки, рейтинг лавки снижается. Цены указаны до сезонных и региональных бонусов.")
func selector()->void:
	var current:HBoxContainer
	var id:=0
	for k in 8:
		if not m.shops[k].open:continue
		if id%3==0:current=row()
		chip(current,m.TYPES[k],e.select.bind(k),e.sku==k)
		id+=1
func trade()->void:
	var deal:Dictionary=d.contract
	var k:int=e.sku if deal.is_empty() else deal.sku
	if deal.is_empty():
		title("Что продать со склада?")
		note("Выберите товар. Разовая продажа сразу приносит монеты. Договор выгоднее, но потребует нескольких поставок.")
		selector()
	else:title(e.OFFERS[deal.type])
	watch(text(""),func(t):
		t.text="%s     ·     Свободно %d из %d"%[m.TYPES[k],m.retail_stock(k),m.goods[k]])
	if not deal.is_empty():
		var kind:int=deal.type
		var n:int=e.amount(k,kind)
		text("Поставлено   %d/%d    ·    По %d шт.\nЗа партию   %d ●    ·    Бонус в конце   %d ● и %d 💎"%[deal.done,e.TERMS[kind],n,e.quote(k,kind),e.quote(k,kind),kind])
		ship_control(k,kind)
		note("Между партиями проходит 45 секунд. Срока сдачи нет. Оплаченные поставки останутся у покупателя.")
		link("Запасы и резервы","Запасы")
		ui.button(ui.body,"Отменить оставшиеся поставки",e.cancel)
		return
	ship_control(k,0)
	title("Постоянные покупатели")
	for kind in [1,2]:
		var quote:int=e.quote(k,kind)
		var label:="%s    ·    %d партий по %d шт.\nЗаключить договор    ·    всего %d ● и %d 💎"%[e.OFFERS[kind],e.TERMS[kind],e.amount(k,kind),quote*(e.TERMS[kind]+1),kind]
		var sign:Button=ui.button(ui.body,label,e.start_contract.bind(k,kind))
		watch(sign,func(b):
			b.disabled=d.cooldown>0.
			b.text=label+("\nСледующая партия через %d с"%ceili(d.buyer_wait[kind]) if d.buyer_wait[kind]>0. else ""))
	note("За последнюю партию договора платят вдвое. Отгрузка вручную, только со склада. Резерв фермы не расходуется. Поставка идёт в выручку уровня.")
	link("Запасы и резервы","Запасы")
func ship_control(k:int,kind:int)->void:
	var n:int=e.amount(k,kind)
	var b:Button=ui.button(ui.body,"",e.send.bind(k,kind))
	watch(b,func(btn):
		var remaining:float=d.cooldown if kind==0 or d.contract.is_empty() else d.contract.left
		var need:int=n-m.retail_stock(k)
		btn.disabled=remaining>0 or need>0
		var action:="Разовая продажа" if kind==0 else "Отгрузить"
		if remaining>0.:action="Следующая партия через %d с"%ceili(remaining)
		elif need>0:action="Не хватает %d шт."%need
		var final_batch:bool=kind>0 and not d.contract.is_empty() and d.contract.done+1==e.TERMS[kind]
		btn.text="%s    ·    %d шт.    ·    +%d ●"%[action,n,e.quote(k,kind)*(2 if final_batch else 1)])
func savings()->void:
	title("Накопительный счёт")
	watch(text("",31),func(t):
		t.text="%s    ·    %d ●\nК рассвету накоплено   %.2f ●"%[REGIONS[m.campaign.region],e.bank.fund,e.bank.accrued])
	note("За полный игровой день каждые 100 монет приносят 2 монеты. Снять вклад можно в любой момент.")
	title("Пополнить")
	var band:=row()
	for n in AMOUNTS:
		var value:int=n
		var b:=chip(band,"+%d"%n,e.move_bank.bind(n))
		watch(b,func(btn):btn.disabled=m.money<value or e.bank.fund+value>e.MAX_BANK)
	var maximum:Button=ui.button(ui.body,"",func():e.move_bank(e.deposit_max()))
	watch(maximum,func(b):
		b.disabled=e.deposit_max()==0
		b.text="Внести %d ●   ·   Оставить минимум 30 ●"%e.deposit_max())
	title("Снять")
	var out:=row()
	for n in AMOUNTS:
		var value:int=n
		var b:=chip(out,"−%d"%n,e.move_bank.bind(-n))
		watch(b,func(btn):btn.disabled=e.bank.fund<value)
	var all_money:Button=ui.button(ui.body,"Снять весь вклад",func():e.move_bank(-int(e.bank.fund)))
	watch(all_money,func(b):b.disabled=e.bank.fund<1)
	note("Проценты за всё время   %d ●\nНа каждой ферме свой вклад. Он сохраняется после смены сезона. Проценты идут на сумму до 100 000 монет."%e.bank.earned)
func detail_day(a:Dictionary)->String:
	var profit:int=a.inflow-a.expense+a.interest
	return ("День %d     ·     Итог   %+d ●\nПоступления      +%d ●\nРасходы      −%d ●\nПроценты по вкладу      +%d ●"%[a.day+1,profit,a.inflow,a.expense,a.interest])
func report()->void:
	title("Сегодня")
	watch(text("",29),func(t):t.text=detail_day(d.record))
	watch(text("",25),func(t):
		var a:Dictionary=d.record
		t.text="Чеки лавок   %d шт.    ·    %d ●\nОптовикам   %d ●    ·    От сети   %d ●\nФонд оплаты к утру   %d ●"%[a.orders,a.till,a.bulk,a.dividend,floori(a.bills*.01)])
	note("Поступления учитываются при получении монет из казны. Переводы между вкладом и кошельком не входят в доход. Зарплата списывается на рассвете.")
	title("Последние 7 дней")
	watch(text("",26),func(t):
		var lines:=PackedStringArray()
		for a in d.reports:lines.append("День %d    ·    +%d    −%d    ·    Итог %+d ●"%[a.day+1,a.inflow,a.expense,a.inflow-a.expense+a.interest])
		t.text="Первый отчёт появится завтра утром." if lines.is_empty() else "\n".join(lines))
	watch(note(""),func(t):
		t.visible=not d.reports.is_empty()
		if t.visible:
			var a:Dictionary=d.reports[0]
			t.text="Вчера из расходов на зарплаты ушло %d ●. Город добавил %d ●. Проценты на счёте +%d ●."%[a.salary,a.aid,a.interest])
	link("Показатели и простои","Сводка дня")

func hub()->void:
	title("Торговая сеть")
	if not e.unlocked():
		text("Завершите 30 уровней хотя бы на одной ферме.")
		note("В финале можно построить особняк, открыть магазины в нескольких регионах, нанять управляющих и участвовать в кубке.")
		link("Путь фермы","Путь фермы")
		return
	wallet()
	link("Компания   ·   Имя, филиалы и сад","Компания")
	for site in [31,32,33,34]:
		var idx:int=site
		var btn:Button=ui.button(ui.body,"",g.expansion.open_site.bind(site))
		watch(btn,func(b):
			var line:=""
			match idx:
				31:line="%s   ·   %d/5"%[e.ESTATE[net.house],net.house]
				32:line="Земля в собственности   ·   %d/9"%total(net.land)
				33:line="Магазинов %d   ·   В кассах %d ●"%[total(net.stores),total(net.cash)]
				34:line=cup_title()
			b.text=g.expansion.title(idx)+"\n"+line)
	link("Сменить ферму","Экспедиции")
	note("Поездки между регионами не прерывают турнир. Управляющие ведут дела в ваше отсутствие.")
func total(arr:Array)->int:
	var count:=0
	for n in arr:count+=int(n)
	return count
func site_page(game,host,site:int)->void:
	g=game
	ui=host
	# Each property already shows the purchase result. A temporary message
	# above the next offer would move it twice, on arrival and on expiry.
	wallet(site==34)
	if not e.target(e.office_region):e.office_region=m.campaign.region
	match site:
		31:manor()
		32:land()
		33:chain()
		34:competition()
	link("Вернуться к бизнесу","Империя")
func manor()->void:
	link("Загородный сад   ·   Редкие сорта","Загородный сад")
	title("%s   ·   %d/5"%[e.ESTATE[net.house],net.house])
	note("Каждая ступень особняка прибавляет 5%% базовой прибыли ко всем магазинам сети. Сейчас +%d%%."%(net.house*5))
	if net.house<5:
		offer(m.campaign.region,31,"Построить   ·   "+e.ESTATE[net.house+1])
	for i in range(1,6):
		if i<=net.house:text("✓   "+e.ESTATE[i],26,MINT)
		elif i>net.house+1:note("%d   ·   %s    ·    %d ●"%[i,e.ESTATE[i],e.ESTATE_COST[i-1]])
func region_row()->void:
	var band:=row()
	for i in 3:
		var b:=chip(band,REGIONS[i],e.set_office.bind(i),i==e.office_region)
		b.disabled=not e.target(i)
	if not m.campaign.profile.unlocked.all(func(ok):return ok):note("Для доступа к другим регионам посетите их через «Мои фермы».")
func offer(id:int,site:int,label:String)->void:
	var due:int=e.realty_cost(id,site)
	if due<1:return
	var buy:Button=ui.button(ui.body,"%s    ·    %d ●"%[label,due],func():
		if due==e.realty_cost(id,site):e.buy(id,site))
	watch(buy,func(b):b.disabled=m.money<due)
func land()->void:
	region_row()
	var id:int=e.office_region
	title(m.campaign.REGIONS[id])
	text("Участки   %d/3    ·    Застроено   %d"%[net.land[id],net.stores[id]])
	if net.land[id]<3:offer(id,32,"Купить участок")
	else:text("✓ Вся земля в собственности",26,MINT)
	ui.button(ui.body,"К магазинам сети",g.expansion.open_site.bind(33))
	note("На одном участке помещается один магазин. Земля оплачивается из кошелька текущей фермы. Участки сохраняются в следующем сезоне.")
func chain()->void:
	region_row()
	var id:int=e.office_region
	title(m.campaign.REGIONS[id])
	text("Магазины   %d/3    ·    Свободно участков   %d"%[net.stores[id],net.land[id]-net.stores[id]])
	if net.land[id]>net.stores[id]:offer(id,33,"Открыть магазин")
	elif net.land[id]<3:ui.button(ui.body,"Получить землю под магазин",g.expansion.open_site.bind(32))
	else:
		# Do not move the paid manager action under the last shop tap.
		var done:=text("✓   Все магазины открыты",26,MINT)
		done.custom_minimum_size.y=89
		done.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	if net.stores[id]>0:
		if not net.manager[id]:offer(id,35,"Нанять управляющего   ·   "+e.MANAGERS[id])
		else:text("Управляет "+e.MANAGERS[id],26,MINT)
		note("Управляющий даёт +40% к базовой прибыли и ведёт торговлю, пока вы в другом регионе.")
	if net.manager[id]:
		if e.balance(id)>=0:
			watch(text("",26,MINT),func(t):t.text="Кошелёк фермы  ·  %s    %d ●"%[REGIONS[id],e.balance(id)])
			ui.button(ui.body,"Перевод на местную ферму   ·   "+("Вкл" if net.remit[id] else "Выкл"),e.automatic.bind(id))
			note("Автоперевод направляет всю кассу и новые доходы на ферму этого региона, даже во время поездок.")
		else:note("Посетите ферму, чтобы открыть местный счёт.")
	title("Кассы сети")
	for i in 3:
		if not e.target(i) or net.stores[i]==0:continue
		var j:int=i
		var money:Button=ui.button(ui.body,"",e.collect.bind(j))
		watch(money,func(b):
			var msg:="Нужен управляющий"
			if net.cash[j]>=e.capacity(j):msg="Касса заполнена"
			elif e.dividend(j)>0:msg="+%d ● через %d с"%[e.dividend(j),ceili(e.CHAIN_TIME-net.time[j])]
			b.disabled=net.cash[j]==0
			b.text="%s    ·    %s\n"%[REGIONS[j],msg]
			b.text+=("Автоперевод на ферму" if net.remit[j] and e.balance(j)>=0 else "Забрать %d из %d ●"%[net.cash[j],e.capacity(j)]))
	live_message()
	note("Сеть закупает товары у местных поставщиков. Раз в минуту игры магазин приносит чистую прибыль и хранит до 3 600 монет. Кассы доступны из любого региона.")
func cup_title()->String:
	if e.running():return "До финиша %d с   ·   Очки  %d"%[ceili(net.contest.time),net.contest.score]
	if net.contest.is_empty():return "Первый кубок"
	return "Место %d/4   ·   Очки  %d"%[net.contest.rank,net.contest.score]
func competition()->void:
	watch(title(""),func(t):t.text=cup_title())
	var cup:Dictionary=net.contest
	if not cup.is_empty():
		watch(text("",27),func(t):
			var board:=[["Вы",cup.score]]
			for i in 3:
				var a:Dictionary=cup.agents[i]
				board.append([e.TEAMS[i]+"  ·  "+m.TYPES[a.focus],a.points])
			board.sort_custom(func(a,b):return a[1]>b[1] or (a[1]==b[1] and a[0]=="Вы" and b[0]!="Вы"))
			var lines:=PackedStringArray()
			for i in board.size():lines.append("%d.   %s    ·    %d"%[i+1,board[i][0],board[i][1]])
			t.text="Товар кубка    ·    "+m.TYPES[cup.target]+"\n"+"\n".join(lines))
		var claim:Button=ui.button(ui.body,"",e.claim_contest)
		watch(claim,func(b):
			b.visible=not e.running() and not cup.paid
			if b.visible and cup.rank>0:b.text="Забрать приз    ·    %d ● и %d 💎"%[e.PRIZES[cup.rank-1],e.GEMS[cup.rank-1]])
		var home:Button=ui.button(ui.body,"К лавкам на ферме",g.expansion.back_home)
		watch(home,func(b):b.visible=e.running())
	var start:Button=ui.button(ui.body,"Начать кубок   ·   120 с",e.start_contest)
	watch(start,func(b):b.visible=cup.is_empty() or cup.paid)
	note("Кубков %d    ·    Побед %d    ·    Рекорд %d"%[net.cup,net.won,net.best])
	note("Продайте больше соперников. За чек в лавке даётся 1 очко, за оптовую партию 4. Первый заказ каждого вида даёт ещё 4 очка, товар кубка добавляет 1 очко за заказ.")
	note("Первое место приносит 1 800 монет и 8 кристаллов. Без продаж призов нет. Заходите на ферму после старта или включите смену для торговли из другого района.")
	link("Поставки оптом","Оптовики")
