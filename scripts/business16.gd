extends RefCounted
const Shortcuts=preload("res://scripts/business_links24.gd")
## The garden, brand and acquisitions follow the passport. Contracts stay
## with the producing farm so changing a region cannot multiply their price.
const Art=preload("res://scripts/district15_art.gd")
const FIRMS:=["Теплицы Ани","Балтийские паромы","Мастерская Розы"]
const DESCS:=["Киоски получают ещё 5% за каждую продажу.","Филиалы за рубежом приносят на 30% больше.","Награда за бессрочные заказы выше на 12%."]
const PRICES:=[18000,42000,75000]
const CITIES:=["Прага","Киото","Кейптаун"]
const ABROAD:=[32000,52000,82000]
const RARE:=["Янтарная звезда","Жемчужная камелия","Чернильная фиалка","Золотая орхидея","Алый бархат","Зимняя лилия"]
const GARDEN:=["Участок у входа","Парные клумбы","Сад с фонарями","Сад с шестью редкими сортами"]
const COST:=[5200,11900,18500]
const ORDERS:=[[19,24,28],[20,26,29],[21,22,30],[17,25,27],[15,23,29],[13,28,30]]
const ICONS:=["✿","◆","★","♥"]
const INKS:=["#f26e76","#8fcdec","#f5ba40","#dd8fcc"]
var g
var x
var m
var c
var ui
var d:Dictionary
var local:Dictionary
var w
var e
var draft:LineEdit
var clock:=0.
func setup(game)->void:
	g=game
	x=g.expansion
	m=g.market
	c=m.campaign
	ui=m.region_menu
	w=x.works
	e=x.economy
	if not g.edition.shared.get("firm") is Dictionary:g.edition.shared.firm={}
	if not g.edition.data.get("endless") is Dictionary:g.edition.data.endless={}
	d=g.edition.shared.firm
	local=g.edition.data.endless
	d.merge({"brand":"","logo":0,"color":0,"firms":[],"cities":[],"garden":0,"rare":[],"vault":0,"clock":0.})
	local.merge({"done":0,"paid":{},"amount":0})
	for key in ["firms","cities","rare"]:
		if not d[key] is Array:d[key]=[]
	d.garden=clampi(int(d.garden),0,3)
	d.color=clampi(int(d.color),0,3)
	d.logo=clampi(int(d.logo),0,3)
	if not d.brand is String:d.brand=""
	d.brand=d.brand.left(16)
	local.done=maxi(0,int(local.done))
	if not local.paid is Dictionary:local.paid={}
func rate()->float:return 1.05 if 0 in d.firms else 1.
func dividend()->int:
	var net:=0
	for i in 3:
		if i in d.cities:net+=[380,630,980][i]
	return roundi(net*(1.3 if 1 in d.firms else 1.))
func tick(dt:float)->void:
	if d.cities.is_empty() or d.vault>=50000:return
	d.clock+=dt
	if d.clock>=60.:
		d.clock-=60.
		d.vault=mini(50000,int(d.vault)+dividend())
		m.dirty=true
func update_scene()->void:
	if not x.world.active or not is_instance_valid(x.world.tile):return
	for n in [31,33]:
		var place=x.world.tile.get_node_or_null("Site%d"%n)
		if place:decorate(place,n)
