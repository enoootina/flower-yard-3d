extends RefCounted
## One contextual action on the farm. Progress is inferred, including on old saves.
const Paper=preload("res://scripts/paper17.gd")
const Guide=preload("res://scripts/menu_guide.gd")
var lesson=preload("res://scripts/tutorial25.gd").new()
var plan=preload("res://scripts/first17_plan.gd").new()
var g
var m
var c
var ui
var hud
var nav
var banner:Button
var purpose:Label
var title:Label
var detail:Label
var cta:Label
var badge:TextureRect
var timer:=0.
var approach:=Vector3.INF
var tile:=""
var extra_walk:=0.
var shown_intent:=[]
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
	return not c.guild.finished() and c.profile.get("steps17",true)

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
		lesson.dismiss()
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
		if plan.kind=="return":m.daylife.depot_lock=false
		nav.go(plan.here)
		lesson.start_walk(self)
		tile=plan.pad
		approach=nav.target if tile!="" else Vector3.INF
		extra_walk=.7

func quote()->int:
	if plan.kind!="buy" or not m.pads.has(plan.pad):return 0
	return m.pads[plan.pad].remaining

func short_label(with_price:=false)->String:
	if plan.here.is_finite() and (not c.profile.get("auto15",true) or m.daylife.towing or g.machines.active!=""):return "Метка"
	if quote()>0:return "Купить за %d"%quote() if with_price else "Купить"
	return plan.label

func intent()->Array:
	return [plan.kind,plan.pad,plan.crop,plan.page,plan.here if plan.kind!="gather" else Vector3.INF,quote(),short_label()]

# All four shortcuts can refresh in place. Keep the goal displayed at
# touch-down, including the actual outstanding price and the walk mode.
func guard_press(button:Button,display:Control)->void:
	button.set_meta("intent_owner",display)
	button.button_down.connect(func():display.set_meta("pressed_intent",display.get_meta("intent",[])))

func confirm(display:Control)->void:
	var before:Array=display.get_meta("pressed_intent",display.get_meta("intent",[]))
	if display.has_meta("pressed_intent"):display.remove_meta("pressed_intent")
	from_card(before)

func from_card(displayed:Array)->void:
	# A sale can finish while a finger is down. Never send an old tap to
	# a newly available payment pad, or to a different workshop.
	plan.update()
	if displayed==intent():go()
	else:timer=0.

func pressed()->void:
	confirm(banner)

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
	if extra_walk<=0. or direction.length()>(1.65 if tile.begins_with("open") else .95) or direction.length()<.25:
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
	# In 4.3 a Label can keep the unwrapped height measured at the
	# bootstrap window size after a fold/unfold. Clamp its content area.
	node.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	node.max_lines_visible=1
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
	banner.size=Vector2(674,154)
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
	badge.position=Vector2(13,46)
	badge.size=Vector2(59,59)
	purpose=caption(Vector2(82,1),Vector2(435,35),22)
	purpose.add_theme_color_override("font_color",Color("#894815"))
	Paper.weight(purpose,22,true)
	title=caption(Vector2(82,36),Vector2(435,44),28)
	Paper.weight(title,28,true)
	detail=caption(Vector2(82,81),Vector2(434,65),22)
	detail.max_lines_visible=2
	detail.add_theme_constant_override("line_spacing",0)
	cta=caption(Vector2(526,39),Vector2(133,72),24)
	Paper.weight(cta,23,true)
	cta.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	cta.add_theme_stylebox_override("normal",box(Color("#ffcf61"),Color("#e79f43")))
	guard_press(banner,banner)
	banner.pressed.connect(pressed)
	lesson.build(self)

func tick(dt:float)->void:
	finish_walk(dt)
	if g.book.porch_arrived or not enabled() or hud.modal_open() or g.valley.kit.photo or not on_farm() or g.book.open or g.overview or g.has_meta("filming") or c.rare_hold>0. or c.rush_left>0.:
		banner.hide()
		lesson.dismiss()
		timer=0.
		return
	# The stock, payment and boost strips occupy the same vertical band.
	# Reserve their real space before updating the slower recommendation.
	var near:bool=hud.depot_near or not hud.pad_title.is_empty()
	var compact:bool=near or c.boost>0.
	var top:int=289 if compact else 214
	banner.offset_top=top+hud.inset.y
	banner.offset_bottom=(373 if compact else 368)+hud.inset.y
	lesson.arrange(self,compact)
	lesson.finish_pair(self)
	lesson.pulse(self,dt)
	timer-=dt
	if timer>0.:return
	timer=.18
	plan.update()
	banner.show()
	shown_intent=intent()
	banner.set_meta("intent",shown_intent)
	shown_target=plan.here
	title.text=plan.heading
	purpose.text=lesson.purpose(self)
	lesson.target(self)
	for line in [title,purpose]:
		var points:=28 if line==title else 22
		var face:Font=line.get_theme_font("font")
		var width:float=face.get_string_size(line.text,HORIZONTAL_ALIGNMENT_LEFT,-1,points).x
		line.add_theme_font_size_override("font_size",clampi(floori(points*(line.size.x-5.)/maxf(width,1.)),18,points))
	if detail.text!=plan.body:
		detail.text=plan.body
		var face:Font=detail.get_theme_font("font")
		var points:=22
		while points>18 and face.get_multiline_string_size(detail.text,HORIZONTAL_ALIGNMENT_LEFT,424.,points).y>68.:points-=1
		detail.add_theme_font_size_override("font_size",points)
	cta.text=short_label()+" ›"

	if shown_icon!=plan.icon:
		shown_icon=plan.icon
		badge.texture=Guide.pictogram(ui,shown_icon)

