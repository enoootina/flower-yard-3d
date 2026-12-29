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
var page:=""
var tabs:=GridContainer.new()
var next_level_button:Button
var rush_hud:=HBoxContainer.new()
var rush_bars:Array[ProgressBar]=[]
var legacy_picker:OptionButton
var task_readouts:Array=[]
var refresh_timer:=0.
var status:=Label.new()
var all_goals:=false
var return_button:Button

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
	heading.pressed.connect(func():show_page("Кампания"))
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
	nav.offset_top=-126-m.hud.inset.y
	nav.offset_bottom=-40-m.hud.inset.y
	var menu_button:=button(nav,"Меню",show_page.bind("Таланты 💎"))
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
	modal.offset_top=-480
	modal.offset_bottom=480
	var skin:=StyleBoxFlat.new()
	skin.bg_color=Color("#234a41")
	skin.set_corner_radius_all(30)
	for side in [SIDE_LEFT,SIDE_TOP,SIDE_RIGHT,SIDE_BOTTOM]:skin.set_content_margin(side,24.)
	modal.add_theme_stylebox_override("panel",skin)
	var rows:=VBoxContainer.new()
	modal.add_child(rows)
	rows.add_child(status)
	rows.add_child(tabs)
	tabs.columns=2
	for title in ["Таланты 💎","Достижения 🏆","Заказы 📜","Экспедиции","Управление"]:
		var tab:=button(tabs,title,show_page.bind(title))
		tab.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	status.add_theme_font_size_override("font_size",32)
	rows.add_child(scroll)
	scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL
	scroll.add_child(body)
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
	face.border_color=Color("#dfbe80")
	face.set_border_width_all(2)
	face.set_corner_radius_all(18)
	for state in ["normal","hover","pressed"]:b.add_theme_stylebox_override(state,face)
	b.add_theme_color_override("font_color",Color("#fff1d2"))
	b.add_theme_color_override("font_disabled_color",Color("#bccdc1"))
	b.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	b.custom_minimum_size.y=74
	b.add_theme_font_size_override("font_size",26)
	parent.add_child(b)
	b.pressed.connect(action)
	return b

func update_badge()->void:
	award_dot.visible=c.has_unclaimed()

func close()->void:
	if page=="Кампания" and not c.free and c.percent()==100:
		c.victory_dismissed=true
		market.save_game()
	modal.hide()
	market.hud.sync_modal()
	page=""
	market.hud.release()

func show_page(title:String)->void:
	if title!=page:scroll.scroll_vertical=0
	page=title
	market.hud.panel.hide()
	market.hud.release()
	modal.show()
	market.hud.sync_modal()
	rebuild()

