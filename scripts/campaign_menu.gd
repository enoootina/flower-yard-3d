extends Control
var market
var c
var progress:=ProgressBar.new()
var heading:=Button.new()
var award_dot:=Panel.new()
var nav:=HBoxContainer.new()
var modal:=PanelContainer.new()
var scroll:=preload("res://scripts/touch_list.gd").new()
var body:=VBoxContainer.new()
var retired:=Control.new()
var page:=""
const Upgrades=preload("res://scripts/upgrade17.gd")
var tabs:=GridContainer.new()
var upgrade_offsets:Dictionary={}
var last_upgrade:="Управление"
var redraw_serial:=0
var next_level_button:Button
var rush_hud:=HBoxContainer.new()
var rush_bars:Array[ProgressBar]=[]
var legacy_picker:OptionButton
var task_readouts:Array=[]
var refresh_timer:=0.
var status:=Label.new()
var all_goals:=false
var return_button:Button
const Paper=preload("res://scripts/paper17.gd")
const Lesson=preload("res://scripts/lesson18.gd")
const Guide=preload("res://scripts/menu_guide.gd")
var back_button:Button
var root_button:Button
var current_detail:=Label.new()
var trail:Array[Dictionary]=[]


func setup(m)->void:
	market=m
	c=m.campaign
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(heading)
	heading.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	heading.offset_left=-337
	heading.offset_right=337
	heading.offset_top=135+m.hud.inset.y
	heading.offset_bottom=195+m.hud.inset.y
	heading.add_theme_font_size_override("font_size",27)
	heading.pressed.connect(func():show_page("Кампания" if market.game.valley.zone>=0 and c.free else ("Усадьба" if market.game.estate.inside else "Кампания")))
	var header_skin:=StyleBoxFlat.new()
	header_skin.bg_color=Color("#244d42ed")
	header_skin.set_corner_radius_all(20)
	heading.add_theme_stylebox_override("normal",header_skin)
	add_child(progress)
	var track:=StyleBoxFlat.new()
	track.bg_color=Color("#345b50")
	track.set_corner_radius_all(5)
	var fill:=track.duplicate() as StyleBoxFlat
	fill.bg_color=Color("#ffd275")
	progress.add_theme_stylebox_override("fill",fill)
	progress.add_theme_stylebox_override("background",track)
	progress.show_percentage=false
	progress.mouse_filter=Control.MOUSE_FILTER_IGNORE
	progress.anchor_left=.5
	progress.anchor_right=.5
	progress.offset_left=-325
	progress.offset_right=325
	progress.offset_top=196+m.hud.inset.y
	progress.offset_bottom=206+m.hud.inset.y
	add_child(nav)
	nav.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	nav.offset_left=-250
	nav.offset_right=-24
	nav.offset_top=-126-m.hud.end_inset.y
	nav.offset_bottom=-40-m.hud.end_inset.y
	var menu_button:=button(nav,"Меню",func():show_page("Меню"))
	menu_button.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	menu_button.add_child(award_dot)
	award_dot.mouse_filter=Control.MOUSE_FILTER_IGNORE
	award_dot.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	award_dot.offset_left=-24
	award_dot.offset_right=-4
	award_dot.offset_top=3
	award_dot.offset_bottom=23
	var dot:=StyleBoxFlat.new()
	dot.bg_color=Color("#ef4c51")
	dot.border_color=Color("#fff0cf")
	dot.set_border_width_all(2)
	dot.set_corner_radius_all(10)
	award_dot.add_theme_stylebox_override("panel",dot)
	c.rewards_changed.connect(update_badge)
	update_badge()
	market.hud.shield.add_child(modal)
	modal.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	modal.offset_left=-400
	modal.offset_right=400
	modal.offset_top=-640
	modal.offset_bottom=640
	var skin:=StyleBoxFlat.new()
	skin.bg_color=Color("#143f39")
	skin.border_color=Color("#efc488")
	skin.set_border_width_all(4)
	skin.shadow_color=Color("#122f3470")
	skin.shadow_size=14
	skin.shadow_offset=Vector2(0,8)
	skin.set_corner_radius_all(30)
	for side in [SIDE_LEFT,SIDE_TOP,SIDE_RIGHT,SIDE_BOTTOM]:skin.set_content_margin(side,24.)
	modal.add_theme_stylebox_override("panel",skin)
	var rows:=VBoxContainer.new()
	rows.add_theme_constant_override("separation",14)
	modal.add_child(rows)
	var bar:=HBoxContainer.new()
	bar.add_theme_constant_override("separation",10)
	rows.add_child(bar)
	bar.custom_minimum_size.y=95
	back_button=button(bar,"‹  Назад",back)
	scroll.back_control=back_button
	back_button.custom_minimum_size.x=168
	var label_box:=VBoxContainer.new()
	label_box.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	label_box.alignment=BoxContainer.ALIGNMENT_CENTER
	label_box.add_theme_constant_override("separation",2)
	bar.add_child(label_box)
	label_box.add_child(status)
	label_box.add_child(current_detail)
	status.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	status.autowrap_mode=TextServer.AUTOWRAP_OFF
	status.add_theme_color_override("font_color",Color("#fff2cf"))
	status.add_theme_font_size_override("font_size",32)
	current_detail.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	current_detail.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	current_detail.add_theme_font_size_override("font_size",23)
	current_detail.add_theme_color_override("font_color",Color("#b9e6d9"))
	root_button=button(bar,"Меню",func():show_page("Как играть" if page=="Меню" else "Меню"))
	root_button.custom_minimum_size.x=150
	rows.add_child(tabs)
	tabs.hide()
	rows.add_child(scroll)
	scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL
	scroll.add_child(body)
	add_child(retired)
	retired.hide()
	body.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation",12)
	next_level_button=button(rows,"Следующий уровень",advance)
	var gold:=StyleBoxFlat.new()
	gold.bg_color=Color("#ffd573")
	gold.set_corner_radius_all(18)
	for state in ["normal","hover","pressed"]:next_level_button.add_theme_stylebox_override(state,gold)
	for color in ["font_color","font_hover_color","font_pressed_color"]:next_level_button.add_theme_color_override(color,Color("#283e34"))
	next_level_button.hide()
	return_button=button(rows,"Вернуться на ферму",close)
	Paper.journal(self,rows,bar)
	add_child(rush_hud)
	rush_hud.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	rush_hud.offset_left=-290
	rush_hud.offset_top=211+m.hud.inset.y
	rush_hud.mouse_filter=Control.MOUSE_FILTER_IGNORE
	for maximum in [12,3]:
		var gauge:=ProgressBar.new()
		gauge.custom_minimum_size=Vector2(286,10)
		gauge.max_value=maximum
		gauge.show_percentage=false
		gauge.mouse_filter=Control.MOUSE_FILTER_IGNORE
		rush_hud.add_child(gauge)
		rush_bars.append(gauge)
	rush_hud.hide()
	modal.hide()
	refresh()

