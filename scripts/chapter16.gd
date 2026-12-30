extends RefCounted
## Farm-specific commissions. Intermediate deliveries are paid once on
## completion. Existing profiles keep the credits for levels already passed.
const Book=preload("res://scripts/commissions.gd")
const TITLES:=Book.CHAPTERS
const CLIENTS:=["Открытие парфюмерной лавки","Городской ботанический сад","Завтрак для экипажа","Праздник торговых улиц","Туристический экспресс","Выставка на трёх континентах"]
const LETTERS:=[
	"Соберите подарочную серию. Флористы, пасечники и парфюмеры передадут образцы со своих линий.",
	"Город восстанавливает сад после засухи. Нужны молодые растения, полив и урожай для школьной ярмарки.",
	"Снабдите команду маяка продуктами фермы и свежим уловом. У причала ждут катер.",
	"Подготовьте ярмарку. Фермерам нужны торговые места, а гостям — выпечка и горячие обеды.",
	"Отправьте первую группу туристов. Доставьте растения для гостиницы и оформите состав из шести вагонов.",
	"Соберите коллекцию для выставки. Часть экспонатов отправится по морю, хрупкие цветы полетят самолётом."]
const NEED:=[{3:12,5:8,7:5},{8:3,9:2,10:5},{11:2,12:3,13:2,14:3,15:4},{16:3,17:2,18:2,19:3,20:6},{21:2,22:2,23:2,24:2,25:6},{26:2,27:2,28:2,29:2,30:9}]
const FEST:=["Свадьба у озера","Звёздный покупатель","Международная выставка цветов","Фестиваль мёда","Сезон путешествий","Чемпионат ферм"]
const DETAILS:=[
	"Соберите 100 букетов. Отдавайте их со склада постепенно, хоть по одному. Срока нет.",
	"Обслужите особого гостя со знаком ромба. Он придёт к одной из работающих лавок. Если он уйдёт, мы пригласим следующего.",
	"Покажите на выставке все три вида местных цветов. Считаются новые продажи, по 12 цветов каждого вида.",
	"Продайте 25 баночек мёда в двух медовых лавках. На время фестиваля город доплачивает 25% за мёд.",
	"На ферму прибыли туристы. За время события обслужите 45 покупателей. Поток гостей увеличен на 30%.",
	"Две минуты соревнования. Обычная продажа даёт очко, букет или готовый продукт — два. Обойдите два соседних хозяйства."]
const FROM:=[3,3,3,5,6,7]
const TARGET:=[100,1,36,25,45,1]
var g
var c
var m
var d:Dictionary
var ready:=false
var selected:=0
var timer:=0.
var ui:
	get:return m.region_menu
var w:
	get:return g.expansion.works
func setup(game)->void:
	g=game
	c=g.market.campaign
	m=g.market
	var state:Dictionary=g.edition.data
	if not state.get("chapters") is Dictionary:state.chapters={}
	d=state.chapters
	d.merge({"through":c.guild.cleared(),"loads":{},"show":-1,"active":-1,"left":0.,"count":0,"colors":[0,0,0],"played":[],"last":"","round":0,"saved_bouquets":0,"clock":78.,"won":false,"defeat":false})
	if not d.loads is Dictionary:d.loads={}
	d.active=clampi(int(d.active),-1,5)
	d.show=clampi(int(d.show),-1,5)
	selected=chapter()
	ready=true
func chapter()->int:return Book.chapter(c.guild.number())
func needs_run(n:int)->bool:
	return n>=8 and n>d.through and not g.expansion.data.made.has(n)
func sent(i:int,k:int)->int:
	if i==0:return mini(c.collected[k],NEED[0][k]) if c.guild.number()<=5 else NEED[0][k]
	if k<=d.through or Book.last_level(i)<=c.guild.cleared():return NEED[i][k]
	return int(d.loads.get(k,0))
func remaining(k:int)->int:
	var i:=chapter()
	if c.guild.finished() or not NEED[i].has(k):return 0
	return maxi(0,NEED[i][k]-sent(i,k))
func complete(i:int)->bool:
	for k in NEED[i]:
		if sent(i,k)<NEED[i][k]:return false
	return true
