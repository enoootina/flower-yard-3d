extends RefCounted
## Interactive recipes. No simulated inventory here: quantities are read from
## the same bins and unreserved stock that feed the farm's production loop.
const Paper=preload("res://scripts/paper17.gd")
const Layout=preload("res://scripts/lesson18.gd")
const PAGE:="Производство"
const STATIONS:=["mill","jam","hive","kettle","perfume"]
const SOURCES:={3:"mill",4:"jam",5:"kettle",6:"kettle",7:"perfume",8:"hive"}
const PICS:=["flower","purple","red","bouquet","jam","honey","royal","perfume","honey","flower"]
const FLOWERING:=9
const COMB:=8
enum Step { WAIT, READY, DELIVER, COLLECT, RECIPE, DOCK, HARVEST }
const ACTIONS:=["Подождите","Хватает","Отнести  ›","Забрать  ›","Рецепт  ›","К складу  ›","Собрать  ›"]

static func item(m,k:int)->String:
	if k==FLOWERING:return "Цветущие кусты"
	if k==COMB:return "Соты"
	return m.TYPES[k]

static func product(m,id:String)->int:
	match id:
		"mill":return 3
		"jam":return 4
		"hive":return COMB
		"kettle":return 5+m.campaign.recipe
	return 7

static func ingredient(m,id:String,index:int)->int:
	match id:
		"mill":return index
		"jam":return 2
		"hive":return FLOWERING
		"kettle":return COMB if index==0 else (0 if m.campaign.recipe==0 else 2)
	return 3 if index==0 else m.perfume_honey()

static func quantity(id:String)->int:
	match id:
		"mill":return 2
		"jam":return 3
		"hive":return 5
	return 1

static func ready(m,id:String,k:int)->int:
	if k==FLOWERING:return m.blooms_now
	if k==COMB:return m.campaign.comb
	if id=="mill":return int(m.inputs[k])+m.campaign.available(k,true)
	if id=="jam":return m.jam_input+m.campaign.available(k,true)
	return m.daylife.amount(k)

static func route(m,id:String,k:int)->int:
	var missing:=quantity(id)-ready(m,id,k)
	if missing<=0:return Step.READY
	if k==FLOWERING:return Step.WAIT
	if k<8 and m.game.player.count_kind(k)>=missing:
		if id in ["kettle","perfume"] and m.goods[k]>=m.LIMIT[m.storage_tier]:return Step.DOCK
		return Step.DELIVER
	if k==3 and m.output>0:return Step.COLLECT
	if k>=3:return Step.RECIPE
	return Step.DOCK if m.game.first17.plan.full() else Step.HARVEST

static func go_raw(m,k:int)->void:
	var plan=m.game.first17.plan
	var at:Vector3=m.DOCK if plan.full() else plan.nearest(k)
	if at.is_finite():m.game.expansion.nav.go(at)
	else:m.region_menu.show_page("Карта двора")

static func show_work(ui,id:String)->void:
	var m=ui.market
	if m.workshop_built(id):m.game.expansion.nav.go(m.workshop_location(id))
	elif m.pads.has(id):ui.mark(m.pads[id].position)
	else:ui.show_page("Кампания")

static func select(ui,b:Button,id:String,index:int)->void:
	if not ui.modal.visible or not b.is_visible_in_tree() or not ui.body.is_ancestor_of(b):return
	if ui.page not in [PAGE,"На ферме"] or not ui.body.has_node("Chain_"+id):return
	if index<0:show_work(ui,id);return
	var m=ui.market
	var k:=ingredient(m,id,index)
	var action:=route(m,id,k)
	if b.get_meta("down25",[k,action])!=[k,action]:return
	match action:
		Step.COLLECT:show_work(ui,"mill")
		Step.RECIPE:open_recipe(ui,SOURCES[k])
		Step.DOCK:m.game.expansion.nav.go(m.DOCK)
		Step.HARVEST:go_raw(m,k)
		_:show_work(ui,"hive" if k==COMB else id)

static func open_recipe(ui,id:String)->void:
	if id not in STATIONS:return
	if ui.page==PAGE and ui.modal.visible and ui.body.has_node("Chain_"+id):
		reveal(ui,id,ui.redraw_serial)
		return
	ui.set_meta("recipe_focus25",id)
	ui.show_page(PAGE)

static func reveal(ui,id:String,serial:int)->void:
	# Autowrapped names and the scrollbar settle on different layout passes.
	for tick in 3:
		if not is_instance_valid(ui) or not ui.is_inside_tree() or ui.redraw_serial!=serial or ui.page!=PAGE:return
		var panel:Control=ui.body.get_node_or_null("Chain_"+id)
		if panel and ui.scroll.finger<0:
			ui.scroll.scroll_vertical=maxi(0,roundi(panel.position.y)-2)
		if tick<2:await ui.get_tree().process_frame

static func result_link(m,id:String)->String:
	if not m.workshop_built(id):return "Место  ›" if m.pads.has(id) else "Цель  ›"
	match id:
		"mill":return "К столу  ›"
		"jam":return "К кухне  ›"
		"hive":return "К пасеке  ›"
		"kettle":return "К котлу  ›"
	return "К фабрике  ›"

