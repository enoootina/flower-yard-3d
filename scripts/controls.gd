extends Control
const Paper17=preload("res://scripts/paper17.gd")
## Canvas-space pointer capture keeps the stick proportional at any Android density.
var pad_title:=""
var depot_near:=false
var balance:=30
var sleep_point=null
var market
var modal_layer:=CanvasLayer.new()
var shield:=ColorRect.new()
func modal_open()->bool:
	return shield.visible and shield.is_inside_tree()

func sync_modal()->void:
	var menu=market.region_menu
	shield.visible=panel.visible or (menu!=null and menu.modal.visible)
	set_process_input(not shield.visible)
	if shield.visible:
		release()
		market.game.book.cancel_pointers()

var zoom_button:=Button.new()
var audio_button:=Button.new()
var toggle:=Button.new()
var panel:=PanelContainer.new()
var gather:=Button.new()
var porter:=Button.new()
var planting:=Button.new()
var stride_button:=Button.new()
var pet_button:=Button.new()
var priority:=HBoxContainer.new()
var notice:=Label.new()
var finger := -1
var origin := Vector2.ZERO
var offset := Vector2.ZERO
var carried := 0
var end_inset:=Vector2.ZERO
var wake_button:=Button.new()
var inset := Vector2.ZERO
var RADIUS:=108.0

func _ready() -> void:
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	get_viewport().size_changed.connect(update_insets)
	update_insets()

func update_insets() -> void:
	release()
	inset=Vector2.ZERO
	end_inset=Vector2.ZERO
	var pixels := DisplayServer.window_get_size()
	if pixels.x>0 and pixels.y>0 and OS.get_name()=="Android":
		var safe := DisplayServer.get_display_safe_area()
		var ratio:=get_viewport_rect().size/Vector2(pixels)
		if safe.has_area():
			# Some Android letterboxed windows report the cutout in physical display coordinates.
			var clip:=safe.intersection(Rect2i(DisplayServer.window_get_position(),pixels))
			if clip.has_area():
				inset=Vector2(clip.position-DisplayServer.window_get_position())*ratio
				end_inset=Vector2(pixels+DisplayServer.window_get_position()-clip.end)*ratio
				if inset.y>get_viewport_rect().size.y*.12:inset.y=52.
				if end_inset.y>get_viewport_rect().size.y*.15:end_inset.y=52.
	if toggle.is_inside_tree():
		toggle.offset_top=-124-end_inset.y
		toggle.offset_bottom=-40-end_inset.y
		toggle.offset_left=28+inset.x
		toggle.offset_right=250+inset.x
		for b in [audio_button,zoom_button]:
			b.offset_top=38+inset.y
			b.offset_bottom=118+inset.y
		var wide:=get_viewport_rect().size.x/get_viewport_rect().size.y>.76
		panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT if wide else Control.PRESET_CENTER)
		panel.offset_left=-824-end_inset.x if wide else -400
		panel.offset_right=-24-end_inset.x if wide else 400
		panel.offset_top=-510
		panel.offset_bottom=510
		if market and market.region_menu:
			var menu=market.region_menu
			menu.nav.offset_top=-126-end_inset.y
			menu.nav.offset_bottom=-40-end_inset.y
			menu.nav.offset_right=-24-end_inset.x
			menu.heading.offset_top=135+inset.y
			menu.heading.offset_bottom=195+inset.y
			menu.progress.offset_top=196+inset.y
			menu.progress.offset_bottom=206+inset.y
			menu.rush_hud.offset_top=211+inset.y
			if menu.modal.visible:menu.arrange_modal()
	queue_redraw()

func stick_value() -> Vector2:
	if modal_open() or (market and market.game.estate.chosen>=0):return Vector2.ZERO
	if finger!=-1:
		return offset/RADIUS
	return Input.get_vector("ui_left","ui_right","ui_up","ui_down")

