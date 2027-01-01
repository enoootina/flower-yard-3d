extends Node3D
## Timers and stock are shared between the three farm saves. The visible
## district is disposable. Editing the layout never restarts a batch.
const Art=preload("res://scripts/ranch_art.gd")
const Resident=preload("res://scripts/character_visual.gd")
const NAMES:=["Коровы","Куры","Овцы","Козы","Кролики","Кормовое поле","Пекарня","Сыроварня","Кондитерская","Свечная мастерская","Чайная мастерская","Ресторан"]
const PRODUCT:=["Молоко","Яйца","Шерсть","Козье молоко","Пух","Корм","Хлеб","Сыр","Пирожное","Восковые свечи","Травяной чай","Обед"]
const PRICE:=[7,5,11,9,10,0,26,34,52,36,23,129]
const DURATION:=[15.,10.,17.,16.,14.,14.,7.,9.,10.,8.,6.,11.]
const PENS:=Vector2(7.32,5.23)
const MAKERS:=Vector2(6.09,5.03)
const COMB:=12
const FISH:=13
const RIVER_BERRY:=14
const FARM:=15
const FISH_PRICE:=132
const KINDS:=["Загоны","Мастерские","Запасы","Семьи"]
var nursery:=preload("res://scripts/nursery.gd").new()
const TRADE:=58
const MAX_FEED:=36
const FODDER:=5
const KITCHEN:=11
var g
var c
var m
var v
var ui
var data:Dictionary
var zone:=-1
var tab:=0
var sites:={}
var pets:Array=[]
var diners:Array=[]
var waiter
var t:=0.
var tick_at:=0.
var last_service:=-1

func setup(game)->void:
	g=game
	m=g.market
	c=m.campaign
	v=g.valley
	ui=m.region_menu
	data=c.profile.get("ranch",{})
	c.profile.ranch=data
	data.merge({"lv":[1,1,1,1,1],"care":[false,false,false,false,false],"served":0,"weaver":0,"catch":false})
	if not data.has("stock"):
		var stock:=[]
		stock.resize(11)
		stock.fill(0)
		stock[FODDER]=5
		data.stock=stock
	if not data.has("timers"):
		var timers:=[]
		timers.resize(12)
		timers.fill(-1.)
		timers[FODDER]=0.
		data.timers=timers
	if not data.has("made"):
		var made:=[]
		made.resize(12)
		made.fill(0)
		data.made=made
	nursery.setup(self)

func passive(dt:float)->void:
	if data.is_empty() or dt<=0.:return
	for i in 12:
		if data.timers[i]>0.:
			data.timers[i]=maxf(0.,data.timers[i]-dt)
			if data.timers[i]<.000001:
				data.timers[i]=0.
				m.dirty=true

func batch_time(i:int,level:int)->float:
	return DURATION[i]*(1.-.085*(level-1) if i<5 else 1.)

func cost(i:int)->int:
	if i<0 or i>=5 or data.lv[i]>=3:return -1
	return [90,215][data.lv[i]-1]
func upgrade(i:int)->void:
	var fee:=cost(i)
	if fee<0 or m.money<fee or zone!=1:return
	m.change_money(-fee)
	data.lv[i]+=1
	if sites.has(i):
		sites[i].shelter.mesh=Art.asset("awning",i,data.lv[i])
		add_pet(i,data.lv[i]-1)
	m.audio.cue("craft")
	g.estate.save()
	ui.rebuild()

func sale(n:int,save_now:=true)->void:
	m.change_money(n)
	c.on_revenue(n)
	c.record_stat(6,n)
	m.audio.cue("coin")
	if save_now:g.estate.save()
func sell(i:int)->void:
	if i<0 or i>=11 or i==FODDER or data.stock[i]<1:return
	data.stock[i]-=1
	sale(PRICE[i])
	ui.rebuild()
func weave()->void:
	if data.stock[2]<2 or data.stock[4]<2:return
	data.stock[2]-=2
	data.stock[4]-=2
	data.weaver+=1
	sale(TRADE)
	ui.rebuild()

