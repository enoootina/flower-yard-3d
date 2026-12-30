extends RefCounted
## A short tap only inspects the object. Travel, assignments and purchases
## always require their own, explicitly labelled, second touch.
const Paper=preload("res://scripts/paper17.gd")
const PAGE:="На ферме"
const Chain=preload("res://scripts/chain25.gd")
const ICONS:=["flower","purple","red","bouquet","jam","honey","royal","perfume"]
const WORK:={"mill":"bouquet","jam":"jam","hive":"flower","perfume":"perfume","kettle":"honey","coffee":"home"}
var kind:=""
var selected
var best:=INF
var scale:=1.
var point:=Vector2.ZERO

func candidate(cam:Camera3D,at:Vector3,radius:float,type:String,key)->void:
	if cam.is_position_behind(at):return
	var delta:=cam.unproject_position(at).distance_squared_to(point)
	var size:=maxf(40.,radius*scale)
	# Prefer a worker or a flower over a building when the small object
	# sits in front of it. Zoom and camera rotation are already projected.
	var score:=delta/(size*size)
	if score>1.:return
	if type in ["worker","bush"]:score*=.68
	if score<best:
		best=score
		kind=type
		selected=key

func open(g,at:Vector2)->bool:
	var m=g.market
	var cam:Camera3D=g.camera
	var x=g.expansion
	var f=g.edition.cargo
	var ui=m.region_menu
	if m.hud.modal_open() or g.book.gesture or g.book.open or g.book.button_at(at) or g.has_meta("filming") or g.valley.kit.photo or g.estate.inside or g.estate.chosen>=0 or g.voyage.active or g.valley.zone>=0 or x.world.riding:return false
	if not x.world.active and not g.edition.touch.farm():return false
	point=at
	selected=null
	best=INF
	kind=""
	scale=cam.unproject_position(g.player.position).distance_to(cam.unproject_position(g.player.position+cam.global_basis.x))
	for i in f.views:
		var truck=f.views[i]
		if is_instance_valid(truck) and truck.is_visible_in_tree():
			candidate(cam,truck.global_position+Vector3.UP*.69,1.42,"fleet",i)
	if x.world.active:
		for rec in x.world.map_points():
			candidate(cam,x.world.ORIGIN+rec.at+Vector3(0,1.35,-1.6),1.52,"site",rec.level)
	else:
		candidate(cam,m.DOCK+Vector3(0,1.18,-1.3),1.92,"warehouse",0)
		candidate(cam,m.TREASURY+Vector3.UP*.88,1.13,"treasury",0)
		if m.freight_open():
			var truck:Node3D=m.boat if m.campaign.region==1 else g.truck
			if is_instance_valid(truck) and truck.is_visible_in_tree():
				candidate(cam,truck.global_position+Vector3.UP*.84,2.1,"truck",0)
			candidate(cam,m.loading_point()+Vector3.UP*.55,1.1,"truck",0)
		if is_instance_valid(m.daylife.cart) and m.daylife.cart.is_visible_in_tree():
			candidate(cam,m.daylife.cart.global_position+Vector3.UP*.46,.89,"cart",0)
		for i in m.shops.size():
			if m.shops[i].open:candidate(cam,m.stall(i)+Vector3.UP*1.04,1.43,"shop",i)
		for id in WORK:
			if not m.growth.built(id):continue
			var station:Vector3=m.CAFE if id=="coffee" else m.workshop_location(id)
			candidate(cam,station+Vector3(0,1.,-.53),1.31,"production",id)
		for id in m.artisans:
			var person=m.artisans[id]
			if is_instance_valid(person) and person.is_visible_in_tree():
				candidate(cam,person.global_position+Vector3.UP*.82,.64,"production",id)
		for id in m.pads:
			var pad=m.pads[id]
			if pad.is_visible_in_tree():candidate(cam,pad.global_position+Vector3.UP*.29,.89,"pad",id)
		for w in m.workers:
			if w.is_visible_in_tree():candidate(cam,w.global_position+Vector3.UP*.82,.64,"worker",w)
		for b in g.bushes:
			if b.is_visible_in_tree():candidate(cam,b.global_position+Vector3.UP*.45,.87,"bush",b)
	if kind=="":return false
	m.hud.release()
	g.book.cancel_pointers()
	x.nav.stop()
	if kind=="site":x.open_site(selected)
	elif kind=="fleet":f.show_driver(selected)
	elif kind=="cart":ui.show_page("Моя тележка")
	else:ui.show_page(PAGE)
	return true

