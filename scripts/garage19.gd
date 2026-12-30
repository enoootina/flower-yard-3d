extends RefCounted
const Shortcuts=preload("res://scripts/business_links24.gd")
## Show the fleet as a set of trucks. Numbers and individual controls belong
## to a specific truck, and every purchase is a separate explicit action.
const Paper=preload("res://scripts/paper17.gd")
const L=preload("res://scripts/lesson18.gd")
const COLOUR:=["#55c4a0","#ffbc49","#bba2ed"]
const TINT:=["#def2e5","#fff0cf","#f1e7fa"]
static var art:={}

static func suggest(f)->int:
	var current:int=f.m.campaign.guild.number()
	if f.visited(current):return current
	for n in range(30,7,-1):
		if f.visited(n):return n
	return 0

static func available(f)->int:
	for mode in 3:
		for i in f.d.fleet.size():
			var t:Dictionary=f.d.fleet[i]
			if t.phase!=f.DEPOT or not t.hired:continue
			if (mode==0 and t.n==0) or (mode==1 and not t.on) or mode==2:return i
	return -1

static func draft(f)->void:
	var i:=available(f)
	f.selected=i
	f.destination=0
	if i<0:return
	var t:Dictionary=f.d.fleet[i]
	f.destination=t.n if f.visited(t.n) else suggest(f)
	f.sale=t.sale
	f.reserve=t.reserve
	f.looping=t.loop

static func switch_truck(f,i:int)->void:
	f.truck19=i
	f.ui.scroll.scroll_vertical=0
	f.ui.rebuild()

static func truck_art(i:int)->Texture2D:
	if art.has(i):return art[i]
	var svg:='<svg xmlns="http://www.w3.org/2000/svg" width="146" height="100" viewBox="0 0 146 100"><ellipse fill="#60472d" opacity=".17" cx="73" cy="85" rx="66" ry="9"/><g stroke="#443f36" stroke-linejoin="round" stroke-linecap="round" stroke-width="3.7"><path fill="#fff9db" d="M10 15Q10 10 16 10H78Q84 10 84 16V67H10Z"/><path fill="%s" d="M84 26H110Q116 26 119 32L132 51Q137 55 137 61V75H80V26Z"/><path fill="#a2e3ee" d="M95 34H110L121 51H95Z"/><path stroke="#fff9dd" d="M99 46L106 39"/><path fill="#fcb454" d="M10 55H82V68H10Z"/><path fill="#755a44" d="M7 68H88V76H7Z"/><path fill="#ffdf73" d="M128 59H137V68H128Z"/><path fill="#fff2b6" d="M122 69H140V77H122Z"/><path d="M93 58H101"/><circle fill="#344c4c" cx="31" cy="76" r="13"/><circle fill="#fff3ca" cx="31" cy="76" r="6"/><circle fill="#344c4c" cx="105" cy="76" r="13"/><circle fill="#fff3ca" cx="105" cy="76" r="6"/><path fill="#79bd6d" d="M46 51Q30 49 29 38Q43 37 46 51Q48 37 64 37Q64 48 46 51"/><path fill="%s" d="M46 21 C37 10 29 24 37 29 C27 36 42 43 46 34 C52 45 64 34 56 29 C65 20 52 13 46 21Z"/><circle fill="#ffca48" cx="46" cy="28" r="4"/></g></svg>'%[COLOUR[i],COLOUR[i]]
	var pic:=Image.new()
	if pic.load_svg_from_string(svg,1.5)!=OK:return null
	art[i]=ImageTexture.create_from_image(pic)
	return art[i]