func decorate(house:Node3D,n:int)->void:
	if n not in [31,33] or not x.unlocked(31):return
	var prev=house.get_node_or_null("Company")
	if prev:
		house.remove_child(prev)
		prev.queue_free()
	var group:=Node3D.new()
	group.name="Company"
	house.add_child(group)
	if d.brand!="" and (e.group.house>=2 if n==31 else e.group.stores.max()>0):
		var badge:=Label3D.new()
		badge.text=ICONS[d.logo]+"  "+d.brand
		badge.font_size=74
		badge.pixel_size=minf(.0074,3.10/(74.*.77*badge.text.length()))
		badge.outline_size=4
		badge.modulate=Color(INKS[d.color]).lightened(.28)
		badge.outline_modulate=Color("#283956")
		badge.position=Vector3(0,2.96,3.14) if n==31 else Vector3(0,2.71,2.78)
		badge.rotation.x=-.26
		var plaque:=Art.new()
		plaque.soft(Vector3(0,0,-.146),3.29,.70,.19,.076,Color("#dca548"))
		plaque.soft(Vector3(0,0,-.074),3.18,.59,.109,.045,Color("#1c443f"))
		# Brace the projecting sign independently of each facade's depth.
		var local:=badge.transform.affine_inverse()
		for side in [-1,1]:
			var foot:=Vector3(1.48*side,0,badge.position.z-.168)
			plaque.rod(local*foot,local*(foot+Vector3.UP*badge.position.y),.087,Art.NAVY)
			plaque.rod(local*foot,local*(foot+Vector3.UP*.194),.194,Art.SUN)
		Art.instance(badge,plaque.finish(),Vector3.ZERO)
		group.add_child(badge)
	if n!=31 or d.garden==0:return
	for i in 6:
		if i>=2*d.garden:break
		var side:=1. if i%2 else -1.
		var at:=Vector3(side*(1.32+1.00*floorf(i*.5)),.09,2.38)
		var plant:MeshInstance3D=Art.instance(group,Art.detail("hybrid",i if i in d.rare else 1),at)
		plant.scale=Vector3.ONE*(1.12 if i in d.rare else .59)
		if i in d.rare:
			for dir in [-1,1]:
				var bud=Art.instance(group,Art.detail("hybrid",i),at+Vector3(.28*dir,0,.24))
				bud.scale=Vector3.ONE*.48
	if d.garden>=2:
		for side in [-1,1]:
			var lamp:=OmniLight3D.new()
			lamp.light_color=Color("#ffb668")
			lamp.light_energy=.94
			lamp.omni_range=3.2
			lamp.position=Vector3(side*3.1,1.3,2.)
			group.add_child(lamp)
func save(note:String,visual:=false)->void:
	if visual:update_scene()
	c.announce(note)
	m.audio.cue("wrap")
	m.dirty=true
	m.save_game()
	if ui.modal.visible:ui.rebuild()
func found()->void:
	if not x.unlocked(31) or not is_instance_valid(draft):return
	var value:=draft.text.strip_edges().left(16)
	if value.is_empty():return
	d.brand=value
	save("Бренд зарегистрирован",true)
func cycle(field:String)->void:
	if not x.unlocked(31) or field not in ["logo","color"]:return
	var typed:String=draft.text if is_instance_valid(draft) else d.brand
	d[field]=(int(d[field])+1)%4
	save("Вывеска обновлена",true)
	if is_instance_valid(draft):draft.text=typed
func acquire(i:int)->void:
	if i<0 or i>2 or not x.unlocked(31) or i in d.firms or m.money<PRICES[i]:return
	m.change_money(-PRICES[i])
	d.firms.append(i)
	save(FIRMS[i]+"   ·   Сделка заключена")
func branch(i:int)->void:
	if i<0 or i>2 or d.brand=="" or not x.unlocked(31) or i in d.cities or i not in d.firms or m.money<ABROAD[i]:return
	m.change_money(-ABROAD[i])
	d.cities.append(i)
	save("Филиал открыт   ·   "+CITIES[i])
func withdraw()->void:
	if not x.unlocked(31) or d.vault<=0:return
	m.change_money(d.vault)
	d.vault=0
	save("Прибыль переведена на ферму")
func garden(stage:int)->void:
	if not x.unlocked(31) or stage!=d.garden or stage>=3 or e.group.house<2 or m.money<COST[stage]:return
	m.change_money(-COST[stage])
	d.garden+=1
	save("Сад расширен",true)
func order()->Array:return ORDERS[local.done%6]
func amount(i:int)->int:return 2+i+int(local.done/3)
func due(i:int)->int:return maxi(0,amount(i)-int(local.paid.get(i,0)))
func price()->int:
	var value:=0
	for i in 3:value+=amount(i)*w.rate(order()[i])
	return roundi(value*(1.12 if 2 in d.firms else 1.)*(1.46+minf(.50,.012*local.done)))
