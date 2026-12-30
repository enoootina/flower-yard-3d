extends RefCounted

# Display labels are separate from save-independent page keys.
const LABELS:={
	"Меню":"Моя ферма","Усадьба":"Дом и сад","Долина":"Рыбалка и животные","Карта мира":"Куда поехать","Кампания":"Цель уровня","Экспедиции":"Мои фермы","Заказы 📜":"Заказы",
	"Достижения 🏆":"Достижения","Таланты 💎":"Таланты","Управление":"Улучшения",
	"Люди и доставка":"Работники","Копии":"Сохранения","Поставки":"Грузовые рейсы",
	"Окрестности":"Сад, озеро и город","Запасы":"Склад","Лавки":"Витрины лавок",
	"Двор":"Дела во дворе","Бригады":"Участки бригады","Перестановка":"Перенос лавок",
	"Автомаршруты":"Маршрут грузовика","Производства":"Мои производства"
}
const HOME:=[
	["Ферма","Ферма","Лавки и склад","tractor"],
	["Доставка","Доставка","Тележка и грузы","cart"],
	["Задания","Задания","Заказы и события","check"],
	["Награды","Награды","Таланты и призы","cup"],
	["Карта мира","Карта мира","Куда поехать","route"],
	["Усадьба","Дом и сад","Редкие сорта","home"],
	["Настройки","Настройки","Звук и графика","gear"],
	["Копии","Сохранения","Копия и перенос","save"]
]
const GROUPS:={
	"Ферма":[
		["Запасы","Склад","Товары и запасы","box"],
		["Производство","Мастерские","Рецепты и сырьё","honey"],
		["Управление","Улучшения","Бег и расширение","up"],
		["Техника","Техника","Машины и полив","tractor"],
		["Сад и торговля","Посадки","Кусты и реклама","flower"],
		["Лавки","Лавки","Размер витрин","shop"],
		["Перестановка","Переставить","Поменять места","swap"],
		["Сводка дня","Итоги дня","Продажи и доход","book"],
		["Экономика","Экономика","Цены, банк, опт","shop"],
		["Команда","Команда","Найм и работа","crew"],
		["Постройки","Постройки","Доход и скорость","home"],
		["Сотрудники","Сотрудники","Навыки и форма","crew"]],
	"Доставка":[
		["Моя тележка","Моя тележка","Найти и загрузить","cart"],
		["Поставки","Рейсы","Груз и маршрут","box"],
		["Люди и доставка","Работники","Навыки и задания","crew"],
		["Бригады","Бригада","Сбор и доставка","route"],
		["Смена на ферме","Моя смена","Работа в отъезде","tractor"],
		["Площадь и вокзал","Вокзал","Поезд и площадь","shop"],
		["Автопарк","Автопарк","Грузовики и водители","tractor"],
		["Автомаршруты","Маршруты","Автодоставка","route"]],
	"Задания":[
		["Кампания","Цель уровня","Что делать дальше","check"],
		["Заказы 📜","Заказы","Принять и сдать","box"],
		["Поручения","Поручения","Задачи долины","valley"],
		["Календарь","Календарь","Задания на день","book"],
		["Праздники","Праздники","Заказы города","party"],
		["Путь фермы","Путь фермы","Все 30 уровней","route"],
		["История","Шесть глав","Крупные заказы","book"],
		["Афиша","Афиша","Редкие события","party"]],
	"Награды":[
		["Достижения 🏆","Достижения","Забрать призы","cup"],
		["Таланты 💎","Таланты","Усилить героя","up"],
		["Знаки отличия","Медали","Успехи в долине","star"],
		["Дневник","Дневник","Подарок дня","book"],
		["Компания","Компания","Бренд и филиалы","shop"],
		["Гербарий","Гербарий","Редкие растения","flower"]],
	"Карта мира":[
		["Карта двора","Карта фермы","Здания и цели","route"],
		["Долина","Долина","Рыбалка и звери","valley"],
		["Окрестности","Окрестности","Сад, озеро и город","flower"],
		["Путешествия","Поездки","Пять маршрутов","bouquet"],
		["Экспедиции","Мои фермы","Другие регионы","home"],
		["Фотокамера","Фото","Снимки и альбом","photo"],
		["Районы","Районы","Бизнес с ур. 8","tractor"],
		["Империя","Империя","После уровня 30","cup"]]
}
const DRAWINGS:={
	"cart":'<path d="M6 13H14L23 43H53M18 22H59L53 40H23" fill="#e99157" stroke-width="4"/><path d="M19 26H57M22 34H54" stroke="#ffe3a0"/><circle cx="27" cy="50" r="7" fill="#75c5be"/><circle cx="49" cy="50" r="7" fill="#75c5be"/><path d="M24 21L29 10H40L45 21" fill="#fabc59"/>',
	"cup":'<path d="M19 15H5Q6 35 25 32M45 15H59Q58 35 39 32" stroke="#ffba48" stroke-width="6" fill="none"/><path d="M16 9H48Q49 34 36 39V46L47 50V56H17V50L28 46V39Q15 34 16 9Z" fill="#ffd655"/><path d="M32 13L35 20L42 21L37 26L38 32L32 29L26 32L27 26L22 21L29 20Z" fill="#ed8056"/>',
	"check":'<rect x="10" y="9" width="44" height="48" rx="6" fill="#ffeecc"/><rect x="22" y="5" width="20" height="10" rx="3" fill="#f6ad51"/><path d="M19 31L28 40L45 22" fill="none" stroke="#1b9566" stroke-width="7"/>',
	"box":'<path d="M6 17L31 5L58 17V46L31 58L6 46Z" fill="#ffcb7a"/><path d="M6 17L31 30L58 17V46L31 58V30" fill="#e48b57"/><path d="M16 12L42 24V35L48 32V21L23 9Z" fill="#fff1d2"/>',
	"save":'<path d="M8 7H45L56 18V56H8Z" fill="#73b9e3"/><path d="M18 7H43V24H18Z" fill="#315c7d"/><path d="M17 56V33H47V56" fill="#fff4cc"/><path d="M24 41H40M24 49H36M36 12V19" stroke="#e59c5b"/>',
	"up":'<path d="M7 29L32 5L57 29H43V53H21V29Z" fill="#92d585"/><path d="M31 22L37 28M31 22L25 28" stroke="#fff1c8" stroke-width="4"/>',
	"swap":'<path d="M6 22L22 6V16H52V29H22V37ZM58 42L42 58V48H12V35H42V27Z" fill="#92d5bd"/>',
	"shop":'<rect x="10" y="16" width="44" height="39" fill="#f4cb83"/><path d="M7 24L13 9H51L57 24V30H7Z" fill="#f17e75"/><path d="M23 11L20 27M40 11L43 27" stroke="#fff1c8" stroke-width="7"/><path d="M20 55V37H43V55" fill="#6bc8c2"/>'
}
static var cache:={}
static func pictogram(ui,id:String)->Texture2D:
	var illustrated:=preload("res://scripts/paper17.gd").seal(id)
	if illustrated:return illustrated
	if not DRAWINGS.has(id):return ui.market.game.book.icon(id)
	if not cache.has(id):
		var raw:='<svg width="64" height="64" viewBox="0 0 64 64" xmlns="http://www.w3.org/2000/svg"><g stroke="#463931" stroke-width="2.6" stroke-linecap="round" stroke-linejoin="round">'+str(DRAWINGS[id])+'</g></svg>'
		var image:=Image.new()
		image.load_svg_from_string(raw,1.5)
		cache[id]=ImageTexture.create_from_image(image)
	return cache[id]