static func row(f,i:int)->void:
	var ui=f.ui
	var t:Dictionary=f.d.fleet[i]
	var b:Button=ui.button(ui.body,"",switch_truck.bind(f,i))
	b.name="Truck%d"%i
	var tint:=Color(TINT[i])
	Paper.skin(b,tint,tint.lerp(Color("#725739"),.20),Paper.INK,25,5,12)
	b.custom_minimum_size.y=151
	var line:=L.row(b,18)
	line.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT,Control.PRESET_MODE_MINSIZE,18)
	var sprite:=TextureRect.new()
	sprite.texture=truck_art(i)
	sprite.custom_minimum_size=Vector2(128,84)
	sprite.mouse_filter=Control.MOUSE_FILTER_IGNORE
	sprite.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	sprite.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	line.add_child(sprite)
	var words:=L.stack(line,4)
	words.alignment=BoxContainer.ALIGNMENT_CENTER
	var title:String="«%s»"%f.TRUCKS[i]
	if t.hired:title+="   ·   "+f.DRIVERS[i]
	L.text(words,title,32,Paper.INK,true)
	var line2:=L.text(words,"",26,Paper.SOFT)
	# The row still opens details. Its independent right-hand button does
	# one explicit job without selecting the truck in a second window.
	var direct:Button
	if not t.hired:
		direct=Shortcuts.action(ui,line,"Нанять\n%d монет"%f.HIRE,f.hire.bind(i),true)
		ui.task_readouts.append(func():
			direct.disabled=t.hired or f.m.money<f.HIRE
			direct.text="Не хватает\n%d монет"%(f.HIRE-f.m.money) if f.m.money<f.HIRE else "Нанять\n%d монет"%f.HIRE)
	elif t.phase==f.DEPOT and not t.on and suggest(f)>0:
		direct=Shortcuts.action(ui,line,"Маршрут  ›",configure.bind(f,i),true)
	elif t.phase==f.ROAD:
		direct=Shortcuts.action(ui,line,"Показать  ›",f.watch.bind(i))
	else:
		direct=Shortcuts.action(ui,line,"Подробнее  ›",switch_truck.bind(f,i))
	direct.name="TruckAction%d"%i
	direct.size_flags_horizontal=Control.SIZE_SHRINK_END
	direct.custom_minimum_size=Vector2(226,96)
	direct.size_flags_vertical=Control.SIZE_SHRINK_CENTER
	ui.task_readouts.append(func():
		if not t.hired:line2.text="Водитель   ·   "+f.DRIVERS[i]
		elif not t.n:line2.text="Свободна   ·   До %d шт."%f.capacity(t)
		elif t.phase==f.ROAD:line2.text="В пути   ·   %d с до разгрузки"%ceili(t.left)
		elif t.phase==f.ARRIVED:
			var order:Dictionary=f.x.data.orders.get(t.n,{})
			if not order.is_empty():
				line2.text="Заберите партию" if order.left<=0 and not order.has("carrier") else "Цех занят"
			elif f.x.data.orders.size()>=f.w.capacity():line2.text="Ждёт бригаду"
			else:line2.text="Груз доставлен"
		elif t.phase==f.JOB:line2.text="Забирает заказ   ·   "+f.x.title(t.n)
		elif not t.on:line2.text="Остановлена   ·   "+f.x.title(t.n)
		elif f.load_size(t)==0:line2.text="Ждёт груз   ·   "+f.w.label(f.source(t.n,t.sale))
		elif not f.road_clear(t):line2.text="В очереди на погрузку"
		else:line2.text="Готова к погрузке")

static func configure(f,i:int)->void:
	if i<0 or i>=f.d.fleet.size():return
	var t:Dictionary=f.d.fleet[i]
	if t.phase==f.DEPOT and t.hired and not t.on:f.edit(i,0)

static func price(f,title:String,cost:int,callable:Callable,primary:=false)->void:
	var b:Button=f.ui.button(f.ui.body,title+"   ·   %d монет"%cost,callable)
	if primary:Paper.primary(b)
	f.ui.task_readouts.append(func():
		b.disabled=f.m.money<cost
		b.text=title+"   ·   %d монет"%cost if not b.disabled else title+"   ·   Не хватает %d монет"%(cost-f.m.money))

static func details(f,i:int)->void:
	var ui=f.ui
	var t:Dictionary=f.d.fleet[i]
	var name:String="«%s»"%f.TRUCKS[i]
	if t.hired:name+="   ·   "+f.DRIVERS[i]
	var card:=L.panel(ui.body,Color(TINT[i]),Paper.LINE)
	L.text(card,name,34,Paper.INK,true)
	var detail:=L.text(card,"",28,Paper.INK)
	ui.task_readouts.append(func():
		if not t.hired:detail.text="Наймите водителя, чтобы машина сама возила грузы."
		elif not t.n:detail.text="Назначьте рейс. Водитель доставит сырьё и заберёт готовый товар."
		else:detail.text=f.status(i))
	if not t.hired:
		price(f,"Нанять   ·   "+f.DRIVERS[i],f.HIRE,f.hire.bind(i),true)
	elif t.phase==f.DEPOT:
		if t.n and not t.on:
			ui.primary17("Возобновить рейсы" if t.loop else "Повторить рейс",f.toggle.bind(i))
			ui.button(ui.body,"Изменить маршрут",f.edit.bind(i,0))
		else:
			ui.primary17("Изменить маршрут" if t.n else "Выбрать маршрут",f.edit.bind(i,0))
			if t.on:
				ui.button(ui.body,"Остановить рейсы",f.toggle.bind(i))
				ui.info("При изменении маршрута рейсы остановятся. Старый маршрут можно возобновить.",24)
	elif t.phase==f.ROAD:ui.primary17("Посмотреть рейс",f.watch.bind(i))
	elif t.phase==f.ARRIVED:
		if f.x.data.orders.has(t.n):
			var inspect:Button=ui.primary17("",f.x.open_site.bind(t.n))
			ui.task_readouts.append(func():
				var order:Dictionary=f.x.data.orders.get(t.n,{})
				inspect.text="Открыть цех   ·   "+f.x.title(t.n)
				if not order.is_empty() and order.left<=0 and not order.has("carrier"):
					inspect.text="К готовой партии   ·   %s × %d"%[f.w.label(t.n),order.amount])
		elif f.x.data.orders.size()>=f.w.capacity():
			ui.primary17("Освободить бригаду",ui.show_page.bind("Производства"))
		var unload:Button=ui.button(ui.body,"",f.return_load.bind(i))
		var refresh_unload:=func():
			unload.disabled=not f.can_return(t)
			unload.text="Освободите место для возврата" if unload.disabled else "Остановить и вернуть груз"
		refresh_unload.call()
		ui.task_readouts.append(refresh_unload)
	else:ui.primary17("Посмотреть производство",f.x.open_site.bind(t.n))
	if t.phase!=f.DEPOT and t.loop:
		ui.button(ui.body,"Остановить после рейса" if t.on else "Продолжать после рейса",f.toggle.bind(i))
	var stats:=L.panel(ui.body,Paper.PALE,Paper.LINE)
	L.text(stats,"До %d шт. за рейс   ·   В пути %.1f с"%[f.capacity(t),f.seconds(t)],27,Paper.INK,true)
	L.text(stats,"Рейсов %d   ·   Перевезено %d шт.   ·   Продажи %d монет"%[t.trips,t.units,t.earned],25,Paper.SOFT)
	if t.level<3:price(f,"Улучшить   ·   +3 места, −2 с",f.upgrade_cost(t),f.upgrade.bind(i))

