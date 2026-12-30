extends RefCounted
## Show the effect and the exact transaction together. The game owns all purchases.
const Paper=preload("res://scripts/paper17.gd")
const ICONS:={"rows":"bouquet","crew":"crew","poppies":"red","ramp":"route","porter":"cart","shop":"shop"}
static var boot:Texture2D

static func symbol(ui,key:String)->Texture2D:
	if key!="run":return ui.Guide.pictogram(ui,ICONS[key])
	if boot:return boot
	var pic:=Image.new()
	var svg:='<svg xmlns="http://www.w3.org/2000/svg" width="100" height="100" viewBox="0 0 100 100"><ellipse fill="#533623" opacity=".14" cx="54" cy="85" rx="38" ry="6"/><g stroke="#493627" stroke-linejoin="round" stroke-linecap="round" stroke-width="3.5"><path d="M22 18H58L56 45Q60 54 77 55Q92 56 91 74L24 72Q24 58 29 47Z" fill="#52b389"/><path fill="#ffc660" d="M22 67H91Q96 83 77 83H54L44 77V83H22Z"/><rect x="18" y="12" width="44" height="13" rx="5" fill="#ffb854"/><path d="M43 40L55 43L46 51L47 59L37 53L28 55L33 45L30 37L40 40L44 32Z" fill="#ffe893" stroke-width="2.1"/><path d="M10 34H17M4 45H19M11 56H16" stroke="#b86931" stroke-width="5"/><path d="M65 60L77 61M26 17H50" stroke="#fff4ba"/></g></svg>'
	if pic.load_svg_from_string(svg,1.8)!=OK:return Paper.seal("route")
	boot=ImageTexture.create_from_image(pic)
	return boot

static func artwork(ui,b:Button,key:String)->VBoxContainer:
	var row:=HBoxContainer.new()
	b.add_child(row)
	row.mouse_filter=Control.MOUSE_FILTER_IGNORE
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT,Control.PRESET_MODE_MINSIZE,12)
	row.add_theme_constant_override("separation",17)
	var icon:=TextureRect.new()
	icon.mouse_filter=Control.MOUSE_FILTER_IGNORE
	icon.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.custom_minimum_size=Vector2(103,95)
	icon.texture=symbol(ui,key)
	row.add_child(icon)
	var words:=VBoxContainer.new()
	words.alignment=BoxContainer.ALIGNMENT_CENTER
	words.mouse_filter=Control.MOUSE_FILTER_IGNORE
	words.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	words.add_theme_constant_override("separation",3)
	row.add_child(words)
	b.custom_minimum_size.y=158
	row.minimum_size_changed.connect(func():b.custom_minimum_size.y=maxf(158.,row.get_combined_minimum_size().y+24.))
	return words

static func ranks(words:VBoxContainer,title:String,tier:int)->void:
	var line:=HBoxContainer.new()
	line.mouse_filter=Control.MOUSE_FILTER_IGNORE
	line.add_theme_constant_override("separation",6)
	words.add_child(line)
	var heading:=Paper.label(line,title,31,Paper.INK,true)
	heading.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	if tier<0:return
	for i in 5:
		var part:=Panel.new()
		part.mouse_filter=Control.MOUSE_FILTER_IGNORE
		part.size_flags_vertical=Control.SIZE_SHRINK_CENTER
		part.custom_minimum_size=Vector2(28,15)
		part.add_theme_stylebox_override("panel",Paper.box(Paper.LEAF if i<tier else Color("#e0d8c3"),Color.TRANSPARENT,7,0,0))
		line.add_child(part)

