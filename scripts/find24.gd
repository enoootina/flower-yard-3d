extends RefCounted
## A page index, not a second transaction system. Searching changes only the
## visible links. The original game screens own confirmations, prices and gates.
const Paper=preload("res://scripts/paper17.gd")
const PAGE:="Все занятия"
const TOPICS:=["Ферма","Команда","Доставка","Задачи","Отдых","Деньги","Районы","Игра"]
# Game page, player-facing name, purpose, illustration, other words players use.
const INDEX:=[
	[
		["Прилавки","Лавки и казна","Продать урожай","shop","продажи цветы магазин прилавок монеты заработать деньги выручка очередь покупатели продавец кошелек пион фиалки маки"],
		["Запасы","Склад","Запасы и вместимость","box","корзина товар амбар разгрузить резерв сырье обмен предметы сумка"],
		["Управление","Улучшения","Бег, кусты и склад","up","быстрее скорость героя грядки посадка ряды прокачка расширить"],
		["Производство","Мастерские","Рецепты и конвейер","honey","сырье как сделать букет медоварня соты мед цветочный королевский пчелы духи варенье пасека флорист фабрика парфюм лента производство"],
		["Постройки","Постройки","Повысить выручку","home","улучшить здания стройка скорость мастерская лавки"],
		["Лавки","Витрины","Больше мест в лавке","shop","вместимость полка прилавок"],
		["Техника","Техника","Полив и машины","tractor","купить косилка трактор ускорить конвейер лента грузоподъемность транспорт"],
		["Сад и торговля","Посадки","Кусты и реклама","flower","урожай торговля рост растения сад"],
		["Подсказки фермы","Чего не хватает","Найти простои","check","проблемы сырье нехватка кончились очередь"],
		["Карта двора","Карта фермы","Найти постройку","route","план двор куда идти здания"],
		["Перестановка","Перенос лавок","Поменять местами","swap","передвинуть переставить будка"],
		["Двор","Двор","Занятия на ферме","tractor","другие дела"]
	],[
		["Команда","Найм и навыки","Сборщик и грузчик","crew","работники помощник прокачать нанять бригада сотрудники управляющий профессия форма зарплата карьера"],
		["Бригады","Участки","Где собирать урожай","route","бригада назначить автоматизация сборщики приоритет зона"],
		["Люди и доставка","Поручения","Направить грузчика","box","доставка сборщик работник следить"],
		["Смена на ферме","Пока меня нет","Работа в отъезде","home","офлайн доход смена уход отсутствие помощники"],
		["Отчёт","Расходы","Проверить бюджет","book","отчет зарплаты работники доход траты"],
		["Управление","Тренировка","Ускорить бригаду","up","быстрее работники усталость выносливость отдых"]
	],[
		["Моя тележка","Тележка","Загрузить товар","cart","найти прицеп выгрузить груз ящики"],
		["Поставки","Рейсы","Что положить в фуру","box","поставки машина грузовик погрузка катер причал отправить доставка"],
		["Площадь и вокзал","Вокзал","Поезд и калитка","route","железная дорога площадь станция"],
		["Автопарк","Автопарк","Машины и водители","tractor","нанять грузовик купить авто транспорт"],
		["Автомаршруты","Автодоставка","Настроить маршрут","route","автоматически водитель опт рейсы поставщик предприятие грузовики"],
		["Личный транспорт","Машина героя","Выбрать транспорт","tractor","пикап автомобиль ездить личный"],
		["Производства","Предприятия","Партии и запасы","box","сырье районы производство фабрика завод"]
	],[
		["Кампания","Цель уровня","Узнать, что осталось","star","следующий пройти кампания задачи задание цель"],
		["Первые шаги","Что делать","Подсказка по шагам","check","куда идти обучение помощь начать новичок как играть застрял"],
		["Заказы 📜","Заказы","Сдать товары за приз","box","контракт доска заработать кристаллы"],
		["Достижения 🏆","Достижения","Забрать кристаллы","cup","награды призы алмазы"],
		["Дневник","Подарок дня","Награда и статистика","book","дневник бонус ежедневно коллекция прогресс"],
		["Календарь","Календарь","Задания сада","flower","ежедневные подарок"],
		["Таланты 💎","Таланты","Потратить кристаллы","up","бонус алмазы магнит прокачка усиление"],
		["Путь фермы","Все уровни","Что откроется дальше","route","путь развитие прогресс глава"],
		["Поручения","Просьбы жителей","Помочь в долине","check","поручения заказы жители"],
		["Праздники","Праздники","Заработать кубки","party","события фестиваль город"],
		["Знаки отличия","Медали","Награды долины","cup","знаки отличия кристаллы"],
		["История","Сюжет","Заказы глав","book","история книга глава"],
		["Афиша","Афиша","Редкие события","party","праздник"]
	],[
		["Усадьба","Дом и сад","Вырастить редкий сорт","home","усадьба садик грядки сакура"],
		["Долина","Долина","Рыбалка и пастбища","valley","рыба ловить удочка пруд река животные мастерские слобода коровы кормить молоко сыр пастбища"],
		["Скрещивание","Новые цветы","Скрестить сорта","flower","гибриды семена редкие посадить ирис скрещивание"],
		["Дом и одежда","Улучшить дом","Комнаты и наряды","home","внешний вид одежда переодеть шляпа герой грядки"],
		["Питомцы","Питомцы","Завести друга дома","home","собака кот кошка щенок"],
		["Мебель","Мебель","Обставить комнаты","home","стол стул интерьер обстановка"],
		["Стены и пол","Отделка","Сменить стены и пол","home","обои покрытие ремонт дом"],
		["Украшения","Декор двора","Расставить украшения","flower","оформление украсить сад"],
		["Хозяйство","Животные","Уход за стадом","valley","пастбище ранчо кормить корова овца"],
		["Окрестности","Окрестности","Озеро, сады и город","route","городок торговля долина аукцион рынок прокат"],
		["Гараж","Гараж","Транспорт для долины","tractor","машина прокат автомобиль"],
		["Путешествия","Поездки","Пять маршрутов","route","гербарий экспедиции путешествовать"],
		["Экспедиции","Другие фермы","Остров и оранжерея","bouquet","сменить регион тропики зимняя переезд"],
		["Фотокамера","Фотоальбом","Сделать снимок","photo","фото камера скриншот"]
	],[
		["Прилавки","Казна","Где забрать выручку","shop","деньги монеты продажи"],
		["Цены и спрос","Цены","Настроить стоимость","shop","продажи торговля спрос прибыль"],
		["Оптовики","Опт","Продать партию","box","оптовая продажа оптом"],
		["Банк","Банк","Вклад под 2% в день","home","деньги проценты снять положить"],
		["Отчёт","Бюджет","Доходы и расходы","book","отчет экономика зарплаты"],
		["Сводка дня","Итоги дня","Прибыль и продажи","check","отчет за день статистика"],
		["Экономика","Экономика","Обзор финансов","shop","деньги торговля рынок"],
		["Компания","Компания","Развитие бизнеса","home","бренд филиалы"],
		["Мой бренд","Мой бренд","Оформить вывеску","star","логотип название фирма"],
		["Поглощения","Поглощения","Расширить сеть","swap","купить предприятие"],
		["Империя","После финала","Особняк и магазины","cup","империя турнир земля участки поместье"]
	],[
		["Районы","Карта районов","Найти предприятие","route","где открыть район уровень"],
		["Производства","Производства","Собрать партию","box","производство готовые сырье завод заказ"],
		["Заказы края","Заказы края","Сдать продукцию","check","продать заказ"],
		["Здания","Улучшить здания","Повысить цену","up","постройки отделка фасад район"],
		["Специализация","Профиль дела","Выбрать бонус","star","специализация"],
		["Праздник уровня","События","Получить кубок","cup","праздник уровня соревнования"],
		["Селекция","Селекция","Работа с сортами","flower","гибрид скрещивание"],
		["Гербарий","Гербарий","Собрать коллекцию","bouquet","редкие растения"],
		["Загородный сад","Загородный сад","Редкие сорта","flower","поместье"],
		["Бессрочные заказы","Без таймера","Постоянные заказы","book","бессрочный заказ контракт"]
	],[
		["Как играть","Как играть","Разобраться с нуля","book","помощь научиться обучение"],
		["Настройки","Настройки","Звук и графика","gear","вибрация яркость фпс батарея кадры производительность эффекты"],
		["Копии","Сохранения","Копия и перенос","save","сохранить восстановить импорт экспорт файл скачать"],
		["Управление игрой","Управление","Джойстик и шрифт","gear","размер интерфейс увеличить масштаб кнопки левша"],
		["Камера и сбор","Камера и сбор","Автосбор и подсветка","camera","обзор путь приближение"],
		["Расположение кнопок","Кнопки","Переместить на экране","swap","расположение интерфейс управление настроить"]
	]
]
var ui
var pane:=VBoxContainer.new()
var query:=LineEdit.new()
var filters:=GridContainer.new()
var group:=0
var grid:GridContainer
var dirty:=false

