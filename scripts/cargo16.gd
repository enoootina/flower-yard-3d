extends RefCounted
## Each farm owns its vehicles. An in-flight load is removed from the supplier
## once. Only a production order carrying this truck's id is auto-collected.
const Fleet=preload("res://scripts/district15_fleet.gd")
const CABS:=["Дежурный пикап","Синий пикап","Розовый вездеход"]
const PRICES:=[0,1250,3600]
const TRUCKS:=["Мята","Янтарь","Сирень"]
const COST:=[850,2200,4650]
const DRIVERS:=["Даша","Глеб","Ася"]
const HIRE:=350
const KEEP:=[0,1,2,4,8,12,24]
enum { DEPOT, ROAD, ARRIVED, JOB }
var g
var d:Dictionary
var m:
	get:return g.market
var x:
	get:return g.expansion
var w:
	get:return x.works
var ui:
	get:return m.region_menu
var selected:=0
var destination:=8
var sale:=false
var reserve:=0
var looping:=true
var clock:=0.

func setup(game)->void:
	g=game
	if not g.edition.data.get("freight16") is Dictionary:g.edition.data.freight16={}
	d=g.edition.data.freight16
	d.merge({"fleet":[],"owned":[0],"car":0,"tune":[0,0,0],"smart":true})
	if not d.owned is Array:d.owned=[0]
	if not 0 in d.owned:d.owned.append(0)
	if not d.tune is Array or d.tune.size()!=3:d.tune=[0,0,0]
	for i in 3:d.tune[i]=clampi(int(d.tune[i]),0,3)
	d.car=clampi(int(d.car),0,2)
	if not d.car in d.owned:d.car=0
	if not d.fleet is Array:d.fleet=[]
	if d.fleet.size()>3:d.fleet.resize(3)
	for i in d.fleet.size():
		if not d.fleet[i] is Dictionary:d.fleet[i]={}
		var t:Dictionary=d.fleet[i]
		t.merge(new_truck())
		t.level=clampi(int(t.level),1,3)
		if t.n<8 or t.n>30:
			t.n=0
			t.on=false
			t.phase=DEPOT
		t.load=clampi(int(t.load),0,capacity(t))
		if t.phase==ROAD:t.duration=maxf(5.,t.duration)

func road_car(parent:Node3D)->Node3D:
	var car:=Fleet.build_car(parent,0)
	if d.car>0:car.get_child(0).mesh=Fleet.part("haul",3+d.car)
	return car

func box_value()->int:
	return 10+d.car*5+int(d.tune[d.car])*3


func commit(refresh:=true)->void:
	m.dirty=true
	m.save_game()
	if refresh and ui.page in g.edition.CARGO:ui.rebuild()

func spend(price:int)->bool:
	if price>m.money:return false
	m.change_money(-price)
	m.audio.cue("coin")
	return true

func personal(index:int)->void:
	if index<0 or index>=CABS.size() or x.world.riding:return
	if not index in d.owned:
		if not x.unlocked(16) or not spend(PRICES[index]):return
		d.owned.append(index)
	d.car=index
	commit()

func tune_cost()->int:
	return 480*(1+d.car)*(1+d.tune[d.car])

func tune()->void:
	if x.world.riding or not x.unlocked(8) or d.tune[d.car]>=3:return
	if not spend(tune_cost()):return
	d.tune[d.car]+=1
	commit()

func new_truck()->Dictionary:
	return {"level":1,"hired":false,"n":0,"sale":false,"reserve":0,"loop":true,
		"on":false,"phase":DEPOT,"left":0.,"duration":0.,"load":0,"sent":0,"trips":0,"earned":0,"units":0}

func buy()->void:
	var i:int=d.fleet.size()
	if i>=COST.size() or not x.unlocked(8) or not spend(COST[i]):return
	d.fleet.append(new_truck())
	selected=i
	commit()

func hire(i:int)->void:
	if i<0 or i>=d.fleet.size() or d.fleet[i].hired or not spend(HIRE):return
	d.fleet[i].hired=true
	commit()

func upgrade_cost(t:Dictionary)->int:return 620*t.level