static func tile(ui,line:HBoxContainer,id:String,index:int)->void:
	var out:=index<0
	var m=ui.market
	var b:=Button.new()
	b.name=("Recipe_"+id) if out else ("Source_"+id+"_"+str(index))
	b.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	b.custom_minimum_size.y=153
	b.focus_mode=Control.FOCUS_NONE
	line.add_child(b)
	var words:=Layout.stack(b,3)
	words.alignment=BoxContainer.ALIGNMENT_CENTER
	words.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT,Control.PRESET_MODE_MINSIZE,10)
	var head:=Layout.row(words,9)
	head.alignment=BoxContainer.ALIGNMENT_CENTER
	var art:=TextureRect.new()
	art.custom_minimum_size=Vector2(54,54)
	art.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	art.mouse_filter=Control.MOUSE_FILTER_IGNORE
	head.add_child(art)
	var count:=Paper.label(head,"",28,Paper.INK,true)
	count.autowrap_mode=TextServer.AUTOWRAP_OFF
	count.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	var name_label:=Paper.label(words,"",26,Paper.INK,true)
	name_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	var action:=Paper.label(words,"",24,Paper.LEAF,true)
	action.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	words.minimum_size_changed.connect(func():b.custom_minimum_size.y=maxf(153.,words.get_combined_minimum_size().y+22.))
	b.button_down.connect(func():b.set_meta("down25",b.get_meta("shown25",[])))
	b.pressed.connect(select.bind(ui,b,id,index))
	ui.task_readouts.append(func():
		var sku:=product(m,id) if out else ingredient(m,id,index)
		var total:=0 if out else ready(m,id,sku)
		var step:=Step.READY if out else route(m,id,sku)
		var line_text:String=result_link(m,id) if out else ACTIONS[step]
		var amount:=quantity(id)
		var state:=[sku,line_text,total]
		if b.get_meta("draw25",[])==state:return
		b.set_meta("draw25",state)
		b.set_meta("shown25",[sku,step])
		name_label.text=item(m,sku)
		art.texture=ui.Guide.pictogram(ui,PICS[sku])
		action.text=line_text
		if out:
			Paper.skin(b,Paper.LEAF,Paper.PINE,Paper.PALE,21,5,4)
			count.text="× 1"
			count.add_theme_color_override("font_color",Paper.HONEY)
			name_label.add_theme_color_override("font_color",Paper.PALE)
			action.add_theme_color_override("font_color",Paper.PALE)
		else:
			var enough:=total>=amount
			Paper.skin(b,Color("#dff0da") if enough else Color("#ffedc5"),Color("#acd2a7") if enough else Color("#e8bf77"),Paper.INK,21,5,4)
			count.text="%d / %d"%[mini(total,amount),amount]
			action.add_theme_color_override("font_color",Paper.LEAF if enough else Paper.BROWN)
			count.add_theme_color_override("font_color",Paper.LEAF if enough else Color("#974721")))

static func glyph(line:HBoxContainer,mark:String)->void:
	var t:=Paper.label(line,mark,32,Paper.LEAF,true)
	t.autowrap_mode=TextServer.AUTOWRAP_OFF
	t.vertical_alignment=VERTICAL_ALIGNMENT_CENTER

static func note(m,id:String)->String:
	if not m.workshop_built(id):
		if m.pads.has(id):return "Строительство   ·   %d монет"%m.pads[id].remaining
		match id:
			"mill":return "Доступно на втором участке"
			"jam":return "Нужны третий участок и третья лавка"
			"hive","kettle":return "Доступно на четвёртом участке"
		return "Доступно на пятом участке"
	if (id=="mill" and m.crafting>=0) or (id=="jam" and m.jam_time>=0) or (id=="perfume" and m.campaign.perfume_reserved):
		return "В работе   ·   Ниже следующая партия"
	if id=="hive":
		if m.campaign.comb>=12:return "Пасека заполнена"
		return "Кусты должны цвести" if m.blooms_now<5 else "Пчёлы собирают нектар"
	if id=="mill" and m.output>0:return "Заберите у стола   ·   %d"%m.output
	if id=="jam" and m.jam_output>0:return "Заберите на кухне   ·   %d"%m.jam_output
	if id in ["kettle","perfume"] and m.goods[product(m,id)]>=m.LIMIT[m.storage_tier]:return "Освободите место на складе"
	var need:=0
	var taking:=false
	for i in (1 if id=="jam" else 2):
		var k:=ingredient(m,id,i)
		var gap:int=maxi(0,quantity(id)-ready(m,id,k))
		need+=gap
		if gap>0 and k<8 and m.game.player.count_kind(k)>=gap:taking=true
	if taking:return "Принесите товар из корзины"
	if id=="perfume" and m.daylife.amount(m.perfume_honey())==0 and not m.campaign.alternate and m.perfume_honey()!=5+m.campaign.recipe:
		return "Смените рецепт в медоварне"
	if need>0:return "Не хватает %d шт."%need
	if id in ["mill","jam"] and not m.campaign.hired_artisans.has(id) and not m.game.machines.enabled(id):
		return "Подойдите для загрузки"
	return "Сырья хватает"