# Stock numbers 0..10 live in the valley. Other inputs refer to the current
# farm or riverside. available() excludes warehouse reservations and orders.
func stock(i:int)->int:
	if i==COMB:return v.shift.bin_count(i)+(int(c.comb) if c.structures.has("hive") else 0)
	if i==FISH:return v.data.fish
	if i==RIVER_BERRY:return v.data.forage
	if i>=FARM:return v.shift.bin_count(i)+c.available(i-FARM)
	return data.stock[i]
func item(i:int)->String:
	if i==COMB:return "Соты с пасеки"
	if i==FISH:return "Рыба"
	if i==RIVER_BERRY:return "Лесные ягоды"
	if i>=FARM:return m.TYPES[i-FARM]
	return PRODUCT[i]
func spend(i:int,amount:int)->void:
	amount=v.shift.consume(i,amount)
	if amount==0:return
	if i==COMB:c.comb-=amount
	elif i==FISH:v.data.fish-=amount
	elif i==RIVER_BERRY:v.data.forage-=amount
	elif i>=FARM:
		m.goods[i-FARM]-=amount
		m.record_use(i-FARM,"долина")
	else:data.stock[i]-=amount

func recipe(i:int,fish:=false)->Dictionary:
	match i:
		0,1,2,3,4:return {FODDER:1}
		6:return {0:1,1:1,5:1}
		7:return {0:1,3:1}
		8:return {0:1,1:1,19:1}
		9:return {COMB:1}
		10:
			if stock(RIVER_BERRY)>0:return {RIVER_BERRY:1,16:1}
			return {15:2,16:1}
		11:
			if fish:return {FISH:1,6:1,10:1}
			return {6:1,7:1,10:1}
	return {}
func missing(i:int,fish:=false)->String:
	var needs:=recipe(i,fish)
	for j in needs:
		if stock(j)<needs[j]:return item(j)+"  "+str(stock(j))+"/"+str(needs[j])
	return ""
func instructions(i:int,fish:=false)->String:
	var needs:=recipe(i,fish)
	var lines:=PackedStringArray()
	for j in needs:lines.append(item(j)+" "+str(stock(j))+"/"+str(needs[j]))
	return "   ·   ".join(lines)
func count(i:int)->int:
	if i<5:return int(data.lv[i])+int(data.care[i])
	if i==FODDER:return mini(MAX_FEED-data.stock[i],9)
	if i==KITCHEN:return FISH_PRICE if data.catch else PRICE[i]
	return 1

func nearest(p:Vector3)->int:
	var index:=-1
	var best:=1.52
	for i in sites:
		var delta:Vector3=p-sites[i].at
		var sz:Vector2=sites[i].size
		var dist:=Vector2(maxf(0.,absf(delta.x)-sz.x*.5),maxf(0.,absf(delta.z)-sz.y*.5)).length()
		if dist<best:
			index=i
			best=dist
	return index

func activity(i:int)->String:
	if data.timers[i]==0.:
		if i==FODDER:return ("Корм +%d"%count(i)) if count(i)>0 else "Запас полон"
		if i==KITCHEN:return "Счёт +%d"%count(i)
		return PRODUCT[i]+" +"+str(count(i))
	if data.timers[i]>0.:
		if i<5 and not data.care[i]:return "Приласкать"
		return str(ceili(data.timers[i]))+" с"
	if i<5:return "Покормить" if stock(FODDER)>0 else "За кормом"
	if missing(i)!="":
		if i==KITCHEN and missing(i,true)=="":return "Рыбный обед"
		return "Рецепт"
	return "Подать обед" if i==KITCHEN else "Приготовить" if i!=9 else "Отлить свечи"
func prompt(p:Vector3)->String:
	var i:=nearest(p)
	return "Хозяйство" if i<0 else activity(i)
func use(p:Vector3)->void:
	var i:=nearest(p)
	if i<0:
		tab=zone-1
		ui.show_page("Хозяйство")
	elif i<5 and data.timers[i]<0. and stock(FODDER)==0:guide(FODDER)
	elif data.timers[i]<0. and missing(i)!="" and (i!=KITCHEN or missing(i,true)!=""):
		tab=zone-1
		ui.show_page("Хозяйство")
	else:interact(i,i==KITCHEN and missing(i)!="")

