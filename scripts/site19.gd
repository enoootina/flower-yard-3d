extends RefCounted
const Shortcuts=preload("res://scripts/business_links24.gd")
## A visited enterprise presents the next batch first. Sales, travel and
## upgrades keep their original controllers, outside the production path.
const Paper=preload("res://scripts/paper17.gd")
const Card=preload("res://scripts/lesson18.gd")

static func benefit(x,n:int)->String:
	match n:
		8:return "Саженцы нужны для автополива. Из одного получатся три капельные ленты."
		9:
			if not x.data.made.has(9):return "Первая партия включит капельный полив. Каждые 4 с он поливает один куст во дворе."
			return "Капельные ленты нужны для выращивания яблок на плантации."
		23:return "После первой партии одновременно смогут работать пять бригад вместо трёх."
	return x.works.note(n)

# Follow the path that sent the player here. Returning never starts work,
# spends the new stock or dispatches the truck without another tap.
static func follow_up(x,n:int)->Dictionary:
	if not x.data.made.has(n):return {}
	var w=x.works
	var available:int=w.stock(n)
	var ui=x.ui
	var level:int=x.c.guild.number()
	var story=x.g.edition.story
	var target:=0
	var back:=false
	if not x.sites19.is_empty():
		var prev:int=x.sites19.back()
		if prev>=8 and prev<=30 and w.ROWS[prev-8][2]==n:
			target=prev
			back=true
	elif not ui.trail.is_empty() and ui.trail.back().name=="Автомаршруты":
		var f=x.g.edition.cargo
		if f.visited(f.destination) and f.source(f.destination,f.sale)==n:
			if available<f.reserve+f.per_batch(f.destination,f.sale):return {}
			return {"caption":"Вернуться к маршруту","detail":"Груз готов. Проверьте маршрут и отправьте водителя.","back":true,"target":0}
	if target==0 and level>=8 and level<=30 and story.needs_run(level) and w.ROWS[level-8][2]==n:
		target=level
	if target!=0:
		var need:int=w.ROWS[target-8][3]
		if available<need:return {}
		var caption:String="К автополиву" if target==9 else "К производству   ·   "+x.title(target)
		var detail:="Сырья хватает для следующей партии."
		if target==9:detail="Саженцы готовы. Из одного получатся три капельные ленты."
		return {"caption":caption,"detail":detail,"back":back,"target":target}
	if level==n and not x.c.guild.finished():
		if level%5==0 and story.remaining(n)>0:return {}
		var detail:="Первая партия готова. Посмотрите, что осталось сделать на уровне."
		if level%5==0:detail="Этот товар передан в заказ главы. Проверьте остальные цели уровня."
		if n==9 and x.data.water:detail="Капельный полив включён. Каждые 4 с он поливает один куст во дворе."
		return {"caption":"К цели уровня","detail":detail,"back":false,"target":0}
	return {}

static func proceed(x,n:int,step:Dictionary)->void:
	if x.choice!=n or x.ui.page!="Предприятие" or x.details19:return
	if follow_up(x,n)!=step:
		x.ui.rebuild()
		return
	if step.back:x.ui.back()
	elif step.target>0:x.open_site(step.target)
	else:x.ui.show_page("Кампания")