func progress(value:int)->int:
	if not ready or not c.free or c.guild.finished():return value
	var n:int=c.guild.number()
	var add:=0.
	var count:=0
	if n%5==0:
		var j:=chapter()
		for k in NEED[j]:
			add+=float(sent(j,k))/NEED[j][k]
			count+=1
	else:
		add=0. if needs_run(n) else 1.
		count=1
	return mini(99,floori(value*.80+20.*add/count)) if value<100 or add<count or needs_run(n) else 100
func payout(i:int)->int:
	var total:=0
	for k in NEED[i]:
		if k>=8 and k>d.through:total+=NEED[i][k]*w.rate(k)
	return roundi(total*1.6)+500*(i+1)*(c.region+1)
func deliver(i:int,k:int)->void:
	if i!=chapter() or i<=0 or c.guild.finished() or not NEED[i].has(k) or not g.expansion.unlocked(k) or needs_run(k):return
	var n:=mini(remaining(k),w.stock(k))
	if n<=0:return
	w.spend(k,n)
	d.loads[k]=sent(i,k)+n
	m.audio.cue("wrap")
	if complete(i):
		var gain:=payout(i)
		m.change_money(gain)
		# A completion bonus is separate from sales to ordinary buyers.
		c.celebration=4.
		c.announce("Поставка принята   ·   +%d монет"%gain)
		m.audio.cue("win")
	save()
func save()->void:
	m.dirty=true
	m.save_game()
	if ui.modal.visible:ui.rebuild()
func next_hint()->String:
	if not ready or not c.free or c.guild.finished():return ""
	var n:int=c.guild.number()
	if needs_run(n):return g.expansion.title(n)+"   ·   Получить первую партию"
	if n%5==0 and not complete(chapter()):return "Сдать заказ   ·   "+CLIENTS[chapter()]
	return ""
func open(i:int)->void:
	selected=i
	ui.show_page("Заказ главы")
func batch_status(n:int)->String:
	if not needs_run(n):return "Первая партия засчитана   ✓"
	var job:Dictionary=g.expansion.data.orders.get(n,{})
	if not job.is_empty():
		return "Первая партия в работе" if job.left>0 else "Первая партия готова"
	if g.edition.cargo.incoming(n)>=0:return "Доставка сырья"
	return "Сделать первую партию"
func campaign(host)->void:
	if not ready:return
	var i:=chapter()
	if c.guild.finished():
		host.button(host.body,"Компания   ·   Новая сеть и бренд",ui.show_page.bind("Компания"))
		return
	var title:="Глава %d   ·   %s"%[i+1,TITLES[i]]
	var n:int=c.guild.number()
	var order:Button=host.button(host.body,title,open.bind(i))
	if n==Book.last_level(i):
		host.task_readouts.append(func():order.text=title+"\n"+("Заказ готов   ✓" if complete(i) else "Общий заказ   ·   "+CLIENTS[i]))
	elif n>=8:
		host.task_readouts.append(func():order.text=title+"\n"+batch_status(n)+"   ·   "+g.expansion.title(n))
	if d.show>=0 or d.active>=0:host.button(host.body,"Афиша   ·   "+FEST[maxi(d.show,d.active)],ui.show_page.bind("Афиша"))