func upgrade(i:int)->void:
	if i<0 or i>=d.fleet.size():return
	var t:Dictionary=d.fleet[i]
	if t.level>=3 or not spend(upgrade_cost(t)):return
	t.level+=1
	commit()

func capacity(t:Dictionary)->int:return t.level*3
func seconds(t:Dictionary)->float:return 13.-2.*t.level-minf(1.5,floorf(t.trips/5.)*.5)
func source(n:int,wholesale:bool)->int:return n if wholesale else int(w.ROWS[n-8][2])
func per_batch(n:int,wholesale:bool)->int:return 1 if wholesale else int(w.ROWS[n-8][3])
func visited(n:int)->bool:return n>=8 and n<=30 and x.unlocked(n) and n in x.data.seen

func assign(i:int,n:int,wholesale:bool,keep:int,repeat_trip:bool)->void:
	if i<0 or i>=d.fleet.size() or not visited(n) or keep<0:return
	var t:Dictionary=d.fleet[i]
	if not t.hired or t.phase!=DEPOT:return
	t.n=n
	t.sale=wholesale
	t.reserve=keep
	t.loop=repeat_trip
	t.on=true
	commit(false)
	if ui.page=="Автомаршруты":ui.show_page("Автопарк")
	elif ui.page=="Автопарк":ui.rebuild()

func toggle(i:int)->void:
	var t:Dictionary=d.fleet[i]
	if not visited(t.n) or not t.hired:return
	t.on=not t.on
	commit()

func load_size(t:Dictionary)->int:
	var count:int=clampi(w.stock(source(t.n,t.sale))-int(t.reserve),0,capacity(t))
	return count-count%per_batch(t.n,t.sale)

# Only one of our trucks uses a district's loading lane at a time.
# Other districts and jobs in progress can run in parallel.
func road_clear(t:Dictionary)->bool:
	var first:int=x.world.region(source(t.n,t.sale))
	var last:int=x.world.region(t.n)
	for truck in d.fleet:
		if truck.phase!=ROAD:continue
		var a:int=x.world.region(source(truck.n,truck.sale))
		var b:int=x.world.region(truck.n)
		if first==a or first==b or last==a or last==b:return false
	return true

func can_return(t:Dictionary)->bool:
	if t.phase!=ARRIVED or t.load<=0:return false
	var k:=source(t.n,false)
	return k>=8 or m.goods[k]+t.load<=m.LIMIT[m.storage_tier]

func return_load(i:int)->void:
	var t:Dictionary=d.fleet[i]
	if not can_return(t):return
	var k:=source(t.n,false)
	if k<8:m.goods[k]+=t.load
	else:x.data.stock[k]=w.stock(k)+t.load
	t.units+=t.sent-t.load
	t.phase=DEPOT
	t.on=false
	t.load=0
	commit()

func finish(t:Dictionary)->void:
	t.load=0
	t.phase=DEPOT
	t.trips+=1
	t.units+=t.sent
	if not t.loop:t.on=false

func advance(i:int,t:Dictionary,dt:float)->bool:
	if t.phase==DEPOT:
		# A route being edited must not leave the depot halfway through a change.
		if ui.page=="Автомаршруты" and selected==i:return false
		if not t.on or not t.hired or not visited(t.n):return false
		var amount:=load_size(t)
		if amount<=0 or not road_clear(t):return false
		w.spend(source(t.n,t.sale),amount)
		t.load=amount
		t.sent=amount
		t.duration=seconds(t)
		t.left=t.duration
		t.phase=ROAD
		return true
	if t.phase==ROAD:
		t.left=maxf(0.,t.left-dt)
		m.dirty=true
		if t.left>0.:return false
		if t.sale:
			var income:int=w.rate(t.n)*t.load
			t.earned+=income
			finish(t)
			w.revenue(income)
		else:t.phase=ARRIVED
		return true
	var orders:Dictionary=x.data.orders
	if t.phase==ARRIVED:
		if orders.has(t.n) or orders.size()>=w.capacity():return false
		# A delivered order consumes only its shipment, never stock a second time.
		w.start(t.n,false,true,true)
		if not orders.has(t.n):return false
		orders[t.n].carrier=i
		t.load-=per_batch(t.n,false)
		t.phase=JOB
		return true
	if t.phase==JOB:
		# The player may already have collected the order and started another.
		if orders.get(t.n,{}).get("carrier",-1)==i:
			if orders[t.n].left>0:return false
			w.collect(t.n,true)
		if t.load>0:t.phase=ARRIVED
		else:finish(t)
		return true
	return false

