extends RefCounted
const Shortcuts=preload("res://scripts/business_links24.gd")
## One useful next step. Opening the directory never charges for supplies,
## takes a batch, or starts an order. Its only state is the open subpage.
const Paper=preload("res://scripts/paper17.gd")
const Cards=preload("res://scripts/upgrade17.gd")
const Lesson=preload("res://scripts/lesson18.gd")

static func show(x,section:String,zone:=-1)->void:
	x.section19=section
	x.group=zone
	x.ui.scroll.scroll_vertical=0
	x.ui.rebuild()

static func goal(title:String,detail:String,action:String,destination:Variant)->Dictionary:
	return {"title":title,"detail":detail,"action":action,"to":destination}

static func plan(x)->Dictionary:
	var c=x.c
	var guild=c.guild
	var n:int=guild.number()
	var w=x.works
	var d:Dictionary=x.data
	var story=x.g.edition.story
	if guild.finished():
		return goal("Все 30 уровней пройдены","Теперь можно купить землю, открыть магазины и принять участие в турнире.","Управлять империей","Империя")
	if c.ready_to_advance():
		return goal("Уровень %d пройден"%n,"Осталось получить награду за выполненные задания.","К награде","Кампания")
	if n<8:
		return goal("Районы откроются на уровне 8","Пройдите фестиваль на ферме. В первом районе вы сможете выращивать саженцы в теплице.","К цели уровня %d"%n,"Кампания")
	var heading:="%s   ·   Ур. %d"%[x.title(n),n]
	if not story.needs_run(n):
		var chapter:int=story.chapter()
		if n%5==0 and not story.complete(chapter):
			return goal(heading,"Передайте продукцию в заказ «%s». Можно сдавать по частям."%story.CLIENTS[chapter],"Посмотреть заказ главы","Заказ главы")
		var progress:String=guild.next_hint().to_lower()
		return goal(heading,"Первая партия засчитана. Следующая цель — %s."%progress,"Открыть задачи уровня","Кампания")
	if not d.seen.has(n) and x.world.reached()!=n:
		var note:="В районе «%s» запустите производство и заберите первую партию."%x.world.ZONES[x.world.region(n)]
		if n==8:note="Вырастите саженцы для автополива. В Солнечных садах нажмите «Теплица» у входа."
		if n==9:note="Заберите первую партию лент, и цветы на ферме будут поливаться сами."
		return goal(heading,note,"Открыть предприятие",n)
	if d.orders.has(n):
		var job:Dictionary=d.orders[n]
		var item:="%s × %d"%[w.label(n),job.amount]
		if job.left>0:
			var wait:="Через %d с заберите первую партию, чтобы продвинуться по уровню."%ceili(job.left)
			if job.has("carrier"):wait="До готовности %d с. Водитель сам заберёт партию на склад."%ceili(job.left)
			elif n==9:wait="Через %d с заберите ленты, чтобы цветы на ферме поливались сами."%ceili(job.left)
			return goal(heading,wait,"Проверить производство",n)
		return goal(heading,"Партия готова. Заберите её, чтобы продвинуться по уровню.","К готовой партии   ·   "+item,n)
	var fleet=x.g.edition.cargo
	var driver:int=fleet.incoming(n)
	if driver>=0:
		var shipment:String=fleet.shipment(driver)
		if fleet.d.fleet[driver].phase==fleet.ROAD:shipment+=" Производство начнётся автоматически."
		return goal(heading,shipment,"Посмотреть доставку",{"driver":driver})
	if d.orders.size()>=w.capacity():
		return goal(heading,"Все бригады заняты. Заберите готовую партию, чтобы освободить бригаду.","Проверить партии","Производства")
	var recipe:Array=w.ROWS[n-8]
	var source:int=recipe[2]
	var count:int=recipe[3]
	if source>=8 and w.stock(source)<count:
		var item:="%s × %d"%[w.label(source).to_lower(),count]
		var help:="Для первой партии нужно сырьё — %s. Получите его у поставщика."%item
		if n==9:help="Нужен один саженец. Вырастите его в теплице, чтобы наладить полив цветов."
		if d.orders.has(source):
			var time:int=ceili(d.orders[source].left)
			if time>0:
				help="Поставщик готовит сырьё. Через %d с заберите его для первой партии."%time
				if n==9:help="До готовности саженцев %d с. Одного хватит, чтобы наладить полив цветов."%time
			else:
				help="Поставщик уже подготовил сырьё. Заберите его для первой партии."
				if n==9:help="Саженцы готовы. Заберите их в теплице, чтобы наладить полив цветов."
		return goal(heading,help,"Открыть теплицу" if n==9 else "За сырьём   ·   "+x.title(source),source)
	var detail:="Запустите производство и заберите первую партию. Вы получите один кристалл."
	if n==8:detail="Вырастите и заберите четыре саженца. Они понадобятся для полива цветов."
	if n==9:detail="Из одного саженца получится три ленты. Заберите их, чтобы цветы поливались сами."
	return goal(heading,detail,"К первой партии   ·   "+w.label(n),n)

