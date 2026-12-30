extends RefCounted
const Shortcuts=preload("res://scripts/business_links24.gd")
## A preview only. The existing cargo system still owns every shipment.
const Paper=preload("res://scripts/paper17.gd")
const Layout=preload("res://scripts/lesson18.gd")

static func eligible(f)->bool:
	return f.selected>=0 and f.selected<f.d.fleet.size() and f.d.fleet[f.selected].hired and f.d.fleet[f.selected].phase==f.DEPOT

static func render(f)->void:
	var ui=f.ui
	if not eligible(f):
		ui.tip17("Нужен свободный водитель","Выберите в автопарке машину, которая сейчас не в рейсе.","tractor")
		ui.primary17("Открыть автопарк",ui.show_page.bind("Автопарк"))
	elif not f.visited(f.destination):
		ui.tip17("Откройте предприятие","Выберите предприятие в районе и нажмите на его название у входа. Потом сюда можно будет отправить водителя.","route")
		ui.primary17("Выбрать предприятие",ui.show_page.bind("Районы"))
	elif f.choosing:
		places(f)
	elif f.options19:
		options(f)
	else:
		summary(f)

static func turn(f,settings:bool)->void:
	f.options19=settings
	f.choosing=false
	f.ui.scroll.scroll_vertical=0
	f.ui.rebuild()

static func options(f)->void:
	var ui=f.ui
	ui.tip17("Настройка рейса","Водитель продаст готовый товар за монеты." if f.sale else "Водитель отвезёт сырьё и заберёт готовый товар на склад предприятия.","route")
	ui.button(ui.body,("Поставщик" if f.sale else "Получатель")+"   ·   "+f.x.title(f.destination)+"   ›",f.choose.bind(-1))
	ui.button(ui.body,"Возить сырьё на производство" if f.sale else "Продавать товар оптом",func():f.sale=not f.sale;ui.rebuild())
	ui.button(ui.body,"Рейсы   ·   "+("Повторять" if f.looping else "Один раз"),func():f.looping=not f.looping;ui.rebuild())
	ui.button(ui.body,"Оставлять на складе   ·   %d шт."%f.reserve,func():
		f.reserve=f.KEEP[(f.KEEP.find(f.reserve)+1)%f.KEEP.size()]
		ui.rebuild())
	ui.primary17("Проверить маршрут",turn.bind(f,false))
	ui.info("Запас действует только для этой машины. Другие водители могут забрать остаток.",24)

static func places(f)->void:
	var ui=f.ui
	ui.info("Откуда забрать товар?" if f.sale else "Куда доставить сырьё?",30)
	ui.button(ui.body,"К настройкам",f.choose.bind(0))
	for n in range(8,31):
		if not f.visited(n):continue
		var k:int=f.source(n,f.sale)
		var b:Button=ui.button(ui.body,"",f.choose.bind(n))
		ui.task_readouts.append(func():
			b.text="%s   ·   %s × %d"%[f.x.title(n),f.w.label(k),f.w.stock(k)])
	ui.button(ui.body,"Открыть другие предприятия",ui.show_page.bind("Районы"))

static func slot(parent:Control,caption:String,goods:String)->void:
	var col:=Layout.stack(parent)
	Layout.text(col,caption,25,Paper.SOFT)
	Layout.text(col,goods,31,Paper.INK,true)