func _input(e: InputEvent) -> void:
	if market!=null:
		if modal_open():return
		if market.game.first17.blocked(e):return
		if market.game.expansion.ready and market.game.expansion.nav.handle(e):return
		if (e is InputEventScreenTouch or e is InputEventMouseButton) and e.pressed and market.game.pause_menu.pause_key.is_visible_in_tree() and market.game.pause_menu.pause_key.get_global_rect().has_point(e.position):return
		if market.game.valley.kit.photo or market.game.valley.editor.pointer(e):return
		if market.game.book.gesture_input(e):return
		if market.game.estate.g and (e is InputEventScreenTouch or e is InputEventMouseButton) and e.pressed and market.game.estate.blocked(e.position):return
		if (e is InputEventScreenTouch or e is InputEventMouseButton) and e.pressed and market.daylife.context.visible and market.daylife.context.get_global_rect().has_point(e.position):return
		if (e is InputEventScreenTouch or e is InputEventMouseButton) and e.pressed and ((market.life.help_button.visible and market.life.help_button.get_global_rect().has_point(e.position)) or (market.life.day_button.visible and market.life.day_button.get_global_rect().has_point(e.position))):return
		if (e is InputEventScreenTouch or e is InputEventMouseButton) and e.pressed and ((zoom_button.is_visible_in_tree() and zoom_button.get_global_rect().has_point(e.position)) or (audio_button.is_visible_in_tree() and audio_button.get_global_rect().has_point(e.position))):return
		if market.region_menu and (e is InputEventScreenTouch or e is InputEventMouseButton) and e.pressed and ((market.region_menu.heading.is_visible_in_tree() and market.region_menu.heading.get_global_rect().has_point(e.position)) or (market.region_menu.nav.is_visible_in_tree() and market.region_menu.nav.get_global_rect().has_point(e.position))):return
		if (e is InputEventScreenTouch or e is InputEventMouseButton) and e.pressed and (toggle.is_visible_in_tree() and toggle.get_global_rect().has_point(e.position)):return
	if e is InputEventScreenTouch:
		if e.pressed and finger==-1:
			finger=e.index
			origin=e.position
			offset=Vector2.ZERO
		elif not e.pressed and finger==e.index:
			release()
	elif e is InputEventScreenDrag and e.index==finger:
		offset=(e.position-origin).limit_length(RADIUS)
	elif e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT:
		if e.pressed and finger==-1:
			finger=-2
			origin=e.position
			offset=Vector2.ZERO
		elif not e.pressed and finger==-2:
			release()
	elif e is InputEventMouseMotion and finger==-2:
		offset=(e.position-origin).limit_length(RADIUS)
	else:
		return
	queue_redraw()

func release() -> void:
	finger=-1
	offset=Vector2.ZERO
	queue_redraw()

func _notification(what: int) -> void:
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT:
		if market and market.game.expansion.ready:market.game.expansion.nav.stop()
		release()
		if market and market.game:market.game.book.cancel_pointers()

func set_count(n: int) -> void:
	carried=n
	queue_redraw()

func short_number(value:int)->String:
	if value>=1000000:return "%.1fМ"%(value/1000000.)
	if value>=10000:return "%.1fк"%(value/1000.)
	return str(value)

func label_at(pos: Vector2, value: String, height: int, color: Color) -> void:
	draw_string(ThemeDB.fallback_font,pos,value,HORIZONTAL_ALIGNMENT_LEFT,-1,height,color)

func boost_in_heading()->bool:
	return market and market.campaign.boost>0. and (depot_near or pad_title!="") and is_instance_valid(market.game.first17.banner) and market.game.first17.banner.visible