func setup(owner,rows:VBoxContainer)->void:
	ui=owner
	rows.add_child(pane)
	pane.hide()
	pane.add_theme_constant_override("separation",10)
	query.name="Search"
	query.placeholder_text="Найти действие, товар или место"
	query.max_length=60
	query.clear_button_enabled=true
	query.custom_minimum_size.y=94
	query.right_icon=ui.Guide.pictogram(ui,"find")
	query.add_theme_font_size_override("font_size",30)
	for state in ["normal","focus"]:
		query.add_theme_stylebox_override(state,Paper.box(Paper.PALE,Paper.LEAF if state=="focus" else Paper.LINE,22,3,18))
	query.add_theme_color_override("font_color",Paper.INK)
	query.add_theme_color_override("font_placeholder_color",Paper.SOFT)
	query.add_theme_color_override("caret_color",Paper.LEAF)
	query.add_theme_color_override("clear_button_color",Paper.INK)
	query.add_theme_color_override("clear_button_color_pressed",Paper.LEAF)
	pane.add_child(query)
	query.text_changed.connect(update_query)
	query.text_submitted.connect(func(_text):query.release_focus())
	pane.add_child(filters)
	filters.columns=4
	filters.add_theme_constant_override("v_separation",7)
	filters.add_theme_constant_override("h_separation",8)
	for n in TOPICS.size():
		var b:Button=ui.button(filters,TOPICS[n],select.bind(n))
		b.focus_mode=Control.FOCUS_NONE
		b.custom_minimum_size.y=80
		b.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		b.set_meta("topic",n)
		Paper.weight(b,28,true)

