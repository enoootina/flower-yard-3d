extends Control
## Used by both the cold start and an in-game pause. Never spawns a farm.
const Guide=preload("res://scripts/field_guide.gd")
const GREEN:=Color("#155344")
const CREAM:=Color("#fff6d8")
const GOLD:=Color("#ffcc56")
const LESSONS:=[
	["flower","Соберите цветы","Ведите пальцем по экрану. Возле цветущих кустов герой сам наполнит корзину."],
	["home","Продайте урожай","Поднесите цветы к лавке того же цвета. Встаньте за прилавком, затем заберите монеты у кассы."],
	["book","Выполните задание","Нажмите на уровень вверху экрана. Выберите цель, чтобы увидеть путь к ней."],
	["tractor","Доставьте груз","Откройте грузовые рейсы. Возьмите тележку у склада, дождитесь загрузки и разгрузите у фуры или катера."],
	["route","Осмотритесь","Поверните или раздвиньте два пальца для управления камерой. Нажмите кнопку прицела, чтобы вернуться к герою."]]
var card:=PanelContainer.new()
var rows:=VBoxContainer.new()
var paused_game
var primary:Button
var message:Label
var help_mode:=false
signal dismissed

static func face(bg:Color,edge:Color,radius:int=38)->StyleBoxFlat:
	var s:=StyleBoxFlat.new()
	s.bg_color=bg
	s.border_color=edge
	s.set_border_width_all(3)
	s.border_width_bottom=8
	s.set_corner_radius_all(radius)
	s.shadow_size=7
	s.shadow_offset=Vector2(0,6)
	s.shadow_color=Color("#16241838")
	s.set_content_margin_all(9.)
	return s
static func make_button(text:String,callback:Callable,gold:=false,points:=38)->Button:
	var b:=Button.new()
	b.text=text
	b.focus_mode=Control.FOCUS_NONE
	var style:=face(GOLD if gold else GREEN,Color("#bb6422") if gold else Color("#ffde95"),48)
	b.add_theme_stylebox_override("normal",style)
	var hover:StyleBoxFlat=style.duplicate()
	hover.bg_color=style.bg_color.lightened(.07)
	b.add_theme_stylebox_override("hover",hover)
	var push:StyleBoxFlat=style.duplicate()
	push.bg_color=style.bg_color.darkened(.10)
	push.shadow_size=1
	push.border_width_bottom=3
	b.add_theme_stylebox_override("pressed",push)
	b.add_theme_stylebox_override("disabled",style)
	for k in ["font_color","font_hover_color","font_pressed_color","font_disabled_color","font_hover_pressed_color"]:
		b.add_theme_color_override(k,Color("#482d20") if gold else CREAM)
	b.add_theme_font_size_override("font_size",points)
	b.custom_minimum_size.y=112
	# A native touch release may follow the emulated mouse release in
	# 4.3. Rebuild or remove the current page only after both events.
	b.pressed.connect(callback,CONNECT_DEFERRED)
	return b
static func caption(t:String,points:int,col:Color,center:=true)->Label:
	var l:=Label.new()
	l.text=t
	l.add_theme_font_size_override("font_size",points)
	l.add_theme_color_override("font_color",col)
	l.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER if center else HORIZONTAL_ALIGNMENT_LEFT
	l.mouse_filter=Control.MOUSE_FILTER_IGNORE
	return l
func _ready():
	process_mode=Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter=Control.MOUSE_FILTER_STOP
	var dim:=ColorRect.new()
	add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color=Color("#122f2ac5")
	dim.mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(card)
	card.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	var frame:=face(Color("#fff6df"),Color("#eeb970"),48)
	frame.set_content_margin_all(36.)
	card.add_theme_stylebox_override("panel",frame)
	rows.add_theme_constant_override("separation",18)
	card.add_child(rows)
	if paused_game==null:help_page()
	else:pause_page()
	resized.connect(fit)
func fit()->void:
	if not card.is_inside_tree():return
	var minimum:=card.get_combined_minimum_size()
	var w:=minf(940.,size.x-50.) if help_mode else minf(765.,size.x-50.)
	card.size=Vector2(w,minimum.y)
	card.position=((size-card.size)*.5).round()
func clear()->void:
	for child in rows.get_children():
		rows.remove_child(child)
		child.queue_free()
func pause_page()->void:
	clear()
	help_mode=false
	rows.add_child(caption("Пауза",62,GREEN))
	rows.add_child(caption(paused_game.market.campaign.REGIONS[paused_game.market.campaign.region],32,Color("#65735a")))
	primary=make_button("Продолжить",dismiss,true,43)
	rows.add_child(primary)
	rows.add_child(make_button("Как играть",help_page))
	rows.add_child(make_button("Сохранить и на старт",home))
	message=caption("",27,Color("#984435"))
	message.hide()
	rows.add_child(message)
	fit.call_deferred()
func help_page()->void:
	clear()
	help_mode=true
	rows.add_child(caption("Как играть",52,GREEN))
	for line in LESSONS:
		var pair:=HBoxContainer.new()
		pair.add_theme_constant_override("separation",22)
		rows.add_child(pair)
		var art:=TextureRect.new()
		art.texture=Guide.icon(line[0])
		art.custom_minimum_size=Vector2(76,76)
		art.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		art.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		art.mouse_filter=Control.MOUSE_FILTER_IGNORE
		pair.add_child(art)
		var txt:=VBoxContainer.new()
		txt.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		pair.add_child(txt)
		txt.add_child(caption(line[1],34,GREEN,false))
		var desc:=caption(line[2],28,Color("#3b5449"),false)
		desc.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		txt.add_child(desc)
	primary=make_button("Понятно",back,true)
	rows.add_child(primary)
	card.size=Vector2(minf(940.,size.x-50.),50.)
	fit.call_deferred()
func back()->void:
	if help_mode and paused_game!=null:pause_page()
	else:dismiss()
func dismiss()->void:
	if not visible:return
	hide()
	dismissed.emit()
	queue_free()
func home()->void:
	var market=paused_game.market
	if not market.saving:return
	market.dirty=true
	market.save_game()
	if market.dirty:
		message.text="Сохранение не удалось. Освободите место."
		message.show()
		fit()
		return
	var destination=load("res://scenes/title.tscn")
	if destination==null:return
	var tree:=get_tree()
	tree.paused=false
	if tree.change_scene_to_packed(destination)!=OK:
		tree.paused=true
		message.text="Не удалось открыть стартовый экран."
		message.show()