func tick(dt:float)->void:
	if d.fleet.is_empty():return
	clock+=dt
	if clock>=.10:
		var changed:=false
		for i in d.fleet.size():
			if advance(i,d.fleet[i],clock):changed=true
		clock=0.
		if changed:
			commit(false)
			if ui.page in ["Предприятие","Производства","Автопарк"]:ui.rebuild()
	for i in d.fleet.size():
		var t:Dictionary=d.fleet[i]
		render(i,t,dt)

func pair(n:int,wholesale:bool)->String:
	var k:=source(n,wholesale)
	return ("Склад" if k<8 else x.title(k))+" → "+("Оптовик" if wholesale else x.title(n))

func status(i:int)->String:
	var t:Dictionary=d.fleet[i]
	if not t.hired:return "Нужен водитель"
	if t.n==0:return "Выберите маршрут"
	var header:String=pair(t.n,t.sale)+"\n"
	if not t.on and t.phase==DEPOT:return header+"Рейсы остановлены"
	var sku:String=w.label(source(t.n,t.sale))
	var part:=per_batch(t.n,t.sale)
	match t.phase:
		DEPOT:
			if load_size(t)==0:return header+"Ждём груз «%s» × %d сверх запаса %d"%[sku,part,t.reserve]
			return header+("Готов к погрузке" if road_clear(t) else "Ждём очередь на погрузку")
		ROAD:
			var caption:="Погрузка" if t.duration-t.left<2. else ("Разгрузка" if t.left<2. else "В пути")
			return header+"%s · %s × %d · %d с"%[caption,sku,t.load,ceili(t.left)]
		ARRIVED:return header+"Ожидает свободную бригаду · %s × %d"%[sku,t.load]
		JOB:
			var job:Dictionary=x.data.orders.get(t.n,{})
			return header+"В работе · %s · %d с · Осталось партий %d"%[w.label(t.n),ceili(job.get("left",0.)),int(t.load/part)]
	return header

const Trip=preload("res://scripts/cargo16_trip.gd")
var views:={}

func render(i:int,t:Dictionary,_dt:float)->void:
	var world=x.world
	if t.phase!=ROAD or world.riding or g.estate.inside or g.voyage.active or g.valley.zone>=0:
		if i in views:views[i].hide_truck()
		return
	var from:=source(t.n,t.sale)
	var to:int=t.n
	var zone:int=world.zone if world.active else -1
	if zone!=world.region(from) and zone!=world.region(to):
		if i in views:views[i].hide_truck()
		return
	if not i in views:
		var trip:=Trip.new()
		g.add_child(trip)
		trip.build(i)
		views[i]=trip
	views[i].animate_truck(g,t,from,to,float(t.duration)-t.left+clock)

var choosing:=false

func button(title:String,fn:Callable,active:=true)->Button:
	var btn:Button=ui.button(ui.body,title,fn)
	btn.disabled=not active
	return btn

func purchase(title:String,price:int,fn:Callable)->void:
	button("%s   ·   %d монет"%[title,price],fn,m.money>=price)

func site_link(_host,n:int)->void:
	if not visited(n):return
	for i in d.fleet.size():
		if d.fleet[i].n==n:
			button("Автопарк   ·   "+TRUCKS[i]+"   ›",ui.show_page.bind("Автопарк"))
			return
	for i in d.fleet.size():
		var t:Dictionary=d.fleet[i]
		if t.hired and t.phase==DEPOT and not t.on:
			button("Настроить подвоз сырья   ›",edit.bind(i,n))
			return
	button("Автопарк   ·   Доставка между предприятиями",ui.show_page.bind("Автопарк"))

func panel(_host,page:String)->void:
	match page:
		"Автопарк":garage()
		"Автомаршруты":routes()
		"Личный транспорт":personal_panel()