func button(parent:Control,title:String,action:Callable)->Button:
	var b:=Button.new()
	b.text=title
	var face:=StyleBoxFlat.new()
	face.bg_color=Color("#245346")
	face.border_color=Color("#6aaa88") if parent==body else Color("#edc689")
	face.set_border_width_all(2)
	face.border_width_bottom=5
	face.set_corner_radius_all(21)
	for state in ["normal","hover","pressed"]:b.add_theme_stylebox_override(state,face)
	b.add_theme_color_override("font_color",Color("#fff1d2"))
	b.add_theme_color_override("font_disabled_color",Color("#bccdc1"))
	b.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	b.custom_minimum_size.y=84
	if parent==body:
		face.bg_color=Color("#286356")
		for side in [SIDE_TOP,SIDE_BOTTOM]:face.set_content_margin(side,13.)
		for side in [SIDE_LEFT,SIDE_RIGHT]:face.set_content_margin(side,15.)
		var unavailable:StyleBoxFlat=face.duplicate()
		unavailable.border_color=Color("#45675b")
		unavailable.bg_color=Color("#1f403a")
		b.add_theme_stylebox_override("disabled",unavailable)
		var pressed:StyleBoxFlat=face.duplicate()
		pressed.bg_color=Color("#397661")
		b.add_theme_stylebox_override("pressed",pressed)
	var large:bool=parent==body and c and c.profile.get("ui15",1)==2
	if large:b.custom_minimum_size.y=99
	b.add_theme_font_size_override("font_size",32 if large else (28 if parent==body else 26))
	if parent==body:
		Paper.skin(b,Paper.PALE,Paper.LINE,Paper.INK)
		b.custom_minimum_size.y=101 if large else 89
		Paper.weight(b,32 if large else 29)
	parent.add_child(b)
	if parent==body and market and market.game.book.g:
		var book=market.game.book
		for i in book.PAGES.size():
			if title.begins_with(book.PAGES[i]):
				book.skin(b,book.ICONS[i],50)
				break
		if b.icon==null and book.PAGE_ICONS.has(title):book.skin(b,book.PAGE_ICONS[title],48)
	b.pressed.connect(action)
	return b

func update_badge()->void:
	award_dot.visible=c.has_unclaimed()

func home()->void:
	show_page("Меню")

const Panels19=preload("res://scripts/panels19.gd")
func back()->void:
	if not modal.visible:return
	if Panels19.inner(self):
		Panels19.back(self)
		return
	if trail.is_empty():
		close()
		return
	var prior:Dictionary=trail.pop_back()
	Panels19.restore(self,prior)
	show_page(prior.name,true)
	restore_scroll.call_deferred(prior.name,prior.offset)

# The HUD resumes the most recent tab and row on this farm. A named
# shortcut from help or the journal always opens its stated destination.
func resume_upgrades()->void:
	show_page(last_upgrade)
	if page==last_upgrade:
		restore_after_layout(page,upgrade_offsets.get(page,0),redraw_serial)

# Tabs share a Back entry. Switching tabs should never traverse the world,
# alter the camera, or cause a previous list's finger-up to buy an item.
func select_upgrade(title:String)->void:
	if not modal.visible or page not in Upgrades.TABS or title not in Upgrades.TABS or title==page:return
	upgrade_offsets[page]=scroll.scroll_vertical
	page=title
	scroll.scroll_vertical=0
	rebuild()
	restore_after_layout(title,upgrade_offsets.get(title,0),redraw_serial)

func restore_after_layout(title:String,offset:int,serial:int)->void:
	if offset<=0:return
	await get_tree().process_frame
	if serial==redraw_serial and scroll.finger<0:
		restore_scroll(title,offset)

func restore_scroll(title:String,offset:int)->void:
	if modal.visible and page==title:
		scroll.scroll_vertical=offset

func dismiss_victory()->void:
	if page=="Кампания" and c.ready_to_advance():
		c.victory_dismissed=true
		market.save_game()

func close()->void:
	scroll.cancel_gesture()
	dismiss_victory()
	trail.clear()
	if page in Upgrades.TABS:
		last_upgrade=page
		upgrade_offsets[page]=scroll.scroll_vertical
	modal.hide()
	market.hud.sync_modal()
	page=""
	market.hud.release()

# Checking supplies and help should keep the district, vehicle selection
# and Back stack. Travel actions and farm markers exit explicitly.
const REMOTE_PAGES:=["Кампания","Путь фермы","Знаки отличия","Настройки","Как играть","Меню","Запасы","Первые шаги","Доставка","Управление","Лавки","Таланты 💎","Постройки","Сводка дня","Карта мира","Ферма","Награды","Задания"]

func show_page(title:String,going_back:=false)->void:
	# A welcome overlay pauses the current view without triggering travel.
	if title!="С возвращением":
		var expansion=market.game.expansion
		if expansion.ready and expansion.world.active and not expansion.handles(title) and not market.game.edition.handles(title) and title not in REMOTE_PAGES:
			expansion.exit_world()
		if expansion.ready and not market.game.valley.outlands.riding and (market.game.edition.handles(title) or expansion.handles(title)) and not market.game.valley.editor.active:
			expansion.leave_farm_views()
		if market.game.valley.outlands.riding:title="Долина"
		if market.game.valley.editor.active:return
		if market.game.valley.zone>=0 and title not in market.game.valley.PAGES and title not in ["Кампания","Путь фермы","Знаки отличия"]:title="Долина"
		if market.game.voyage.active and title not in ["Путешествия","Фотокамера"]:title="Путешествия"
	if market.game.estate.chosen>=0:market.game.estate.cancel_edit()
	if title in Upgrades.TABS and page in Upgrades.TABS and not going_back and title!=page:
		select_upgrade(title)
		return
	if title!=page:
		dismiss_victory()
		if title=="Меню" or not modal.visible or title=="С возвращением":
			trail.clear()
		elif not going_back:
			var idx:=-1
			for i in trail.size():
				if trail[i].name==title and not (title=="Предприятие" and page=="Автомаршруты"):idx=i
			if idx>=0:
				restore_scroll.call_deferred(title,trail[idx].offset)
				trail.resize(idx)
			elif page not in ["С возвращением","Восстановление","Новый сезон",""] and not (page=="Автомаршруты" and title=="Автопарк"):
				trail.append(Panels19.remember(self))
		scroll.scroll_vertical=0
		Panels19.enter(self,title,going_back)
	page=title
	market.hud.panel.hide()
	market.hud.release()
	modal.show()
	market.hud.sync_modal()
	arrange_modal()
	rebuild()

func arrange_modal()->void:
	var wide:=get_viewport_rect().size.x/get_viewport_rect().size.y>.76
	var half:=450 if page=="С возвращением" else 730
	modal.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT if wide else Control.PRESET_CENTER)
	modal.offset_left=-962-market.hud.end_inset.x if wide else -470
	modal.offset_right=-22-market.hud.end_inset.x if wide else 470
	var usable:float=get_viewport_rect().size.y-market.hud.inset.y-market.hud.end_inset.y
	var shift:float=(market.hud.inset.y-market.hud.end_inset.y)*.5
	half=mini(half,maxi(350,floori(usable*.5)-20))
	modal.offset_top=-half+shift
	modal.offset_bottom=half+shift