static func choose(ui,n:int)->void:
	var c=ui.c
	if ui.page not in [PAGE,"На ферме"] or not ui.modal.visible or not ui.body.has_node("Chain_kettle"):return
	if c.level<4 or not c.structures.has("kettle"):return
	c.alternate=n==2
	if n<2:c.recipe=n
	ui.market.save_game()
	ui.refresh()

static func modes(ui,card:VBoxContainer)->void:
	var m=ui.market
	if not m.workshop_built("kettle") or ui.c.level<4:return
	var line:=Layout.row(card,9)
	for i in 3:
		var b:Button=ui.button(line,m.TYPES[5+i] if i<2 else "Чередовать",choose.bind(ui,i))
		b.name="BrewMode"+str(i)
		b.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		b.custom_minimum_size.y=82
		b.focus_mode=Control.FOCUS_NONE
		ui.task_readouts.append(func():
			var selected:bool=(2 if ui.c.alternate else ui.c.recipe)==i
			if b.has_meta("brew") and b.get_meta("brew")==selected:return
			b.set_meta("brew",selected)
			Paper.skin(b,Paper.LEAF if selected else Paper.PAPER,Paper.PINE if selected else Paper.LINE,Paper.PALE if selected else Paper.INK,19,4,7)
			Paper.weight(b,26,true))

# Compare receipts before the common farm multiplier. Quotes deliberately
# exclude VIP customers, single-use gifts and other unrelated stock.
static func sales_tip(m,id:String)->String:
	var result:=product(m,id)
	if id=="hive" or not m.workshop_built(id) or not m.shops[result].open:return ""
	var festival:bool=id=="perfume" and m.campaign.exhibition(0)
	var prefix:String=("Медовый фестиваль   ·   "+m.TYPES[m.perfume_honey()]+" ×3. ") if festival else ""
	var raw:=0
	for index in (1 if id=="jam" else 2):
		var k:=ingredient(m,id,index)
		if k==COMB:continue
		if not m.shops[k].open:return prefix.strip_edges()
		raw+=m.checkout_price(k,quantity(id),1,0,true)
	var extra:int=m.daylife.SPICED_TIP if id=="perfume" and m.daylife.state.spicy else 0
	if raw>m.checkout_price(result,1,1,extra,true):
		return prefix+"Сейчас выгоднее продать сырьё в лавках."
	return prefix.strip_edges()

static func panel(ui,id:String)->void:
	var m=ui.market
	var card:=Layout.panel(ui.body,Paper.PALE,Paper.LINE)
	card.get_parent().name="Chain_"+id
	var top:=Layout.row(card,10)
	var title:=Layout.text(top,m.growth.title(id),30,Paper.INK,true)
	title.size_flags_stretch_ratio=.84
	var status:=Layout.text(top,"",24,Paper.BROWN,true)
	status.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	ui.task_readouts.append(func():status.text=note(m,id))
	var line:=Layout.row(card,8)
	tile(ui,line,id,0)
	if id not in ["jam","hive"]:
		glyph(line,"+")
		tile(ui,line,id,1)
	glyph(line,"→")
	tile(ui,line,id,-1)
	if id=="kettle":modes(ui,card)
	if id!="hive" and m.workshop_built(id):
		var hint:=Layout.text(card,"",25,Paper.BROWN,true)
		var next:=[0]
		ui.task_readouts.append(func():
			var now:=Time.get_ticks_msec()
			if now<next[0]:return
			next[0]=now+500
			hint.text=sales_tip(m,id)
			hint.visible=not hint.text.is_empty())

static func build(ui)->void:
	var m=ui.market
	var focused:String=ui.get_meta("recipe_focus25","")
	if ui.has_meta("recipe_focus25"):ui.remove_meta("recipe_focus25")
	if focused=="" and not ui.trail.is_empty() and ui.trail.back().name=="Все занятия":
		var q:String=ui.finder.query.text.to_lower().replace("ё","е")
		if "мед" in q:focused="kettle"
		elif "духи" in q:focused="perfume"
		elif "пчел" in q or "сот" in q or "пасек" in q:focused="hive"
		for k in range(3,8):
			if m.TYPES[k].to_lower().replace("ё","е") in q:focused=SOURCES[k]
	if not m.florist and focused=="":
		ui.tip17("Как сделать первый товар","Соберите сырьё и подойдите к столу. Готовый товар купят в четвёртой лавке.","bouquet")
	else:
		ui.info("Нажмите на сырьё, чтобы найти его. Зелёная кнопка справа ведёт к мастерской.",26)
	for id in STATIONS:
		if id=="mill" or id==focused or m.workshop_built(id) or m.pads.has(id):panel(ui,id)
	ui.button(ui.body,"Открыть склад   ›",ui.show_page.bind("Запасы"))
	if focused!="":reveal(ui,focused,ui.redraw_serial)