func _draw() -> void:
	var w := get_viewport_rect().size.x
	var panel := Rect2(Vector2(w*.5-330,28+inset.y),Vector2(660,102))
	var style := StyleBoxFlat.new()
	style.bg_color=Color("#194e45fa")
	style.border_color=Color("#ffe6a5")
	style.set_border_width_all(3)
	style.set_corner_radius_all(40)
	style.shadow_color=Color("#374e3f40")
	style.shadow_size=6
	style.shadow_offset=Vector2(0,5)
	draw_style_box(style,panel)
	var center := panel.position+Vector2(70,50)
	draw_circle(center,23,Color("#d49840"))
	draw_circle(center-Vector2(2,3),18,Color("#ffcf66"))
	draw_circle(center-Vector2(6,9),5,Color("#fff5c3"))
	label_at(center+Vector2(34,14),short_number(balance),36,Color("#fff1cc"))
	center.x+=192
	draw_colored_polygon(PackedVector2Array([center+Vector2(-24,-6),center+Vector2(-12,-19),center+Vector2(13,-19),center+Vector2(24,-6),center+Vector2(0,24)]),Color("#62b8c2"))
	label_at(center+Vector2(36,15),short_number(market.campaign.profile.gems if market else 0),36,Color("#fff1cc"))
	center.x+=167
	draw_arc(center-Vector2(0,10),11,PI,TAU,12,Color("#8b6949"),5)
	draw_rect(Rect2(center-Vector2(21,8),Vector2(42,31)),Color("#c79b61"))
	label_at(center+Vector2(33,15),"%d / 15"%carried,43,Color("#fff1cc"))
	var boost_height:=0.
	if market and not market.game.estate.inside and market.campaign.boost>0 and not boost_in_heading():
		boost_height=60.
		var pill:=Rect2(Vector2(w*.5-218,panel.end.y+87),Vector2(436,52))
		style.bg_color=Color("#885827")
		draw_style_box(style,pill)
		var boost_text:String=market.campaign.BOOST_NAMES[market.campaign.boost_kind]+" · %d с"%ceili(market.campaign.boost)
		draw_string(ThemeDB.fallback_font,pill.position+Vector2(0,37),boost_text,HORIZONTAL_ALIGNMENT_CENTER,pill.size.x,30,Color("#fff5c3"))
	if market and not market.game.estate.inside and market.campaign.rare_hold>0. and not modal_open():
		var meter:=Rect2(Vector2(w*.5-260,panel.end.y+92+boost_height),Vector2(520,64))
		style.bg_color=Color("#193e36f2")
		style.set_corner_radius_all(18)
		draw_style_box(style,meter)
		draw_string(ThemeDB.fallback_font,meter.position+Vector2(0,37),"Кристальный цветок · стойте рядом",HORIZONTAL_ALIGNMENT_CENTER,meter.size.x,26,Color("#e4fffc"))
		draw_rect(Rect2(meter.position+Vector2(17,48),Vector2(486*clampf(market.campaign.rare_hold/1.5,0.,1.),7)),Color("#68e2db"))
	elif depot_near and market and not self.panel.visible:
		var strip:=Rect2(Vector2(w*.5-303,panel.end.y+92+boost_height),Vector2(606,60))
		style.bg_color=Color("#193e36f2")
		draw_style_box(style,strip)
		var kinds:=range(market.goods.size())
		kinds.sort_custom(func(a,b):return market.goods[a]>market.goods[b] if market.goods[a]!=market.goods[b] else a<b)
		for i in 3:
			var k:int=kinds[i]
			label_at(strip.position+Vector2(16+i*194,41),"%s %d/%d"%[market.order_icon(k),market.goods[k],market.LIMIT[market.storage_tier]],31,Color.WHITE)
	elif not pad_title.is_empty() and not self.panel.visible:
		var chip:=Rect2(Vector2(w*.5-340,panel.end.y+92+boost_height),Vector2(680,56))
		style.bg_color=Color("#193e36f2")
		style.set_corner_radius_all(20)
		draw_style_box(style,chip)
		draw_string(ThemeDB.fallback_font,chip.position+Vector2(0,39),pad_title,HORIZONTAL_ALIGNMENT_CENTER,chip.size.x,30,Color("#fff5db"))
	if market and market.game.machines.active!="" and not modal_open():
		var machine:Rect2=Rect2(Vector2(w*.5-231,359+inset.y),Vector2(462,48))
		style.bg_color=Color("#1a4f49f2")
		style.set_corner_radius_all(18)
		draw_style_box(style,machine)
		draw_string(ThemeDB.fallback_font,machine.position+Vector2(0,33),market.game.machines.status(),HORIZONTAL_ALIGNMENT_CENTER,machine.size.x,24,Color("#fff6d8"))
	if sleep_point!=null:
		var bounds:=get_viewport_rect().size
		var direction:Vector2=(sleep_point-bounds*.5).normalized()
		var t:=minf((bounds.x*.5-54)/maxf(.001,absf(direction.x)),(bounds.y*.5-175)/maxf(.001,absf(direction.y)))
		var edge:=bounds*.5+direction*t
		draw_circle(edge,36+3*sin(Time.get_ticks_msec()*.003),Color("#7462becf"))
		label_at(edge+Vector2(-24,10),"Zzz",25,Color.WHITE)
	if finger!=-1:
		draw_circle(origin,RADIUS,Color("#3c695d48"))
		draw_arc(origin,RADIUS,0,TAU,60,Color("#fff5da99"),4,true)
		draw_circle(origin+offset,RADIUS*.405,Color("#fff1d6bd"))