func skip_lesson()->void:
	if not enabled() or not banner.is_visible_in_tree() or hud.modal_open():return
	toggle()
	c.announce("Подсказки скрыты. Вернуть можно в настройках.")

func toggle()->void:
	c.profile["steps17"]=not enabled()
	timer=0.
	if not enabled():
		banner.hide()
		lesson.dismiss()
	m.save_game()
	if ui.modal.visible:ui.rebuild()

func panel(menu)->void:
	plan.update()
	var tip:=Paper.note(menu,plan.heading,plan.body,plan.icon)
	var line=tip.get_child(0)
	var message=line.get_child(1)
	var next:Button=menu.primary17("",confirm.bind(tip))
	guard_press(next,tip)
	menu.task_readouts.append(func():
		plan.update()
		tip.set_meta("intent",intent())
		line.get_child(0).texture=Guide.pictogram(menu,plan.icon)
		message.get_child(0).text=plan.heading
		message.get_child(1).text=plan.body+("\n"+plan.foot if plan.foot!="" else "")
		var label:="Отметить на карте" if short_label()=="Метка" else "Идти к цели"
		if short_label()=="Купить":label=short_label(true)+" мон."
		next.text=label if plan.here.is_finite() else "Открыть · "+str(Guide.LABELS.get(plan.page,plan.page)))
	if not c.guild.finished():menu.button(menu.body,"Скрыть подсказку на ферме" if enabled() else "Показывать подсказку на ферме",toggle)
	menu.button(menu.body,"Все цели уровня",menu.show_page.bind("Кампания"))
	if c.free:
		menu.tip17("Как пройти этап","Получите первую партию на предприятии. Выполните по одной задаче из каждой пары и обслужите покупателей или заработайте нужную сумму. На каждом пятом уровне сдайте также заказ главы.","check")
		return
	if c.level>0:menu.tip17("Уровень %d · %s"%[c.level+1,c.district_name()],milestone(),"star")
	if c.level==0:preload("res://scripts/lesson18.gd").checklist(menu)
	else:menu.tip17("1   Соберите урожай","Ведите пальцем по полю или нажимайте стрелки на клавиатуре. Около созревших кустов герой сам наполнит корзину.","flower")
	if c.level>0:menu.tip17("2   Продайте в лавке","Встаньте за прилавком с таким же товаром. Дождитесь оплаты и подойдите к казне за выручкой.","shop")
	var price:int=m.run_upgrade_cost()
	if price>0:
		menu.tip17("Быстрее бегать","Откройте «Улучшения» и нажмите «Купить» рядом с «Бег героя». За %d монет скорость вырастет с %d%% до %d%% от начальной. Выручка за уровень сохранится."%[price,100+c.speed_tier*25,125+c.speed_tier*25],"route")
		menu.button(menu.body,"Открыть улучшения",menu.show_page.bind("Управление"))
	menu.tip17("Как пройти уровень","Нажмите на номер уровня над полем. Выполните все цели и заберите награду. Следующие уровни откроют новые мастерские и заказы.","check")

func milestone()->String:
	match c.level:
		1:return "Наймите сборщика. Постройте стол и откройте лавку «%s». Для одной партии нужны два растения каждого из первых двух сортов."%m.TYPES[3]
		2:return "Откройте варку и лавку варенья. Заполните машину до конца отсчёта. Неполный груз уедет без оплаты."
		3:return "Пасека даёт соты, когда цветут пять кустов. Добавьте урожай в медоварню и продайте три готовых товара."
		4:return "Наймите грузчика. Фабрике нужны два товара со склада — «%s» и «%s». Продайте пять готовых товаров."%[m.TYPES[3],m.TYPES[m.perfume_honey()]]
		5:return "Сначала наполните витрины трёх лавок. Затем запустите марафон в целях уровня и обслужите 12 покупателей за 90 секунд."
		6:return "Фонтан строится в три этапа. Королевский заказ можно сдавать частями со склада через щит фестиваля."
	return ""
