extends RefCounted
## One contextual action on the farm. Progress is inferred, including on old saves.
const Paper=preload("res://scripts/paper17.gd")
const Guide=preload("res://scripts/menu_guide.gd")
var plan=preload("res://scripts/first17_plan.gd").new()
var g
var m
var c
var ui
var hud
var nav
var banner:Button
var title:Label
var detail:Label
var cta:Label
var badge:TextureRect
var timer:=0.
var approach:=Vector3.INF
var tile:=""
var extra_walk:=0.
var shown_pad:=""
var shown_kind:=""
var shown_icon:=""
var shown_target:=Vector3.INF

func setup(game)->void:
	g=game
	hud=g.controls
	m=g.market
	c=m.campaign
	ui=m.region_menu
	nav=g.expansion.nav
	plan.setup(g)
	build()
	hud.shield.visibility_changed.connect(visibility)
	tick(0.)

func enabled()->bool:
	return not c.free and c.profile.get("steps17",c.level==0)

func heading()->String:
	if not g:return ""
	plan.update()
	return plan.heading

func action()->String:
	if not g:return ""
	plan.update()
	return plan.body

func on_farm()->bool:
	return not (g.estate.inside or g.estate.chosen>=0 or g.valley.zone>=0 or g.voyage.active or g.expansion.world.active or g.machines.active!="" or m.daylife.towing)

func visibility()->void:
	if hud.modal_open():
		banner.hide()
		approach=Vector3.INF
	timer=0.

func contains(at:Vector2)->bool:
	return is_instance_valid(banner) and banner.is_visible_in_tree() and banner.get_global_rect().has_point(at)

func blocked(e)->bool:
	return (e is InputEventScreenTouch or e is InputEventMouseButton) and e.pressed and contains(e.position)

func pin()->Vector3:
	if not is_instance_valid(banner) or not banner.visible or c.focus.is_finite():return Vector3.INF
	return shown_target

func go()->void:
	if not g:return
	plan.update()
	timer=0.
	if plan.page=="Бригада":nav.hire()
	elif plan.page=="Заказ главы":g.edition.story.open(g.edition.story.chapter())
	elif plan.page=="Районы":g.expansion.open_site(c.guild.number())
	elif plan.page!="":ui.show_page(plan.page)
	elif plan.here.is_finite():
		g.expansion.leave_farm_views()
		nav.go(plan.here)
		tile=plan.pad
		approach=nav.target if tile!="" else Vector3.INF
		extra_walk=.7

func pressed()->void:
	# A sale can finish while the finger is down. Never route a stale tap to a purchase.
	plan.update()
	if shown_kind==plan.kind and shown_pad==plan.pad:go()
	else:timer=0.

func finish_walk(dt:float)->void:
	# The regular navigator stops at 0.67 units. The payment strip is narrower.
	if not approach.is_finite():return
	if not on_farm() or hud.modal_open() or hud.stick_value().length()>.05 or not m.pads.has(tile) or not c.profile.get("auto15",true):
		approach=Vector3.INF
		return
	if nav.target.is_finite():
		if nav.target!=approach:approach=Vector3.INF
		return
	extra_walk-=dt
	var diff:Vector3=approach-g.player.position
	var direction:=Vector2(diff.x,diff.z)
	if extra_walk<=0. or direction.length()>.95 or direction.length()<.25:
		approach=Vector3.INF
		return
	g.player.motion_input=direction.normalized().rotated(g.player.camera_yaw)*.6

func box(fill:Color,edge:Color)->StyleBoxFlat:
	var shape:=StyleBoxFlat.new()
	shape.bg_color=fill
	shape.border_color=edge
	shape.set_border_width_all(2)
	shape.border_width_bottom=5
	shape.set_corner_radius_all(24)
	return shape

func caption(at:Vector2,area:Vector2,points:int)->Label:
	var node:=Label.new()
	banner.add_child(node)
	node.mouse_filter=Control.MOUSE_FILTER_IGNORE
	node.add_theme_font_size_override("font_size",points)
	node.add_theme_color_override("font_color",Color("#174d40"))
	node.position=at
	node.size=area
	node.clip_text=true
	node.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	node.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	return node

func build()->void:
	banner=Button.new()
	banner.name="NextStep"
	ui.add_child(banner)
	banner.hide()
	banner.focus_mode=Control.FOCUS_NONE
	banner.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	banner.set_anchors_preset(Control.PRESET_CENTER_TOP)
	banner.size=Vector2(674,122)
	banner.offset_left=-337
	banner.offset_right=337
	for style in ["normal","hover","pressed"]:
		var fill:=Color("#fff7df") if style=="normal" else Color("#ffefc3" if style=="hover" else "#ffdf9a")
		banner.add_theme_stylebox_override(style,box(fill,Color("#b77947")))
	badge=TextureRect.new()
	badge.mouse_filter=Control.MOUSE_FILTER_IGNORE
	badge.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	badge.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	banner.add_child(badge)
	badge.position=Vector2(13,30)
	badge.size=Vector2(59,59)
	title=caption(Vector2(82,2),Vector2(435,46),28)
	Paper.weight(title,28,true)
	detail=caption(Vector2(82,50),Vector2(434,65),22)
	detail.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	detail.max_lines_visible=2
	cta=caption(Vector2(526,25),Vector2(133,70),24)
	Paper.weight(cta,23,true)
	cta.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	cta.add_theme_stylebox_override("normal",box(Color("#ffcf61"),Color("#e79f43")))
	banner.pressed.connect(pressed)