func bind_market(value)->void:
	market=value
	add_child(toggle)
	toggle.text="Бригада"
	var chip:=StyleBoxFlat.new()
	chip.bg_color=Color("#fff5db")
	chip.set_corner_radius_all(27)
	chip.shadow_color=Color("#364e4540")
	chip.shadow_size=4
	for state in ["normal","hover","pressed"]:toggle.add_theme_stylebox_override(state,chip)
	for state in ["font_color","font_hover_color","font_pressed_color"]:toggle.add_theme_color_override(state,Color("#395e51"))
	toggle.add_theme_font_size_override("font_size",32)
	for btn in [zoom_button,audio_button]:
		add_child(btn)
		btn.focus_mode=Control.FOCUS_NONE
		btn.offset_top=38+inset.y
		btn.offset_bottom=118+inset.y
		btn.add_theme_font_size_override("font_size",29)
		for state in ["normal","hover","pressed"]:btn.add_theme_stylebox_override(state,chip)
		for color in ["font_color","font_hover_color","font_pressed_color"]:btn.add_theme_color_override(color,Color("#395e51"))
	zoom_button.anchor_left=.5
	zoom_button.anchor_right=.5
	zoom_button.offset_left=342
	zoom_button.offset_right=500
	zoom_button.icon=preload("res://art/zoom.svg")
	zoom_button.tooltip_text="Масштаб камеры"
	audio_button.anchor_left=.5
	audio_button.anchor_right=.5
	audio_button.offset_left=-446
	audio_button.offset_right=-342
	audio_button.icon_alignment=HORIZONTAL_ALIGNMENT_CENTER
	audio_button.tooltip_text="Игровой звук"
	zoom_button.pressed.connect(toggle_zoom)
	audio_button.pressed.connect(toggle_sound)
	update_switches()
	toggle.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	toggle.offset_left=28+inset.x
	toggle.offset_right=250+inset.x
	toggle.offset_top=-124-end_inset.y
	toggle.offset_bottom=-40-end_inset.y
	modal_layer.layer=25
	add_child(modal_layer)
	modal_layer.add_child(shield)
	shield.color=Color("#142d304c")
	shield.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shield.mouse_filter=Control.MOUSE_FILTER_STOP
	shield.hide()
	shield.add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	panel.offset_left=-400
	panel.offset_right=400
	panel.offset_top=-510
	panel.offset_bottom=510
	var bg:=Paper17.box(Paper17.PAPER,Color("#ebc78a"),34,7,24)
	bg.shadow_color=Color("#12342965")
	bg.shadow_size=15
	panel.add_theme_stylebox_override("panel",bg)
	var rows:=VBoxContainer.new()
	rows.add_theme_constant_override("separation",16)
	panel.add_child(rows)
	rows.add_child(notice)
	Paper17.weight(notice,34,true)
	notice.add_theme_color_override("font_color",Paper17.INK)
	notice.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	var scroll:=preload("res://scripts/touch_list.gd").new()
	rows.add_child(scroll)
	scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL
	var choices:=VBoxContainer.new()
	scroll.add_child(choices)
	choices.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	choices.add_theme_constant_override("separation",16)
	for btn in [gather,porter,stride_button,planting]:
		if btn in [gather,stride_button]:
			var section:=Label.new()
			section.text="Найм работников" if btn==gather else "Развитие хозяйства"
			Paper17.weight(section,27,true)
			section.add_theme_color_override("font_color",Paper17.LEAF)
			choices.add_child(section)
		choices.add_child(btn)
		btn.custom_minimum_size=Vector2(490,76)
		btn.add_theme_font_size_override("font_size",29)
	gather.icon=preload("res://art/gatherer.svg")
	porter.icon=preload("res://art/porter.svg")
	for btn in [gather,porter]:
		btn.add_theme_constant_override("icon_max_width",64)
		btn.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		btn.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	notice.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	# Keep the crew shortcuts beside hiring, even on a short, wide screen.
	var actions:=HBoxContainer.new()
	actions.add_theme_constant_override("separation",10)
	choices.add_child(actions)
	choices.move_child(actions,3)
	var pages:={"Команда":"Навыки","Бригады":"Участки","Люди и доставка":"Доставка","Смена на ферме":"В отъезде"}
	for page in pages:
		var b:=Button.new()
		b.text=pages[page]
		b.set_meta("team_page",page)
		b.custom_minimum_size.y=88
		b.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		Paper17.skin(b,Paper17.LEAF,Paper17.PINE,Paper17.PALE,18,4,5)
		Paper17.weight(b,26,true)
		b.pressed.connect(func():market.region_menu.show_page(page))
		actions.add_child(b)
	choices.add_child(wake_button)
	wake_button.text="Разбудить спящего работника"
	wake_button.custom_minimum_size.y=84
	wake_button.pressed.connect(func():
		for w in market.workers:
			if w.rest=="sleep":
				market.crew.wake(w)
				market.save_game()
				update_menu()
				break)
	choices.add_child(priority)
	priority.add_theme_constant_override("separation",10)
	for title in ["По очереди","Сначала рейсы","Сначала цеха"]:
		var b:=Button.new()
		b.text=title
		b.custom_minimum_size.y=86
		b.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		Paper17.weight(b,25,true)
		b.pressed.connect(set_priority.bind(priority.get_child_count()))
		priority.add_child(b)
	choices.add_child(pet_button)
	pet_button.custom_minimum_size.y=74
	pet_button.add_theme_font_size_override("font_size",29)
	pet_button.pressed.connect(func():market.buy_dog();update_menu())
	var close:=Button.new()
	rows.add_child(close)
	close.text="Вернуться на ферму"
	close.custom_minimum_size.y=74
	close.add_theme_font_size_override("font_size",29)
	toggle.pressed.connect(func():release();panel.show();sync_modal();update_menu())
	close.pressed.connect(func():panel.hide();sync_modal();release())
	gather.pressed.connect(func():market.buy_staff(0);update_menu())
	porter.pressed.connect(func():market.buy_staff(1);update_menu())
	planting.pressed.connect(func():market.buy_planting();update_menu())
	stride_button.pressed.connect(func():market.buy_stride();update_menu())
	for button in [gather,porter,planting,stride_button,wake_button,pet_button,close]:
		Paper17.skin(button,Paper17.PALE,Paper17.LINE,Paper17.INK)
		button.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		Paper17.weight(button,27)
	Paper17.skin(close,Paper17.LEAF,Paper17.INK,Paper17.PALE)
	Paper17.weight(close,29,true)
	for button in [gather,porter]:
		Paper17.skin(button,Paper17.HONEY,Color("#d59136"),Paper17.BROWN)
		Paper17.weight(button,28,true)
	for btn in [toggle,audio_button,zoom_button]:
		polish_button(btn,true)
	panel.hide()