func build(ui)->void:
	ui.body.set_meta("large_cards",ui.c.profile.get("ui15",1)==2)
	match kind:
		"shop":shop(ui,selected)
		"warehouse":warehouse(ui)
		"worker":worker(ui,selected)
		"bush":bush(ui,selected)
		"production":station(ui,selected)
		"truck":freight(ui)
		"treasury":till(ui)
		"pad":plot(ui,selected)

func walk(ui,at:Vector3,title:String,alt:String)->Button:
	var m=ui.market
	var auto:bool=ui.c.profile.get("auto15",true) and m.game.machines.active=="" and not m.daylife.towing
	var b:Button=ui.primary17((title if auto else alt)+"   ›",m.game.expansion.nav.go.bind(at))
	b.name="Walk"
	return b

func more(ui,links:Dictionary)->void:
	var row:=HBoxContainer.new()
	row.add_theme_constant_override("separation",12)
	ui.body.add_child(row)
	for page in links:
		var b:Button=ui.button(row,links[page]+"   ›",ui.show_page.bind(page))
		b.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		b.set_meta("target",page)
		Paper.skin(b,Color("#e1efd9"),Color("#acd2a8"),Paper.INK,21,5,8)
		Paper.weight(b,30 if Paper.large_card(b) else 27,true)

func live(ui)->Label:
	var label:Label=Paper.label(ui.body,"",27,Paper.INK,true)
	label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	return label

# Keep the yard's current deposit, unlock state, cost scale and existing
# building controller. Never charge for a stale card or a later tier.
func pay(ui,id:String,pad,due:int)->void:
	var m=ui.market
	if ui.page!=PAGE or m.pads.get(id)!=pad or due<=0 or pad.remaining!=due or m.money<due:
		if ui.page==PAGE:ui.rebuild()
		return
	if not (id.begins_with("seller") or id.begins_with("hire_") or id.begins_with("lane")):return
	pad.remaining=0
	m.change_money(-due)
	m.bought(pad)
	ui.rebuild()

func purchase(ui,id:String,caption:String)->void:
	var m=ui.market
	if not m.pads.has(id):return
	var pad=m.pads[id]
	var amount:int=pad.remaining
	var b:Button=ui.button(ui.body,"",pay.bind(ui,id,pad,amount))
	b.name="Lane" if id.begins_with("lane") else "Hire"
	ui.task_readouts.append(func():
		b.disabled=m.money<amount or m.pads.get(id)!=pad or amount!=pad.remaining
		b.text=caption+"   ·   %d монет"%amount
		if m.money<amount:b.text+="   ·   Не хватает %d"%(amount-m.money))

func shop(ui,k:int)->void:
	var m=ui.market
	var s:Dictionary=m.shops[k]
	var plan=m.game.first17.plan
	ui.tip17("Лавка «%s»"%m.TYPES[k],"Продавец обслуживает очередь сам. Доставляйте товар и забирайте монеты из казны." if s.seller else "Встаньте за прилавком с товаром или наймите продавца. Выручка попадёт в казну.",ICONS[k])
	var status:=live(ui)
	ui.task_readouts.append(func():
		status.text="В корзине %d   ·   В лавке %d/%d   ·   На складе %d"%[plan.carried(k),s.stock,m.display_capacity(k),m.goods[k]])
	if not plan.ready_for_sale(k) and k<3 and not plan.full():
		var at:Vector3=plan.nearest(k)
		if at.is_finite():walk(ui,at,"Собрать   ·   "+m.TYPES[k],"Показать растения")
	elif not plan.ready_for_sale(k) and k>=3:
		var id:String=["mill","jam","kettle","kettle","perfume"][k-3]
		ui.primary17("Как сделать товар   ›",recipe.bind(ui,id))
	else:walk(ui,m.desk(k),"Идти за прилавок","Показать прилавок")
	m.growth.offer(ui,"open%d"%k)
	if not s.seller:purchase(ui,"seller%d"%k,"Нанять продавца")
	var shelf:Button=ui.button(ui.body,"",ui.shelf.bind(k))
	shelf.name="Shelf"
	ui.task_readouts.append(ui.Upgrades.update_shelf.bind(shelf,m,k))

func warehouse(ui)->void:
	var m=ui.market
	ui.tip17("Центральный склад","Встаньте у входа, чтобы выгрузить корзину. Чтобы взять товар или отложить его для мастерской, откройте запасы.","box")
	var status:=live(ui)
	ui.task_readouts.append(func():
		var n:=0
		for amount in m.goods:n+=amount
		status.text="На складе %d шт.   ·   В корзине %d/%d"%[n,m.game.player.bundles.size(),m.game.player.CAPACITY])
	walk(ui,m.DOCK,"Ко входу на склад","Показать вход")
	ui.Upgrades.storage(ui,false)
	more(ui,{"Запасы":"Запасы и резерв","Моя тележка":"Тележка"})

