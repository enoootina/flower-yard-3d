extends RefCounted
const Atlas=preload("res://scripts/pocket_map.gd")
const TITLES:=["Усадьба","Дом и одежда","Скрещивание","Украшения","Календарь","Карта сада","Карта двора","Постройки","Мой дом","Комнаты","Мебель","Расстановка","Стены и пол","Витрина наград","Питомцы"]
var estate
func option(ui,title:String,action:Callable,active:=true)->Button:
	var btn:Button=ui.button(ui.body,title,action)
	btn.disabled=not active
	return btn
func in_garden(page:String)->void:
	var e=estate
	if e.rooms.active:e.rooms.leave()
	if not e.inside:e.enter()
	if e.inside:e.ui.show_page(page)

# Direct destinations used by the search and by the garden. Entering a room
# never buys anything or changes the player's choice of furniture.
func in_house(page:String)->void:
	var e=estate
	if page not in ["Мой дом","Комнаты","Мебель","Расстановка","Стены и пол","Витрина наград","Питомцы"]:return
	if e.g.valley.zone>=0 or e.g.voyage.active or e.g.expansion.world.active or e.chosen>=0:return
	if not e.rooms.active:e.rooms.enter()
	if e.rooms.active:e.ui.show_page(page)

func garden_step(ui)->void:
	var e=estate
	var d:Dictionary=e.data
	var plant:=-1
	var bed:=-1
	for i in e.capacity():
		if not d.beds[i].is_empty() and (bed<0 or d.beds[i].left<d.beds[bed].left):bed=i
	for i in range(3,7):
		if e.can_cross(i) and (plant<0 or not d.known[i]):plant=i
		if plant>=0 and not d.known[plant]:break
	if bed>=0 and (d.beds[bed].left<=0 or plant<0):
		var id:int=bed
		var harvest:Button=ui.primary17("",e.reap.bind(id))
		ui.task_readouts.append(func():
			var plot:Dictionary=d.beds[id]
			harvest.disabled=plot.is_empty() or plot.left>0
			if not plot.is_empty():
				var state:String="Ещё %d с"%ceili(plot.left) if harvest.disabled else "Собрать"
				harvest.text=state+"   ·   "+e.FLOWERS[plot.id])
	elif plant>=0:
		var recipe:=PackedStringArray()
		for k in e.PAIRS[plant-3]:recipe.append(e.FLOWERS[k])
		ui.primary17("Посадить   ·   "+e.FLOWERS[plant]+"\n"+" + ".join(recipe),e.breed.bind(plant))
	else:
		var first:int=0 if d.stock[0]==0 else 1
		if d.known[3] and d.stock[2]==0 and (d.stock[0]>0 or d.stock[1]>0):first=2
		ui.primary17("Показать куст   ·   "+e.FLOWERS[first],e.goal.bind(e.GROVES[first]))
	if d.known[3] or d.known[4] or d.known[5]:
		ui.tip17("Редкие сорта","Продайте цветок за монеты или подарите его на празднике. Для «Золотой зари» сохраните по одному цветку трёх новых сортов.","flower")
	else:
		ui.tip17("Первый сорт   ·   +3 кристалла","Подойдите к сакуре и ирису. Посадите «Розовую дымку» и заберите цветок, когда он вырастет.","flower")
	option(ui,"Грядки и скрещивание   ·   %d/7 сортов"%d.known.count(true),ui.show_page.bind("Скрещивание"))

func hub(ui)->void:
	var e=estate
	var d:Dictionary=e.data
	if not e.inside:
		ui.primary17("Войти в сад   ·   Бесплатно",e.enter)
		var tip:="Подойдите к сакуре и ирису. В «Доме и саду» посадите новый сорт и соберите его, чтобы получить 3 кристалла."
		if d.known[3]:tip="На грядках вы растите редкие цветы. Продайте их за монеты или откройте календарь и выберите подарок для праздника."
		ui.tip17("Сад для отдыха   ·   По желанию",tip,"flower")
		if d.beds.any(func(b):return not b.is_empty()):
			option(ui,"Открыть грядки в саду",in_garden.bind("Скрещивание"))
	else:
		garden_step(ui)
	var level:int=d.home
	var label:="Дом и одежда   ·   %d/5"%level
	if level<5:label+="   ·   Ускорить рост цветов"
	option(ui,label,ui.show_page.bind("Дом и одежда"))
	var calendar:=option(ui,"Календарь   ·   "+("Забрать награду" if e.reward_ready() else "Задания и подарки"),ui.show_page.bind("Календарь"))
	e.g.book.skin(calendar,"book",50)
	var room:=option(ui,"Войти в дом   ·   Мебель и питомцы",e.rooms.enter)
	e.g.book.skin(room,"home",50)
	var decor:=option(ui,"Украсить "+("сад" if e.inside else "двор фермы")+"   ·   %d/24"%e.placements().size(),ui.show_page.bind("Украшения"))
	e.g.book.skin(decor,"flower",50)
	var location:="Карта сада" if e.inside else "Карта двора"
	option(ui,location,ui.show_page.bind(location))
	if e.inside:option(ui,"Вернуться на ферму",e.leave)