func rebuild()->void:
	task_readouts.clear()
	for child in body.get_children():
		body.remove_child(child)
		child.queue_free()
	return_button.visible=page!="Новый сезон"
	tabs.visible=page not in ["Кампания","Новый сезон"]
	next_level_button.visible=page=="Кампания" and not c.free and c.percent()==100
	next_level_button.text="Открыть фестиваль (+5 💎)" if c.level==6 else "Следующий уровень (+5 💎)"
	status.text="%s     ·     %d 💎"%[page,c.profile.gems]
	if page=="Новый сезон":
		info(c.REGIONS[c.region],36)
		info("Ферма начнёт с первого уровня. Кристаллы, таланты и достижения сохранятся. Цены и цели удвоятся, доход вырастет на 25%.")
		info("Наследие новой фермы")
		legacy_picker=OptionButton.new()
		body.add_child(legacy_picker)
		for option in ["Расширенный склад","Ранний грузчик","Четвёртый контракт"]:legacy_picker.add_item(option)
		legacy_picker.select(c.legacy_choice)
		legacy_picker.custom_minimum_size.y=75
		button(body,"Остаться на ферме",close)
		button(body,"Начать новый сезон",confirm_season)
	elif page=="Настройки":
		button(body,"Звук · "+("вкл" if c.profile.sound_on else "выкл"),func():market.hud.toggle_sound();rebuild())
		if market.saving:button(body,"Проверить FPS · заполненная площадь",benchmark)
	elif page.begins_with("Таланты"):
		for i in 4:
			var tier:int=c.profile.talents[i]
			var cost:=tier+2
			var next:=mini(5,tier+1)
			var effects:=["Радиус %.2f → %.2f м"%[1.12+.32*tier,1.12+.32*next],"На старте %d → %d монет"%[50*tier,50*next],"Двойной сбор +%d%% → +%d%%"%[10*tier,10*next],"Скорость +%d%% → +%d%%"%[20*tier,20*next]]
			button(body,"%s   %d/5   ·   %s\n%s"%[c.TALENTS[i],tier,"MAX" if tier==5 else str(cost)+" 💎",effects[i]],buy.bind(i)).disabled=tier==5 or c.profile.gems<cost
	elif page.begins_with("Достижения"):
		for i in 10:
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
		var order:=range(c.deals.size())
		if c.active>=0:order.erase(c.active);order.push_front(c.active)
		for idx in order:
			var i:int=idx
			var btn:=button(body,"",deal.bind(i))
			task_readouts.append(func():
				var d:Dictionary=c.deals[i]
				var parts:=PackedStringArray()
				var initial:Dictionary=d.get("initial",d.need)
				for k in initial:
					var left:int=d.need.get(k,0)
					parts.append("%s · склад %d · сдано %d/%d"%[market.TYPES[k],market.goods[k],initial[k]-left,initial[k]])
				btn.text=("● Активный · " if c.active==i else "")+["Лёгкий","Средний","Сложный","Наследие"][i]+" · %d с"%(180+60*i)+"\n"+"\n".join(parts)+"\nНаграда   %d ●    %d 💎"%[d.gold,d.gems]
				btn.text+=("\nСдать со склада" if c.active==i else ("\nПринять" if c.level>=1 else "\nСо 2 уровня"))
				btn.disabled=c.level<1 or (c.active>=0 and c.active!=i))
		button(body,"Резерв для заказа · "+("вкл" if c.reserve_order else "выкл"),toggle_policy.bind("reserve_order"))
	elif page=="Запасы":
		for k in market.TYPES.size():
			button(body,"%s · %d · %s"%[market.TYPES[k],market.goods[k],["Продажа","Производство · запас 2","Заказ со склада"][c.policies.get(k,0)]],cycle_stock.bind(k))
		button(body,"Сводка дня",report)
		button(body,"Назад к управлению",show_page.bind("Управление"))
	elif page=="Сводка дня":
		var summary:=info("",27)
		task_readouts.append(func():summary.text="Сегодня\n"+c.day_report()+("\n\nВчера\n"+c.yesterday if not c.yesterday.is_empty() else ""))
		button(body,"Назад к управлению",show_page.bind("Управление"))
	elif page=="Управление":
		operations()
	elif page=="Экспедиции":
		for i in 3:
			var slot:Dictionary=c.slots.get(i,{})
			var saved:Dictionary=slot.get("campaign",{})
			var level:int=c.level+1 if i==c.region else int(saved.get("level",0))+1
			var coins:int=market.money if i==c.region else int(slot.get("money",30))
			var allowed:bool=c.profile.mastered.has(true) or c.prestige>0
			var price:int=0 if c.profile.unlocked[i] or (i>0 and c.profile.mastered[i-1]) else [0,15,30][i]
			var caption:=["🌸  Цветочный дворик","🌴  Тропический остров","❄  Зимняя оранжерея"][i] as String
			var climate:=["Пионы · Умеренный климат","Манго · Прилив и торговый катер","Остролист · Мороз и обогрев"][i] as String
			var state:="Вы здесь" if i==c.region else ("После финала или престижа" if not allowed else ("Открыть · %d 💎"%price if price>0 else ("Вернуться" if not slot.is_empty() else "Отправиться")))
			var card:=button(body,"%s\n%s\nУр. %d  ·  %d ●  ·  %s"%[caption,climate,level,coins,state],market.travel.bind(i))
			card.icon=load("res://art/region%d.svg"%i)
			card.add_theme_constant_override("icon_max_width",112)
			card.disabled=i==c.region or not allowed or price>c.profile.gems

	else:
		var summary:=Label.new()
		summary.add_theme_font_size_override("font_size",27)
		task_readouts.append(func():
			var current:Array=c.requirements()
			summary.text="Уровень %d · %s\nВыручка %d / %d · Цели %d / %d"%[c.level+1,c.NAMES[c.level],market.earned,c.challenge(c.GOALS[c.level]),current.count(true),current.size()])
		body.add_child(summary)
		if c.level in [4,6]:
			info("Королевская площадь" if c.level==6 else "Заказ парфюмера",32)
			if c.level==6:
				info("Фонтан   %d / 3"%c.fountain)
				if not c.free:button(body,"Королевский заказ · %d букетов, %d мёда, %d духов\nСдать со склада"%c.royal,submit_royal)
			else:
				info("Букет + цветочный мёд → духи   ·   Продано %d / 5"%mini(5,c.sold[7]))
		if c.level==0 and c.sold[0]==0:
			info("Срежьте два пиона, отнесите их на первый прилавок и заберите выручку у амбара.")
		var trackers:Array=[]
		for i in c.goals().size():
			var tracker:=button(body,"",func():mark(trackers[i].get_meta("at")))
			trackers.append(tracker)
		var expand:=button(body,"Все задачи",toggle_goals)
		task_readouts.append(func():
			var goals:Array=c.goals()
			goals.sort_custom(func(a,b):
				if a.ok!=b.ok:return not a.ok
				return market.game.player.position.distance_squared_to(a.at)<market.game.player.position.distance_squared_to(b.at))
			if c.level==6:goals=goals.filter(func(row):return not str(row.label).begins_with("Доставить королевский") and not str(row.label).begins_with("Построить фонтан"))
			for tracker in trackers:tracker.hide()
			var pending:int=goals.filter(func(r):return not r.ok).size()
			for i in mini(trackers.size(),goals.size()):
				var t:Button=trackers[i]
				t.text=goals[i].label+("  ✓" if goals[i].ok else "  ↗")
				t.disabled=goals[i].ok
				t.visible=all_goals or (c.level not in [4,6] and i<mini(3,pending))
				t.set_meta("at",goals[i].at)
			expand.visible=goals.size()>3
			expand.text="Свернуть задачи" if all_goals else "Все задачи · %d"%goals.size())
		if c.level==5 and not c.rush_won:
			var rush:=button(body,"Начать час пик · 90 с",start_rush)
			task_readouts.append(func():rush.disabled=c.rush_left>0;rush.text=rush_text() if c.rush_left>0 else "Начать час пик · 90 с")

		if c.free:
			button(body,"Остаться на ферме",close)
			button(body,"Начать новый сезон · Престиж",show_page.bind("Новый сезон"))
	for callback in task_readouts:callback.call()