static func render(x)->void:
	var ui=x.ui
	var n:int=x.choice
	if x.details19:
		extras(x,n)
		Card.fit_actions(ui)
		return
	var w=x.works
	var r:Array=w.ROWS[n-8]
	var seconds:=ceili(r[5]*(.8 if x.data.branch==1 else 1.))
	var step:={} if x.data.orders.has(n) else follow_up(x,n)
	var again:=not step.is_empty()
	var story=x.g.edition.story
	var chapter:int=story.chapter()
	var due:int=story.remaining(n)
	var send:int=mini(w.stock(n),due) if not story.needs_run(n) else 0
	var finale:bool=due>0 and n%5==0 and x.c.guild.number()==n and not again and not x.data.orders.has(n)
	var card:=Card.panel(ui.body,Paper.PINE,Color("#103c2d"))
	var line:=Card.row(card)
	Card.text(line,"%s × %d"%[w.label(n),r[4]],34,Card.LIGHT,true)
	var stock:=Card.text(line,"",26,Card.GOLD,true)
	stock.size_flags_horizontal=Control.SIZE_SHRINK_END
	stock.autowrap_mode=TextServer.AUTOWRAP_OFF
	var detail:String=step.detail if again else benefit(x,n)
	if finale:
		detail="Заказ главы   ·   Передано %d из %d. "%[story.sent(chapter,n),story.NEED[chapter][n]]
		if send>0:detail+="На складе есть товар для отправки."
		else:
			var batches:=ceili(float(due)/r[4])
			detail+="Осталось изготовить %d шт. (%s)."%[due,"1 партия" if batches==1 else "%d партии"%batches]
	Card.text(card,detail,27,Card.MINT)
	ui.task_readouts.append(func():stock.text="В запасе %d"%w.stock(n))
	if again:ui.primary17(step.caption+"   ›",proceed.bind(x,n,step)).name="SiteNext"
	var ship:="Передать в заказ главы   ·   %s × %d"%[w.label(n),send]
	if finale and send>0:
		ui.primary17(ship,story.deliver.bind(chapter,n)).name="ChapterShip"
		again=true
	var linked_to_jobs:=false
	var linked_to_driver:=false
	if x.data.orders.has(n):
		pending(x,n,seconds)
		linked_to_jobs=x.data.orders[n].left>0
	elif x.g.edition.cargo.incoming(n)>=0:
		var fleet=x.g.edition.cargo
		var driver:int=fleet.incoming(n)
		var shipping:=Card.panel(ui.body,Color("#e1efd9"),Paper.LINE)
		var cargo:=Card.text(shipping,"",28,Paper.INK,true)
		ui.task_readouts.append(func():
			if fleet.incoming(n)==driver:cargo.text=fleet.shipment(driver))
		Card.text(shipping,"Водитель сам запустит производство. Покупать сырьё не нужно.",26,Paper.INK)
		var inspect:Button=ui.primary17("Посмотреть доставку",fleet.show_driver.bind(driver))
		emphasize(inspect,not again)
		linked_to_driver=true
	elif x.data.orders.size()>=w.capacity():
		ui.tip17("Все бригады заняты","Заберите готовую партию на другом предприятии, чтобы освободить бригаду.","crew")
		var list:Button=ui.primary17("Все производства",ui.show_page.bind("Производства"))
		emphasize(list,not again)
		linked_to_jobs=true
	else:
		prepare(x,n,r,seconds,again)
	if n==9 and x.data.made.has(9):
		ui.button(ui.body,"Полив двора · 1 куст за 4 с · "+("Вкл" if x.data.water else "Выкл"),func():x.data.water=not x.data.water;w.save())
	if n==22:
		ui.button(ui.body,"Родители   ·   "+w.PAIRS[x.data.variety]+"   ›",ui.show_page.bind("Селекция"))
	if send>0 and not finale:ui.button(ui.body,ship,story.deliver.bind(chapter,n))
	# The common actions live beside the batch. Keep full selling and map
	# controls in the details sheet to avoid an accidental bulk sale.
	if w.stock(n)>0:
		var quote:int=w.rate(n)
		var quick:=Shortcuts.row(ui.body)
		var sale:=Shortcuts.action(ui,quick,"Продать 1   ·   +%d мон."%quote,func():
			if ui.page=="Предприятие" and x.choice==n and w.rate(n)==quote and w.stock(n)>story.remaining(n):w.sell(n,1))
		sale.name="SellSpare"
		ui.task_readouts.append(func():
			sale.disabled=w.stock(n)<=story.remaining(n)
			sale.text="Для заказа главы" if sale.disabled else "Продать 1   ·   +%d мон."%quote)
		if not linked_to_jobs:Shortcuts.link(ui,quick,"Все производства","Производства")
	if not linked_to_driver:x.g.edition.cargo.site_link(ui,n)
	var more:Button=ui.button(ui.body,"Ещё   ·   Продажа, улучшения и поездка   ›",func():
		x.details19=true
		ui.scroll.scroll_vertical=0
		ui.rebuild())
	more.name="SiteMore"
	Card.fit_actions(ui)

static func pending(x,n:int,seconds:int)->void:
	var ui=x.ui
	var w=x.works
	var job:Dictionary=x.data.orders[n]
	if job.left<=0:
		ui.tip17("Партия готова","Заберите товар на склад предприятия. Оттуда его можно продать или передать в заказ.","box")
		ui.primary17("Забрать   ·   %s × %d"%[w.label(n),job.amount],w.collect.bind(n)).name="SitePrimary"
		return
	var box:=Card.panel(ui.body,Color("#e1efd9"),Color("#bbd7b4"))
	var time:=Card.text(box,"",31,Paper.INK,true)
	var progress:=ProgressBar.new()
	var duration:=maxf(float(job.left),float(job.get("duration",seconds)))
	progress.max_value=duration
	progress.show_percentage=false
	progress.custom_minimum_size.y=17
	progress.add_theme_stylebox_override("background",Paper.box(Color("#b8d7b6"),Paper.LEAF,9,0,0))
	progress.add_theme_stylebox_override("fill",Paper.box(Paper.LEAF,Paper.PINE,9,0,0))
	box.add_child(progress)
	var note:="Можно уйти. Вернитесь за товаром, когда партия будет готова."
	if job.has("carrier"):note="Водитель сам заберёт партию на склад предприятия."
	Card.text(box,note,26,Paper.INK)
	ui.task_readouts.append(func():
		time.text="До готовности   ·   %d с"%ceili(job.left)
		progress.value=duration-job.left)
	ui.button(ui.body,"Все производства   ›",ui.show_page.bind("Производства"))

