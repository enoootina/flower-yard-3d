extends RefCounted
## Compact progress from the campaign's actual requirements. No new save keys.
const Paper=preload("res://scripts/paper17.gd")
const LIGHT:=Color("#fff7dd")
const MINT:=Color("#bde8cc")
const GOLD:=Color("#ffcf61")
const DEEP:=Color("#174d40")

static func stack(parent:Control,gap:=7)->VBoxContainer:
	var col:=VBoxContainer.new()
	col.add_theme_constant_override("separation",gap)
	col.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	col.mouse_filter=Control.MOUSE_FILTER_IGNORE
	parent.add_child(col)
	return col

static func row(parent:Control,gap:=16)->HBoxContainer:
	var line:=HBoxContainer.new()
	line.add_theme_constant_override("separation",gap)
	line.mouse_filter=Control.MOUSE_FILTER_IGNORE
	parent.add_child(line)
	return line

static func panel(parent:Control,fill:Color,edge:Color)->VBoxContainer:
	var card:=PanelContainer.new()
	card.mouse_filter=Control.MOUSE_FILTER_IGNORE
	card.add_theme_stylebox_override("panel",Paper.box(fill,edge,24,4,20))
	parent.add_child(card)
	return stack(card,12)

static func text(parent:Control,words:String,size:int,ink:Color,bold:=false)->Label:
	var t:=Paper.label(parent,words,size,ink,bold)
	t.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	t.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	return t

static func measure(parent:Control,name:String,colour:Color)->Callable:
	var col:=stack(parent,5)
	var line:=row(col,6)
	text(line,name,24,LIGHT)
	var value:=text(line,"",25,colour,true)
	value.size_flags_horizontal=Control.SIZE_SHRINK_END
	value.autowrap_mode=TextServer.AUTOWRAP_OFF
	var bar:=ProgressBar.new()
	bar.custom_minimum_size.y=15
	bar.show_percentage=false
	bar.mouse_filter=Control.MOUSE_FILTER_IGNORE
	bar.add_theme_stylebox_override("background",Paper.box(Color("#0c372d"),DEEP,8,0,0))
	bar.add_theme_stylebox_override("fill",Paper.box(colour,colour,8,0,0))
	col.add_child(bar)
	return func(done:int,goal:int):
		value.text="%d / %d"%[mini(done,goal),goal]
		bar.max_value=goal
		bar.value=mini(done,goal)

static func header(ui)->VBoxContainer:
	var c=ui.c
	var level:int=c.guild.number()
	var box:=panel(ui.body,DEEP,Color("#103c2d"))
	var line:=row(box)
	var title:=text(line,"",32,LIGHT,true)
	var percent:=text(line,"",33,GOLD,true)
	percent.size_flags_horizontal=Control.SIZE_SHRINK_END
	percent.autowrap_mode=TextServer.AUTOWRAP_OFF
	ui.task_readouts.append(func():
		title.text="Уровень %d   ·   "%level+("Готово!" if c.ready_to_advance() else c.guild.title() if c.free else c.district_name())
		percent.text=str(c.percent())+"%")
	return box

static func early(ui)->void:
	var m=ui.market
	var c=ui.c
	var guide=m.game.first17
	var card:=header(ui)
	var metrics:=row(card,30)
	var objectives:=measure(metrics,"Задачи",MINT)
	var cash:=measure(metrics,"Выручка",GOLD)
	var balance:=text(card,"",24,LIGHT)
	var limit:int=c.challenge(c.GOALS[c.level])
	ui.task_readouts.append(func():
		var req:Array=c.requirements()
		objectives.call(req.count(true),req.size())
		cash.call(m.earned,limit)
		if c.ready_to_advance():
			var after:String=c.district_name(c.level+1) if c.level<6 else m.game.expansion.title(8)
			balance.text="Дальше   ·   "+after+"     +5 кристаллов"
		elif m.treasury.amount>0:
			balance.text="В казне %d монет. Заберите их, чтобы оплатить покупки."%m.treasury.amount
		elif m.earned>=limit:balance.text="План продаж выполнен. Осталось закрыть задачи."
		else:balance.text="Осталось заработать %d монет. Покупки не уменьшают выручку."%(limit-m.earned))
	var lead:Button=ui.primary17("",func():
		if guide.plan.kind=="rush":
			var rules:Control=ui.body.get_node_or_null("RaceRules")
			if rules:ui.scroll.ensure_control_visible(rules)
		else:guide.confirm(card))
	guide.guard_press(lead,card)
	lead.name="NextAction"
	ui.task_readouts.append(func():
		lead.visible=not c.ready_to_advance()
		if not lead.visible:return
		var headline:String=guide.heading()
		card.set_meta("intent",guide.intent())
		var verb:String="Открыть"
		if guide.plan.here.is_finite():verb="Идти" if c.profile.get("auto15",true) and m.game.machines.active=="" and not m.daylife.towing else "Метка"
		if guide.short_label()=="Купить":verb="Купить"
		lead.text=headline+"   ·   "+verb+" ›"
		# A marathon starts only after the player has seen the rules.
		if guide.plan.kind=="rush":
			lead.text="К условиям марафона   ›"
			if c.rush_left>0:lead.text=ui.rush_text())