func title_bar()->void:
	var upgrading:bool=page in Upgrades.TABS
	status.text="Улучшения" if upgrading else (market.game.expansion.title(market.game.expansion.choice) if page=="Предприятие" else Guide.LABELS.get(page,page))
	var free:float=842.-(178. if back_button.visible else 0.)-(root_button.custom_minimum_size.x+10. if root_button.visible else 0.)
	var title_width:=status.get_theme_font("font").get_string_size(status.text,HORIZONTAL_ALIGNMENT_LEFT,-1,35).x
	status.add_theme_font_size_override("font_size",clampi(floori(34.*free/maxf(1.,title_width)),21,34))
	var details:=PackedStringArray()
	var cash:String=str(market.money) if upgrading or page=="Запасы" else market.hud.short_number(market.money)
	details.append("%s мон.   ·   %d 💎"%[cash,c.profile.gems])
	if upgrading:
		current_detail.text=details[0]
		return
	if page in ["Настройки","Экспедиции","Новый сезон","С возвращением"]:
		details.append("Пауза")
	elif market.game.expansion.world.active:pass
	elif not market.game.estate.inside:
		if c.active>=0:details.append("Заказ %d с"%ceili(c.remaining))
		if market.freight_open() and market.truck_pause<=0:details.append("Рейс %d с"%ceili(market.freight_clock))
	current_detail.text="   ·   ".join(details)

