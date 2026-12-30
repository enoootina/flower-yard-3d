extends RefCounted

# Display labels are separate from save-independent page keys.
const LABELS:={
	"Меню":"Меню фермы","Кампания":"Цель уровня","Экспедиции":"Мои фермы","Заказы 📜":"Заказы",
	"Достижения 🏆":"Достижения","Таланты 💎":"Таланты","Управление":"Улучшения",
	"Люди и доставка":"Работники","Копии":"Сохранения","Поставки":"Грузовые рейсы",
	"Окрестности":"Окрестности долины","Запасы":"Склад","Лавки":"Витрины лавок",
	"Двор":"Дела во дворе","Бригады":"Участки бригады","Перестановка":"Перенос лавок"
}
const HOME:=[
	["Ферма","Ферма","Склад и мастерские","tractor"],
	["Доставка","Доставка","Тележка и рейсы","cart"],
	["Задания","Задания","Заказы и события","check"],
	["Награды","Награды","Таланты и призы","cup"],
	["Карта мира","Карта мира","Долина и поездки","route"],
	["Усадьба","Усадьба","Дом и сад","home"],
	["Настройки","Настройки","Звук и графика","gear"],
	["Копии","Сохранения","Копии и перенос","save"]
]
const GROUPS:={
	"Ферма":[
		["Запасы","Склад","Товары и запасы","box"],
		["Производство","Мастерские","Рецепты и сырьё","honey"],
		["Управление","Улучшения","Бег и расширение","up"],
		["Техника","Техника","Машины и полив","tractor"],
		["Сад и торговля","Посадки","Кусты и реклама","flower"],
		["Лавки","Лавки","Размер витрин","shop"],
		["Перестановка","Переставить","Обмен лавками","swap"],
		["Сводка дня","Итоги дня","Продажи и доход","book"],
		["Экономика","Экономика","Цены, банк, опт","shop"],
		["Команда","Команда","Все работники","crew"],
		["Здания","Здания","Уровни построек","home"],
		["Сотрудники","Сотрудники","Навыки и форма","crew"]],
	"Доставка":[
		["Моя тележка","Моя тележка","Найти и загрузить","cart"],
		["Поставки","Рейсы","Груз и маршрут","box"],
		["Люди и доставка","Работники","Навыки и задания","crew"],
		["Бригады","Бригада","Сбор и доставка","route"],
		["Смена на ферме","Моя смена","Работа в отъезде","tractor"],
		["Площадь и вокзал","Вокзал","Поезд и площадь","shop"],
		["Автопарк","Автопарк","Авто и водители","tractor"],
		["Автомаршруты","Маршруты","Поставки по плану","route"]],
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
		["Достижения 🏆","Достижения","Получить призы","cup"],
		["Таланты 💎","Таланты","Усилить героя","up"],
		["Знаки отличия","Знаки отличия","Успехи в долине","star"],
		["Дневник","Дневник","Подарок дня","book"],
		["Компания","Компания","Бренд и филиалы","shop"],
		["Гербарий","Гербарий","Редкие растения","flower"]],
	"Карта мира":[
		["Карта двора","Карта фермы","Здания и цели","route"],
		["Долина","Долина","Посёлок и пастбища","valley"],
		["Окрестности","Окрестности","Сад, озеро и город","flower"],
		["Путешествия","Поездки","Пять маршрутов","bouquet"],
		["Экспедиции","Мои фермы","Сменить регион","home"],
		["Фотокамера","Фото","Снимки и альбом","photo"],
		["Районы","Новые районы","Сады, порт и вокзал","tractor"],
		["Империя","Империя","После 30 уровня","cup"]]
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
	if not DRAWINGS.has(id):return ui.market.game.book.icon(id)
	if not cache.has(id):
		var raw:='<svg width="64" height="64" viewBox="0 0 64 64" xmlns="http://www.w3.org/2000/svg"><g stroke="#463931" stroke-width="2.6" stroke-linecap="round" stroke-linejoin="round">'+str(DRAWINGS[id])+'</g></svg>'
		var image:=Image.new()
		image.load_svg_from_string(raw,1.5)
		cache[id]=ImageTexture.create_from_image(image)
	return cache[id]