func polish_button(btn:Button,bright:bool=false)->void:
	var base:=StyleBoxFlat.new()
	base.set_corner_radius_all(23)
	base.set_border_width_all(2)
	base.border_width_bottom=6
	for side in [SIDE_TOP,SIDE_BOTTOM]:base.set_content_margin(side,10)
	for side in [SIDE_LEFT,SIDE_RIGHT]:base.set_content_margin(side,10)
	for state in ["normal","hover","pressed","disabled"]:
		var look:=base.duplicate() as StyleBoxFlat
		var letters:=Color("#fff6e2")
		look.bg_color=Color("#286459")
		look.border_color=Color("#16483e")
		if bright:
			look.bg_color=Color("#fff1cc")
			look.border_color=Color("#cd9152")
			letters=Color("#254f47")
		if state=="pressed":look.bg_color=look.bg_color.darkened(.13)
		elif state=="disabled":
			look.bg_color=Color("#2b4842")
			look.border_color=Color("#34564f")
			letters=Color("#c1d5cd")
		btn.add_theme_stylebox_override(state,look)
		btn.add_theme_color_override("font_color" if state=="normal" else "font_"+state+"_color",letters)

func set_priority(index:int)->void:
	if index!=market.mode:
		market.set_mode(index)
		update_menu()