func dismiss()->void:
	if query.has_focus():query.release_focus()
	pane.hide()

func select(n:int)->void:
	query.release_focus()
	query.text=""
	group=n
	if ui.page==PAGE:
		ui.scroll.scroll_vertical=0
		ui.rebuild()

func update_query(_text:String)->void:
	if ui.page!=PAGE or dirty:return
	dirty=true
	refresh_results.call_deferred()

func refresh_results()->void:
	dirty=false
	if not is_instance_valid(ui) or ui.page!=PAGE:return
	ui.scroll.scroll_vertical=0
	ui.rebuild()

static func clean(raw:String)->String:
	var s:=raw.to_lower().replace("ё","е").strip_edges()
	for ch in ["?",",",".","!","-","/","«","»"]:s=s.replace(ch," ")
	return s

static func score(raw:String,row:Array)->int:
	var title:=clean(row[1])
	var page:=clean(row[0])
	var keys:=clean(" ".join([row[0],row[1],row[2],row[4]]))
	if title==raw or page==raw:return 1000
	var value:=0
	var words:=keys.split(" ",false)
	for term in raw.split(" ",false):
		if term in ["хочу","как","мне","где","можно","в","на","из","и","что","с","для","у"]:continue
		if " " in raw and term in ["взять","получить","найти","идти","открыть","достать","добыть","сделать","нужно","получается","почему"]:continue
		if term in words:value+=30
		elif term=="мед":return 0
		elif title.begins_with(term) or page.begins_with(term):value+=20
		elif term in keys:value+=10
		elif term.length()>=5 and term.left(term.length()-2) in keys:value+=5
		else:return 0
	return value

func results(raw:String)->Array:
	var term:=clean(raw).strip_edges()
	if term=="":return INDEX[group]
	var found:={}
	for topic in INDEX:
		for row in topic:
			var rank:=score(term,row)
			if rank>0 and (not found.has(row[0]) or found[row[0]][0]<rank):found[row[0]]=[rank,row]
	var x=ui.market.game.expansion
	# Local crop names differ between the courtyard, island and winter farms.
	for k in ui.market.TYPES.size():
		var product:String=ui.market.TYPES[k]
		var entry:=["Прилавки" if k<3 else "Производство",product,"Где продать" if k<3 else "Как изготовить","shop" if k<3 else "honey",""]
		var points:=score(term,entry)
		if points>0 and (not found.has(entry[0]) or points>found[entry[0]][0]):found[entry[0]]=[points,entry]
	for n in range(8,35):
		var site:=["site"+str(n),x.title(n),("Уровень %d"%n if n<=30 else "После финала")+("   ·   Открыто" if x.unlocked(n) else "   ·   Пока закрыто"),"route","район предприятие"]
		if n<=30:site[4]+=" "+x.works.label(n)
		var rank:=score(term,site)
		if rank>0:found[site[0]]=[rank,site]
	var sorted:=found.values()
	sorted.sort_custom(func(a,b):return a[0]>b[0] if a[0]!=b[0] else a[1][1]<b[1][1])
	return sorted.map(func(item):return item[1])