func worker(ui,w)->void:
	var m=ui.market
	if not is_instance_valid(w) or not m.workers.has(w):
		ui.info("Сотрудника уже нет на этой ферме.")
		return
	var nav=m.game.expansion.nav
	var town=m.game.edition.town
	var topic:String={"gatherer":"Собирает урожай и относит его на склад.","porter":"Развозит товар со склада. Выберите, что доставлять в первую очередь.","seller":"Продаёт товары без вашего участия."}[w.role]
	ui.tip17(m.crew.worker_info(w).get_slice("\n",0),topic,"crew")
	var label:=live(ui)
	ui.task_readouts.append(func():
		if is_instance_valid(w):label.text=town.status(w))
	if w.rest=="sleep":ui.primary17("Разбудить",nav.wake.bind(w))
	if w.role!="seller":
		var choices:=["Всё поле","Запад","Центр","Восток"] if w.role=="gatherer" else ["Везде","Погрузка","Цеха","Лавки"]
		nav.choose(choices,w.get_meta("assignment",0),m.game.valley.kit.set_area.bind(w),"Area")
	else:walk(ui,m.desk(w.shop_id),"К лавке","Показать лавку")
	m.crew.career(w,ui)
	var b:Button=ui.button(ui.body,"Навык и премия   ›",details.bind(ui,w))
	b.name="Details"

func details(ui,w)->void:
	var m=ui.market
	var i:int=m.workers.find(w)
	if i<0:return
	var town=m.game.edition.town
	town.selected=i
	ui.show_page("Команда")
	var card:Control=ui.body.get_node_or_null("WorkerSummary")
	if card:town.scroll_to(ui,card)

func bush(ui,b)->void:
	var m=ui.market
	if not is_instance_valid(b) or not b.visible:
		ui.info("Этот куст недоступен.")
		return
	var k:int=b.kind
	var custom:bool=b==m.daylife.custom_patch
	var vacant:bool=custom and m.daylife.state.plant<0
	var protected:bool=m.protected_patch(b)
	var text:="Подойдите, чтобы собрать урожай. Удерживайте палец на созревшем кусте для автосбора." if m.game.edition.touch.pref.pick else "Подойдите к созревшему кусту, чтобы собрать урожай."
	if vacant:text="Выберите, что вырастить на свободной грядке. Посадка бесплатна."
	elif protected:text="Эти цветы оставлены для пчёл. Их можно вернуть для сбора в мастерских."
	elif b.infested:text="На кусте вредители. Постойте рядом полсекунды, чтобы прогнать их."
	ui.tip17("Свободная грядка" if vacant else m.TYPES[k],text,ICONS[k])
	if not vacant:
		var state:=live(ui)
		ui.task_readouts.append(func():
			if not is_instance_valid(b):return
			var status:="Можно собрать" if b.age>=b.REGROW else "Созревает   ·   %d%%"%floori(100.*b.age/b.REGROW)
			if protected:status="Для пасеки"
			if b.infested:status="Нужен уход"
			state.text=status+"   ·   В корзине %d   ·   На складе %d"%[m.game.player.count_kind(k),m.goods[k]])
		if not protected or b.infested:
			if m.game.first17.plan.full() and not b.infested:walk(ui,m.DOCK,"Освободить корзину","Показать склад")
			else:walk(ui,b.position,"Подойти к кусту","Показать куст")
		else:ui.primary17("Перейти к пасеке   ›",recipe.bind(ui,"hive"))
	if custom:
		if not vacant:ui.info("Что посадить после сбора",26)
		m.game.expansion.nav.choose([m.TYPES[0],m.TYPES[1],m.TYPES[2]],m.daylife.state.get("next_plant",m.daylife.state.plant),m.daylife.sow.bind(ui),"PlantChoice")
	var rows:int=m.game.planted_rows
	var effect:="+1 куст каждого сорта" if ui.c.sector>0 else "+1 куст каждого сорта. Третий откроется на втором участке."
	var reason:String="Откройте участок %d"%(m.game.ROW_SECTORS[rows]+1) if rows<5 else "Все ряды высажены"
	ui.Upgrades.offer(ui,"rows","Новый ряд   ·   %d/5"%rows,effect,m.planting_cost(),plant.bind(ui,rows,m.planting_cost()),reason,rows)
	more(ui,{"Сад и торговля":"Посадки","Прилавки":"Продажа"})