func update_menu()->void:
	if market==null or not panel.visible:return
	notice.text="Бригада   •   %d монет"%market.money
	for k in 2:
		var btn:Button=[gather,porter][k]
		var cost:int=market.hire_cost(k)
		var role:String=["gatherer","porter"][k]
		var staff:Array=market.workers.filter(func(w):return w.role==role)
		var count:=staff.size()
		var cap:int=market.hire_cap(k)
		var offer:="Нанять ещё за %d монет"%cost if count>0 else "Нанять за %d монет"%cost
		if cost<0:offer="С уровня 2" if cap==0 else ("Нужен восточный сектор" if market.campaign.sector==0 and count<cap else "Все наняты")
		var role_name:String=["Сборщики","Грузчики"][k]
		if cap>0:role_name+=" %d/%d"%[count,cap]
		var purpose:String=["Несут цветы на склад","Развозят товары со склада"][k]
		btn.text=role_name+"   ·   "+offer+"\n"+purpose
		btn.disabled=cost<0 or cost>market.money
	priority.visible=market.workers.any(func(w):return w.role=="porter")
	if priority.visible:
		for b in priority.get_children():
			var selected:bool=b.get_index()==market.mode
			if b.has_meta("selected") and b.get_meta("selected")==selected:continue
			b.set_meta("selected",selected)
			Paper17.skin(b,Paper17.LEAF if selected else Paper17.PALE,Paper17.PINE if selected else Paper17.LINE,Paper17.PALE if selected else Paper17.INK,18,4,5)
	wake_button.visible=market.workers.any(func(w):return w.rest=="sleep")
	pet_button.visible=market.estate_available()
	pet_button.text="Верный пёс дома" if market.dog_owned else "Верный пёс · 5000 монет"
	pet_button.disabled=market.dog_owned or market.money<market.DOG_PRICE
	var row:int=market.game.planted_rows
	var cost:int=market.planting_cost()
	var hint:String="Максимум" if row==5 else ("Сектор %d"%(market.game.ROW_SECTORS[row]+1) if cost<0 else "%d монет"%cost)
	planting.text="Ряды цветов · %d/5 · %s"%[row,hint]+("\nПо кусту каждого сорта" if row<5 else "")
	planting.disabled=cost<0 or cost>market.money
	var level:int=market.stride
	stride_button.text="Обучить бригаду · %d/5"%level+(" · %d монет\n+15%% к скорости и ещё 15 дел"%market.STRIDE_COST[level] if level<5 else " · Максимум")
	stride_button.disabled=level>=5 or market.money<market.STRIDE_COST[level]

func toggle_zoom()->void:
	market.game.book.reset_view()
	var overview:bool=market.campaign.sector>=3 and market.campaign.profile.wide_view and not market.game.overview
	var wide:bool=overview or not market.campaign.profile.wide_view
	market.campaign.profile.overview=overview
	market.campaign.profile.wide_view=wide
	market.game.set_wide_view(wide)
	update_switches()
	market.save_game()

func toggle_sound()->void:
	var enabled:bool=not market.campaign.profile.sound_on
	market.campaign.profile.sound_on=enabled
	market.audio.set_enabled(enabled)
	if enabled:market.audio.cue("pick")
	update_switches()
	market.save_game()

func update_switches()->void:
	zoom_button.text="Вся ферма" if market.game.overview else ("Дальше" if market.campaign.profile.wide_view else "Близко")
	zoom_button.add_theme_font_size_override("font_size",22)
	audio_button.icon=preload("res://art/speaker.svg") if market.campaign.profile.sound_on else preload("res://art/muted.svg")