static func caption(parent:Control,text:String,points:int,color:Color)->Label:
	var node:=Label.new()
	node.text=text
	node.add_theme_font_size_override("font_size",points)
	node.add_theme_color_override("font_color",color)
	node.mouse_filter=Control.MOUSE_FILTER_IGNORE
	parent.add_child(node)
	return node

static func tile(ui,parent:Control,row:Array,hero:=false)->Button:
	var address:String=row[0]
	var b:Button=ui.button(parent,"",ui.show_page.bind(address))
	b.name="Link"+str(parent.get_child_count())
	b.set_meta("target",address)
	b.tooltip_text=row[1]+" · "+row[2]
	b.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	b.custom_minimum_size=Vector2(0,148 if hero else (158 if ui.page=="Ферма" else 172))
	b.focus_mode=Control.FOCUS_NONE
	var style:=StyleBoxFlat.new()
	style.bg_color=Color("#ffdd90" if hero else "#235f52")
	style.border_color=Color("#dca465" if hero else "#448675")
	style.set_border_width_all(2)
	style.border_width_bottom=6
	style.set_corner_radius_all(23)
	for key in ["normal","hover","pressed"]:
		var shape:=style.duplicate() as StyleBoxFlat
		if key=="pressed":shape.bg_color=style.bg_color.darkened(.12)
		elif key=="hover":shape.bg_color=style.bg_color.lightened(.05)
		b.add_theme_stylebox_override(key,shape)
	var parts:=HBoxContainer.new()
	b.add_child(parts)
	parts.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT,Control.PRESET_MODE_MINSIZE,18)
	parts.add_theme_constant_override("separation",16)
	parts.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var icon:=TextureRect.new()
	icon.texture=pictogram(ui,row[3])
	icon.custom_minimum_size=Vector2(83 if hero else 65,65)
	icon.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.mouse_filter=Control.MOUSE_FILTER_IGNORE
	parts.add_child(icon)
	var words:=VBoxContainer.new()
	parts.add_child(words)
	words.mouse_filter=Control.MOUSE_FILTER_IGNORE
	words.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	words.alignment=BoxContainer.ALIGNMENT_CENTER
	words.add_theme_constant_override("separation",6)
	var title:=caption(words,row[1],32 if hero else 29,Color("#264333" if hero else "#fff6d8"))
	var note:=caption(words,row[2],25 if hero else 24,Color("#5c532e" if hero else "#bfe5d6"))
	title.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	note.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	if hero:caption(parts,"›",53,Color("#87561f")).size_flags_vertical=Control.SIZE_SHRINK_CENTER
	if hero:
		ui.task_readouts.append(func():
			if ui.c.guild.finished():note.text="Все уровни пройдены   ·   Мои результаты"
			else:note.text="Забрать награду" if ui.c.ready_to_advance() else ("%d%%   ·   Далее %s"%[ui.c.percent(),ui.market.game.expansion.title(ui.c.guild.number()+1)] if ui.c.guild.number()>=7 else "Мои цели   ·   %d%% выполнено"%ui.c.percent()))
	if address in ["Награды","Достижения 🏆","Знаки отличия"]:
		ui.task_readouts.append(func():
			var reward:bool=ui.c.guild.claimable() if address=="Знаки отличия" else ui.c.has_unclaimed()
			note.text="Забрать приз" if reward else row[2]
			note.add_theme_color_override("font_color",Color("#ffcf72" if reward else "#bfe5d6")))
	return b

static func build(ui)->void:
	var rows:Array
	if ui.page=="Меню":
		var level:int=ui.c.guild.number()
		var title:String="Уровень %d   ·   %s"%[level,ui.c.REGIONS[ui.c.region]]
		tile(ui,ui.body,["Кампания",title,"Мои цели","star"],true)
		rows=HOME
	else:
		rows=GROUPS[ui.page]
	var grid:=GridContainer.new()
	grid.columns=2
	grid.add_theme_constant_override("h_separation",15)
	grid.add_theme_constant_override("v_separation",15)
	ui.body.add_child(grid)
	for row in rows:tile(ui,grid,row)
	if ui.page=="Меню":ui.market.game.expansion.home_link(ui)