static func prepare(x,n:int,r:Array,seconds:int,again:bool)->void:
	var ui=x.ui
	var w=x.works
	var source:int=r[2]
	var cost:int=w.input_cost(n)
	var panel:=Card.panel(ui.body,Color("#fffdf1"),Paper.LINE)
	var status:=Card.text(panel,"",29,Paper.INK,true)
	var note:=Card.text(panel,"",26,Paper.SOFT)
	var local:Button=ui.primary17(r[1]+"   ·   Со склада",w.start.bind(n,false))
	# Never change a free action's handler to a purchase when stock changes.
	# The paid action always has its own target and its own displayed quote.
	var buy:Button=ui.primary17("Купить сырьё и запустить   ·   %d мон."%cost,func():
		if x.choice==n and ui.page=="Предприятие" and not x.details19 and cost==w.input_cost(n):
			w.start(n,true))
	buy.name="SitePrimary"
	var get_raw:Button
	var gather:Button
	if source>=8:
		get_raw=ui.primary17("К поставщику   ·   "+x.title(source)+"   ›",x.open_site.bind(source))
		ui.body.move_child(get_raw,buy.get_index())
	else:
		get_raw=ui.button(ui.body,"Проверить склад   ›",ui.show_page.bind("Запасы"))
		if source<3:
			gather=ui.button(ui.body,"",func():
				if x.choice!=n or ui.page!="Предприятие" or w.stock(source)>=r[3]:return
				if x.g.player.count_kind(source)>=r[3]-w.stock(source):x.nav.go(x.m.DOCK)
				else:preload("res://scripts/chain25.gd").go_raw(x.m,source))
			gather.name="FarmSource"
	ui.task_readouts.append(func():
		var available:int=w.stock(source)
		var ready:bool=available>=r[3]
		var afford:bool=x.m.money>=cost
		var goal:="Для новой партии" if again else "Нужно"
		status.text="%s   ·   %s × %d     ·     %d с"%[goal,w.label(source),r[3],seconds]
		note.text="Доступно %d. Сырья хватает на партию."%available if ready else "Доступно %d. Не хватает %d."%[available,r[3]-available]
		if not ready and source>=8 and x.data.orders.has(source):
			note.text+=" "+("У поставщика уже можно забрать товар." if x.data.orders[source].left<=0 else "Поставщик готовит партию.")
		elif not ready and not afford:
			note.text+=" Для покупки нужно ещё %d мон."%(cost-x.m.money)
		local.visible=ready
		local.disabled=not ready
		buy.disabled=not afford
		buy.visible=afford
		get_raw.visible=not ready
		if gather:
			gather.visible=not ready
			var to_store:bool=x.g.player.count_kind(source)>=r[3]-available or x.g.first17.plan.full()
			gather.text="На ферму   ·   Разгрузить корзину   ›" if to_store else "На ферму   ·   Собрать %s   ›"%w.label(source).to_lower()
		emphasize(local,not again)
		emphasize(buy,not again and not ready and source<8)
		emphasize(get_raw,not again and (source>=8 or not afford)))

static func emphasize(button:Button,primary:bool)->void:
	if button.has_meta("lead") and button.get_meta("lead")==primary:return
	button.set_meta("lead",primary)
	if primary:Paper.primary(button)
	else:
		Paper.skin(button,Paper.PALE,Paper.LINE,Paper.INK)
		Paper.weight(button,28)

static func extras(x,n:int)->void:
	var ui=x.ui
	var w=x.works
	var amount:int=w.stock(n)
	var price:int=w.rate(n)
	ui.tip17("%s   ·   На складе %d"%[w.label(n),amount],"Цена за 1 шт.   ·   %d мон."%price,"box")
	if amount>0:
		ui.button(ui.body,"Продать 1   ·   +%d мон."%price,w.sell.bind(n,1))
		if amount>1:ui.button(ui.body,"Продать все %d   ·   +%d мон."%[amount,amount*price],w.sell.bind(n,amount))
	var story=x.g.edition.story
	if not x.c.guild.finished() and story.NEED[story.chapter()].has(n):
		ui.button(ui.body,"Проверить весь заказ",story.open.bind(story.chapter()))
	ui.button(ui.body,"Все производства",ui.show_page.bind("Производства"))
	var src:int=w.ROWS[n-8][2]
	if src>=8:ui.button(ui.body,"К поставщику   ·   "+x.title(src),x.open_site.bind(src))
	else:ui.button(ui.body,"Проверить склад",ui.show_page.bind("Запасы"))
	if n in [15,16,17]:ui.button(ui.body,["К пирсу","В гараж","На пастбище"][n-15],w.go_valley.bind(n))
	if n==18:ui.button(ui.body,"Цены и спрос",ui.show_page.bind("Цены и спрос"))
	if n in [23,24,25,26,27,29]:ui.button(ui.body,"Заказы края",ui.show_page.bind("Заказы края"))
	x.g.edition.buildings.site_link(ui,n)
	var zone:int=x.world.region(n)
	if x.world.active and x.world.zone==zone:
		if x.world.reached()!=n:ui.button(ui.body,"Дойти до входа",x.world.aim.bind(n))
		ui.button(ui.body,"Другие районы   ›",ui.show_page.bind("Районы"))
	else:
		ui.button(ui.body,"Отправиться   ·   "+x.world.ZONES[zone],x.visit.bind(n))
		if x.world.active:ui.button(ui.body,"Ехать по трассе   ·   Собрать груз",x.visit.bind(n,true))