static func district_intent(ui)->Array:
	var guild=ui.c.guild
	var n:int=guild.number()
	var story=ui.market.game.edition.story
	if ui.c.ready_to_advance():return []
	if story.needs_run(n):return ["site",n]
	if n%5==0 and not story.complete(story.chapter()):return ["order",story.chapter()]
	var idx:=preferred(guild)
	if idx>=0:return ["goal",guild.entry(idx)]
	return ["market",n]

static func district(ui)->void:
	var m=ui.market
	var c=ui.c
	var guild=c.guild
	var n:int=guild.number()
	var story=m.game.edition.story
	var card:=header(ui)
	var labels:=row(card,24)
	var pairs:=measure(labels,"Задания",MINT)
	var market:=measure(labels,"Рынок, %",GOLD)
	var instruction:=text(card,"",25,LIGHT)
	var action:Button=ui.primary17("",func():
		if ui.page!="Кампания" or not ui.modal.visible:return
		var intent:Array=card.get_meta("pressed_intent",card.get_meta("intent",[]))
		if card.has_meta("pressed_intent"):card.remove_meta("pressed_intent")
		if intent.is_empty() or intent!=district_intent(ui):
			ui.refresh()
			return
		if intent[0]=="site":m.game.expansion.open_site(intent[1])
		elif intent[0]=="order":story.open(intent[1])
		elif intent[0]=="goal":guild.go(intent[1])
		elif m.game.valley.zone>=0:m.game.valley.leave()
		else:
			if m.game.expansion.world.active:m.game.expansion.exit_world()
			ui.close())
	action.name="DistrictAction"
	m.game.first17.guard_press(action,card)
	ui.task_readouts.append(func():
		card.set_meta("intent",district_intent(ui))
		pairs.call(int(guild.seal(0)>=1.)+int(guild.seal(1)>=1.),2)
		market.call(floori(100.*guild.seal(2)),100)
		action.visible=not c.ready_to_advance()
		if not action.visible:
			instruction.text="Награда   ·   %d монет и %d кристаллов"%[guild.prize_money(),guild.award()]
		elif story.needs_run(n):
			var fleet=m.game.edition.cargo
			var driver:int=fleet.incoming(n)
			var order:Dictionary=m.game.expansion.data.orders.get(n,{})
			if not order.is_empty():
				instruction.text="Водитель сам заберёт партию." if order.has("carrier") else ("Заберите готовую партию." if order.left<=0 else "До готовности первой партии %d с."%ceili(order.left))
			elif driver>=0:instruction.text=fleet.shipment(driver)
			else:instruction.text="Сначала запустите производство и заберите первую партию."
			action.text="К предприятию   ·   "+m.game.expansion.title(n)+"   ›"
		elif n%5==0 and not story.complete(story.chapter()):
			instruction.text="Заказ главы можно сдавать частями. Прогресс сохранится."
			action.text="К заказу   ·   "+story.CLIENTS[story.chapter()]+"   ›"
		else:
			var idx:=preferred(guild)
			if idx>=0:
				instruction.text="В каждой паре достаточно выполнить одно задание. Можно сменить вариант ниже."
				action.text=guild.goal_text(idx)+"   ·   "+guild.marker(guild.entry(idx))+"   ›"
			else:
				instruction.text="Осталось обслужить %d покупателей или заработать %d монет."%[maxi(0,guild.buyers()-guild.current("buyer")),maxi(0,guild.income()-guild.current("earn"))]
				action.text="Вернуться к продажам   ›")