func info(value:String,points:=26)->Label:
	var label:=Label.new()
	label.text=value
	label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size",points)
	body.add_child(label)
	return label

func confirm_season()->void:
	if page=="Новый сезон" and c.free:market.start_new_season(legacy_picker.selected)

func toggle_goals()->void:
	all_goals=not all_goals
	rebuild()

func mark(at:Vector3)->void:
	c.focus=at
	close()

func toggle_policy(key:String)->void:
	c.set(key,not bool(c.get(key)))
	market.save_game()
	rebuild()

func rush_text()->String:return "Час пик · %d с · гости %d/12 · лавки %d/3"%[ceili(c.rush_left),c.rush_sales,c.rush_shops.size()]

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

func operations()->void:
	info("Хозяйство",30)
	button(body,"Склад · сводка дня",report)
	if c.level>=3:
		for id in ["poppies","ramp"]:
			if not c.lots.has(id):
				var cost:int=c.challenge(350)
				button(body,("Маковая поляна" if id=="poppies" else "Проход к пристани")+" · %d ●"%cost,buy_lot.bind(id)).disabled=market.money<cost
		if market.workers.any(func(w):return w.role=="porter" and not w.cart):
			var cost:int=c.challenge(400)
			button(body,"Тележка грузчика · 16 мест · %d ●"%cost,buy_cart).disabled=market.money<cost
	var run_cost:int=market.run_upgrade_cost()
	button(body,"Бег +25%% · Ур. %d/5 · %s"%[c.speed_tier,str(run_cost)+" монет" if run_cost>=0 else "Лимит"],buy_run).disabled=run_cost<0 or market.money<run_cost
	button(body,"Назначение товаров на складе",show_page.bind("Запасы"))
	button(body,"Настройки",show_page.bind("Настройки"))
	info("Производство и поставки",30)
	if market.florist:
		button(body,"Оставлять для духов 2 букета и 2 мёда · "+("вкл" if c.reserve else "выкл"),toggle_policy.bind("reserve"))
	if c.structures.has("hive"):
		button(body,"Медоносная полоса · "+("сохранить цветы ✓" if c.meadow else "отдать пчёлам 6 кустов"),toggle_policy.bind("meadow"))
	if c.structures.has("kettle"):
		var label:String="Чередовать" if c.alternate else market.TYPES[5+c.recipe]
		button(body,"Рецепт · "+label,recipe).disabled=c.level<4
	if market.freight_open():
		var locked:bool=c.shipments==0 or market.loaded.any(func(n):return n>0)
		var manifest_label:=Label.new()
		body.add_child(manifest_label)
		task_readouts.append(func():manifest_label.text=market.manifest())
		for premium in [false,true]:
			button(body,"Смешанная поставка · букеты и варенье" if premium else "Быстрая поставка · цветы",freight.bind(premium)).disabled=locked or (premium and not market.jam)
	if c.region==2:
		button(body,"Теплица · %d с"%ceili(c.heat) if c.heat>0 else "Обогреть теплицу · 2 цветка · 120 с",warm).disabled=c.heat>0
	for k in market.shops.size():
		if market.shops[k].open and not c.shelves.has(k):
			var cost:int=c.challenge(95)
			button(body,"%s · витрина 10 → 15 · %d ●"%[market.TYPES[k],cost],shelf.bind(k)).disabled=market.money<cost
	if c.free:
		var fair:=Label.new()
		body.add_child(fair)
		task_readouts.append(func():fair.text=c.change_fair_score())

