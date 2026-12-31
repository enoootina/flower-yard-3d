extends RefCounted
const Folio=preload("res://scripts/folio.gd")
const NAMES=["Хозяйка фермы","Гардероб","Команда","Гости рынка","Котёнок и щенок","Ранчо и пруд","Склад","Цветы","Сад и площадь","Лавки","Мастерские","Техника","Автопарк","Тропический остров","Островные лавки","Зимняя оранжерея","Зимняя ярмарка","Чайный дом","Пять комнат","Сады и слобода","Курорт и торговля","Вокзал и порт","Дворцовый парк","Долина","Ремёсла и кухня","Все 24 товара","Экспедиции","Цветочные гибриды"]
const SLOTS:=[1,3,8,12,6,13,1,9,9,8,6,6,8,9,8,9,8,6,10,9,8,9,6,6,6,24,10,6]
static func title(sheet:int)->String:return NAMES[sheet-1]
static func count(sheet:int)->int:return SLOTS[sheet-1]
const Visual=preload("res://scripts/character_visual.gd")
const Barn=preload("res://scripts/atelier_view.gd")
const Models=preload("res://scripts/procedural_meshes.gd")
const Roles:=["gatherer","porter","seller","driver","mill","jam","kettle","perfume"]
const LABELS:=[
	"Садовник",
	"Сакура|Пасечник|Морской бриз",
	"Сборщица|Грузчик|Продавщица|Водитель|Флорист|Повар|Медовар|Парфюмер",
	"Постоянная гостья|Почтальон|Знатная дама|Повар|Садовод|Гостья с зонтом|Ботаник|Юная гостья|Покупательница|Моряк|Путешественница|Коллекционер",
	"Моти у воды|Моти отдыхает|Моти на прогулке|Тофу играет|Тофу отдыхает|Тофу на прогулке",
	"Корова и телёнок|Овца и ягнёнок|Коза и козлёнок|Курица и цыплята|Крольчиха и крольчонок|Утиная семья|Зяблик|Щегол|Пчела|Шмель|Голубая бабочка|Янтарная бабочка|Светлячок",
	"Склад с оранжереей",
	"Куст пионов|Пион|Бутоны пионов|Куст фиалок|Фиалка|Бутоны фиалок|Куст маков|Мак|Бутоны маков",
	"Ворота|Цветущее дерево|Фонтан|Скамейка|Фонарь|Доска заказов|Сундук|Садовая дорожка|Изгородь",
	"Пионы|Фиалки|Маки|Букеты|Варенье|Цветочный мёд|Маковый мёд|Духи",
	"Стол флориста|Кухня|Пасека|Медоварня|Парфюмерная|Кофейня",
	"Трактор с прицепом|Косилка|Тележка|Разбрызгиватель|Конвейер|Упаковка",
	"Красный пикап|Синий пикап|Вездеход|Велосипед|Мята|Янтарь|Сирень|Фура",
	"Манго|Кокосовая пальма|Ананасы|Островной склад|Фруктовый микс|Смузи|Ванильная пасека|Кокосовый нектар|Эликсир",
	"Манго|Кокосы|Ананасы|Фруктовый микс|Смузи|Ваниль|Кокосовый нектар|Эликсир",
	"Ель|Остролист|Зимняя роза|Зимний склад|Венки|Пряный джем|Пасека|Зимний настой|Бальзам",
	"Ель|Остролист|Зимняя роза|Венки|Пряный джем|Хвойный мёд|Зимний настой|Бальзам",
	"Чайный дом|Цветочная галерея|Павильон рассвета|Сакура|Мостик|Арка с фонариками",
	"Чайная|Веранда|Галерея|Спальня|Мастерская|Бонсай|Фонарь|Комод|Столик|Подушка",
	"Теплица|Автополив|Фруктовая плантация|Соковый завод|Селекция|Ранчо|Молочный завод|Питомник|Пекарня",
	"Пристань|Катер|Ресторан|Гостиница|Гараж|Торговый город|Цветочная империя|Торговая сеть",
	"Логистический центр|Вокзал|Грузовой поезд|Морской порт|Грузовое судно|Международная торговля|Аэропорт|Самолёт|Баржа",
	"Цветочный дворец|Загородный особняк|Земельные участки|Турнир фермеров|Выставка гибридов|Карусель",
	"Речная слобода|Пастбища|Мастерские|Фруктовая долина|Озёрный край|Торговый городок",
	"Пекарня|Сыроварня|Кондитерская|Свечная мастерская|Чайная мастерская|Ресторан",
	"",
	"Прованс|Голландия|Альпы|Оазис|Светящийся лес|Лавандовое масло|Букет тюльпанов|Горный чай|Аттар|Лесной фонарь",
	"Медовый рассвет|Розовый лёд|Ночная сирень|Летнее солнце|Коралловый риф|Лунная роса"
]
static func item_name(sheet:int,slot:int)->String:
	if sheet==26:return LABELS[[9,14,16][slot/8]].get_slice("|",slot%8)
	return LABELS[sheet-1].get_slice("|",slot)