func tick(dt:float)->void:
	finish_walk(dt)
	if not enabled() or hud.modal_open() or g.valley.kit.photo or not on_farm() or g.book.open or g.overview or g.has_meta("filming") or c.rare_hold>0. or c.boost>0. or hud.depot_near or hud.pad_title!="" or c.rush_left>0.:
		banner.hide()
		timer=0.
		return
	timer-=dt
	if timer>0.:return
	timer=.18
	plan.update()
	banner.offset_top=214+hud.inset.y
	banner.offset_bottom=336+hud.inset.y
	banner.show()
	shown_pad=plan.pad
	shown_target=plan.here
	shown_kind=plan.kind
	title.text=plan.heading
	var face:=title.get_theme_font("font")
	var width:float=face.get_string_size(title.text,HORIZONTAL_ALIGNMENT_LEFT,-1,28).x
	title.add_theme_font_size_override("font_size",clampi(floori(28.*432/maxf(width,1.)),20,28))
	detail.text=plan.body
	cta.text=plan.label+" ›"
	if not c.profile.get("auto15",true) and shown_target.is_finite():
		cta.text="Метка ›"

	if shown_icon!=plan.icon:
		shown_icon=plan.icon
		badge.texture=Guide.pictogram(ui,shown_icon)

func toggle()->void:
	c.profile["steps17"]=not enabled()
	timer=0.
	m.save_game()
	ui.rebuild()

func panel(menu)->void:
	plan.update()
	menu.tip17(plan.heading,plan.body+("\n"+plan.foot if plan.foot!="" else ""),plan.icon)
	var label:String="Идти к цели" if c.profile.get("auto15",true) and not m.daylife.towing and g.machines.active=="" else "Отметить на карте"
	menu.primary17(label if plan.here.is_finite() else "Открыть · "+str(Guide.LABELS.get(plan.page,plan.page)),go)
	if not c.free:menu.button(menu.body,"Скрыть подсказку на ферме" if enabled() else "Показывать подсказку на ферме",toggle)
	menu.button(menu.body,"Все цели уровня",menu.show_page.bind("Кампания"))
	if c.level>0 and not c.free:menu.tip17("Уровень %d · %s"%[c.level+1,c.district_name()],milestone(),"star")
	menu.tip17("1   Соберите урожай","Ведите пальцем по полю или нажимайте стрелки на клавиатуре. Около созревших кустов герой сам наполнит корзину.","flower")
	menu.tip17("2   Продайте в лавке","Встаньте за прилавком с таким же товаром. Дождитесь оплаты и подойдите к казне за выручкой.","shop")
	menu.tip17("3   Откройте вторую лавку","Стойте на площадке с ценой, пока не спишутся монеты. Вторая лавка позволит продавать товар «%s». Затем встаньте на стрелку у ворот."%m.TYPES[1],"up")
	var price:int=m.run_upgrade_cost()
	if price>0:
		menu.tip17("4   Необязательно · быстрее бегать","Откройте «Улучшения» и нажмите «Купить» рядом с «Бег героя». За %d монет скорость вырастет с %d%% до %d%% от начальной. Выручка за уровень сохранится."%[price,100+c.speed_tier*25,125+c.speed_tier*25],"route")
		menu.button(menu.body,"Открыть улучшения",menu.show_page.bind("Управление"))
	menu.tip17("Как пройти уровень","Нажмите на номер уровня над полем. Выполните все цели и заберите награду. Следующие уровни откроют новые мастерские и заказы.","check")

func milestone()->String:
	match c.level:
		1:return "Наймите сборщика. Постройте стол и откройте лавку «%s». Для одной партии нужны два растения каждого из первых двух сортов."%m.TYPES[3]
		2:return "Откройте варку и новую лавку. Загрузите первую машину частями. Полный кузов отправится сам."
		3:return "Пасека даёт соты, когда цветут пять кустов. Добавьте урожай в медоварню и продайте три готовых товара."
		4:return "Наймите грузчика. Фабрике нужны два товара со склада — «%s» и «%s». Продайте пять готовых товаров."%[m.TYPES[3],m.TYPES[m.perfume_honey()]]
		5:return "Сначала наполните витрины трёх лавок. Затем запустите марафон в целях уровня и обслужите 12 покупателей за 90 секунд."
		6:return "Фонтан строится в три этапа. Королевский заказ можно сдавать частями со склада через щит фестиваля."
	return ""