static func render(f)->void:
	var ui=f.ui
	if f.truck19>=0 and f.truck19<f.d.fleet.size():
		details(f,f.truck19)
		return
	var count:int=f.d.fleet.size()
	var n:=suggest(f)
	var i:=available(f)
	var active:=0
	var driver:=-1
	for j in count:
		var t:Dictionary=f.d.fleet[j]
		if t.on or t.phase!=f.DEPOT:active+=1
		if not t.hired and driver<0:driver=j
	if not f.x.unlocked(8):
		ui.tip17("Грузовики откроются на уровне 8","Водитель будет сам возить сырьё и забирать готовый товар.","route")
		ui.primary17("Цель моего уровня",ui.show_page.bind("Кампания"))
	elif count==0:
		ui.tip17("Поручите доставку водителю","Грузовик сам привезёт сырьё и заберёт товар. После покупки наймите водителя за %d монет."%f.HIRE,"route")
		price(f,"Купить «%s»"%f.TRUCKS[0],f.COST[0],f.buy,true)
	elif driver>=0 and i<0:
		ui.tip17("Наймите водителя","Нажмите «Нанять» рядом с машиной. Водитель сам отвезёт сырьё и заберёт товар.","crew")
	elif n==0:
		ui.tip17("Сначала откройте предприятие","Зайдите в первое здание через золотую кнопку у входа. Потом туда можно отправить грузовик.","tractor")
		ui.primary17("К первому предприятию   ·   Теплица",f.x.open_site.bind(8))
	elif active==0 and i>=0:
		var target:int=f.d.fleet[i].n
		if not f.visited(target):target=n
		var why:="Водитель привезёт сырьё и заберёт готовый товар. Рейсы идут сами, пока вы играете."
		if target==9 and not f.d.fleet[i].sale:why="Водитель привезёт саженцы из теплицы и сам запустит производство лент для полива."
		if f.d.fleet[i].sale:why="Водитель отвезёт товар оптовику. За каждую продажу вы получите монеты."
		ui.tip17("Как работают грузовики",why,"route")
		# Each available truck now has its own one-tap route button.
	else:
		var tip:=Paper.note(ui,"Рейсы","Нажмите на машину, чтобы посмотреть груз, изменить маршрут или остановить рейсы.","route")
		var title:Label=tip.get_child(0).get_child(1).get_child(0)
		ui.task_readouts.append(func():
			var road:=0
			var waiting:=0
			var work:=0
			for t in f.d.fleet:
				if t.phase==f.ROAD:road+=1
				elif t.phase!=f.DEPOT:work+=1
				elif t.on and f.load_size(t)==0:waiting+=1
			var counts:=PackedStringArray()
			if road:counts.append("В пути %d"%road)
			if work:counts.append("В цехе %d"%work)
			if waiting:counts.append("Ждут груз %d"%waiting)
			if active>road+work+waiting:counts.append("На погрузке %d"%(active-road-work-waiting))
			title.text="   ·   ".join(counts))
	for j in count:row(f,j)
	if count>0 and count<f.COST.size():price(f,"Купить грузовик «%s»"%f.TRUCKS[count],f.COST[count],f.buy)
	ui.button(ui.body,"Личный транспорт   ·   "+f.CABS[f.d.car]+"   ›",ui.show_page.bind("Личный транспорт"))
	if n!=0:ui.button(ui.body,"Районы   ›",ui.show_page.bind("Районы"))