static func preferred(guild)->int:
	for pair in 2:
		if guild.seal(pair)<1.:
			var i:=pair*2
			return i+1 if guild.ratio(i+1)>guild.ratio(i) else i
	return -1

static func checklist(ui)->void:
	var c=ui.c
	var m=ui.market
	var box:=panel(ui.body,Color("#fffdf1"),Paper.LINE)
	text(box,"От первого сбора до новой лавки",30,Paper.INK,true)
	var lines:=[]
	for i in 4:
		var step:=row(box,14)
		var badge:=text(step,str(i+1),26,Paper.INK,true)
		badge.size_flags_horizontal=Control.SIZE_SHRINK_CENTER
		badge.size_flags_vertical=Control.SIZE_SHRINK_CENTER
		badge.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		badge.custom_minimum_size=Vector2(56,56)
		var task:=text(step,"",26,Paper.INK)
		lines.append([badge,task])
	var done:=Paper.box(Color("#c5ead2"),Paper.LEAF,28,0,1)
	var active:=Paper.box(GOLD,Paper.BROWN,28,0,1)
	var later:=Paper.box(Color("#eee9d6"),Paper.LINE,28,0,1)
	ui.task_readouts.append(func():
		var pad=m.pads.get("open1")
		var sale:bool=c.sold[0]>0
		var open:bool=m.shops[1].open
		var cleared:=[c.collected[0]>=2 or sale,sale,open,c.sector>0]
		var shop:String="Лавка «%s» открыта."%m.TYPES[1]
		if not open and pad:
			var due:int=pad.remaining
			var missing:int=due-m.money-m.treasury.amount
			if m.money>=due:shop="Встаньте на площадку «%s». Спишется %d монет."%[m.TYPES[1],due]
			elif m.treasury.amount>0:
				shop="Заберите монеты из казны (+%d)."%m.treasury.amount
				if missing>0:shop+=" До лавки останется накопить %d мон."%missing
			elif not sale:shop="После продажи заберите выручку. Для лавки «%s» нужно %d монет."%[m.TYPES[1],due]
			else:shop="До лавки «%s» не хватает %d мон. Продайте ещё цветы."%[m.TYPES[1],missing]
		var list:=[
			"Подойдите к кустам «%s». Соберите два растения."%m.TYPES[0],
			"Встаньте за прилавком «%s» и дождитесь оплаты."%m.TYPES[0],
			shop,
			"Откройте ворота. Встаньте на стрелку, когда обе лавки заработают."]
		for i in 4:
			var badge:Label=lines[i][0]
			var task:Label=lines[i][1]
			var is_next:bool=i==cleared.find(false)
			badge.text="✓" if cleared[i] else str(i+1)
			badge.add_theme_stylebox_override("normal",done if cleared[i] else (active if is_next else later))
			task.text=list[i]
			task.add_theme_color_override("font_color",Paper.LEAF if cleared[i] else (Paper.INK if is_next else Paper.SOFT)))

# Godot 4.3 doesn't include wrapped text when computing the initial minimum
# height of an auto-wrapping Button. Size at the narrowest body width and
# re-measure only when the live row changes.
static func fit_actions(ui)->void:
	for item in ui.body.get_children():
		if not item is Button or not item.visible or item.icon or item.text.is_empty():continue
		if item.text==item.get_meta("last_caption",""):continue
		item.set_meta("last_caption",item.text)
		if not item.has_meta("base_y"):item.set_meta("base_y",item.custom_minimum_size.y)
		var font:Font=item.get_theme_font("font")
		var points:int=item.get_theme_font_size("font_size")
		var margin:Vector2=item.get_theme_stylebox("normal").get_minimum_size()
		var needed:=font.get_multiline_string_size(item.text,item.alignment,840.-margin.x,points)
		item.custom_minimum_size.y=maxf(item.get_meta("base_y"),ceilf(needed.y+margin.y)+6.)