func ship(num:int,i:int)->void:
	if not c.guild.finished() or num!=local.done or i<0 or i>2:return
	var k:int=order()[i]
	var qty:=mini(w.stock(k),due(i))
	if qty<=0:return
	w.spend(k,qty)
	local.paid[i]=int(local.paid.get(i,0))+qty
	if due(0)+due(1)+due(2)>0:
		save("Принято   ·   %s × %d"%[w.label(k),qty])
		return
	var cash:=price()
	m.change_money(cash)
	c.on_revenue(cash)
	local.amount=cash
	local.done+=1
	local.paid={}
	c.change_gems(3+mini(12,int(local.done/3)))
	var note:="Контракт выполнен   ·   +%d монет"%cash
	for j in 6:
		if j not in d.rare:
			d.rare.append(j)
			note+="   ·   "+RARE[j]
			break
	save(note,true)
func link(label:String,page:String)->void:ui.button(ui.body,label,ui.show_page.bind(page))
func flower_grid(varieties:Array,owned:Array)->void:
	var line:HBoxContainer
	for i in varieties.size():
		if i%2==0:line=Shortcuts.row(ui.body)
		var title:String=("✓   " if i in owned else "○   ")+varieties[i]
		var item:=Shortcuts.Paper.label(line,title,25,Shortcuts.Paper.LEAF if i in owned else Shortcuts.Paper.SOFT,i in owned)
		item.size_flags_horizontal=Control.SIZE_EXPAND_FILL