func rebuild()->void:
	redraw_serial+=1
	scroll.cancel_gesture()
	Upgrades.header(self)
	if tabs.visible:restore_after_layout(page,scroll.scroll_vertical,redraw_serial)
	body.set_meta("large_cards",c.profile.get("ui15",1)==2 and (tabs.visible or page in ["Районы","Автопарк","Автомаршруты","Предприятие","Производства"]))
	task_readouts.clear()
	for child in body.get_children():
		# Godot 4.3 dispatches the native touch-up after the synthetic
		# mouse release. Keep its old target in the tree until frame end.
		child.reparent(retired,false)
		child.queue_free()
	return_button.visible=page!="Новый сезон"
	return_button.text="Продолжить поездку" if market.game.valley.outlands.riding else "Продолжить прогулку" if market.game.valley.zone>=0 else "Вернуться в дом" if market.game.estate.rooms.active else "Продолжить путь" if market.game.voyage.active else "Вернуться в сад" if market.game.estate.inside else "Вернуться на ферму"
	back_button.visible=(not trail.is_empty() or Panels19.inner(self)) and page!="С возвращением"
	root_button.visible=page not in ["С возвращением","Новый сезон","Восстановление"] and not market.game.estate.inside
	root_button.custom_minimum_size.x=209 if page=="Меню" else 144
	root_button.text="Как играть" if page=="Меню" else "Меню"
	next_level_button.visible=page=="Кампания" and c.ready_to_advance()
	next_level_button.text="Открыть фестиваль (+5 💎)" if c.level==6 else "Следующий уровень (+5 💎)"
	if c.free:next_level_button.text="Завершить уровень %d   ·   +%d 💎"%[c.guild.number(),c.guild.award()]
	title_bar()
	if market.game.expansion.world.active:return_button.text="Продолжить поездку" if market.game.expansion.world.riding else "Вернуться в район"
	if page in ["Меню","Долина"] and market.offline_credit>0:
		button(body,"Забрать монеты за отсутствие   ·   +%d"%market.offline_credit,show_page.bind("С возвращением"))
	if page=="Первые шаги":market.game.first17.panel(self)
	elif market.game.edition.handles(page):market.game.edition.panel(self,page)
	elif market.game.expansion.handles(page):market.game.expansion.menu(self,page)
	elif page=="Меню" or page in Guide.GROUPS:Guide.build(self)
	elif page=="Как играть":Guide.help(self)
	elif page=="Моя тележка":
		handcart()
		if market.freight_open():market.game.edition.cargo.cart_panel(self)
	elif page in market.game.valley.PAGES:market.game.valley.menu(page)
	elif page in market.game.estate.pages.TITLES:
		market.game.estate.pages.build(self)
		if page in ["Усадьба","Мой дом"]:button(body,"Фотокамера",show_page.bind("Фотокамера"))
	elif page=="Путешествия":
		market.game.voyage.menu()
		button(body,"Фотокамера",show_page.bind("Фотокамера"))
	elif page=="Путь фермы":c.guild.route_menu(self)
	elif page=="Знаки отличия":c.guild.medal_menu(self)
	elif page=="Дневник":market.game.book.journal()
	elif page=="Праздники":market.game.fair.menu()
	elif page=="Техника":market.game.machines.menu(self)
	elif page=="С возвращением":
		info("Пока вас не было: %d мин. Бригада заработала %d монет."%[floori(market.offline_seconds/60.),market.offline_credit])
		button(body,"Забрать монеты",func():market.claim_offline();close())
	elif page=="Новый сезон":
		info(c.REGIONS[c.region],36)
		info("Сбросятся постройки и все задания этой фермы, включая незаконченные. Кристаллы, репутация и лучший результат сохранятся. К целям и стоимости построек прибавятся значения первого сезона.")
		info("Уровень 1 · цель %d · доход ×%.2f → ×%.2f"%[c.next_challenge(c.GOALS[0]),(1.+.25*(c.starting_difficulty+c.prestige))*[1.,2.5,4.][c.region],(1.+.25*(c.starting_difficulty+c.prestige+1))*[1.,2.5,4.][c.region]])
		info("Другие регионы сохранятся. Выберите наследие:")
		legacy_picker=OptionButton.new()
		body.add_child(legacy_picker)
		for option in ["Расширенный склад","Ранний грузчик","Четвёртый контракт"]:legacy_picker.add_item(option)
		legacy_picker.select(c.legacy_choice)
		legacy_picker.custom_minimum_size.y=75
		button(body,"Остаться на ферме",close)
		if c.guild.finished():button(body,"Начать новый сезон",confirm_season)
		else:info("Новый сезон станет доступен после 30 уровня.")
	elif page=="Настройки":
		info("Управление",31)
		button(body,"Камера, автосбор и подсветка пути",show_page.bind("Камера и сбор"))
		button(body,"Переместить кнопки на экране",show_page.bind("Расположение кнопок"))
		button(body,"Джойстик и размер интерфейса",show_page.bind("Управление игрой"))
		info("Двигайте, сводите или поворачивайте два пальца, чтобы осмотреться. Прицел справа вернёт исходный ракурс.",24)
		if OS.get_name()=="Android":button(body,"Ориентация · "+("портретная" if c.profile.get("portrait",false) else "автоматическая"),market.game.book.flip_orientation)
		info("Звук и изображение",31)
		button(body,"Надписи над зданиями · "+("все" if c.profile.get("labels",false) else "рядом"),func():c.profile["labels"]=not c.profile.get("labels",false);market.save_game();rebuild())
		button(body,"Звук · "+("вкл" if c.profile.sound_on else "выкл"),func():market.hud.toggle_sound();rebuild())
		var battery:bool=c.profile.get("battery",false)
		var ultra:bool=c.profile.get("ultra",false)
		button(body,"Графика · "+["Низкая","Сбалансированная","Высокая","Ультра"][market.game.graphics_level()],cycle_detail).disabled=battery
		button(body,"Ультра  ·  "+("Выкл" if battery or not ultra else "Вкл")+"  ·  Дальние тени и больше деталей",toggle_ultra).disabled=battery
		button(body,"Кадры в секунду · "+str(market.game.frame_limit()),cycle_fps).disabled=battery
		button(body,"Экономия заряда  ·  "+("Вкл  ·  30 кадров/с" if battery else "Выкл"),toggle_battery)
		if battery:info("Экономия временно снижает детализацию. Выключите её, чтобы вернуть свои настройки.",23)
		for opt in ["vibrate","calm"]:
			var key:String=opt
			button(body,("Вибрация" if key=="vibrate" else "Уменьшенные эффекты")+" · "+("вкл" if c.profile[key] else "выкл"),func():c.profile[key]=not c.profile[key];market.save_game();queue_redraw();rebuild())
		info("Сохранение и выход",31)
		button(body,"Сделать копию или перенести игру",show_page.bind("Копии"))
		if market.saving:
			button(body,"Сохранить и на стартовый экран",leave_to_title17)
			button(body,"Тест производительности",benchmark)
	elif page.begins_with("Таланты"):
		tip17("За кристаллы","Таланты действуют на всех фермах. Кристаллы дают за уровни, заказы и достижения.","star")
		for i in 4:
			var tier:int=c.profile.talents[i]
			var cost:=tier+2
			var next:=mini(5,tier+1)
			var effects:=["Сбор из казны: %.2f → %.2f м"%[1.12+.32*tier,1.12+.32*next],"При переходе на уровень: %d → %d монет"%[50*tier,50*next],"Двойной сбор +%d%% → +%d%%"%[10*tier,10*next],"Скорость производства +%d%% → +%d%%"%[20*tier,20*next]]
			button(body,"%s   %d/5   ·   %s\n%s"%[c.TALENTS[i],tier,"Максимум" if tier==5 else str(cost)+" 💎",effects[i]],buy.bind(i)).disabled=tier==5 or c.profile.gems<cost
	elif page.begins_with("Достижения"):
		var earned_badges:String="Забрать приз" if c.guild.claimable() else "%d/8"%c.profile.guild_badges.size()
		button(body,"Знаки отличия долины  ·  "+earned_badges,show_page.bind("Знаки отличия"))
		var ranks:=range(10)
		ranks.sort_custom(func(a,b):return rank_ready(a) and not rank_ready(b))
		for i in ranks:
			var rank:int=c.profile.ranks[i]
			var target:int=c.RANKS[i][mini(2,rank)]
			button(body,"%s   %d/%d   ·   %s"%[c.AWARDS[i],mini(target,c.profile.stats[i]),target,"Золото" if rank==3 else "+%d 💎"%[2,4,7][rank]],claim.bind(i)).disabled=rank==3 or c.profile.stats[i]<target
			var gauge:=ProgressBar.new()
			gauge.max_value=target
			gauge.value=mini(target,c.profile.stats[i])
			gauge.show_percentage=false
			gauge.custom_minimum_size.y=9
			body.add_child(gauge)
	elif page.begins_with("Заказы"):
		if not c.family_need.is_empty():
			button(body,"Семейный заказ · показать столик",mark.bind(market.life.FAMILY_AT))
		if not c.refunds.is_empty():info("Возврат ожидает места на складе")
		var order:=range(c.deals.size())
		if c.active>=0:order.erase(c.active);order.push_front(c.active)
		for idx in order:
			var i:int=idx
			var btn:=button(body,"",deal.bind(i))
			task_readouts.append(func():
				var d:Dictionary=c.deals[i]
				var parts:=PackedStringArray()
				var shipment:=PackedStringArray()
				var initial:Dictionary=d.get("initial",d.need)
				for k in initial:
					var left:int=d.need.get(k,0)
					var take:=mini(left,c.contract_stock(k))
					if take>0:shipment.append("%s × %d"%[market.TYPES[k],take])
					parts.append("%s · сдано %d/%d · не хватает %d"%[market.TYPES[k],initial[k]-left,initial[k],left-take])
				var seconds:=ceili(c.remaining) if c.active==i else 180+60*i
				btn.text=("● Активный · " if c.active==i else "")+["Лёгкий","Средний","Сложный","Наследие"][i]+" · %d с"%seconds+"\n"+"\n".join(parts)+"\nНаграда   %d ●    %d 💎"%[d.gold,d.gems]
				btn.text+=(("\nСдать: "+", ".join(shipment) if not shipment.is_empty() else "\nЖдём товар") if c.active==i else ("\nПринять" if c.level>=1 else "\nСо 2 уровня"))
				btn.disabled=c.level<1 or (c.active>=0 and (c.active!=i or shipment.is_empty()))
				if c.expired_slot==i and c.active<0:btn.text="Время вышло · новый заказ\n"+btn.text)
		button(body,"Резерв для заказа · "+("вкл" if c.reserve_order else "выкл"),toggle_policy.bind("reserve_order"))
	elif page in ["Двор","Люди и доставка","Сад и торговля","Площадь и вокзал"]:
		if page=="Двор":
			button(body,"Дом и сад",show_page.bind("Усадьба"))
			for address in ["Техника","Праздники","Дневник"]:button(body,address,show_page.bind(address))
		market.daylife.page(self)
	elif page=="Запасы":
		tip17("Склад   ·   %d мест на каждый вид"%market.LIMIT[market.storage_tier],"У склада корзина разгружается сама. Ниже выберите, сколько оставить для мастерских и заказов.","box")
		var plan=market.game.first17.plan
		var swap:int=plan.exchange_kind()
		if swap>=0:
			primary17("Обменять   ·   %s × 2 → %s × 2"%[market.TYPES[swap],market.TYPES[0]],plan.exchange.bind(swap))
		if market.storage_tier<5:Upgrades.storage(self,false)
		for k in market.TYPES.size():
			if market.daylife.near(market.DOCK):market.daylife.stock_buttons(self,k)
			var cell:=button(body,"",cycle_stock.bind(k))
			task_readouts.append(func():
				var note:String=c.stock_note(k)
				cell.text="%s · свободно %d из %d\n%s"%[market.TYPES[k],c.available(k),market.goods[k],["Продажа","Производство · запас 2","Заказ со склада"][c.policies.get(k,0)]]
				if note!="":cell.text+="\n"+note)
		button(body,"Сводка дня",report)
	elif page=="Сводка дня":
		var summary:=info("",27)
		task_readouts.append(func():summary.text="Сегодня\n"+c.day_report()+("\n\nВчера\n"+c.yesterday if not c.yesterday.is_empty() else ""))
		for l in c.stage_history:
			var times:Array=c.stage_history[l]
			info("Ур. %d · %d мин · ожидание выручки %d мин"%[int(l)+1,roundi(times[0]/60.),roundi(times[1]/60.)],24)
		var station:String=""
		for id in c.idle:
			if station=="" or c.idle[id]>c.idle[station]:station=id
		if station!="":button(body,"К месту простоя",mark.bind(market.workshop_location(station)))
	elif page in ["Управление","Производство","Поставки","Лавки"]:
		operations()
	elif page=="Экспедиции":
		button(body,"Дом и сад",show_page.bind("Усадьба"))
		button(body,"Путешествия · 5 маршрутов",show_page.bind("Путешествия"))
		for i in 3:
			var slot:Dictionary=c.slots.get(i,{})
			var saved:Dictionary=slot.get("campaign",{})
			var level:int=c.guild.number() if i==c.region else (mini(30,8+int(saved.get("guild_save",{}).get("done",0))) if saved.get("free",false) else int(saved.get("level",0))+1)
			var coins:int=market.money if i==c.region else int(slot.get("money",30))
			var allowed:bool=c.profile.mastered.has(true) or c.prestige>0
			var price:int=0 if c.profile.unlocked[i] or (i>0 and c.profile.mastered[i-1]) else [0,15,30][i]
			var caption:=["🌸  Цветочный дворик","🌴  Тропический остров","❄  Зимняя оранжерея"][i] as String
			var climate:=["Пионы · Умеренный климат","Манго · Прилив и торговый катер","Остролист · Мороз и обогрев"][i] as String
			var state:="Вы здесь" if i==c.region else ("После 7-го уровня" if not allowed else ("Открыть · %d 💎"%price if price>0 else ("Вернуться" if not slot.is_empty() else "Отправиться")))
			var card:=button(body,"%s\n%s\nУр. %d  ·  %d ●  ·  %s"%[caption,climate,level,coins,state],market.travel.bind(i))
			if i==c.region or not slot.is_empty():
				var stamp:int=slot.get("last_seen",0)
				var visited:="сейчас" if i==c.region else (Time.get_datetime_string_from_unix_time(stamp,true).left(16)+" UTC" if stamp>0 else "ранее")
				card.text+="\nСектор %d · %s\n%s"%[(c.sector if i==c.region else int(saved.get("sector",0)))+1,visited,market.next_task_title() if i==c.region else slot.get("next_task","Продолжить кампанию")]
			card.icon=load("res://art/region%d.svg"%i)
			card.add_theme_constant_override("icon_max_width",112)
			card.disabled=i==c.region or not allowed or price>c.profile.gems

	elif page=="Кампания" and c.free:
		if c.guild.active():Lesson.district(self)
		c.guild.panel(self)
		if market.game.valley.zone>=0:
			button(body,"Вернуться на ферму",market.game.valley.leave)
			return
		info("Фестиваль открыт · "+str(c.REGIONS[c.region]),29)
		info("Фонтан 3/3 · Выставок выиграно: %d"%c.fair_wins)
		var fair:=info("")
		task_readouts.append(func():fair.text=c.change_fair_score() if c.fair_left>0 else "До следующей выставки · %d с"%ceili(c.fair_clock))
		if c.fair_left>0:info("%s · %s · +%d 💎"%[c.fair_name(),c.fair_effect(),c.fair_prize()])
		button(body,"Экспедиции",show_page.bind("Экспедиции"))
		if c.guild.finished():
			button(body,"Империя   ·   Открыть поместье и бизнес",show_page.bind("Империя"))
			button(body,"Новый сезон · Престиж",show_page.bind("Новый сезон"))
		else:info("Завершите 30 уровень, чтобы начать новый сезон.",23)
	elif page=="Щит фестиваля":
		var ledger:=info("")
		task_readouts.append(func():ledger.text="Фонтан %d/3 · выручка %d/%d\nКоролевский заказ: %s"%[c.fountain,market.earned,c.challenge(c.GOALS[6]),royal_text()])
		if c.royal!=[0,0,0]:
			button(body,"Отложить для королевского заказа · "+("вкл" if c.royal_priority else "выкл"),toggle_policy.bind("royal_priority"))
			var deliver:=button(body,"Сдать со склада",submit_royal)
			task_readouts.append(func():
				var batch:=PackedStringArray()
				for i in 3:
					var k:int=c.ROYAL_SKUS[i]
					var count:=mini(c.royal[i],market.goods[k])
					if count>0:batch.append("%s × %d"%[market.TYPES[k],count])
				deliver.disabled=batch.is_empty()
				deliver.text="На складе пока нет нужных товаров" if batch.is_empty() else "Сдать со склада\n"+", ".join(batch))
		elif c.fountain==3:
			var n:Array=c.festival_need()
			var stock:=info("")
			task_readouts.append(func():
				var lines:=PackedStringArray(["Праздничная партия · цена ×6"])
				for i in 3:
					var k:int=c.ROYAL_SKUS[i]
					lines.append("%s · собрано %d из %d"%[market.TYPES[k],mini(c.festival_stock(k),n[i]),n[i]])
				stock.text="\n".join(lines))
			button(body,"Приоритет этой партии · "+("вкл" if c.festival_priority else "выкл"),toggle_policy.bind("festival_priority"))
			var ship:=button(body,"Отправить партию",func():c.ship_festival();rebuild())
			task_readouts.append(func():ship.disabled=not c.festival_ready())
			button(body,"Управлять резервами",show_page.bind("Производство"))
		else:info("Завершите фонтан, чтобы отправлять праздничные партии.")
	else:
		Lesson.early(self)
		if c.level==2 and c.shipments==0:
			var missing:=info("")
			task_readouts.append(func():
				var cargo:=PackedStringArray()
				var left:=0
				for k in 8:
					var need:int=maxi(0,market.freight_goal[k]-market.loaded[k])
					if need>0:cargo.append("%s × %d"%[market.TYPES[k],need])
					left+=need
				if c.shipments>0:
					missing.text="Первая поставка отправлена"
					return
				missing.text=("До отправки · "+", ".join(cargo)+("\nДоставляйте частями, в корзине 15 мест" if left>15 else "")) if left>0 else "Фура загружена")
		if c.level==5:info("После победы в марафоне все продажи в лавках до конца уровня идут по двойной цене.")
		if c.level==6:info("После королевского заказа отправляйте партии у фонтана по цене ×6. Фестиваль откроет уровень 8 и новые фермы.")
		if c.level in [4,6]:
			if c.level==6:
				info("Фонтан   %d / 3"%c.fountain)
				if not c.free:button(body,"К щиту фестиваля · "+royal_text(),mark.bind(market.game.fountain_view.position+Vector3.BACK*2.9))
			else:
				var recipe_now:=info("")
				task_readouts.append(func():recipe_now.text="%s + %s → %s\nСвободно %d / %d · резерв %d / %d · продано %d/5"%[market.TYPES[3],market.TYPES[market.perfume_honey()],market.TYPES[7],market.daylife.amount(3),market.daylife.amount(market.perfume_honey()),market.goods[3]-c.available(3),market.goods[market.perfume_honey()]-c.available(market.perfume_honey()),mini(5,c.sold[7])])
		if c.level==0 and c.sold[0]==0:button(body,"Первые шаги   ›   Как открыть лавку и заработать",show_page.bind("Первые шаги"))
		var trackers:Array=[]
		for i in c.goals().size():
			var tracker:=button(body,"",func():mark(trackers[i].get_meta("at")))
			trackers.append(tracker)
		var expand:=button(body,"Все задачи",toggle_goals)
		task_readouts.append(func():
			var goals:Array=c.goals()
			for row in goals:guide_action(row)
			goals.sort_custom(func(a,b):
				if a.ok!=b.ok:return not a.ok
				if a.locked!=b.locked:return not a.locked
				if a.priority!=b.priority:return a.priority<b.priority
				return market.game.player.position.distance_squared_to(a.at)<market.game.player.position.distance_squared_to(b.at))
			if c.level==6:goals=goals.filter(func(row):return not str(row.label).begins_with("Доставить королевский") and not str(row.label).begins_with("Построить фонтан"))
			for tracker in trackers:tracker.hide()
			var pending:int=goals.filter(func(r):return not r.ok).size()
			for i in mini(trackers.size(),goals.size()):
				var t:Button=trackers[i]
				t.text=("Показать на карте · " if i==0 and not goals[i].ok and not goals[i].locked else "")+goals[i].label+("  ✓" if goals[i].ok else ("  ·  "+goals[i].hint if goals[i].locked else "  ↗"))
				t.disabled=goals[i].ok or goals[i].locked
				t.visible=all_goals or i<mini(3,pending)
				t.set_meta("at",goals[i].at)
			expand.visible=goals.size()>3
			expand.text="Свернуть задачи" if all_goals else "Все задачи · %d"%goals.size())
		if c.level==1:
			var tally:=info("")
			task_readouts.append(func():tally.text="%s × 2 + %s × 2 → %s · продано %d/3"%[market.TYPES[0],market.TYPES[1],market.TYPES[3],mini(3,c.sold[3])])
		if c.level==5 and c.rush_won:info("Время · %d с     Награда · %d 💎"%[c.rush_time,c.rush_bonus])
		if c.level==5 and not c.rush_won:
			info("12 покупателей в 3 лавках · до 45 с +3 💎, до 60 с +2 💎, до 90 с +1 💎",25)
			var readiness:=info("",25)
			task_readouts.append(func():readiness.text=ready_shops())
			var rush:=button(body,"Начать марафон · 90 с",start_rush)
			rush.name="RaceRules"
			task_readouts.append(func():rush.disabled=c.rush_left>0;rush.text=rush_text() if c.rush_left>0 else "Начать марафон · 90 с")

		market.game.edition.story.campaign(self)
		if c.guild.number()>=5:button(body,"Праздники уровня   ·   Кубки",show_page.bind("Праздник уровня"))
		button(body,"Путь фермы   ·   30 уровней",show_page.bind("Путь фермы"))

	for callback in task_readouts:callback.call()
	Paper.legibility(body)
	if page in Panels19.ACTIONS:Lesson.fit_actions(self)