func plant(ui,rows:int,cost:int)->void:
	var m=ui.market
	if ui.page!=PAGE or m.game.planted_rows!=rows or cost<0 or cost!=m.planting_cost():return
	m.buy_planting()
	ui.rebuild()

func recipe(ui,id:String)->void:
	ui.FarmPages.open_recipe(ui,id)

func station(ui,id:String)->void:
	var m=ui.market
	var label:String=m.growth.title(id)
	if id=="coffee":ui.tip17(label,"Помогает работникам быстрее отдохнуть.",WORK[id])
	else:
		var head:=Paper.note(ui,label," ",WORK[id])
		var line:Label=head.get_child(0).get_child(1).get_child(1)
		var hint:=live(ui)
		ui.task_readouts.append(func():
			var parts:=PackedStringArray()
			for i in (1 if id in ["hive","jam"] else 2):
				parts.append(Chain.item(m,Chain.ingredient(m,id,i))+" × %d"%Chain.quantity(id))
			line.text=" + ".join(parts)+" → "+Chain.item(m,Chain.product(m,id))
			hint.text=Chain.note(m,id))
		ui.primary17("Где взять сырьё   ›",recipe.bind(ui,id))
	m.growth.offer(ui,id)
	if m.ARTISAN_NAMES.has(id):purchase(ui,"hire_"+id,m.ARTISAN_NAMES[id])
	walk(ui,m.CAFE if id=="coffee" else m.workshop_location(id),"Подойти к зданию","Показать здание")

func freight(ui)->void:
	var m=ui.market
	ui.tip17("Катер" if ui.c.region==1 else "Грузовик","Доставьте весь заказ до отправления. За неполную поставку монеты не начислят.","cart")
	var status:=live(ui)
	ui.task_readouts.append(func():
		status.text=m.manifest()+"\nДо отправления %d с"%ceili(m.freight_clock) if m.truck_pause<=0 else "Следующий рейс через %d с"%ceili(m.truck_pause))
	walk(ui,m.loading_point(),"К месту погрузки","Показать место погрузки")
	if m.workers.any(func(w):return w.role=="porter"):m.daylife.dispatch_button(ui,"truck")
	more(ui,{"Поставки":"Грузовые рейсы","Моя тележка":"Тележка"})
	if m.game.expansion.unlocked(8):more(ui,{"Автопарк":"Автопарк","Автомаршруты":"Маршрут"})

func till(ui)->void:
	var m=ui.market
	ui.tip17("Казна","Выручка из лавок и оплата поставок ждут здесь. Подойдите к казне за монетами.","cup")
	var status:=live(ui)
	ui.task_readouts.append(func():status.text="Можно забрать %d монет"%m.treasury.amount if m.treasury.amount>0 else "Пока нет выручки")
	walk(ui,m.TREASURY,"Подойти к казне","Показать казну")
	more(ui,{"Прилавки":"Лавки","Отчёт":"Доходы и расходы"})

func plot(ui,id:String)->void:
	var m=ui.market
	if not m.pads.has(id):ui.info("Работа завершена.");return
	if id=="store":warehouse(ui);return
	if id.begins_with("seller"):shop(ui,id.right(1).to_int());return
	if id.begins_with("lane"):
		var k:=id.right(1).to_int()
		ui.tip17("Лавка «%s»"%m.TYPES[k],"Дополнительная очередь даст место ещё %d покупателям."%m.LANE_CAPACITY,ICONS[k])
		purchase(ui,id,"Добавить очередь   ·   %d → %d"%[m.shops[k].width,m.shops[k].width+1])
		walk(ui,m.pads[id].position,"Идти к площадке и платить","Показать место")
		return
	if id.begins_with("hire_"):station(ui,id.trim_prefix("hire_"));return
	var pad=m.pads[id]
	var free:bool=pad.remaining<=0
	var help:="Постойте на стрелке у ворот, чтобы получить новый участок." if free else "Встаньте на площадку для оплаты. Можно вносить монеты по частям."
	if id.begins_with("open"):help="Здесь можно продавать товар «%s». Встаньте на площадку, чтобы начать оплату."%m.TYPES[id.right(1).to_int()]
	ui.tip17(pad.title,help,"route" if free else "home")
	if not free:ui.info("Осталось внести %d из %d монет"%[pad.remaining,pad.price],27)
	walk(ui,pad.position,"Расширить бесплатно" if free else "Идти к площадке и платить","Показать место")
	if not free:more(ui,{"Прилавки":"Как заработать"})
