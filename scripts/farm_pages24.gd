extends RefCounted
const Art=preload("res://scripts/paper17.gd")

static func set_stock(ui,k:int,mode:int)->void:
	if mode==ui.c.policies.get(k,0):return
	ui.c.policies[k]=mode
	ui.market.save_game()
	ui.rebuild()

static func stock(ui)->void:
	var m=ui.market
	var c=ui.c
	var here:bool=m.daylife.near(m.DOCK)
	var plan=m.game.first17.plan
	var swap:int=plan.exchange_kind()
	ui.tip17("Склад   ·   %d мест на каждый вид"%m.LIMIT[m.storage_tier],"У склада корзина разгружается сама. Удерживайте «Взять», чтобы набрать товар." if here else "Подойдите к складу. Герой выгрузит корзину, а здесь можно будет взять товар обратно.","box")
	if swap>=0:
		ui.primary17("Обменять   ·   %s × 2 → %s × 2"%[m.TYPES[swap],m.TYPES[0]],plan.exchange.bind(swap))
	if not here:ui.primary17("На ферму к складу   ›" if m.game.expansion.world.active else "К складу   ›",m.game.expansion.nav.go.bind(m.DOCK))
	if m.storage_tier<5:ui.Upgrades.storage(ui,false)
	ui.info("Куда направлять запас",30)
	ui.info("Отложите две единицы для мастерских или оставьте товар для активного заказа. Остальное можно продать.",25)
	for k in m.TYPES.size():
		if c.level==0 and k>2 and not m.shops[k].open and m.goods[k]==0 and not c.policies.get(k,0):continue
		var amount:Label=ui.info("",29)
		ui.task_readouts.append(func():
			var note:String=c.stock_note(k)
			amount.text="%s   ·   Свободно %d из %d"%[m.TYPES[k],c.available(k),m.goods[k]]
			if note!="":amount.text+="   ·   "+note)
		var bar:=HBoxContainer.new()
		bar.add_theme_constant_override("separation",10)
		ui.body.add_child(bar)
		for mode in 3:
			var selected:bool=c.policies.get(k,0)==mode
			var b:Button=ui.button(bar,["Продажа","Для цеха ×2","Для заказа"][mode],set_stock.bind(ui,k,mode))
			b.name="Stock%d_%d"%[k,mode]
			b.size_flags_horizontal=Control.SIZE_EXPAND_FILL
			Art.skin(b,Art.LEAF if selected else Art.PALE,Art.PINE if selected else Art.LINE,Art.PALE if selected else Art.INK,21,4,8)
			Art.weight(b,30 if c.profile.get("ui15",1)==2 else 27,selected)
		if here:m.daylife.stock_buttons(ui,k)
	ui.button(ui.body,"Итоги дня   ›",ui.report)

static func ingredients(m,id:String)->String:
	var names:Array=m.TYPES
	match id:
		"mill":return "%s × 2 + %s × 2 → %s"%[names[0],names[1],names[3]]
		"jam":return "%s × 3 → %s"%[names[2],names[4]]
		"hive":return "Оставьте 5 цветущих кустов для пчёл. Они дадут соты."
		"kettle":
			var kind:int=m.campaign.recipe
			return "Соты + %s → %s"%[names[0 if kind==0 else 2],names[5+kind]]
		"perfume":return "%s + %s → %s"%[names[3],names[m.perfume_honey()],names[7]]
	return ""

static func workshop(ui)->void:
	var m=ui.market
	var c=ui.c
	var count:=0
	var idle:=[]
	var labels:={"mill":"bouquet","jam":"jam","hive":"flower","kettle":"honey","perfume":"perfume"}
	for id in labels:
		if m.workshop_built(id):count+=1
		else:idle.append(id)
	if count>0:
		ui.tip17("Что нужно для работы","Выберите мастерскую, чтобы найти её на ферме. Под рецептом видно, чего не хватает для следующей партии.","bouquet")
	else:ui.tip17("Как сделать первый товар",ingredients(m,"mill")+". Отнесите сырьё к столу. Готовый товар можно продать в четвёртой лавке.","bouquet")
	for id in labels:
		if not m.workshop_built(id):continue
		var b:Button=ui.button(ui.body,"",m.game.expansion.nav.go.bind(m.workshop_location(id)))
		b.name="Recipe_"+id
		b.custom_minimum_size.y=158
		var row:=HBoxContainer.new()
		row.mouse_filter=Control.MOUSE_FILTER_IGNORE
		b.add_child(row)
		row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT,Control.PRESET_MODE_MINSIZE,14)
		row.add_theme_constant_override("separation",15)
		var image:=TextureRect.new()
		image.texture=ui.Guide.pictogram(ui,labels[id])
		image.custom_minimum_size.x=89
		image.mouse_filter=Control.MOUSE_FILTER_IGNORE
		image.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		image.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		row.add_child(image)
		var words:=VBoxContainer.new()
		words.mouse_filter=Control.MOUSE_FILTER_IGNORE
		words.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		words.alignment=BoxContainer.ALIGNMENT_CENTER
		row.add_child(words)
		Art.label(words,m.growth.title(id)+"   ›",31,Art.INK,true)
		var recipe:=Art.label(words,"",27,Art.SOFT)
		var hint:=Art.label(words,"",26,Art.BROWN,true)
		row.minimum_size_changed.connect(func():b.custom_minimum_size.y=maxf(158.,row.get_combined_minimum_size().y+28.))
		ui.task_readouts.append(func():
			recipe.text=ingredients(m,id)
			hint.text=m.workshop_hint(id)
			hint.visible=hint.text!="" and not recipe.text.begins_with(hint.text))
	for id in idle:
		if m.pads.has(id):
			ui.button(ui.body,"Где построить   ·   %s   ·   %d монет   ›"%[m.growth.title(id),m.pads[id].remaining],ui.mark.bind(m.pads[id].position))
	if count==0 and not m.pads.has("mill"):ui.info("Расширьте ферму до второго участка. Там можно построить стол.",26)
	if not c.structures.has("kettle"):
		ui.info("Для мёда нужны пасека и медоварня. Оставьте пять цветущих кустов для сот, затем добавьте цветок.",26)
	if not c.structures.has("perfume") and c.level>=3:ui.info("Рецепт для фабрики   ·   "+ingredients(m,"perfume"),25)
	ui.button(ui.body,"Открыть склад   ›",ui.show_page.bind("Запасы"))