func goal_panel()->void:
	var i:=selected
	var n:int=c.guild.number()
	ui.info("Глава %d   ·   %s"%[i+1,TITLES[i]],30)
	ui.info(CLIENTS[i],29).add_theme_color_override("font_color",Color("#ffdd90"))
	ui.info(LETTERS[i],25)
	var end:=Book.last_level(i)
	if c.guild.cleared()>=end:
		ui.info("Заказ выполнен   ✓")
		ui.button(ui.body,"Шесть глав",ui.show_page.bind("История"))
		return
	if i!=chapter():
		ui.info("Глава откроется на уровне %d."%Book.first_level(i))
		return
	if i==0:
		ui.info("На пятом уровне образцы засчитываются автоматически по мере изготовления. Запасы со склада не списываются.",24)
		for k in NEED[0]:
			var sample:Label=ui.info(m.TYPES[k]+"   ·   × "+str(NEED[i][k]),25)
			if n==5:ui.task_readouts.append(func():sample.text=m.TYPES[k]+"   ·   %d / %d"%[sent(i,k),NEED[i][k]])
		ui.button(ui.body,"Мастерские",ui.show_page.bind("Производство"))
	else:
		if n>=8 and needs_run(n):
			var first:Button=ui.button(ui.body,"",g.expansion.open_site.bind(n))
			ui.task_readouts.append(func():
				first.text=batch_status(n)+"   ·   "+g.expansion.title(n)
				first.disabled=not needs_run(n))
		ui.info("Каждый новый уровень требует первой партии. Сдавайте продукцию по частям. В конце главы нужны все позиции. Премия за заказ не засчитывается в выручку рынка.",24)
		ui.info("Оплата за комплект   ·   %d монет"%payout(i) if not complete(i) else "Поставка оплачена   ✓",28)
		for k in NEED[i]:
			var qty:int=NEED[i][k]
			if sent(i,k)>=qty:ui.info("✓   "+w.label(k)+"   × "+str(qty),26)
			elif n<k:ui.info("%s   × %d   ·   Ур. %d"%[w.label(k),qty,k],25)
			else:
				var send:Button=ui.button(ui.body,"",deliver.bind(i,k))
				ui.task_readouts.append(func():
					var available:int=w.stock(k)
					send.text="Сдать   ·   %s   %d/%d\nНа складе %d"%[w.label(k),sent(i,k),qty,available]
					send.disabled=needs_run(k) or available<1)
				ui.button(ui.body,"К производству   ·   "+g.expansion.title(k),g.expansion.open_site.bind(k))
	ui.button(ui.body,"Цель уровня",ui.show_page.bind("Кампания"))
	ui.button(ui.body,"Все главы",ui.show_page.bind("История"))
func tick(dt:float)->void:
	if not ready or c.guild.number()<3:return
	if d.active<0 and d.show<0:
		d.clock-=dt
		if d.clock<=0.:
			for i in 6:
				var idx:=posmod(d.round+i,6)
				if FROM[idx]<=c.guild.number():
					d.show=idx
					d.round=idx+1
					m.dirty=true
					c.announce("Афиша   ·   "+FEST[idx])
					if ui.page=="Афиша":ui.rebuild()
					break
	if d.active>=0 and not d.won and not d.defeat and not g.estate.inside and not g.expansion.world.active:
		if d.active==5 and not g.controls.modal_open():
			d.left=maxf(0.,d.left-dt)
			if d.left<=0.:
				d.won=d.count>rivals()[1]
				d.defeat=not d.won
				m.dirty=true
				c.announce("Победа в чемпионате!" if d.won else "Чемпионат окончен   ·   Попробуйте снова")
				if ui.page=="Афиша":ui.rebuild()
		elif d.active==1 and c.visitor_clock>35. and not m.visitors.any(func(v):return v.has_meta("special_guest") and not v.leaving):
			c.visitor_clock=35.
	timer+=dt
	if timer>=1.:
		timer=0.
		if d.active>=0:m.dirty=true
func rivals()->Array:
	var secs:float=120.-float(d.left)
	return [floori(secs*(.18+.03*c.region)),floori(secs*(.25+.04*c.region))]
func accept(i:int)->void:
	if i<0 or i>5 or d.active>=0 or c.guild.number()<FROM[i]:return
	if d.played.has(i) and d.show!=i:return
	d.active=i
	d.show=-1
	d.won=false
	d.defeat=false
	d.count=d.saved_bouquets if i==0 else 0
	d.left=120.
	d.colors=[0,0,0]
	if i==1:c.visitor_clock=0.
	save()
func bonus(k:int)->float:return 1.25 if ready and d.active==3 and k in [5,6] and not d.won else 1.
func traffic()->float:return 1.3 if ready and d.active==4 and not d.won else 1.
func sale(k:int,units:int,guest:=false)->void:
	if not ready or d.active<0 or d.won or d.defeat:return
	match int(d.active):
		1:if guest:d.count=1
		2:
			if k<3:
				d.colors[k]=mini(12,d.colors[k]+units)
				d.count=d.colors[0]+d.colors[1]+d.colors[2]
		3:if k in [5,6]:d.count+=units
		4:d.count+=1
		5:
			if not g.controls.modal_open():d.count+=2 if k>=3 else 1
			return
	test_event()