# Only send a player to an existing interaction. Other goals explain their prerequisites.
func guide_action(row:Dictionary)->void:
	row.locked=false
	row.priority=3
	row.hint=""
	if row.ok:return
	var pad:String=row.get("pad","")
	if not pad.is_empty():
		if market.pads.has(pad):
			row.at=market.pads[pad].position
			row.priority=0 if pad=="gate" else 2
			if market.money<market.pads[pad].remaining:row.priority=4
		else:
			row.locked=true
			row.hint="сначала откройте мастерскую"
			if pad=="gate":
				if c.sector>c.level:row.hint="перейдите на следующий уровень"
				elif c.sector==0:row.hint="откройте обе лавки"
				elif c.sector==1:row.hint="откройте мастерскую и лавку" if not market.florist or not market.shops[3].open else "продано %d/3 · %s"%[mini(3,c.sold[3]),market.TYPES[3]]
				elif c.sector==2:row.hint="откройте кухню и лавку" if not market.jam or not market.shops[4].open else "отправьте первый груз"
				elif c.sector==3:row.hint="откройте производство и лавку" if not c.structures.has("hive") or not c.structures.has("kettle") or not market.shops[5].open else "продано %d/3 · %s"%[mini(3,c.sold[5]+c.sold[6]),market.TYPES[5]]
			elif pad in ["open5","open6"]:row.hint="нужна медоварня" if c.region!=1 else "нужна мастерская нектара"
			elif pad=="open7":row.hint="нужна фабрика"
		return
	if row.has("resource"):
		var k:int=row.resource
		if k>=3:
			var id:String=["mill","jam","kettle","kettle","perfume","hive"][k-3]
			if not market.workshop_built(id):
				row.locked=true
				row.hint="после постройки"
		elif c.level==0 and c.sold[0]==0 and k==0:row.priority=0
		return
	for k in [3,5,7]:
		if row.at.is_equal_approx(market.desk(k)) and not market.shops[k].open:
			row.locked=true
			row.hint="после открытия лавки"
			return
	for id in ["mill","jam","hive","kettle","perfume"]:
		if row.at.is_equal_approx(market.workshop_location(id)) and not market.workshop_built(id):
			row.priority=1 if market.pads.has(id) else 5
			row.locked=not market.pads.has(id)
			row.hint="откройте предыдущую лавку"
			return