static func summary(f)->void:
	var ui=f.ui
	var i:int=f.selected
	var t:Dictionary=f.d.fleet[i]
	var n:int=f.destination
	var k:int=f.source(n,f.sale)
	var need:int=f.per_batch(n,f.sale)
	var top:=Layout.row(Layout.panel(ui.body,Color(f.Garage.TINT[i]),Paper.LINE))
	var art:=TextureRect.new()
	art.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	art.custom_minimum_size=Vector2(122,86)
	art.texture=f.Garage.truck_art(i)
	art.mouse_filter=Control.MOUSE_FILTER_IGNORE
	top.add_child(art)
	var driver:=Layout.stack(top)
	Layout.text(driver,f.pair(n,f.sale),32,Paper.INK,true)
	var owner:="%s   ·   «%s»   ·   До %d шт.   ·   %s"%[f.DRIVERS[i],f.TRUCKS[i],f.capacity(t),"Повторять" if f.looping else "Один рейс"]
	Layout.text(driver,owner,26,Paper.INK)
	var box:=Layout.panel(ui.body,Paper.PALE,Paper.LINE)
	var line:=Layout.row(box)
	slot(line,"Товар" if f.sale else "На одну партию","%s × %d"%[f.w.label(k),need])
	var arrow:=Layout.text(line,"→",39,Paper.LEAF,true)
	arrow.size_flags_horizontal=Control.SIZE_SHRINK_CENTER
	arrow.autowrap_mode=TextServer.AUTOWRAP_OFF
	if f.sale:
		slot(line,"Цена за штуку","%d мон."%f.w.rate(n))
	else:
		slot(line,"Получим","%s × %d"%[f.w.label(n),f.w.ROWS[n-8][4]])
	var why:="Оптовик заплатит по цене на момент разгрузки." if f.sale else "Водитель сам запустит производство и заберёт товар."
	if not f.sale and n==9:
		why="Ленты нужны для выращивания яблок." if f.x.data.made.has(9) else "Первая партия включит полив цветов на ферме."
	Layout.text(box,why,26,Paper.SOFT)
	var hint:=Layout.panel(ui.body,Color("#fff0cf"),Color("#e4c384"))
	var busy:StyleBox=hint.get_parent().get_theme_stylebox("panel")
	var available:=Paper.box(Color("#e1efd9"),Color("#bbd7b4"),24,4,20)
	var state:=Layout.text(hint,"",30,Paper.BROWN,true)
	state.name="RouteStock"
	var next:=Layout.text(hint,"",26,Paper.INK)
	next.name="RouteHint"
	var main:Button=ui.primary17("",activate.bind(f,state,false))
	main.name="RouteAction"
	var wait:Button=ui.button(ui.body,"Отправить, когда появится груз",activate.bind(f,state,true))
	wait.name="RouteWait"
	# These three switches only edit a draft. Sending the truck still takes
	# the explicit, price-checked action above, just as on the full form.
	var choices:=Shortcuts.row(ui.body)
	Shortcuts.action(ui,choices,"Сменить пункт  ›",f.choose.bind(-1)).name="RouteDestination"
	Shortcuts.action(ui,choices,"На производство" if f.sale else "На продажу",func():f.sale=not f.sale;ui.rebuild()).name="RouteMode"
	Shortcuts.action(ui,choices,"Один рейс" if f.looping else "Повторять",func():f.looping=not f.looping;ui.rebuild()).name="RouteRepeat"
	ui.button(ui.body,"Изменить маршрут и запас   ·   Оставлять %d шт.   ›"%f.reserve,turn.bind(f,true))
	# A sale or collection can be completed while the finger is down.
	for b in [main,wait]:
		b.set_meta("intent_owner",state)
		b.button_down.connect(func():state.set_meta("pressed",state.get_meta("intent",[])))
	ui.task_readouts.append(func():
		if not eligible(f) or not f.visited(n):return
		var plan:=preview(f)
		state.text=plan.state
		next.text=plan.hint
		main.text=plan.button
		state.set_meta("intent",plan.intent)
		if not wait.has_meta("state") or wait.visible!=plan.wait:
			wait.set_meta("state",plan.wait)
			wait.visible=plan.wait
			hint.get_parent().add_theme_stylebox_override("panel",busy if plan.wait else available)
			state.add_theme_color_override("font_color",Paper.BROWN if plan.wait else Paper.INK))