func test_event()->void:
	if d.active<0 or d.active==5 or d.won:return
	if d.count>=TARGET[d.active]:
		d.won=true
		m.dirty=true
		c.announce("Награда ждёт в афише")
		if ui.page=="Афиша":ui.rebuild()
func wedding()->void:
	if d.active!=0 or d.won:return
	var qty:=mini(c.available(3),100-int(d.count))
	if qty<=0:return
	m.goods[3]-=qty
	d.count+=qty
	test_event()
	save()
func end_event()->void:
	if d.active<0:return
	var i:int=d.active
	if d.won:
		if i==0:d.saved_bouquets=0
		var value:int=pay(i)
		m.change_money(value)
		c.on_revenue(value)
		c.change_gems(5+i)
		if i not in d.played:d.played.append(i)
		c.celebration=6.
		d.last=FEST[i]+"   ·   +%d монет"%value
		m.audio.cue("win")
	elif i==0 and d.count>0:
		d.saved_bouquets=d.count
		d.last="Свадьба отложена   ·   Передано %d/100"%d.count
	else:d.last=FEST[i]+"   ·   Попробуйте снова"
	d.active=-1
	d.won=false
	d.defeat=false
	d.clock=180.
	save()
func pay(i:int)->int:return [7200,720,1280,2350,2600,3400][i]*(c.region+1)
func readout(t:Label)->void:
	if d.active<0:return
	var id:int=d.active
	if id==5:
		var score:=rivals()
		t.text="Осталось %d с   ·   Вы %d\nФерма Лизы %d   ·   Сад Петра %d"%[ceili(d.left),d.count,score[0],score[1]]
	else:
		t.text="Выполнено   %d / %d"%[mini(d.count,TARGET[id]),TARGET[id]]
		if id==2:t.text+="\n"+str(d.colors[0])+" / 12     "+str(d.colors[1])+" / 12     "+str(d.colors[2])+" / 12"
func agenda()->void:
	ui.info("Редкие события   ·   %d / 6"%d.played.size(),29)
	if d.last!="":ui.info(d.last,25)
	if d.active>=0:
		var id:int=d.active
		ui.info(FEST[id],31).add_theme_color_override("font_color",Color("#ffdd90"))
		ui.info(DETAILS[id],25)
		var t:Label=ui.info("",27)
		ui.task_readouts.append(readout.bind(t))
		if d.won:ui.button(ui.body,"Забрать   ·   %d монет и %d 💎"%[pay(id),5+id],end_event)
		elif d.defeat:ui.button(ui.body,"Завершить   ·   Результат соперников выше",end_event)
		else:
			if id==0:
				ui.button(ui.body,"Передать букеты со склада",wedding)
				ui.button(ui.body,"Мастерские",ui.show_page.bind("Производство"))
			ui.button(ui.body,"Отложить свадьбу   ·   Сохранить букеты" if id==0 and d.count>0 else "Отказаться от события",end_event)
		return
	ui.info("За первое участие можно взяться сразу после открытия. Завершённые события возвращаются по очереди.",24)
	for i in 6:
		var locked:bool=c.guild.number()<FROM[i]
		var repeat:bool=i in d.played and d.show!=i
		ui.button(ui.body,FEST[i]+"\n"+("С уровня "+str(FROM[i]) if locked else ("Завершено   ✓" if repeat else "%d монет   ·   %d 💎"%[pay(i),5+i])),accept.bind(i)).disabled=locked or repeat
func panel(host,page:String)->void:
	if page=="Афиша":agenda()
	elif page=="Заказ главы":goal_panel()
	else:
		ui.tip17("Пройдено %d из 30 уровней"%c.guild.cleared(),"В каждой главе пять уровней. Откройте текущую главу, чтобы проверить, каких товаров не хватает для заказа.","book")
		var order:=range(TITLES.size())
		order.erase(chapter())
		order.push_front(chapter())
		for i in order:
			var end:=Book.last_level(i)
			var line:="%d–%d   ·   %s\n%s"%[Book.first_level(i),end,TITLES[i],("✓   " if c.guild.cleared()>=end else "")+CLIENTS[i]]
			if i==chapter() and not c.guild.finished():ui.primary17(line,open.bind(i))
			else:ui.button(ui.body,line,open.bind(i))
		ui.button(ui.body,"Афиша   ·   Редкие события",ui.show_page.bind("Афиша"))