func ready_shops()->String:
	var lines:=PackedStringArray()
	for k in market.shops.size():
		var s:Dictionary=market.shops[k]
		if s.open:lines.append("%s · %s · товар %d · ждут %d%s"%[market.TYPES[k],"продавец" if market.service(k) else "нужен продавец",s.stock,s.lanes[0].size()+s.lanes[1].size()+s.lanes[2].size()," ✓" if c.rush_shops.has(k) else ""])
	var prior:="Последний результат: %d/12 гостей · %d/3 лавки\n"%[c.rush_sales,c.rush_shops.size()] if c.rush_left<=0 and c.rush_attempts>0 else ""
	return prior+"\n".join(lines)

func rank_ready(i:int)->bool:
	return c.profile.ranks[i]<3 and c.profile.stats[i]>=c.RANKS[i][c.profile.ranks[i]]

func royal_text()->String:
	return "%s × %d · %s × %d · %s × %d"%[market.TYPES[3],c.royal[0],market.TYPES[5],c.royal[1],market.TYPES[7],c.royal[2]]

func info(value:String,points:=26)->Label:
	var label:=Label.new()
	label.text=value
	var large:bool=c and c.profile.get("ui15",1)==2
	Paper.weight(label,maxi(26,points)+(3 if large else 0),points>=29)
	label.add_theme_color_override("font_color",Paper.INK if points>=27 else Paper.SOFT)
	label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	body.add_child(label)
	return label

func toggle_battery()->void:
	var enable:bool=not c.profile.get("battery",false)
	c.profile["battery"]=enable
	if enable:
		c.profile["before_battery"]=int(c.profile.get("detail",1))
		c.profile["detail"]=0
	else:c.profile["detail"]=clampi(c.profile.get("before_battery",1),0,2)
	market.game.apply_quality()
	market.save_game()
	rebuild()

func toggle_ultra()->void:
	var enable:bool=not c.profile.get("ultra",false)
	c.profile["ultra"]=enable
	if enable:
		c.profile["before_ultra"]=int(c.profile.get("detail",1))
		c.profile["detail"]=2
	else:c.profile["detail"]=clampi(c.profile.get("before_ultra",2),0,2)
	market.game.apply_quality()
	market.save_game()
	rebuild()

func cycle_detail()->void:
	c.profile["ultra"]=false
	c.profile["detail"]=(int(c.profile.get("detail",1))+1)%3
	market.game.apply_quality()
	market.save_game()
	rebuild()

func cycle_fps()->void:
	var rates:=[30,60,90,120]
	c.profile["fps"]=rates[(rates.find(int(c.profile.get("fps",60)))+1)%rates.size()]
	market.game.apply_quality()
	market.save_game()
	rebuild()

func confirm_season()->void:
	if page=="Новый сезон" and c.guild.finished():market.start_new_season(legacy_picker.selected)

func toggle_goals()->void:
	all_goals=not all_goals
	rebuild()

func mark(at:Vector3)->void:
	if market.game.expansion.world.active:market.game.expansion.exit_world()
	c.focus=at
	close()

func toggle_policy(key:String)->void:
	c.set(key,not bool(c.get(key)))
	market.save_game()
	rebuild()

func rush_text()->String:
	var marks:=PackedStringArray()
	for k in c.rush_shops:marks.append(market.order_icon(k))
	while marks.size()<3:marks.append("○")
	return "Марафон · %d с · %d/12 · %s"%[ceili(c.rush_left),c.rush_sales," ".join(marks)]

func start_rush()->void:
	c.begin_rush()
	rebuild()

func submit_royal()->void:
	c.submit_royal()
	rebuild()