const Art=preload("res://scripts/paper17.gd")
const POINTERS:={
	"Ферма":["Больше цветов и продаж","Расширяйте посадки, нанимайте помощников и увеличивайте запас цветов в лавках.","tractor"],
	"Доставка":["Перевозите больше за раз","В «Моей тележке» можно найти тележку и проверить груз. В рейсах платят за полную поставку.","cart"],
	"Задания":["С чего начать","Для перехода на новый уровень выполните его цели. Заказы и события дают дополнительные награды.","check"],
	"Награды":["Как потратить кристаллы","Заберите награды за достижения и откройте «Таланты», чтобы выбрать постоянный бонус.","cup"],
	"Карта мира":["Поездки по желанию","Начните на ферме. В Долине можно заработать на рыбалке, а дома вырастить редкие цветы.","route"]
}
const SHADES:=["#def0d5","#deeff6","#ffe2c9","#ffedb9","#d0ede5","#f3e3f7","#fffdf1","#fffdf1"]
static func tile(ui,parent:Control,row:Array,height:int,hero:=false)->Button:
	var address:String=row[0]
	var b:Button=ui.button(parent,"",ui.show_page.bind(address))
	b.name="Link"+str(parent.get_child_count())
	b.set_meta("target",address)
	b.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	b.custom_minimum_size=Vector2(0,height)
	b.focus_mode=Control.FOCUS_NONE
	var main:bool=ui.page=="Меню"
	var paint:=Art.HONEY if hero else (Color(SHADES[b.get_index()%8]) if main else Art.PALE)
	Art.skin(b,paint,Color("#cf8e3f") if hero else paint.lerp(Color("#725739"),.23),Art.INK,26,6,9)
	var parts:=HBoxContainer.new()
	b.add_child(parts)
	parts.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT,Control.PRESET_MODE_MINSIZE,12)
	parts.add_theme_constant_override("separation",10)
	parts.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var icon:=TextureRect.new()
	icon.texture=pictogram(ui,row[3])
	icon.custom_minimum_size=Vector2(119 if hero else (91 if main else 73),57)
	icon.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.mouse_filter=Control.MOUSE_FILTER_IGNORE
	parts.add_child(icon)
	var words:=VBoxContainer.new()
	parts.add_child(words)
	words.mouse_filter=Control.MOUSE_FILTER_IGNORE
	words.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	words.alignment=BoxContainer.ALIGNMENT_CENTER
	words.add_theme_constant_override("separation",5)
	var title:=Art.label(words,row[1],35 if hero else (33 if main else 30),Color("#58351d") if hero else Art.INK,true)
	var note:=Art.label(words,row[2],28 if hero else 25,Art.BROWN if hero else Art.SOFT)
	if hero:
		var guide=ui.market.game.first17
		var quick:Button=ui.button(parts,"",guide.confirm.bind(b))
		guide.guard_press(quick,b)
		quick.name="DirectAction"
		quick.focus_mode=Control.FOCUS_NONE
		quick.custom_minimum_size=Vector2(171,93)
		quick.size_flags_vertical=Control.SIZE_SHRINK_CENTER
		Art.skin(quick,Art.PINE,Color("#0c372d"),Art.PALE,21,5,8)
		Art.weight(quick,26,true)
		words.move_child(note,0)
		title.add_theme_font_size_override("font_size",31)
		ui.task_readouts.append(func():
			note.text="Цель уровня %d   ·   %d%%   ›"%[ui.c.guild.number(),ui.c.percent()]
			quick.visible=not ui.c.ready_to_advance() and not ui.c.guild.finished()
			if ui.c.guild.finished():title.text="Все уровни пройдены"
			elif ui.c.ready_to_advance():title.text="Забрать награду"
			else:
				title.text=guide.heading()
				b.set_meta("intent",guide.intent())
				var caption:String=guide.short_label(true)+" ›"
				if quick.text==caption:return
				quick.text=caption
				var face:Font=quick.get_theme_font("font")
				var points:=26
				while points>19 and face.get_multiline_string_size(quick.text,HORIZONTAL_ALIGNMENT_CENTER,146.,points).y>74.:points-=1
				if quick.get_theme_font_size("font_size")!=points:quick.add_theme_font_size_override("font_size",points))
	if address in ["Награды","Достижения 🏆","Знаки отличия"]:
		ui.task_readouts.append(func():
			var reward:bool=ui.c.guild.claimable() if address=="Знаки отличия" else ui.c.has_unclaimed()
			note.text="Забрать приз" if reward else row[2]
			note.add_theme_color_override("font_color",Color("#a44a17") if reward else Art.SOFT))
	return b