func open(id:String)->void:
	if ui.page!=PAGE:return
	query.release_focus()
	var g=ui.market.game
	if id.begins_with("site"):
		g.expansion.open_site(int(id.trim_prefix("site")))
	elif id in ["Мебель","Питомцы","Стены и пол"]:
		if g.expansion.world.active:g.expansion.exit_world()
		g.estate.pages.in_house(id)
	else:ui.show_page(id)

# Answer the most common questions without making the player open another page.
func explain(raw:String,items:Array)->void:
	var terms:=clean(raw).split(" ",false)
	var m=ui.market
	var names:Array=m.TYPES
	var first:String=items[0][0]
	if first.begins_with("site"):
		var n:=int(first.trim_prefix("site"))
		if n<=30:
			var w=m.game.expansion.works
			var r:Array=w.ROWS[n-8]
			ui.tip17("Как получить товар",w.label(r[2])+" × %d → "%r[3]+w.label(n)+" × %d. "%r[4]+w.note(n),"box")
	elif first=="Производство":
		if "мед" in terms or "пасека" in terms or "соты" in terms or "медоварня" in terms:
			var start:="На четвёртом участке постройте пасеку и медоварню. " if ui.c.sector<3 else ""
			ui.tip17("Как получить мёд" if ui.c.region==0 else "Как работает медоварня",start+"Оставьте пять цветущих кустов для пчёл. На пасеке появятся соты. Сейчас медоварне нужны соты и "+names[0 if ui.c.recipe==0 else 2].to_lower()+".","honey")
		elif "букет" in terms or "букеты" in terms or "флорист" in terms:
			ui.tip17("Что отнести к столу",names[0]+" × 2 и "+names[1]+" × 2. Стол можно построить на втором участке.","bouquet")
		elif "варенье" in terms:ui.tip17("Что отнести на кухню",names[2]+" × 3. Кухня появится на третьем участке после открытия третьей лавки.","jam")
		elif "духи" in terms or "парфюм" in terms:ui.tip17("Что нужно для фабрики",names[3]+" и "+names[m.perfume_honey()]+". Отнесите оба товара на фабрику.","perfume")
	elif first=="Команда":
		ui.tip17("Кого нанять","Сборщик приносит цветы на склад. Грузчик развозит товар со склада по лавкам. Продавца нанимают у прилавка.","crew")
	elif first=="Прилавки":
		ui.tip17("Как получить монеты","Соберите цветы, встаньте за прилавком и дождитесь оплаты. Заберите выручку у казны.","shop")
	elif first=="Долина":
		ui.tip17("Куда поехать","Выберите «Речную слободу» для рыбалки или «Пастбища», чтобы покормить животных и собрать молоко. Поездки бесплатные.","valley")
	elif first=="Запасы":
		ui.tip17("Как разгрузить корзину","Подойдите к складу. Герой выгрузит товар сам, если на складе есть место.","box")
	elif first=="Автомаршруты" or first=="Автопарк":
		ui.tip17("Как автоматизировать доставку","Сначала купите грузовик и наймите водителя. Выберите предприятие, чтобы водитель возил сырьё и забирал готовый товар.","cart")

func show_results()->void:
	pane.show()
	var active:=clean(query.text).strip_edges()!=""
	filters.visible=not active
	for b in filters.get_children():
		var chosen:bool=group==b.get_index()
		Paper.skin(b,Paper.LEAF if chosen else Color("#ece6cb"),Paper.PINE if chosen else Paper.LINE,Paper.PALE if chosen else Paper.INK,19,4,7)
	var items:=results(query.text)
	if items.is_empty():
		ui.tip17("Ничего не нашли","Попробуйте одно слово, например «мёд», «грузчик» или «рыбалка».","find")
		ui.primary17("Показать все занятия",select.bind(group))
		return
	if active:explain(query.text,items)
	if not active and group==6 and ui.c.guild.number()<8:ui.info("Первый район откроется на уровне 8. Сейчас развивайте ферму.",26)
	grid=GridContainer.new()
	grid.columns=2
	grid.add_theme_constant_override("h_separation",12)
	grid.add_theme_constant_override("v_separation",12)
	ui.body.add_child(grid)
	for row in items:
		var b:Button=ui.Guide.tile(ui,grid,row,145,false,open.bind(row[0]))
		b.set_meta("intent",["find",row[0]])
