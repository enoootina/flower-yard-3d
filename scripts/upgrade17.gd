extends RefCounted
## Show the effect and the exact transaction together. The game owns all purchases.
const Paper=preload("res://scripts/paper17.gd")

static func offer(ui,key:String,title:String,effect:String,cost:int,action:Callable,reason:="")->void:
	var b:Button=ui.button(ui.body,"",action)
	b.set_meta("offer",key)
	b.custom_minimum_size.y=158
	Paper.skin(b,Paper.PALE,Paper.LINE,Paper.INK)
	var container:=VBoxContainer.new()
	b.add_child(container)
	container.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT,Control.PRESET_MODE_MINSIZE,12)
	container.alignment=BoxContainer.ALIGNMENT_CENTER
	container.mouse_filter=Control.MOUSE_FILTER_IGNORE
	for row in [[title,31,Paper.INK],[effect,26,Paper.SOFT],["",27,Paper.BROWN]]:
		var label:=Paper.label(container,row[0],row[1],row[2],row[1]!=26)
		label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	var receipt:Label=container.get_child(2)
	ui.task_readouts.append(func():
		var shortfall:int=cost-ui.market.money
		b.disabled=cost<0 or shortfall>0
		receipt.add_theme_color_override("font_color",Paper.BROWN if b.disabled else Paper.LEAF)
		if cost<0:receipt.text=reason if reason!="" else "Максимальный уровень"
		elif shortfall>0:receipt.text="%d монет   ·   Не хватает %d"%[cost,shortfall]
		else:receipt.text="Купить за %d монет   ›"%cost)

static func build(ui)->void:
	var m=ui.market
	var c=ui.c
	var tier:int=c.speed_tier
	var price:int=m.run_upgrade_cost()
	if c.level==0 and not m.shops[1].open:
		ui.tip17("Сначала откройте вторую лавку","Оставьте монеты на %s. Затем можно ускорить бег, чтобы быстрее носить цветы."%m.TYPES[1].to_lower(),"cart")
	else:
		ui.tip17("Что выбрать","Долго бежать до лавки? Ускорьте героя. Не хватает цветов? Посадите ещё ряд. Цена указана за один шаг.","tractor")
	var pace:="Скорость бега   %d%%"%[100+tier*25]
	if tier<5:pace+="   →   %d%%"%[125+tier*25]
	offer(ui,"run","Бег героя   ·   %d/5"%tier,pace,price,ui.buy_run,"Доступно с уровня %d"%(tier+1) if tier<5 else "")
	var rows:int=m.game.planted_rows
	var effect:="Все дополнительные ряды высажены" if rows>=5 else "Ещё по кусту каждого из трёх сортов"
	if rows<5 and c.sector==0:effect="По кусту каждого сорта. Третий появится в секторе 2."
	offer(ui,"rows","Ряды цветов   ·   %d/5"%rows,effect,m.planting_cost(),func():m.buy_planting();ui.rebuild(),"Откройте сектор %d"%(m.game.ROW_SECTORS[rows]+1) if rows<5 else "")
	var stride:int=m.stride
	effect="Скорость %d%%   ·   %d дел до отдыха"%[100+15*stride,55+15*stride]
	if stride<5:effect="Скорость %d → %d%%   ·   До отдыха %d → %d дел"%[100+15*stride,115+15*stride,55+15*stride,70+15*stride]
	offer(ui,"crew","Тренировка бригады   ·   %d/5"%stride,effect,m.STRIDE_COST[stride] if stride<5 else -1,func():m.buy_stride();ui.rebuild())
	if m.workers.is_empty():ui.button(ui.body,"Бонус действует после найма   ·   К работникам   ›",ui.show_page.bind("Команда"))
	var store:int=m.storage_tier
	if store<5 and m.pads.has("store"):
		ui.tip17("Склад   ·   %d → %d мест на каждый товар"%[m.LIMIT[store],m.LIMIT[store+1]],"Встаньте на отметку «Амбар +». Пока вы на ней, монеты списываются частями. Можно уйти и доплатить позже.","box")
		var pad:Button=ui.button(ui.body,"",ui.mark.bind(m.STORE_PAD))
		ui.task_readouts.append(func():
			if m.pads.has("store"):pad.text="Где расширить склад   ·   Осталось %d монет   ›"%m.pads.store.remaining
			else:pad.text="Показать склад   ›")
	else:ui.tip17("Склад   ·   %d мест на каждый товар"%m.LIMIT[store],"Склад полностью расширен." if store>=5 else "Стоимость расширения появится у склада.","box")
	ui.button(ui.body,"Витрины   ·   10 → 15 товаров в лавке   ›",ui.show_page.bind("Лавки"))
	ui.button(ui.body,"Постройки   ·   +5% к выручке или скорости   ›",ui.show_page.bind("Постройки"))
	ui.button(ui.body,"Таланты   ·   Бонусы за кристаллы   ›",ui.show_page.bind("Таланты 💎"))
	if c.level>=3:
		for id in ["poppies","ramp"]:
			if not c.lots.has(id):
				offer(ui,id,("%s   ·   Новая поляна"%m.TYPES[2]) if id=="poppies" else "Проход к пристани","Ещё 6 кустов" if id=="poppies" else "Короткий путь к погрузке",c.challenge(350),ui.buy_lot.bind(id))
		if m.workers.any(func(w):return w.role=="porter" and not w.cart):
			offer(ui,"porter","Тележка грузчика","Грузчик сможет везти до 16 товаров",c.challenge(400),ui.buy_cart)
	ui.button(ui.body,"Команда   ·   Нанять и обучить   ›",ui.show_page.bind("Команда"))
	ui.button(ui.body,"Экономика   ·   Цены, опт и банк   ›",ui.show_page.bind("Экономика"))
	ui.button(ui.body,"Дела во дворе   ›",ui.show_page.bind("Двор"))
