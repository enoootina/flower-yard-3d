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

const Chain=preload("res://scripts/chain25.gd")

static func open_recipe(ui,id:String)->void:
	Chain.open_recipe(ui,id)

static func workshop(ui)->void:
	Chain.build(ui)