static func build(ui)->void:
	var rows:Array
	var free:int=int(ui.modal.offset_bottom-ui.modal.offset_top)-320
	if ui.page=="Меню":
		tile(ui,ui.body,["Кампания","Цель уровня","Мои цели","star"],154,true)
		var bar:=HBoxContainer.new()
		bar.add_theme_constant_override("separation",14)
		ui.body.add_child(bar)
		var shortcuts:=["Первые шаги","Управление","Запасы"]
		if ui.c.guild.number()>=8:shortcuts.append("Автопарк")
		for p in shortcuts:
			var b:Button=ui.button(bar,LABELS.get(p,p),ui.show_page.bind(p))
			b.set_meta("target",p)
			b.custom_minimum_size.y=99
			b.size_flags_horizontal=Control.SIZE_EXPAND_FILL
			Art.skin(b,Art.LEAF if p=="Первые шаги" else Art.PINE,Color("#103c2d"),Art.PALE)
			Art.weight(b,28 if shortcuts.size()>3 else 31,true)
		free-=279
		if ui.c.guild.number()>=8:free-=111
		rows=HOME
	else:
		var text:Array=POINTERS[ui.page]
		ui.tip17(text[0],text[1],text[2])
		free-=184
		rows=GROUPS[ui.page]
	var grid:=GridContainer.new()
	grid.columns=2
	grid.add_theme_constant_override("h_separation",15)
	grid.add_theme_constant_override("v_separation",14)
	ui.body.add_child(grid)
	var count:=ceili(rows.size()*.5)
	var height:=clampi(floori((free+14.)/count)-14,115,221)
	for row in rows:tile(ui,grid,row,height)
	if ui.page=="Меню" and ui.c.guild.number()>=8:ui.market.game.expansion.home_link(ui)

static func help(ui)->void:
	ui.tip17("Как пройти уровень","Сначала выполните цель на золотой карточке в меню. Остальные разделы можно осваивать постепенно.","star")
	ui.primary17("Показать мой следующий шаг   ›",ui.show_page.bind("Первые шаги"))
	for item in preload("res://scripts/welcome_panel.gd").LESSONS.slice(0,3):ui.tip17(item[1],item[2],item[0])
	ui.tip17("Куда вложить первые монеты","Сначала откройте фиалки. Когда денег станет больше, ускорьте бег героя. Если лавки быстро пустеют, расширьте витрины.","tractor")
	ui.button(ui.body,"Выбрать улучшение   ›",ui.show_page.bind("Управление"))
	ui.tip17("Куда поехать в свободное время","В Долине ловите рыбу и выполняйте поручения. В «Доме и саду» скрещивайте цветы. С уровня 8 появятся районы с предприятиями.","route")
	ui.button(ui.body,"Открыть карту мира   ›",ui.show_page.bind("Карта мира"))
static func caption(parent:Control,text:String,points:int,color:Color)->Label:
	var node:=Label.new()
	node.text=text
	node.add_theme_font_size_override("font_size",points)
	node.add_theme_color_override("font_color",color)
	node.mouse_filter=Control.MOUSE_FILTER_IGNORE
	parent.add_child(node)
	return node