static func preview(f)->Dictionary:
	var n:int=f.destination
	var k:int=f.source(n,f.sale)
	var t:Dictionary=f.d.fleet[f.selected]
	var draft:={"level":t.level,"n":n,"reserve":f.reserve,"sale":f.sale}
	var stock:int=f.w.stock(k)
	var load_count:int=f.load_size(draft)
	var required:int=f.per_batch(n,f.sale)
	var product:String=f.w.label(k)
	var total:int=required+f.reserve
	var ready:=load_count>0
	var action:="assign"
	var button:="Запустить маршрут" if f.looping else "Отправить один раз"
	var state:="%s   ·   На складе %d"%[product,stock]
	var hint:="За рейс водитель заберёт %d шт."%load_count
	if not ready:
		state="%s   ·   Не хватает %d шт."%[product,total-stock]
		hint="На складе %d из %d."%[stock,total]
		var order:Dictionary=f.x.data.orders.get(k,{})
		if not order.is_empty() and order.left<=0. and not order.has("carrier"):
			action="collect"
			hint+=" Партия готова, заберите её на склад."
			button="Забрать   ·   %s × %d"%[product,order.amount]
		elif f.reserve>0 and stock>=required and order.is_empty():
			action="reserve"
			hint+=" Вы оставляете %d шт. Уменьшите запас для отправки."%f.reserve
			button="Изменить запас"
		elif k<8:
			action="store"
			hint+=" Пополните склад на ферме или проверьте резерв."
			button="Проверить склад"
		else:
			action="visit"
			button="Открыть теплицу" if k==8 else "Открыть   ·   "+f.x.title(k)
			if not order.is_empty():
				hint+=" Готовится %d шт.   ·   %d с"%[order.amount,ceili(order.left)]
			else:
				hint+=" Вырастите саженцы в теплице." if k==8 else " Запустите партию на предприятии «%s»."%f.x.title(k)
		if f.reserve>0 and action!="reserve":hint+=" Запас %d шт."%f.reserve
	elif not f.road_clear(draft):
		hint="Погрузка занята. Водитель дождётся своей очереди."
	elif not f.sale and f.x.data.orders.has(n):
		hint=f.arrival_note(draft)
	elif not f.sale and f.x.data.orders.size()>=f.w.capacity():
		hint="После доставки водитель дождётся свободной бригады."
	elif f.sale:
		hint="За %d шт. сейчас дадут %d мон."%[load_count,load_count*f.w.rate(n)]
	else:
		var recipe:Array=f.w.ROWS[n-8]
		var batches:=int(load_count/required)
		var total_seconds:=ceili(f.seconds(t)+batches*recipe[5]*(.8 if f.x.data.branch==1 else 1.))
		hint="За рейс %d шт. → %d шт. Включая дорогу, около %d с."%[load_count,batches*recipe[4],total_seconds]
		if f.reserve>0:hint+=" Останется %d."%(stock-load_count)
	return {"state":state,"hint":hint,"button":button,"wait":not ready,
		"intent":[action,f.selected,n,f.sale,f.reserve,f.looping,load_count,f.x.data.orders.get(k,{}).get("amount",0) if action=="collect" else 0]}

static func activate(f,control:Label,wait_for_goods:bool)->void:
	var ui=f.ui
	if not control or not control.is_visible_in_tree() or ui.page!="Автомаршруты":return
	if not eligible(f) or not f.visited(f.destination):
		ui.rebuild()
		return
	var current:=preview(f)
	var pressed:Array=control.get_meta("pressed",control.get_meta("intent",[]))
	if control.has_meta("pressed"):control.remove_meta("pressed")
	if current.intent!=pressed or (wait_for_goods and not current.wait):
		ui.refresh()
		return
	var k:int=f.source(f.destination,f.sale)
	var action:String="assign" if wait_for_goods else current.intent[0]
	match action:
		"assign":f.assign(f.selected,f.destination,f.sale,f.reserve,f.looping)
		"collect":f.w.collect(k)
		"visit":f.x.open_site(k)
		"store":ui.show_page("Запасы")
		"reserve":turn(f,true)