func collect_batch(i:int)->int:
	if i<0 or i>=KITCHEN or data.timers[i]!=0.:return 0
	var n:=count(i)
	if n<=0:return 0
	data.timers[i]=-1. if i!=FODDER else DURATION[i]
	data.made[i]+=1
	data.stock[i]+=n
	nursery.moment=""
	if i<5:
		if data.care[i]:nursery.care(i)
		data.care[i]=false
	if i!=FODDER:
		v.increase("ranch")
		v.shift.event("produce",n)
	return n

func interact(i:int,fish:=false)->void:
	if not sites.has(i) or nearest(v.local())!=i:return
	var time:float=data.timers[i]
	var msg:=""
	var sound:="pick"
	if time==0.:
		var n:=count(i)
		if n<=0:
			g.estate.say("Сначала покормите животных",2.4)
			return
		if i==KITCHEN:
			data.timers[i]=-1.
			data.made[i]+=1
			v.increase("ranch")
			v.shift.event("dish")
			sale(n,false)
			data.served+=2
			data.catch=false
			msg="Гости довольны   ·   +%d монет"%n
			for guest in diners:guest.action(&"Cheer")
		else:
			collect_batch(i)
			msg=nursery.moment if nursery.moment!="" else "%s   +%d   ·   В запасе %d"%[PRODUCT[i],n,data.stock[i]]
	elif time>0:
		if i>=5 or data.care[i]:
			g.estate.say("%s   ·   Ещё %d с"%[NAMES[i],ceili(time)],2.3)
			return
		data.care[i]=true
		v.shift.event("care")
		data.timers[i]*=.78
		msg="Животные счастливы   ·   +1 к сбору"
		sound="wrap"
	else:
		if i==FODDER or missing(i,fish)!="":return
		var needs:=recipe(i,fish)
		for j in needs:spend(j,needs[j])
		data.timers[i]=batch_time(i,data.lv[i] if i<5 else 1)
		if i==KITCHEN:data.catch=fish
		msg=NAMES[i]+"   ·   "+("Корм в кормушке" if i<5 else ("Рыбный обед" if fish else "Заказ принят"))
		sound="craft"
	if ui.modal.visible and ui.page=="Хозяйство":ui.rebuild()
	if i!=KITCHEN or time!=0.:m.audio.cue(sound)
	g.panorama.hands(i,time,sites[i].at)
	g.estate.say(msg,2.4)
	g.estate.save()
	refresh()

func guide(i:int)->void:
	var goal:=1 if i<=FODDER else 2
	if zone!=goal:v.start(goal)
	if not sites.has(i):return
	var entry:Vector3=sites[i].at+Vector3.BACK*(sites[i].size.y*.5+.879)
	if entry.z>11.1:entry=sites[i].at+Vector3.FORWARD*(sites[i].size.y*.5+.88)
	v.aim(entry)

func select(j:int)->void:
	tab=j
	ui.rebuild()
	ui.scroll.scroll_vertical=0