# The gallery shows a full pack. Live inventory remains in the farmer's
# fifteen real slots. Give each flower a complete back for the orbit camera.
static var posy:Mesh
static func peonies()->Mesh:
	if posy:return posy
	posy=preload("res://scripts/basket_peonies.gd").arrangement()
	return posy

static func build(parent:Node3D,sheet:int,slot:int)->Node3D:
	var root:=Node3D.new()
	parent.add_child(root)
	if sheet<=4:
		var actor:=Visual.new()
		root.add_child(actor)
		var role:String="customer" if sheet==4 else (Roles[slot] if sheet==3 else "farmer")
		actor.dress(role,[3,0,2,1,4,5,6,7,8,9,10,11][slot] if sheet==4 else -1)
		if sheet==4 and slot==2:actor.vip_attire(true)
		if sheet==2:actor.change_outfit(slot+1)
		if sheet<=2 or role=="gatherer":
			var mount:Node3D=root
			if sheet<=2:
				# Use the exact same chest offset as the live inventory. Idle
				# breathing, reaching and strides move the whole arrangement.
				var bones:Skeleton3D=actor.head_socket.get_parent()
				var chest:=actor.socket(bones,"chest")
				mount=Node3D.new()
				mount.name="PackMount"
				chest.add_child(mount)
				var bind:=bones.get_bone_global_rest(bones.find_bone("chest"))
				mount.transform=(Transform3D(Basis.from_scale(Vector3.ONE*Visual.PLAYER_SCALE),Vector3.ZERO)*bind).affine_inverse()
			var basket:=Models.instance(mount,Visual.basket_model(),Visual.PACK_ORIGIN if sheet<=2 else Vector3(0,.566,-.431))
			basket.scale=Visual.PACK_SCALE if sheet<=2 else Vector3(.618,.88,.674)
			# The flower study uses a fixed coordinate system. Adjust it
			# with the strap length so the heads stay seated on the rim.
			if sheet<=2:Models.instance(mount,peonies(),Visual.PACK_ORIGIN-Vector3(0,.981,-.246))
			else:
				for i in 3:
					Folio.place(root,8,(i%2)*3+1,.30,Vector3((i-1)*.177,.93+.05*(i%2),-.47),.42*(i-1))
		if sheet<=2:actor.get_node("ContactShadow").position.y=.006
		actor.locomotion(.0)
		actor.animator.advance(.2)
		# Sheet 1 is drawn almost straight on. Keep the camera square to
		# the bib and straps, and let the head joint provide the turn.
		root.rotation.y=0. if sheet<=2 else deg_to_rad(17. if role=="gatherer" else 10.)
		root.scale=Vector3.ONE*(.976 if sheet<=2 else 1.061)
	elif Folio.mobile(sheet,slot):
		preload("res://scripts/motor28.gd").display(root,sheet,slot)
	elif sheet==7 or (sheet in [14,16] and slot==3):
		var house:=Barn.new()
		house.setup(root,"barn",0 if sheet==7 else (1 if sheet==14 else 2),Vector3(-.25,0,-.196))
		house.open_doors(1.)
		house.inspect_stock([4,3,7,0,0,0,0,0],10)
		var fixture=preload("res://scripts/stock25.gd").new()
		house.add_child(fixture)
		fixture.install_lights(sheet!=7)
		var shelf=Models.instance(house,preload("res://scripts/stock25.gd").kraft_set(),Vector3.UP*1.206)
		shelf.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.scale=Vector3.ONE*.481
	else:
		var art:=Folio.place(root,sheet,slot,1.,Vector3.ZERO)
		if sheet==9 and slot==7:art.rotation.x=.87
		elif sheet in [9,10,11,15,17,18,19,20,21,22,23,24,25,26,27]:root.rotation.y=-.328
		var b:=art.transform*art.get_aabb()
		var s:=1.957/maxf(b.size.y,maxf(b.size.x,b.size.z))
		art.scale=Vector3.ONE*s
		art.position=-Vector3(b.get_center().x,b.position.y,b.get_center().z)*s
	return root