func personal_panel()->void:
	ui.info("%s   ·   %d монет за ящик"%[CABS[d.car],box_value()],30)
	ui.info("На трассе между районами ведите машину влево и вправо. Оплату за собранные ящики получите на финише. Для корабля, поезда и самолёта действует обычная ставка.",24)
	if x.unlocked(8):
		if x.world.active:button("Выбрать район и ехать по трассе",ui.show_page.bind("Районы"))
		else:button("Отправиться в первый район",x.visit.bind(8))
		if d.tune[d.car]<3:purchase("Улучшить кузов   ·   +3 за ящик",tune_cost(),tune)
		else:ui.info("Кузов полностью улучшен",24)
	else:ui.info("Трасса откроется на уровне 8.",24)
	for i in CABS.size():
		if i==d.car:continue
		var text:="%s   ·   %d за ящик"%[CABS[i],10+i*5+int(d.tune[i])*3]
		if i in d.owned:button("Выбрать · "+text,personal.bind(i))
		elif x.unlocked(16):purchase(text,PRICES[i],personal.bind(i))
		else:ui.info(text+"   ·   С уровня 16",24)
	button("Автопарк",ui.show_page.bind("Автопарк"))

func garage()->void:
	button("Личный транспорт   ·   "+CABS[d.car],ui.show_page.bind("Личный транспорт"))
	if not x.unlocked(8):
		ui.info("На уровне 8 откроются предприятия и первый грузовик. Водители смогут перевозить сырьё и сдавать продукцию оптом.")
		button("Моя цель",ui.show_page.bind("Кампания"))
		return
	if d.fleet.is_empty():
		ui.info("Купите грузовик и наймите водителя за %d монет. Откройте предприятие у входа и выберите, что возить. Машина ездит сама, пока вы играете."%HIRE)
	for i in d.fleet.size():
		driver_card(i)
	var count:int=d.fleet.size()
	if count<COST.size():purchase("Купить грузовик «%s»"%TRUCKS[count],COST[count],buy)
	button("Районы   ·   Открыть предприятия",ui.show_page.bind("Районы"))

func driver_card(i:int)->void:
	var t:Dictionary=d.fleet[i]
	var title:String="«%s»   ·   %d мест   ·   %.1f с"%[TRUCKS[i],capacity(t),seconds(t)]
	ui.info(title,30)
	if not t.hired:
		purchase("Нанять водителя   ·   "+DRIVERS[i],HIRE,hire.bind(i))
		return
	ui.info("%s   ·   Рейсов %d   ·   Перевезено %d   ·   Опт +%d"%[DRIVERS[i],t.trips,t.units,t.earned],24)
	var line:Label=ui.info(status(i))
	ui.task_readouts.append(func():line.text=status(i))
	if t.phase==DEPOT:
		button("Создать маршрут" if not t.n else "Настроить маршрут",edit.bind(i,0))
	elif t.phase==ROAD:
		button("Посмотреть рейс",watch.bind(i))
	if t.n>0:
		if t.phase==DEPOT:button("Остановить" if t.on else "Запустить",toggle.bind(i))
		elif t.loop:button("Остановить после рейса" if t.on else "Продолжать после рейса",toggle.bind(i))
		else:ui.info("Разовый рейс",24)
		if t.phase==ARRIVED:
			button("Освободить бригаду   ·   Производства",ui.show_page.bind("Производства"))
			button("Остановить и вернуть груз поставщику" if can_return(t) else "Для возврата освободите место на складе",return_load.bind(i),can_return(t))
	if t.level<3:purchase("Улучшить   ·   +3 места, −2 с",upgrade_cost(t),upgrade.bind(i))

func watch(i:int)->void:
	var t:Dictionary=d.fleet[i]
	if t.phase!=ROAD:return
	var k:=source(t.n,t.sale)
	if t.left<t.duration*.5:k=t.n
	if k<8:
		x.exit_world()
		ui.mark(m.DOCK)
		return
	x.visit(k)
	# Meet the vehicle on the pavement, clear of the traffic lane.
	var world=x.world
	if world.active and not world.riding and world.zone==world.region(k):
		render(i,t,0.)
		var point:float=world.site_position(k).x
		if i in views and views[i].visible:point=views[i].position.x-world.ORIGIN.x
		g.player.position=world.ORIGIN+Vector3(clampf(point,-23.,23.),0,2.31)
		g.player.look.rotation.y=PI
		world.near_id=-1
		g.focus=g.player.position+Vector3(0,.92,-1.62)
		g.position_camera()