func menu()->void:
	var row:=HBoxContainer.new()
	ui.body.add_child(row)
	for i in KINDS.size():
		var b:Button=ui.button(row,KINDS[i],select.bind(i))
		b.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		b.disabled=tab==i
		ui.Paper.skin(b,ui.Paper.PALE,ui.Paper.LINE,ui.Paper.INK,18,4,6)
		ui.Paper.weight(b,24,tab==i)
		if tab==i:
			b.add_theme_stylebox_override("disabled",ui.Paper.box(ui.Paper.LEAF,ui.Paper.PINE,18,4,6))
			b.add_theme_color_override("font_disabled_color",ui.Paper.PALE)
	if tab==0:ui.info("Корм   ·   %d/%d"%[stock(FODDER),MAX_FEED],26)
	elif tab==1:ui.info("Приготовьте товар или обслужите гостей   ·   Гостей %d"%data.served,26)
	if tab==3:
		nursery.panel()
		return
	if tab==2:
		var trading:=false
		for i in 11:
			if i==FODDER or stock(i)==0:continue
			trading=true
		if not trading:
			ui.tip17("Пока нечего продавать","Покормите коров и заберите молоко. В «Запасах» его можно продать за 7 монет или оставить для сыроварни.","box")
			ui.primary17("К коровам" if stock(FODDER)>0 else "За кормом",guide.bind(0 if stock(FODDER)>0 else FODDER))
		else:
			ui.tip17("Что продать","За одно нажатие продаётся один товар. Оставляйте ингредиенты для мастерских и заказов.","box")
			for i in 11:
				if i==FODDER:continue
				v.option("%s  × %d   ·   Продать 1 за %d монет"%[item(i),stock(i),PRICE[i]],sell.bind(i),stock(i)>0)
		ui.info("Заказ ткачихи   ·   Шерсть %d/2 и пух %d/2"%[stock(2),stock(4)],27)
		v.option("Отдать материалы   ·   +%d монет"%TRADE,weave,stock(2)>=2 and stock(4)>=2)
		return
	if tab==0:
		ui.tip17("Как получить молоко","Дайте коровам 1 корм. Пока ждёте, приласкайте их для ускорения и ещё одной порции. Продавайте молоко в «Запасах».","box")
	else:
		ui.tip17("Из сырья в готовый товар","Соберите молоко и яйца на пастбищах. В пекарне добавьте корм, чтобы испечь хлеб. Его можно продать в «Запасах» или отдать в ресторан.","shop")
		ui.info("Для свечей нужны соты с пасеки. Ягоды с берега заменят первый ингредиент чая, а рыба заменит сыр в обеде.",24)
	var near:=nearest(v.local())
	if near>=0 and int(near/6)==tab:card(near,true)
	for j in 6:
		var i:int=([5,0,1,2,3,4][j] if tab==0 else j+6)
		if i!=near:card(i,false)
func card(i:int,here:bool)->void:
	var title:String=NAMES[i]+"   ·   "+("Ур. %d/3"%data.lv[i] if i<5 else PRODUCT[i])
	if here:title+="   ·   Вы здесь"
	var state:=activity(i)
	if data.timers[i]>0.:
		var prefix:String=title+"\n"+("" if here else ("Показать   ·   " if sites.has(i) else "Поехать   ·   "))
		var timer:Button=v.option(prefix+state,interact.bind(i) if here else guide.bind(i))
		if here:ui.Paper.primary(timer)
		ui.task_readouts.append(func():
			var waiting:bool=data.timers[i]>0.
			var pet:bool=waiting and i<5 and not data.care[i]
			timer.text=prefix+activity(i)+("   ·   %d с"%ceili(data.timers[i]) if pet else "")
			timer.disabled=here and not pet and (waiting or count(i)<=0))
	elif here:
		var allowed:bool=(data.timers[i]==0. and count(i)>0) or (data.timers[i]<0 and missing(i)=="")
		if i==KITCHEN and data.timers[i]<0.:state="Подать обед   ·   %d монет"%PRICE[i]
		var action:Button=v.option(title+"\n"+state,interact.bind(i),allowed)
		if allowed:ui.Paper.primary(action)
	else:
		var desc:="Поехать" if not sites.has(i) else "Показать"
		v.option("%s\n%s   ·   %s"%[title,desc,state],guide.bind(i))
	if i>=6 and data.timers[i]<0.:ui.info(instructions(i),24)
	if i==KITCHEN and data.timers[i]<0.:
		ui.info("Рыбный обед   ·   "+instructions(i,true),24)
		if here:v.option("Подать рыбный обед   ·   %d монеты"%FISH_PRICE,interact.bind(i,true),missing(i,true)=="")
	if here and data.timers[i]<0.:
		for ingredient in recipe(i):
			if stock(ingredient)<recipe(i)[ingredient] and ingredient<11:
				v.option("Где взять   ·   "+item(ingredient),guide.bind(ingredient))
				break
	if i<5 and cost(i)>0 and zone==1:
		var level:int=data.lv[i]
		var details:String="%s  %d → %d   ·   Ожидание  %.1f → %.1f с"%[PRODUCT[i],level,level+1,batch_time(i,level),batch_time(i,level+1)]
		var fee:=cost(i)
		var shortfall:="   ·   Не хватает %d"%(fee-m.money) if m.money<fee else ""
		v.option("Улучшить загон   ·   %d монет"%fee+shortfall+"\n"+details.replace(".",","),upgrade.bind(i),m.money>=fee)
	if i<5 and zone==1 and data.lv[i]>=2:
		v.option("Семьи   ·   "+nursery.summary(i),select.bind(3))