func panel(host,page:String)->void:
	var title:String=d.brand if d.brand!="" else "Моя компания"
	if page=="Гербарий":
		ui.info("Редкие сорта   ·   %d/6"%d.rare.size(),30)
		ui.info("Первые шесть международных заказов дадут по новому сорту для сада на всех фермах.",25)
		flower_grid(RARE,d.rare)
		if x.unlocked(31):
			var menu:=Shortcuts.row(ui.body)
			Shortcuts.link(ui,menu,"Загородный сад","Загородный сад")
			Shortcuts.link(ui,menu,"Международные заказы","Бессрочные заказы")
		else:ui.info("Сад и заказы откроются после уровня 30.",25)
		ui.info("Гибриды фермы   ·   %d/6"%x.data.breed.size(),30)
		flower_grid(w.HYBRIDS,x.data.breed)
		ui.button(ui.body,"Селекция   ·   Уровень 22",x.open_site.bind(22))
		return
	if not x.unlocked(31):
		ui.tip17("Компания откроется после уровня 30","Завершите все уровни на одной ферме. Затем вы сможете открыть магазины и собирать прибыль филиалов.","shop")
		ui.primary17("К цели уровня",ui.show_page.bind("Кампания"))
		return
	ui.info(ICONS[d.logo]+"   "+title+"   ·   %d монет"%m.money,30).add_theme_color_override("font_color",Color(INKS[d.color]).lightened(.38))
	match page:
		"Мой бренд":
			ui.info("Название на вывеске   ·   До 16 символов",25)
			draft=LineEdit.new()
			draft.placeholder_text="Название компании"
			draft.text=d.brand
			draft.max_length=16
			draft.custom_minimum_size.y=86
			draft.add_theme_font_size_override("font_size",32)
			draft.text_submitted.connect(func(_value):found())
			ui.body.add_child(draft)
			ui.button(ui.body,"Сохранить название",found)
			ui.button(ui.body,"Символ   ·   "+ICONS[d.logo],cycle.bind("logo"))
			ui.button(ui.body,"Цвет   ·   "+["Коралловый","Голубой","Медовый","Сиреневый"][d.color],cycle.bind("color"))
			ui.info("Вывеска появляется над входом в дом с верандой и в построенные магазины.",24)
			ui.button(ui.body,"К усадьбе",x.visit.bind(31))
			ui.button(ui.body,"К магазинам",x.visit.bind(33))
		"Поглощения":
			ui.info("Покупка компаний   ·   %d/3"%d.firms.size(),30)
			ui.info("Каждая покупка даёт постоянный бонус. Для открытия филиалов зарегистрируйте бренд.",24)
			if d.brand=="":link("Мой бренд","Мой бренд")
			for i in 3:
				ui.info(FIRMS[i]+"   ·   "+CITIES[i],29)
				ui.info(DESCS[i],24)
				if i not in d.firms:ui.button(ui.body,"Купить компанию   ·   %d монет"%PRICES[i],acquire.bind(i)).disabled=m.money<PRICES[i]
				elif i not in d.cities:ui.button(ui.body,"Открыть филиал   ·   %d монет"%ABROAD[i],branch.bind(i)).disabled=m.money<ABROAD[i] or d.brand==""
				else:ui.info("Филиал работает   ✓",24)
		"Бессрочные заказы":
			if not c.guild.finished():
				ui.info("Для экспорта нужны все производства. Откройте 30-й уровень и завершите его на этой ферме.",26)
				link("Кампания","Кампания")
				return
			ui.info("Контракт № %d   ·   %s"%[local.done+1,CITIES[local.done%3]],30)
			ui.tip17("За комплект   ·   %d монет и %d 💎"%[price(),3+mini(12,int((local.done+1)/3))],"Отправляйте товары частями в удобное время. Срока нет. Нажмите на предприятие, чтобы сделать ещё одну партию.","cart")
			for i in 3:
				var k:int=order()[i]
				ui.info("%s   ·   %d/%d"%[w.label(k),amount(i)-due(i),amount(i)],27)
				if due(i)>0:
					var strip:=Shortcuts.row(ui.body)
					var submit:=Shortcuts.action(ui,strip,"",ship.bind(local.done,i),true)
					ui.task_readouts.append(func():
						var qty:=mini(w.stock(k),due(i))
						submit.disabled=qty<=0
						submit.text="Отправить   ·   %d шт."%qty if qty>0 else "Нет на складе")
					Shortcuts.action(ui,strip,x.title(k)+"  ›",x.open_site.bind(k))
			if local.done>0:ui.info("Последняя выплата   ·   %d монет"%local.amount,24)
			link("Награды   ·   Гербарий","Гербарий")
		"Загородный сад":
			ui.info("Сад   ·   "+GARDEN[d.garden],29)
			ui.info("У входа есть места для шести сортов. Редкие цветы из гербария появляются в клумбах по мере расширения сада.",25)
			ui.button(ui.body,"Посетить усадьбу",x.visit.bind(31))
			if e.group.house<2:ui.button(ui.body,"Сначала постройте дом с верандой",x.open_site.bind(31))
			elif d.garden<3:ui.button(ui.body,GARDEN[d.garden+1]+"\n%d монет"%COST[d.garden],garden.bind(d.garden)).disabled=m.money<COST[d.garden]
			link("Гербарий   ·   %d/6"%d.rare.size(),"Гербарий")
		_:
			if d.brand=="":ui.tip17("Дайте компании имя","Выберите название и вывеску. После покупки компании откройте филиал, чтобы получать прибыль каждую минуту.","shop")
			elif d.cities.is_empty():ui.tip17("Откройте филиал","Купите одну из компаний и откройте её филиал. Каждую минуту игры вам будет поступать прибыль.","shop")
			if not d.cities.is_empty():
				ui.info("Филиалы приносят %d монет за минуту игры. Лимит кассы — 50 000."%dividend(),24)
				var button=ui.button(ui.body,"Забрать прибыль",withdraw)
				ui.task_readouts.append(func():
					button.text="Забрать прибыль   ·   %d"%d.vault
					button.disabled=d.vault==0)
			var grid:=GridContainer.new()
			grid.columns=2
			grid.add_theme_constant_override("h_separation",12)
			grid.add_theme_constant_override("v_separation",12)
			ui.body.add_child(grid)
			for item in [["Мой бренд","Мой бренд","Имя и вывеска","shop"],["Поглощения","Филиалы","Открыто %d из 3"%d.cities.size(),"route"],["Бессрочные заказы","Экспорт","Заказы без срока","cart"],["Гербарий","Гербарий","Собрано %d из 6"%d.rare.size(),"flower"],["Загородный сад","Сад","Редкие сорта","home"],["Личный транспорт","Машины","Личный транспорт","tractor"]]:
				ui.Guide.tile(ui,grid,item,146)
			link("Империя   ·   Земля и магазины","Империя")