func edit(i:int,n:int)->void:
	var t:Dictionary=d.fleet[i]
	if t.phase!=DEPOT:return
	selected=i
	destination=n if n>0 else t.n
	sale=t.sale if not n else false
	reserve=t.reserve
	looping=t.loop
	if not visited(destination):
		for level in range(8,31):
			if visited(level):
				destination=level
				break
	choosing=false
	ui.show_page("Автомаршруты")

func choose(n:int)->void:
	choosing=n<0
	if n>=8:destination=n
	ui.scroll.scroll_vertical=0
	ui.rebuild()

func routes()->void:
	if selected>=d.fleet.size() or not d.fleet[selected].hired or d.fleet[selected].phase!=DEPOT:
		ui.info("Выберите грузовик со свободным водителем в автопарке.")
		button("Автопарк",ui.show_page.bind("Автопарк"))
		return
	if not visited(destination):
		ui.info("Посетите предприятие и нажмите на его название у входа. Затем настройте доставку.")
		button("Районы",ui.show_page.bind("Районы"))
		return
	if choosing:
		ui.info("Где забирать товар?" if sale else "Куда привозить сырьё?",30)
		button("Назад к маршруту",choose.bind(0))
		for n in range(8,31):
			if visited(n):
				var sku:=source(n,sale)
				button("%s   ·   %s × %d"%[x.title(n),w.label(sku),w.stock(sku)],choose.bind(n))
		button("Районы   ·   Открыть ещё предприятия",ui.show_page.bind("Районы"))
		return
	var t:Dictionary=d.fleet[selected]
	var k:=source(destination,sale)
	ui.info("«%s»   ·   %s   ·   %d мест"%[TRUCKS[selected],DRIVERS[selected],capacity(t)],25)
	ui.info(pair(destination,sale),31)
	if sale:ui.info("Водитель сдаст товар оптовику по цене на момент разгрузки. Сейчас за 1 ед. дают %d монет."%w.rate(destination),24)
	else:
		ui.info("%s × %d → %s × %d"%[w.label(k),per_batch(destination,false),w.label(destination),int(w.ROWS[destination-8][4])])
		ui.info("Водитель привезёт сырьё, запустит производство и заберёт готовые партии на склад предприятия. Если сырья мало, подождёт.",24)
	var line:Label=ui.info("",25)
	ui.task_readouts.append(func():line.text="%s   ·   Доступно %d   ·   Оставить %d"%[w.label(k),w.stock(k),reserve])
	button("Изменить предприятие   ·   "+x.title(destination),choose.bind(-1))
	button("Переключить на подвоз сырья" if sale else "Переключить на оптовую продажу",func():sale=not sale;ui.rebuild())
	button("Оставлять у поставщика   ·   %d ед."%reserve,func():reserve=KEEP[(KEEP.find(reserve)+1)%KEEP.size()];ui.rebuild())
	button("Рейсы   ·   "+("Постоянно" if looping else "Один раз"),func():looping=not looping;ui.rebuild())
	button("Запустить   ·   "+pair(destination,sale),assign.bind(selected,destination,sale,reserve,looping))
	button("Автопарк",ui.show_page.bind("Автопарк"))

func toggle_cart()->void:
	d.smart=not d.smart
	commit(false)
	ui.rebuild()

func cart_panel(_host)->void:
	var day=m.daylife
	var target:Label=ui.info("",25)
	ui.task_readouts.append(func():
		var count:int=day.cart_match()
		target.text="Куда везти   ·   %s\nПодходит к рейсу %d из %d"%[day.cart_target(),count,day.state.cart.size()]
		if count<day.state.cart.size():target.text+="   ·   Вернуть на склад %d"%(day.state.cart.size()-count))
	button("Умная сортировка   ·   "+("Вкл" if d.smart else "Выкл"),toggle_cart)
	ui.info("У склада тележка вернёт неподходящие товары, если есть место, и в первую очередь подберёт полный ящик для текущего рейса. Резерв грузчиков и прицепа сохранится.",24)
