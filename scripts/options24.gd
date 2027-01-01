extends RefCounted
## Show normal choices in place; only the draggable layout and file management
## need their own screens. Reuse the same handlers as the start and pause UI.
const Art=preload("res://scripts/paper17.gd")

static func pair_grid(ui)->GridContainer:
	var grid:=GridContainer.new()
	grid.columns=2
	grid.add_theme_constant_override("h_separation",12)
	grid.add_theme_constant_override("v_separation",11)
	ui.body.add_child(grid)
	return grid

static func choice(ui,grid:Container,title:String,value:String,action:Callable,active:=true)->Button:
	var b:Button=ui.button(grid,title+" · "+value,action)
	b.disabled=not active
	b.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	b.custom_minimum_size.y=95
	Art.skin(b,Color("#dcefd6") if value=="Вкл" else Art.PALE,Color("#99ba91") if value=="Вкл" else Art.LINE,Art.INK,20,5,10)
	Art.weight(b,30 if ui.c.profile.get("ui15",1)==2 else 27)
	b.set_meta("option24",title)
	return b

static func yn(on:bool)->String:
	return "Вкл" if on else "Выкл"

static func toggle(ui,key:String)->void:
	var profile:Dictionary=ui.c.profile
	profile[key]=not profile.get(key,key=="vibrate")
	ui.market.save_game()
	ui.queue_redraw()
	ui.rebuild()

const Style=preload("res://scripts/light_style33.gd")

static func switch_light(ui)->void:
	var prefs:Dictionary=ui.c.profile
	prefs.light33=(Style.mode(prefs)+1)%Style.LABELS.size()
	ui.market.game.climate.light()
	ui.market.save_game()
	ui.rebuild()

static func evening26(ui)->void:
	var g=ui.market.game
	ui.c.profile["dusk26"]=not ui.c.profile.get("dusk26",false)
	g.climate.light()
	g.paving.material_override.set_shader_parameter("wet",ui.c.stone_wet26(ui.market.daylife.dampness))
	g.wildlife.update_world(0.)
	ui.market.save_game()
	ui.rebuild()

static func build(ui)->void:
	var game=ui.market.game
	var nav=game.expansion.nav
	var touch=game.edition.touch
	var p:Dictionary=ui.c.profile
	ui.info("Звук и управление",31)
	var grid:=pair_grid(ui)
	choice(ui,grid,"Звук",yn(p.sound_on),func():ui.market.hud.toggle_sound();ui.rebuild())
	choice(ui,grid,"Вибрация",yn(p.get("vibrate",true)),toggle.bind(ui,"vibrate"))
	choice(ui,grid,"Камера",touch.MODES[int(touch.pref.zoom)],touch.change.bind("zoom"))
	choice(ui,grid,"Автопуть",yn(p.get("auto15",true)),nav.toggle.bind("auto15"))
	choice(ui,grid,"Автосбор",yn(touch.pref.pick),touch.change.bind("pick"))
	choice(ui,grid,"Метки пути",yn(touch.pref.line),touch.change.bind("line"))
	choice(ui,grid,"Подсказки",yn(game.first17.enabled()),game.first17.toggle,not ui.c.guild.finished())
	choice(ui,grid,"Надписи","Все" if p.get("labels",false) else "Рядом",toggle.bind(ui,"labels"))
	ui.info("Зажмите цветок на полсекунды для сбора. Разведите два пальца, чтобы приблизить камеру.",25)
	ui.info("Размер джойстика",28)
	nav.choose(["Малый","Обычный","Большой","Огромный"],clampi(int(p.get("stick15",1)),0,3),nav.choose_size.bind("stick15"),"StickSize")
	ui.info("Размер интерфейса",28)
	nav.choose(nav.ZOOM,clampi(int(p.get("ui15",1)),0,2),nav.choose_size.bind("ui15"),"DisplaySize")
	ui.button(ui.body,"Переместить кнопки на экране   ›",ui.show_page.bind("Расположение кнопок"))
	if nav.at_team_desk():ui.button(ui.body,"Подбор товаров тележкой   ›",ui.show_page.bind("Моя тележка"))
	var battery:bool=p.get("battery",false)
	ui.info("Изображение и заряд",31)
	if game.book.can_visit_porch():
		ui.button(ui.body,"Вечер у склада   ›",game.book.visit_porch)
		ui.info("По пути к складу героиня оставит цветы на кустах. Когда кнопки скроются, коснитесь экрана для возврата.",25)
	choice(ui,ui.body,"Вечер после дождя",yn(p.get("dusk26",false)),evening26.bind(ui))
	ui.info("Включает фонари и блеск дорожек. Время и погода на ферме идут своим ходом.",25)
	choice(ui,ui.body,"Освещение",Style.LABELS[Style.mode(p)],switch_light.bind(ui))
	choice(ui,ui.body,"Графика",["Низкая","Средняя","Высокая","Ультра"][game.graphics_level()],ui.cycle_detail,not battery)
	choice(ui,ui.body,"Кадры в секунду",str(game.frame_limit()),ui.cycle_fps,not battery)
	grid=pair_grid(ui)
	choice(ui,grid,"Ультра",yn(not battery and p.get("ultra",false)),ui.toggle_ultra,not battery)
	choice(ui,grid,"Экономия",yn(battery),ui.toggle_battery)
	choice(ui,grid,"Меньше эффектов",yn(p.get("calm",false)),toggle.bind(ui,"calm"))
	choice(ui,grid,"Автокачество",yn(game.expansion.data.adaptive),nav.toggle.bind("adaptive"))
	if battery:ui.info("Экономия ограничивает частоту до 30 кадров/с. Отключите её, чтобы изменить графику.",25)
	else:ui.info("Ультра добавляет детали и дальние тени. Автокачество снижает нагрузку, если игра тормозит.",25)
	if OS.get_name()=="Android":ui.button(ui.body,"Ориентация   ·   "+("Портретная" if p.get("portrait",false) else "Автоматическая"),game.book.flip_orientation)
	ui.info("Долгое нажатие и уведомления",30)
	grid=pair_grid(ui)
	choice(ui,grid,"Меню здания",yn(p.get("hold15",true)),nav.toggle.bind("hold15"))
	choice(ui,grid,"Нехватка товара",yn(p.get("notify15",true)),nav.toggle.bind("notify15"))
	ui.info("Удерживайте палец на здании полсекунды, чтобы открыть его меню.",25)
	ui.info("Сохранение и выход",31)
	ui.button(ui.body,"Сделать копию или перенести игру",ui.show_page.bind("Копии"))
	if ui.market.saving:
		ui.button(ui.body,"Сохранить и на стартовый экран",ui.leave_to_title17)
		ui.button(ui.body,"Тест производительности",ui.benchmark)