func clear_map()->void:
	nursery.babies.clear()
	sites.clear()
	diners.clear()
	pets.clear()
	zone=-1
	waiter=null
	last_service=-1
	for child in get_children():
		remove_child(child)
		child.queue_free()
func build(next:int)->void:
	clear_map()
	zone=next
	if zone not in [1,2]:return
	tab=zone-1
	var area:Vector2=PENS if zone==1 else MAKERS
	var layout:=[Vector3(0,0,-5.7),Vector3(-10,0,-5.7),Vector3(10,0,-5.7),Vector3(-10,0,3.8),Vector3(10,0,3.8),Vector3(0,0,2.2)]
	for j in 6:
		var i:=j+6*(zone-1)
		var center:Vector3=v.site("ranch_%d"%i,layout[j],area,NAMES[i])
		var node:=StaticBody3D.new()
		node.name="Plot_%d"%i
		add_child(node)
		node.position=center
		var collider:=CollisionShape3D.new()
		var shape:=BoxShape3D.new()
		shape.size=Vector3(area.x-.13,1.66,area.y-.116)
		collider.shape=shape
		node.add_child(collider)
		collider.position.y=.83
		var plot:={"at":center,"size":area,"node":node}
		sites[i]=plot
		if i<5:
			Art.instance(node,Art.asset("pen",i))
			plot.shelter=Art.instance(node,Art.asset("awning",i,data.lv[i]))
			plot.feed=Art.instance(node,Art.asset("feed"))
			for n in data.lv[i]:add_pet(i,n)
			nursery.spawn(i)
		elif i==5:
			Art.instance(node,Art.asset("forage"))
			plot.crop=Art.instance(node,Art.asset("crop"))
		else:
			g.panorama.attach(Art.instance(node,Art.asset("counter",j)),i)
			if i==KITCHEN:open_terrace(node)
			else:plot.work=Art.instance(node,Art.asset("work",j),Vector3(-1.,.51,1.80))
		if i!=FODDER and i!=KITCHEN:
			var spot:=Vector3(-1.029,.082,2.31) if i<5 else Vector3(.772,.969,1.404)
			plot.crate=Art.instance(node,Art.asset("ready",i),spot)
		var h:=1.52 if i<6 else 3.27
		var pos:=Vector3(0,h,1.93 if i<6 else .82)
		var label:=Label3D.new()
		node.add_child(label)
		label.billboard=BaseMaterial3D.BILLBOARD_ENABLED
		label.position=pos
		label.pixel_size=.0076
		label.font_size=32
		label.modulate=Color("#fff4d3")
		label.outline_modulate=Color("#473529")
		label.outline_size=9
		plot.label=label
		plot.star=Art.instance(node,Art.asset("lamp"),Vector3(-1.,1.07,2.21) if i<6 else Vector3(.74,1.68,1.98))
		plot.star.rotation.y=.491
	tick_at=0.
	refresh()
	tick(.001,v.local())

func add_pet(i:int,n:int)->void:
	var area:Node3D=sites[i].node
	var child:=Node3D.new()
	area.add_child(child)
	child.scale=Vector3.ONE*[1.095,.886,.781][n]
	var fur:=Art.instance(child,Art.asset("body",i))
	if n==1:fur.rotation.z=.022
	var face:=Art.instance(child,Art.asset("head",i),Art.NECK[i])
	var a:=Art.instance(child,Art.asset("feet",i,0),Vector3.UP*Art.HIPS[i])
	var b:=Art.instance(child,Art.asset("feet",i,1),Vector3.UP*Art.HIPS[i])
	var love:=Art.instance(child,Art.asset("heart"))
	pets.append({"i":i,"n":n,"animal":child,"face":face,"a":a,"b":b,"heart":love})
	animal(pets.back(),false)