func house(ui)->void:
	var e=estate
	var m=e.m
	var level:int=e.data.home
	var current:String="Грядки в саду  %d/3   ·   Время роста гибридов  −%d%%"%[e.capacity(),8*(level-1)]
	if level==1:current="Одна грядка в саду. Первый гибрид растёт 19 с."
	if level==5:current+="\nВсе комнаты открыты."
	ui.tip17("%s   ·   Дом %d/5"%[e.HOME_STAGE[level-1],level],current,"home")
	option(ui,"Войти в дом   ·   Комнаты, мебель и питомцы",e.rooms.enter)
	if level<5:
		var due:int=e.HOME_COST[level-1]
		var beds:="Грядки  %d → %d"%[e.capacity(),e.slots_at(level+1)] if e.capacity()!=e.slots_at(level+1) else "Грядки  %d/3"%e.capacity()
		var preview:String="%s   ·   Рост гибрида  %.1f → %.1f с"%[beds,e.grow_time(3,level),e.grow_time(3,level+1)]
		ui.tip17("Откроется комната «%s»"%e.rooms.ROOMS[level],preview.replace(".",","),"up")
		if e.inside:
			var offer:Button=ui.primary17("Улучшить дом   ·   %d монет"%due,e.home_upgrade.bind(level))
			ui.task_readouts.append(func():
				offer.disabled=m.money<due
				offer.text="Улучшить дом   ·   %d монет"%due+("   ·   Не хватает %d"%(due-m.money) if offer.disabled else ""))
		else:
			option(ui,"К улучшению в саду   ·   %d монет"%due,in_garden.bind("Дом и одежда"))
			ui.info("Сначала войдите в сад. Оплата только при улучшении.",24)