func cycle_stock(k:int)->void:
	c.policies[k]=(int(c.policies.get(k,0))+1)%3
	market.save_game()
	rebuild()

func report()->void:
	show_page("Сводка дня")

func buy_lot(id:String)->void:
	market.buy_lot(id)
	rebuild()

func buy_cart()->void:
	market.buy_cart()
	rebuild()

func handcart()->void:
	if not market.freight_open():
		info("Тележка появится у склада, когда вы откроете третью лавку и расширите ферму до третьего сектора.")
		button(body,"Текущая цель уровня",show_page.bind("Кампания"))
		return
	var d=market.daylife
	d.ensure_cart()
	var cargo:=info("",30)
	var hint:=info("",25)
	var get_cart:=button(body,"",func():
		if d.towing:
			d.towing=false
			close()
		elif d.can_take_cart():
			d.towing=true
			close()
		else:mark(d.cart.position))
	var load_btn:=button(body,"",func():
		if d.at_dock() and d.can_load_cart():d.load_cart()
		elif not d.at_dock():mark(market.DOCK))
	var send_btn:=button(body,"",func():
		if d.can_unload_cart():d.unload_cart()
		elif not d.at_truck():mark(market.loading_point()))
	var give_back:=button(body,"Вернуть товары на склад",func():
		if d.at_dock():d.return_cart()
		else:mark(market.DOCK))
	task_readouts.append(func():
		var parts:=PackedStringArray()
		for k in market.TYPES.size():
			var n:int=d.state.cart.count(k)
			if n>0:parts.append("%s × %d"%[market.TYPES[k],n])
		cargo.text="Занято %d из 12   ·   "%d.state.cart.size()+("Пусто" if parts.is_empty() else ", ".join(parts))
		hint.text="Возьмите тележку у склада. Товары для текущего рейса загружаются автоматически."
		if d.towing:
			hint.text="Подойдите к складу за грузом." if parts.is_empty() else "Довезите груз до места погрузки. Лишнее можно вернуть на склад."
		if market.game.machines.active!="":hint.text="Сначала выйдите из техники."
		elif not d.towing and not parts.is_empty():hint.text="Заберите тележку, чтобы продолжить доставку."
		elif d.at_truck() and market.truck_pause>0:hint.text="Следующий рейс через %d с."%ceili(market.truck_pause)
		elif d.at_dock() and d.towing and parts.is_empty() and not d.can_load_cart():hint.text="На складе нет свободных товаров для этого рейса."
		get_cart.text="Оставить тележку" if d.towing else ("Взять тележку" if d.can_take_cart() else "Показать тележку")
		load_btn.text="Загрузить ящик" if d.at_dock() else "Показать склад"
		load_btn.disabled=d.at_dock() and not d.can_load_cart()
		send_btn.text="Выгрузить товары" if d.at_truck() else "Показать место погрузки"
		send_btn.disabled=d.at_truck() and not d.can_unload_cart()
		give_back.visible=not parts.is_empty() and d.at_dock()
		if not parts.is_empty() and not d.at_dock():load_btn.text="Показать склад для возврата"
		give_back.disabled=d.at_dock() and not d.state.cart.any(func(k):return market.goods[k]<market.LIMIT[market.storage_tier]))
	button(body,"Состав груза и рейсы",show_page.bind("Поставки"))

func operations()->void:
	if page=="Управление":Upgrades.build(self)
	if page=="Производство":
		tip17("Из цветов в товары","Из двух пионов и двух фиалок флорист соберёт букет. Отнесите сырьё к столу, затем заберите букет для лавки." if c.region==0 else "Изготовьте набор из двух единиц каждого из первых двух сортов. Готовый товар можно продать в четвёртой лавке.","bouquet")
		if not market.florist and not c.structures.has("hive") and c.region!=2:info("Откройте мастерскую на втором уровне, чтобы управлять производством.")
		button(body,"На склад   ·   Товары и резервы",show_page.bind("Запасы"))
		if c.structures.has("perfume"):
			var state:=info("")
			task_readouts.append(func():state.text=market.workshop_hint("perfume"))
		if market.florist:
			button(body,("Для %s: резерв по 2 × %s / %s · "%[market.TYPES[7],market.TYPES[3],market.TYPES[market.perfume_honey()]])+("вкл" if c.reserve else "выкл"),toggle_policy.bind("reserve"))
		if c.structures.has("hive"):
			button(body,"Медоносная полоса · "+("сохранить цветы ✓" if c.meadow else "отдать пчёлам 6 кустов"),toggle_policy.bind("meadow"))
		if c.structures.has("kettle"):
			var label:String="Чередовать" if c.alternate else market.TYPES[5+c.recipe]
			button(body,"Рецепт · "+label,recipe).disabled=c.level<4
	if page=="Поставки":
		if market.freight_open():
			button(body,"Моя тележка   ·   Найти и загрузить",show_page.bind("Моя тележка"))
			var manifest_label:=info("")
			task_readouts.append(func():
				manifest_label.text=market.manifest()+("\n"+market.boat_preview() if c.region==1 else "")
				if not c.freight_receipt.is_empty():manifest_label.text+="\nПрошлый рейс · "+str(c.freight_receipt))
			info("На погрузку %d с. Неполный груз уедет без оплаты."%(60+market.game.machines.extra_time()),24)
			for premium in [false,true]:
				var route:=button(body,"",freight.bind(premium))
				task_readouts.append(func():
					var plan:Array=market.freight_plan(premium)
					route.disabled=not market.can_choose_freight() or (premium and not market.jam and plan[7]==0)
					route.text=("Смешанная · " if premium else "Быстрая · ")+(market.plan_text(plan) if not premium or plan[0]==0 else "откроется после варки"))
			if c.shipments==0:info("Для выбора маршрута завершите первую полную поставку.",24)
			elif not market.daylife.state.cart.is_empty():
				info("Для смены рейса сначала разгрузите тележку или верните товар на склад.",24)
			elif market.game.machines.state.get("shipping",false):info("Прицеп в пути. Выберите новый маршрут после разгрузки.",24)
			elif market.loaded.any(func(n):return n>0):info("Погрузка уже началась. Дождитесь отправления, чтобы сменить рейс.",24)
		else:info("Откройте третью лавку и расширьте территорию до третьего сектора.")
	if page=="Производство":
		if c.region==2:
			button(body,"Теплица · %d с"%ceili(c.heat) if c.heat>0 else "Обогреть теплицу · 2 цветка · 120 с",warm).disabled=c.heat>0
	if page=="Лавки":
		Upgrades.shelves(self)
	if c.free and not tabs.visible:
		var fair:=Label.new()
		body.add_child(fair)
		task_readouts.append(func():fair.text=c.change_fair_score()+"\n"+c.fair_report)

func benchmark()->void:
	if not market.save_game():
		var kit=market.game.valley.kit
		kit.msg="Не удалось сохранить игру. Освободите место и повторите попытку."
		show_page("Копии")
		return
	get_tree().set_meta("benchmark_profile",preload("res://scripts/start17_prefs.gd").clean(c.profile))
	get_tree().set_meta("benchmark_adaptive",market.game.expansion.data.get("adaptive",true))
	get_tree().change_scene_to_file("res://scenes/benchmark.tscn")

func freight(premium:bool)->void:
	market.choose_freight(premium)
	rebuild()