static func follow(x)->void:
	if x.ui.page!="Районы" or x.section19!="":return
	var card:Button=x.ui.body.get_node_or_null("DistrictNext")
	if not card:return
	var target=plan(x).to
	var pressed=card.get_meta("held",card.get_meta("step"))
	if card.has_meta("held"):card.remove_meta("held")
	if pressed!=target or card.get_meta("step")!=target:
		x.ui.refresh()
		return
	if target is Dictionary:x.g.edition.cargo.show_driver(target.driver)
	elif target is int:x.open_site(target)
	elif target=="Заказ главы":x.g.edition.story.open(x.g.edition.story.chapter())
	else:x.ui.show_page(target)

static func prompt(x)->void:
	var ui=x.ui
	var b:Button=ui.primary17("",follow.bind(x))
	b.name="DistrictNext"
	b.button_down.connect(func():b.set_meta("held",b.get_meta("step")))
	var words:=Cards.artwork(ui,b,"ramp")
	words.add_theme_constant_override("separation",10)
	var title:=Paper.label(words,"",33,Paper.BROWN,true)
	var detail:=Paper.label(words,"",27,Color("#4b402a"))
	var action:=Paper.label(words,"",28,Paper.PALE,true)
	action.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	action.add_theme_stylebox_override("normal",Paper.box(Paper.PINE,Color("#0c372d"),18,4,12))
	ui.task_readouts.append(func():
		var p:=plan(x)
		b.set_meta("step",p.to)
		b.set_meta("intent",[p.to])
		title.text=p.title
		detail.text=p.detail
		action.text=p.action+"   ›")

static func link(ui,text:String,id:String,action:Callable)->Button:
	var b:Button=ui.button(ui.body,text,action)
	b.icon=ui.Guide.pictogram(ui,id)
	b.expand_icon=true
	b.add_theme_constant_override("icon_max_width",62)
	b.custom_minimum_size.y=106
	return b

static func render(x)->void:
	var ui=x.ui
	if x.section19=="map":
		places(x)
		return
	if x.section19=="tools":
		tools(x)
		return
	prompt(x)
	if x.unlocked(8):
		var runs:=link(ui,"Мои производства","tractor",ui.show_page.bind("Производства"))
		ui.task_readouts.append(func():
			var ready:=0
			for order in x.data.orders.values():
				if order.left<=0:ready+=1
			var total:int=x.data.orders.size()
			runs.text="Мои производства"
			if ready:runs.text+="   ·   Можно забрать"
			elif total:runs.text+="   ·   В работе %d"%total)
		var fleet:=Shortcuts.row(ui.body)
		Shortcuts.link(ui,fleet,"Автопарк","Автопарк")
		if x.unlocked(9):Shortcuts.link(ui,fleet,"Заказы края","Заказы края")
		Shortcuts.link(ui,fleet,"Экономика","Экономика")
	link(ui,"Все районы","route",show.bind(x,"map"))
	link(ui,"Заказы и управление" if x.unlocked(8) else "Управление фермой","check",show.bind(x,"tools"))
	if x.world.active:link(ui,"На ферму   ·   "+x.c.REGIONS[x.c.region],"home",x.back_home)

static func places(x)->void:
	var ui=x.ui
	var world=x.world
	if x.group<0 or x.group>=world.ZONES.size():
		ui.tip17("Куда отправиться?","Зелёные кнопки открывают предприятия сразу. Нажмите на район, чтобы узнать, что откроется позже.","route")
		for i in world.ZONES.size():
			var sites:Array=world.SITES[i]
			var count:=0
			for n in sites:
				if x.unlocked(n):count+=1
			var info:="Открыто %d из %d"%[count,sites.size()] if count else "С уровня %d"%sites.min()
			ui.button(ui.body,"%s   ·   %s   ›"%[world.ZONES[i],info],show.bind(x,"map",i))
			var line:HBoxContainer
			var shown:=0
			for n in sites:
				if not x.unlocked(n):continue
				if shown%2==0:line=Shortcuts.row(ui.body)
				Shortcuts.action(ui,line,x.title(n),x.open_site.bind(n)).name="DistrictSite%d"%n
				shown+=1
	else:
		ui.tip17(world.ZONES[x.group],"Откройте нужное здание, чтобы попасть к нему или проверить производство.","tractor")
		for n in world.SITES[x.group]:
			var text:String=x.title(n)
			if not x.unlocked(n):text+="   ·   "+("С уровня %d"%n if n<=30 else "После финала")
			elif x.data.orders.has(n):text+="   ·   Партия"
			ui.button(ui.body,text+"   ›",x.open_site.bind(n))
		ui.button(ui.body,"Другие районы",show.bind(x,"map"))
	Lesson.fit_actions(ui)

static func tools(x)->void:
	var ui=x.ui
	var rows:=[]
	if x.unlocked(8):
		rows.append_array([
			["Заказы края","Заказы края","Продать наборы","cart"],
			["Автопарк","Автопарк","Доставка сырья","route"],
			["Специализация","Специализация","Бонус для фермы","star"]])
	rows.append(["Экономика","Экономика","Цены, опт и банк","shop"])
	if x.unlocked(5):rows.append(["Праздник уровня","События","Кубки %d из 6"%x.data.cups.size(),"cup"])
	if x.unlocked(31):rows.append(["Империя","Империя","Бизнес и турнир","home"])
	rows.append(["Путь фермы","Путь фермы","Все открытия","check"])
	var grid:=GridContainer.new()
	grid.columns=2
	grid.add_theme_constant_override("h_separation",12)
	grid.add_theme_constant_override("v_separation",12)
	ui.body.add_child(grid)
	for item in rows:ui.Guide.tile(ui,grid,item,146)
