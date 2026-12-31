extends "res://tests/menu17.gd"
## Deliver real touches to each group of options with a fresh, unsaved farm.

func find_option(title:String)->Button:
	for b in ui.body.find_children("*","Button",true,false):
		if b.get_meta("option24","")==title:return b
	check(false,"Missing setting "+title)
	return null

func change_option(title:String)->void:
	var button:=find_option(title)
	if not button:return
	var previous:=button.text
	var history:Array=ui.trail.duplicate()
	await visible_tap(button)
	check(ui.page=="Настройки" and ui.modal.visible and ui.trail==history,"Stay in settings "+title)
	var current:=find_option(title)
	if current:
		check(current.text!=previous,"Update value "+title)
		check(ui.scroll.get_global_rect().has_point(current.get_global_rect().get_center()),"Retain position "+title)

func run()->void:
	root.size=Vector2i(390,850)
	g=load("res://scenes/garden.tscn").instantiate()
	g.persist_trade=false
	root.add_child(g)
	g.set_physics_process(false)
	g.player.set_physics_process(false)
	m=g.market
	c=m.campaign
	ui=m.region_menu
	var touch=g.edition.touch
	var adaptive:bool=g.expansion.data.adaptive
	var p:Dictionary=c.profile
	await settle()
	ui.show_page("Меню")
	ui.show_page("Настройки")
	await settle()
	layout()
	await change_option("Звук")
	await change_option("Вибрация")
	await change_option("Камера")
	await change_option("Автопуть")
	await change_option("Автосбор")
	await change_option("Метки пути")
	await change_option("Подсказки")
	await change_option("Надписи")
	check(not p.sound_on and not p.vibrate and p.labels,"Sound, vibration and labels")
	check(not p.auto15 and not g.first17.enabled() and not p.steps17,"Walk and hints")
	check(touch.pref.zoom==2 and not touch.pref.pick and not touch.pref.line,"Camera, harvest and route")
	await visible_tap(ui.body.get_node("StickSize").get_child(3))
	check(p.stick15==3 and g.controls.RADIUS==g.expansion.nav.JOY[3],"Select largest joystick directly")
	await visible_tap(ui.body.get_node("DisplaySize").get_child(2))
	check(p.ui15==2 and ui.page=="Настройки","Large interface in place")
	var time:float=c.day
	var weather:String=c.weather
	var sales:bool=c.evening()
	await change_option("Вечер после дождя")
	check(c.day==time and c.weather==weather and c.evening()==sales and c.light_time26()==184.,"Lighting leaves game time intact")
	check(g.climate.daylight>.9 and g.wildlife.lamps.visible and c.stone_wet26(0.)>.7,"After-rain look")
	await change_option("Вечер после дождя")
	check(c.light_time26()==c.day and c.stone_wet26(0.)==0.,"Return to live clock")
	await change_option("Графика")
	await change_option("Кадры в секунду")
	check(g.graphics_level()==2 and g.frame_limit()==90,"Detail and fps")
	await change_option("Ультра")
	await change_option("Экономия")
	check(g.graphics_level()==0 and g.frame_limit()==30,"Battery saver")
	for key in ["Ультра","Графика","Кадры в секунду"]:check(find_option(key).disabled,"Disabled with battery saver "+key)
	await change_option("Экономия")
	check(g.graphics_level()==3 and g.frame_limit()==90,"Restore detail and fps")
	await change_option("Меньше эффектов")
	await change_option("Автокачество")
	check(p.calm and g.expansion.data.adaptive!=adaptive,"Effects and adaptive detail")
	await change_option("Меню здания")
	await change_option("Нехватка товара")
	check(not p.hold15 and not p.notify15,"Hold and warnings")
	for dim in [Vector2i(390,850),Vector2i(608,648),Vector2i(898,392)]:
		root.size=dim
		g.expansion.nav.configure()
		await settle()
		layout()
	await visible_tap(named("Переместить кнопки"))
	check(ui.page=="Расположение кнопок","Layout editor")
	await tap(ui.back_button)
	check(ui.page=="Настройки","Back from layout")
	await visible_tap(named("Сделать копию"))
	check(ui.page=="Копии","Save management")
	await tap(ui.back_button)
	check(ui.page=="Настройки","Back from backups")
	g.free()
	print(("FAIL: " if bad else "PASS: ")+"options24 · %d checks, %d taps, %d failures"%[checks,taps,bad])
	quit(1 if bad else 0)
