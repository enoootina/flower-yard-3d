extends RefCounted
const Atlas=preload("res://scripts/pocket_map.gd")
const TITLES:=["Усадьба","Дом и одежда","Скрещивание","Украшения","Календарь","Карта сада","Карта двора","Постройки","Мой дом","Комнаты","Мебель","Расстановка","Стены и пол","Витрина наград","Питомцы"]
var estate
func option(ui,title:String,action:Callable,active:=true)->Button:
	var btn:Button=ui.button(ui.body,title,action)
	btn.disabled=not active
	return btn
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
		if e.inside:
			ui.info("Японский сад · ферма на паузе\nПодойдите к кусту за цветком. После сбора он зацветёт снова через 14 с.",26)
			option(ui,"Скрещивание  ·  %d/7 сортов"%data.known.count(true),ui.show_page.bind("Скрещивание"))
		else:
			option(ui,"Войти в японский сад\nСакура, дом и редкие цветы",e.enter)
			option(ui,"Долина   ·   Деревня, пастбища, мастерские",ui.show_page.bind("Долина"))
			option(ui,"Улучшить постройки",ui.show_page.bind("Постройки"))
		option(ui,"Дом и одежда  ·  %d/5"%data.home,ui.show_page.bind("Дом и одежда"))
		option(ui,"Календарь  ·  "+e.EVENTS[e.season_kind()]+("  •" if e.reward_ready() else ""),ui.show_page.bind("Календарь"))
		option(ui,"Украшения  ·  %d/24"%e.placements().size(),ui.show_page.bind("Украшения"))
		option(ui,"Карта и подсказки",ui.show_page.bind("Карта сада" if e.inside else "Карта двора"))
		if e.inside:option(ui,"Вернуться на ферму",e.leave)
		else:option(ui,"Настройки",ui.show_page.bind("Настройки"))
		return
	if ui.page=="Дом и одежда":
		ui.info("Ваш дом · "+e.HOME_STAGE[data.home-1]+"\nГрядок %d  ·  Время выращивания −%d%%"%[e.capacity(),8*(data.home-1)])
		option(ui,"Войти в дом  ·  мебель, питомцы и награды",e.rooms.enter)
		if not e.inside:option(ui,"К дому в японском саду",e.enter)
		elif data.home<5:
			var due:int=e.HOME_COST[data.home-1]
			var offer:=option(ui,"%s · %d монет"%[e.HOME_STAGE[data.home],due],e.home_upgrade,m.money>=due)
			ui.task_readouts.append(func():offer.disabled=m.money<due)
		var skin=m.game.player.body
		if skin.has_method("change_outfit"):
			ui.info("Наряд на всех фермах",29)
			for index in skin.WARDROBE.size():
				var picked:bool=c.profile.get("outfit",0)==index
				option(ui,("✓  " if picked else "")+skin.WARDROBE[index],outfit.bind(index),not picked)
	elif ui.page=="Календарь":
		ui.info(e.EVENTS[e.season_kind()]+" · "+["зима","весна","лето","осень"][e.season_kind()],31)
		ui.info("Вырастите сорт «%s» и подарите его на празднике. За день принимают один подарок.\nНаграда  ·  65 монет, 2 💎 и «%s»"%[e.FLOWERS[e.festival_plant()],e.FURNITURE[e.gift()]])
		option(ui,"Подарок вручен" if data.festival_today else ("Подарить · "+e.FLOWERS[e.festival_plant()]),e.present,not data.festival_today and data.stock[e.festival_plant()]>0)
		ui.info("Задания до полуночи · за все три +2 💎")
		for index in 3:
			var id:int=index
			var btn:=option(ui,"",e.claim_daily.bind(id))
			ui.task_readouts.append(func():
				btn.text="%s  ·  %d/%d\n%s"%[e.DAILY[id],e.progress(id),e.TARGETS[id],"Награда получена" if data.claimed[id] else "Забрать "+str([30,45,20][id])+" монет"]
				btn.disabled=data.claimed[id] or e.progress(id)<e.TARGETS[id])
		option(ui,"Скрестить сорта" if e.inside else "Войти в японский сад",ui.show_page.bind("Скрещивание") if e.inside else e.enter)
	elif ui.page=="Скрещивание":
		ui.info("Соберите по цветку каждого родительского сорта. За первое цветение нового сорта вы получите 3 💎, за золотой — 7 💎.")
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
		for k in range(3,7):
			var parents:=PackedStringArray()
			for i in e.PAIRS[k-3]:parents.append(e.FLOWERS[i])
			option(ui," + ".join(parents)+"\n→ "+e.FLOWERS[k],e.breed.bind(k),e.can_cross(k))
			if data.stock[k]>0:option(ui,"Продать · "+e.FLOWERS[k]+(" · 80 монет" if k==6 else " · 16 монет"),e.sell.bind(k))
		option(ui,"Больше грядок · улучшить дом",ui.show_page.bind("Дом и одежда"))
	elif ui.page=="Украшения":
		ui.info(("Японский сад" if e.inside else c.REGIONS[c.region])+"  ·  %d монет\nВыберите украшение и укажите место на земле. Плата списывается при установке."%m.money)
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
	elif ui.page in ["Мой дом","Комнаты","Мебель","Расстановка","Стены и пол","Витрина наград","Питомцы"]:
		option(ui,"Войти в дом",e.rooms.enter)
	option(ui,"Назад в усадьбу",estate.open_hub)

func outfit(index:int)->void:
	var body=estate.g.player.body
	if index<0 or index>=body.WARDROBE.size():return
	estate.c.profile["outfit"]=index
	estate.g.valley.data.style=false
	body.change_outfit(index)
	estate.g.valley.kit.wear()
	estate.save()
	estate.ui.rebuild()