func open_terrace(node:Node3D)->void:
	for side in [-1,1]:
		var guest:=Resident.new()
		node.add_child(guest)
		guest.dress("customer",4 if side==1 else 2)
		guest.position=Vector3(side*1.963,.127,1.696)
		guest.rotation.y=-side*1.753
		guest.expression("smile")
		diners.append(guest)
		var meal:=Art.instance(node,Art.asset("tray"),Vector3(1.04*side,.966,1.431))
		guest.set_meta("meal",meal)
	waiter=Resident.new()
	node.add_child(waiter)
	waiter.dress("seller")
	waiter.regular_uniform(false)
	waiter.set_meta("tray",Art.instance(waiter,Art.asset("tray"),Vector3(.158,.847,.492)))

func refresh()->void:
	for i in sites:
		var plot:Dictionary=sites[i]
		var time:float=data.timers[i]
		plot.star.visible=time==0. and (i!=FODDER or count(i)>0)
		if plot.has("crate"):plot.crate.visible=time==0.
		if i<5:plot.feed.visible=time>0.
		elif i==FODDER:plot.crop.scale.y=maxf(.045,1.-time/DURATION[i])
		elif i!=KITCHEN:plot.work.visible=time>0.
		plot.label.text=NAMES[i]+("  ·  %d с"%ceili(time) if time>0. else "")
	for pet in pets:pet.heart.visible=data.care[pet.i]
	tick_at=.23

func animal(pet:Dictionary,calm:bool)->void:
	var k:int=pet.i
	var n:int=pet.n
	var pace:float=[.7,1.1,.61,.855,1.34][k]
	var phase:float=pace*t+k*2.15+n*2.1
	var en:int=data.lv[k]
	var lane:=float(n)-.5*(en-1)
	var span:=1.324 if en==1 else .441 if en==2 else .248
	var walking:=0. if calm else sin(phase)
	var foot:=sin(t*8.*pace+n)*absf(walking)
	var bob:=.031*absf(foot) if k!=4 else .18*maxf(0.,foot)
	var subject:Node3D=pet.animal
	subject.position=Vector3(lane*1.867+span*cos(phase),.072+bob,.021+.293*sin(phase*.55+n))
	subject.rotation.y=-walking*.892+.21
	pet.a.rotation.x=.417*foot
	pet.b.rotation.x=-.417*foot
	pet.face.rotation.y=.26*sin(phase*1.7)
	pet.face.rotation.x=.052+pow(maxf(0.,cos(phase)),5.)*.698
	pet.heart.position=Vector3(0,Art.NECK[k].y+1.065+.075*cos(phase*3.),0)
	pet.heart.rotation.y=-subject.rotation.y+.495

func serve(calm:bool,dt:float)->void:
	var rest:float=data.timers[KITCHEN]
	var elapsed:float=DURATION[KITCHEN]-rest
	var stage:=0 if rest<0. else 1 if elapsed<3. else 2 if elapsed<7. else 3
	var move:=0. if calm or rest<=0. else sin(elapsed*PI*.571)
	var before:Vector3=waiter.position
	waiter.position=Vector3(-move*.354,.124,.758+absf(move)*.672)
	waiter.rotation.y=-move*1.43
	waiter.get_meta("tray").visible=stage==1 or stage==2
	var distance:=before.distance_to(waiter.position) if last_service>=0 and rest>0. and not calm else .0
	waiter.locomotion(distance/(3.*maxf(dt,.00001)*waiter.scale.z))
	if stage==last_service:return
	last_service=stage
	for i in 2:
		var guest=diners[i]
		guest.get_meta("meal").visible=stage>=i+2
		if not calm and stage==i+2:
			waiter.handoff()
			guest.action(&"Interact")
			guest.expression("joy")

func tick(dt:float,p:Vector3)->void:
	var calm:bool=c.profile.calm
	if not calm:t+=dt
	tick_at-=dt
	if tick_at<=0.:refresh()
	var near:=nearest(p)
	var signs:bool=not g.has_meta("filming") and not v.kit.photo
	for i in sites:
		var plot:Dictionary=sites[i]
		plot.label.visible=signs and (near==i or (near<0 and p.distance_squared_to(plot.at)<39.))
		if not calm and plot.star.visible:plot.star.rotation.z=.72*t
		if not calm and plot.has("work") and plot.work.visible:plot.work.rotation.z=t*1.15
	if zone==2:serve(calm,dt)
	elif not calm:
		for pet in pets:animal(pet,false)
		for i in nursery.babies:nursery.walk(i,t,calm)