func shelf(k:int)->void:
	market.widen_display(k)
	rebuild()

func warm()->void:
	if c.heat>0:return
	var fuel:=0
	for k in 3:fuel+=c.available(k)
	if fuel<2:return
	var needed:=2
	for k in 3:
		var take:=mini(c.available(k),needed)
		market.goods[k]-=take
		needed-=take
	c.heat=120.
	market.save_game()
	rebuild()


func buy_run()->void:
	market.buy_run_upgrade()
	rebuild()
func advance()->void:
	if not modal.visible or page!="Кампания" or not c.ready_to_advance():return
	var first_festival:bool=not c.free
	c.advance()
	close()
	if c.free and first_festival:
		c.celebration=7.
		market.festival_crowd()
		c.announce("Уровень 8   ·   "+c.guild.title())
	refresh()
func recipe()->void:
	if c.alternate:
		c.alternate=false
		c.recipe=0
	elif c.recipe==0:c.recipe=1
	else:c.alternate=true
	market.save_game()
	rebuild()
func buy(i:int)->void:
	var tier:int=c.profile.talents[i]
	if tier>=5 or c.profile.gems<tier+2:return
	c.change_gems(-(tier+2))
	c.profile.talents[i]+=1
	market.save_game()
	rebuild()
func claim(i:int)->void:
	var rank:int=c.profile.ranks[i]
	if rank>=3 or c.profile.stats[i]<c.RANKS[i][rank]:return
	c.profile.ranks[i]+=1
	c.change_gems([2,4,7][rank])
	market.save_game()
	rebuild()
func deal(i:int)->void:
	c.expired_slot=-1
	c.transact(i)
	rebuild()
func refresh()->void:
	if modal.visible:
		for callback in task_readouts:callback.call()
		if page in Panels19.ACTIONS:Lesson.fit_actions(self)
	var e=market.game.estate
	var zone=market.game.expansion.world
	if zone.active:
		heading.text=("Заезд   ·   Ведите пальцем влево и вправо" if zone.riding else zone.ZONES[zone.zone]+"   ·   Ур. %d"%c.guild.number())
		heading.add_theme_font_size_override("font_size",24)
		progress.value=c.percent()
		progress.show()
		rush_hud.hide()
		if modal.visible:
			title_bar()
			if page=="Кампания" and next_level_button.visible!=c.ready_to_advance():rebuild()
		return
	if e.inside or e.chosen>=0:
		progress.hide()
		rush_hud.hide()
		heading.text="Коснитесь земли и выберите место" if e.chosen>=0 else (e.notice if e.note_left>0 else "Японский сад · дом %d/5 · %d из 7 сортов"%[e.data.home,e.data.known.count(true)])
		if market.game.valley.zone>=0:
			heading.text=market.game.valley.heading()
			if c.guild.active() and e.note_left<=0. and not market.game.valley.editor.active:heading.text="Ур. %d  ·  %d%%  ·  "%[c.guild.number(),c.percent()]+heading.text
			if page=="Кампания" and modal.visible and next_level_button.visible!=c.ready_to_advance():rebuild()
		if market.game.voyage.active:heading.text=market.game.voyage.heading()
		if e.rooms.active and e.chosen<0:heading.text=e.rooms.title()
		heading.add_theme_font_size_override("font_size",clampi(int(1020./maxi(1,heading.text.length())),18,24))
		if modal.visible:title_bar()
		return
	progress.show()
	progress.value=c.percent()
	if page=="Кампания" and modal.visible and next_level_button.visible!=c.ready_to_advance():rebuild()
	if market.game.edition.ready and c.ready_to_advance() and not c.victory_dismissed and not market.hud.modal_open() and not market.showing_new_plot():
		show_page("Кампания")
	var year=market.game.climate
	var hour:="Утро" if c.day<26 else "День"
	if c.evening():hour="Ночь +25%" if c.day>=180 else "Вечер +25%"
	heading.text="%s · %s · %s · %s"%["Свободная игра" if c.guild.finished() else ("Уровень пройден!" if c.percent()==100 else "Ур. %d/30 · %d%%"%[c.guild.number(),c.percent()]),year.SEASON[year.index()],hour,c.weather]
	rush_hud.visible=c.rush_left>0
	if c.rush_left>0:
		heading.text=rush_text()
		rush_bars[0].value=c.rush_sales
		rush_bars[1].value=c.rush_shops.size()
	else:
		var event:String=c.event_line()
		if not event.is_empty():
			heading.text=event
		elif c.guild.number()<30 and not c.guild.finished() and fmod(c.day,11.)>=6.:
			var unlock:String=market.game.expansion.title(c.guild.number()+1) if c.guild.number()>=7 else c.district_name(c.guild.number())
			heading.text="Ур. %d/30 · %d%%  ›  %s"%[c.guild.number(),c.percent(),unlock]
	heading.add_theme_font_size_override("font_size",clampi(int(1030./maxi(1,heading.text.length())),19,28))
	if market.hud.boost_in_heading() and not c.ready_to_advance():
		heading.text="Ур. %d  ·  %s  ·  %d с"%[c.guild.number(),c.BOOST_NAMES[c.boost_kind],ceili(c.boost)]
	if modal.visible:title_bar()
	nav.get_child(0).text="Меню"
func _process(dt:float)->void:
	if not c:return
	refresh_timer-=dt
	if refresh_timer<=0:
		refresh_timer=.25
		refresh()
	if c.weather in ["Дождь","Снег"] or c.region==2 or c.evening() or get_meta("precip",false):
		set_meta("precip",c.weather in ["Дождь","Снег"] or c.region==2 or c.evening())
		queue_redraw()
func _draw()->void:
	if not c or c.profile.calm or market.game.estate.inside:return
	var t:=Time.get_ticks_msec()*.001
	var snow:bool=c.region==2 or c.weather=="Снег"
	var rain:bool=c.weather=="Дождь" and not snow
	if not rain and not snow and not c.evening():return
	var n:int=[26,52,84][int(c.profile.get("detail",1))] if rain or snow else 13
	for i in n:
		var f:=i*.3721
		var speed:float=386. if rain else (75. if snow else 108.)
		var p:=Vector2(fposmod(i*173+t*85+38*sin(t*.71+f),size.x+32)-16,fposmod(i*253+t*speed*(.85+.22*sin(f)),size.y+28)-14)
		if rain:draw_line(p,p+Vector2(4,17),Color("#cbeaff99"),2.4)
		elif snow:draw_circle(p,3.8+1.6*cos(f),Color("#f4fcffcf"))
		else:
			var a:=Vector2.from_angle(f+sin(t+i)*1.6)
			var b:=a.orthogonal()
			var w:=maxf(1.,5.*absf(cos(t*2.+f)))
			draw_colored_polygon(PackedVector2Array([p+a*10.,p+b*w,p-a*9.,p-b*w]),Color("#ffbc54bc") if i%2 else Color("#f27c40be"))
			draw_line(p-a*10.,p+a*4.,Color("#af5b3eaf"),1.7)

func tip17(title:String,detail:String,icon:="home")->void:
	Paper.note(self,title,detail,icon)
func primary17(label:String,action:Callable)->Button:
	return Paper.primary(button(body,label,action))

func leave_to_title17()->void:
	if not market.saving or page!="Настройки":return
	close()
	var pause=market.game.pause_menu
	pause.pause()
	if pause.paused():pause.menu.home()