func benchmark()->void:
	market.save_game()
	if market.dirty:return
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
	if not modal.visible or c.free or c.percent()<100:return
	c.advance()
	close()
	if c.free:
		c.celebration=7.
		market.festival_crowd()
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
	c.transact(i)
	rebuild()
func refresh()->void:
	if modal.visible:
		for callback in task_readouts:callback.call()
	progress.value=c.percent()
	if page=="Кампания" and modal.visible and next_level_button.visible!=(progress.value==100 and not c.free):rebuild()
	if progress.value==100 and not c.free and not c.victory_dismissed and not market.hud.modal_open():
		show_page("Кампания")
	heading.text="%s · %s · %s"%["Свободная игра" if c.free else ("Уровень пройден!" if c.percent()==100 else "Ур. %d · %d%%"%[c.level+1,c.percent()]),"Час пик +25%" if c.evening() else "День",c.weather]
	rush_hud.visible=c.rush_left>0
	if c.rush_left>0:
		heading.text=rush_text()
		rush_bars[0].value=c.rush_sales
		rush_bars[1].value=c.rush_shops.size()
	elif c.fair_left>0:heading.text=c.change_fair_score()
	if page.begins_with("Заказы") and c.active>=0:status.text="Заказы · осталось %d с"%ceili(c.remaining)
func _process(dt:float)->void:
	if not c:return
	refresh_timer-=dt
	if refresh_timer<=0:
		refresh_timer=.25
		refresh()
	if c.weather=="Дождь" or c.region==2 or get_meta("precip",false):
		set_meta("precip",c.weather=="Дождь" or c.region==2)
		queue_redraw()
func _draw()->void:
	if not c or (c.weather!="Дождь" and c.region!=2):return
	var t:=Time.get_ticks_msec()*.001
	for i in 48:
		var p:=Vector2(fmod(i*173+t*85,size.x+12),fmod(i*253+t*(330 if c.weather=="Дождь" else 60),size.y+20))
		if c.weather=="Дождь":draw_line(p,p+Vector2(4,17),Color("#b7dcf28c"),2)
		else:draw_circle(p,3.,Color("#f4fcffbd"))