static func offer(ui,key:String,title:String,effect:String,cost:int,action:Callable,reason:="",tier:=-1)->void:
	var b:Button=ui.button(ui.body,"",action)
	b.set_meta("offer",key)
	Paper.skin(b,Paper.PALE,Color("#8ab494"),Paper.INK)
	b.add_theme_stylebox_override("disabled",Paper.box(Color("#faf2df"),Paper.LINE,23,3))
	var words:=artwork(ui,b,key)
	ranks(words,title,tier)
	Paper.label(words,effect,26,Paper.SOFT)
	var receipt:=Paper.label(words,"",26,Paper.BROWN,true)
	receipt.size_flags_horizontal=Control.SIZE_SHRINK_BEGIN
	receipt.autowrap_mode=TextServer.AUTOWRAP_OFF
	var buy:=Paper.box(Paper.HONEY,Color.TRANSPARENT,12,0,4)
	buy.set_content_margin(SIDE_LEFT,15)
	buy.set_content_margin(SIDE_RIGHT,15)
	var hold:=Paper.box(Color.TRANSPARENT,Color.TRANSPARENT,0,0,4)
	hold.set_content_margin(SIDE_LEFT,0)
	ui.task_readouts.append(func():
		var shortfall:int=cost-ui.market.money
		var unavailable:=cost<0 or shortfall>0
		if receipt.text=="" or b.disabled!=unavailable:
			b.disabled=unavailable
			receipt.add_theme_stylebox_override("normal",hold if unavailable else buy)
			receipt.add_theme_color_override("font_color",Paper.LEAF if tier==5 else Paper.BROWN)
		if cost<0:receipt.text=reason if reason!="" else "Максимальный уровень"
		elif shortfall>0:receipt.text="%d монет   ·   Не хватает %d"%[cost,shortfall]
		else:receipt.text="Купить за %d монет   ›"%cost)

# A marker is intentionally manual. Merely reading the tip must not spend any coins.
static func shop_tip(ui)->void:
	var m=ui.market
	var b:Button=ui.button(ui.body,"",func():
		if not m.pads.has("open1"):ui.rebuild()
		elif m.money>=m.pads.open1.remaining:ui.mark(m.pads.open1.position)
		elif m.treasury.amount>0:ui.mark(m.TREASURY)
		else:ui.show_page("Первые шаги"))
	b.name="ShopTip"
	Paper.skin(b,Color("#e1efd9"),Color("#acd2a8"),Paper.INK)
	var words:=artwork(ui,b,"shop")
	Paper.label(words,"Сначала откройте вторую лавку",30,Paper.INK,true)
	var advice:=Paper.label(words,"",26,Paper.SOFT)
	var target:=Paper.label(words,"",27,Paper.LEAF,true)
	ui.task_readouts.append(func():
		b.visible=m.pads.has("open1")
		if not b.visible:return
		var due:int=m.pads.open1.remaining
		var gap:int=due-m.money
		advice.text="«%s»  ·  К оплате %d мон."%[m.TYPES[1],due]
		if gap>0:advice.text+="  ·  Не хватает %d"%gap
		if gap<=0:target.text="Где встать для оплаты   ›"
		elif m.treasury.amount>0:target.text="Где забрать выручку   ·   +%d   ›"%m.treasury.amount
		else:target.text="Как заработать на лавку   ›")

static func build(ui)->void:
	var m=ui.market
	var c=ui.c
	var tier:int=c.speed_tier
	var price:int=m.run_upgrade_cost()
	if c.level==0 and m.pads.has("open1"):
		shop_tip(ui)
	else:
		ui.tip17("Что выбрать","Долго бежать до лавки? Ускорьте героя. Не хватает цветов? Посадите ещё ряд. Цена указана за один шаг.","tractor")
	var pace:="Скорость бега   %d%%"%[100+tier*25]
	if tier<5:pace+="   →   %d%%"%[125+tier*25]
	offer(ui,"run","Бег героя   ·   %d/5"%tier,pace,price,ui.buy_run,"Доступно с уровня %d"%(tier+1) if tier<5 else "",tier)
	var rows:int=m.game.planted_rows
	var effect:="Все дополнительные ряды высажены" if rows>=5 else "+1 куст каждого сорта   ·   Всего 3 новых куста"
	if rows<5 and c.sector==0:effect="+1 куст каждого сорта. Третий откроется в секторе 2."
	offer(ui,"rows","Ряды цветов   ·   %d/5"%rows,effect,m.planting_cost(),func():m.buy_planting();ui.rebuild(),"Откройте сектор %d"%(m.game.ROW_SECTORS[rows]+1) if rows<5 else "",rows)
	var stride:int=m.stride
	effect="Скорость %d%%   ·   %d дел до отдыха"%[100+15*stride,55+15*stride]
	if stride<5:effect="Скорость %d → %d%%   ·   До отдыха %d → %d дел"%[100+15*stride,115+15*stride,55+15*stride,70+15*stride]
	offer(ui,"crew","Тренировка бригады   ·   %d/5"%stride,effect,m.STRIDE_COST[stride] if stride<5 else -1,func():m.buy_stride();ui.rebuild(),"",stride)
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