func build(ui)->void:
	var e=estate
	var m=e.m
	var c=e.c
	var data:Dictionary=e.data
	e.roll_date()
	if e.rooms.active:
		e.rooms.menu(ui)
		return
	if ui.page=="Усадьба":
		hub(ui)
		return
	if ui.page=="Дом и одежда":
		house(ui)
		var skin=m.game.player.body
		if skin.has_method("change_outfit"):
			ui.info("Наряд на всех фермах",29)
			for index in skin.WARDROBE.size():
				var picked:bool=c.profile.get("outfit",0)==index
				option(ui,("✓  " if picked else "")+skin.WARDROBE[index],outfit.bind(index),not picked)
	elif ui.page=="Календарь":
		var requested:int=e.festival_plant()
		ui.tip17(e.EVENTS[e.season_kind()],"Раз в день дарите цветок «%s». Награда — 65 монет, 2 кристалла и украшение «%s»."%[e.FLOWERS[requested],e.FURNITURE[e.gift()]],"star")
		if data.festival_today or data.stock[requested]>0:
			option(ui,"Подарок вручён" if data.festival_today else ("Подарить   ·   "+e.FLOWERS[requested]),e.present,not data.festival_today)
		else:
			option(ui,"Как вырастить в саду   ·   "+e.FLOWERS[requested],in_garden.bind("Скрещивание"))
		ui.info("Задания до полуночи · за все три +2 💎")
		for index in 3:
			var id:int=index
			var btn:=option(ui,"",e.claim_daily.bind(id))
			ui.task_readouts.append(func():
				btn.text="%s  ·  %d/%d\n%s"%[e.DAILY[id],e.progress(id),e.TARGETS[id],"Награда получена" if data.claimed[id] else ("Забрать " if e.progress(id)>=e.TARGETS[id] else "Награда   ·   ")+str([30,45,20][id])+" монет"]
				btn.disabled=data.claimed[id] or e.progress(id)<e.TARGETS[id])
		if data.festival_today or data.stock[requested]>0:option(ui,"Открыть грядки в саду",in_garden.bind("Скрещивание"))
	elif ui.page=="Скрещивание":
		if not e.inside:
			ui.primary17("Войти в сад для скрещивания",in_garden.bind("Скрещивание"))
			ui.tip17("Нужны цветы из сада","Начните с сакуры и ириса. Для первого скрещивания нужна одна свободная грядка.","flower")
			option(ui,"Дом и сад",estate.open_hub)
			return
		ui.tip17("Новый сорт   ·   +3 кристалла","Соберите по одному цветку из рецепта и нажмите «Посадить». Награда за первый сбор «Золотой зари» — 7 кристаллов.","flower")
		var stock:=PackedStringArray()
		for k in 7:
			if data.known[k]:stock.append("%s × %d"%[e.FLOWERS[k],data.stock[k]])
		ui.info("  ·  ".join(stock))
		for k in e.capacity():
			var id:int=k
			var bed:Dictionary=data.beds[id]
			if bed.is_empty():
				ui.info("Грядка %d свободна"%(id+1),25)
				continue
			var btn:=option(ui,"",e.reap.bind(id))
			ui.task_readouts.append(func():
				btn.text="Грядка %d · %s · %s"%[id+1,e.FLOWERS[bed.id],"Собрать" if bed.left<=0 else "%d с"%ceili(bed.left)]
				btn.disabled=bed.left>0)
		var shown:=[]
		for k in range(3,7):
			var parents:=PackedStringArray()
			var missing:=-1
			for i in e.PAIRS[k-3]:
				parents.append(e.FLOWERS[i])
				if missing<0 and data.stock[i]<1:missing=i
			var action:String="Посадить" if e.can_cross(k) else ("Грядки заняты" if missing<0 else "Не хватает цветов")
			var duration:String=("%.1f с"%e.grow_time(k,data.home)).replace(".",",")
			option(ui,"%s   ·   %s\n%s   ·   %s"%[action,e.FLOWERS[k]," + ".join(parents),duration],e.breed.bind(k),e.can_cross(k))
			if missing>=0 and missing<3 and not missing in shown:
				shown.append(missing)
				option(ui,"Показать куст   ·   "+e.FLOWERS[missing],e.goal.bind(e.GROVES[missing]))
			if data.stock[k]>0:option(ui,"Продать · "+e.FLOWERS[k]+(" · 80 монет" if k==6 else " · 16 монет"),e.sell.bind(k))
		if data.home<5:option(ui,"Ускорить выращивание   ·   Улучшить дом",ui.show_page.bind("Дом и одежда"))
	elif ui.page=="Украшения":
		ui.tip17(("Японский сад" if e.inside else c.REGIONS[c.region])+"  ·  %d монет"%m.money,"Украшения меняют внешний вид участка. Выберите предмет и место. Оплата при установке, перенос бесплатный.","flower")
		for k in e.FURNITURE.size():
			var spare:int=data.rewards.count(k)
			option(ui,e.FURNITURE[k]+("  ·  в запасе %d"%spare if spare>0 else "  ·  %d монет"%e.PRICES[k]),e.begin_place.bind(k),e.placements().size()<24 and (spare>0 or m.money>=e.PRICES[k]))
		if not e.placements().is_empty():ui.info("На участке · перемещение бесплатно")
		for k in e.placements().size():
			var entry:Dictionary=e.placements()[k]
			var what:String=e.FURNITURE[entry.id]+" №"+str(k+1)
			option(ui,"Перенести · "+what,e.begin_place.bind(entry.id,k))
			option(ui,"Убрать в запас · "+what,e.store_item.bind(k))
	elif ui.page in ["Карта двора","Карта сада"]:
		var map:=Atlas.new()
		ui.body.add_child(map)
		map.setup(e,true)
		ui.info("Синий — вы, жёлтый ободок — цель. Красный отмечает места, где нужна помощь.")
		var spots:=map.points.duplicate()
		spots.sort_custom(func(a,b):return a[3] and not b[3])
		for point in spots:
			var caption:String=point[1]
			if point[3]:
				var hint:="собрать" if e.inside else "проверить"
				for i in 8:
					if not e.inside and point[0]==m.desk(i):hint="нужен продавец" if not m.service(i) else "пополнить товар"
				caption="!  "+caption+" · "+hint
			option(ui,caption,e.goal.bind(point[0]))
	elif ui.page=="Постройки" and "growth" in m:
		m.growth.menu(ui)
		return
	elif ui.page in ["Мой дом","Комнаты","Мебель","Расстановка","Стены и пол","Витрина наград","Питомцы"]:
		ui.primary17("Войти в дом   ·   "+ui.page,in_house.bind(ui.page))
		ui.tip17("Свой дом","Мебель и питомцы нужны для уюта. Вход бесплатный. Состояние комнат сохраняется.","home")
	if ui.trail.is_empty() or ui.trail.back().name!="Усадьба":option(ui,"Дом и сад",estate.open_hub)

func outfit(index:int)->void:
	var body=estate.g.player.body
	if index<0 or index>=body.WARDROBE.size():return
	estate.c.profile["outfit"]=index
	estate.g.valley.data.style=false
	estate.g.valley.data.clothes.fill(-1)
	body.change_outfit(index)
	estate.g.valley.kit.wear()
	estate.save()
	estate.ui.rebuild()
