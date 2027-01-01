extends Node3D
const A=preload("res://scripts/riverside.gd")
const Person=preload("res://scripts/character_visual.gd")
const NAMES:=["Лада","Даня","Аня","Лука","Мила","Марк","Тома","Илья"]
const HOMES:=["Дом Лады","Дом Луки","Кафе у воды","Ателье","Цветочный рынок","Дом рыбака"]
const POS:=[Vector3(-12,0,-7.75),Vector3(-12.15,0,1.34),Vector3(-1.11,0,-7.63),Vector3(5.5,0,-7.68),Vector3(12.32,0,-7.59),Vector3(11.9,0,1.85)]
const CHAT:=["Видишь поплавок? Подсекай, когда он нырнёт!","Я отнесу чай на площадь. Там всегда людно к полудню.","У меня в ателье появились новые ботинки.","К вечеру я всегда возвращаюсь через южный мост.","В ресторане готовят свежую рыбу. Загляни туда!","На берегу созрели ягоды для чая.","Мне нравится, когда между домами остаются лужайки.","От северного моста отлично видно водопад."]
const JOBS:=[2,4,3,4,5,2,3,5]
var v
var d:Dictionary
var people:=[]
var birds:=[]
var stones:=[]
var berries:=[]
var buildings:=[]
var bobber:MeshInstance3D
var water:ShaderMaterial
var bit:=0.
var line:=false
var cast_at:=Vector3.ZERO
var town:Dictionary
var chat:=-1
var last_slot:=-1
var grid:=AStarGrid2D.new()
func setup(valley)->void:
	v=valley
	d=v.data
	town=d.get("village",{})
	d.village=town
	town.merge({"clock":38.,"catch":0,"chats":[0,0,0,0,0,0,0,0],"berries":[0.,0.,0.,0.],"errands":[-1,-1,-1,-1,-1,-1,-1,-1],"orders":0})
	for key in ["hearts","gifts","greeted","tokens"]:
		if town.has(key):continue
		var values:=[]
		for i in 8:
			match key:
				"hearts":values.append(mini(4,town.chats[i]))
				"gifts":values.append(0)
				"greeted":values.append(-1)
				"tokens":values.append(false)
		town[key]=values
func clear_map()->void:
	people.clear()
	buildings.clear()
	birds.clear()
	stones.clear()
	berries.clear()
	line=false
	water=null
	for n in get_children():
		remove_child(n)
		n.queue_free()
func build()->void:
	for i in 6:
		var at:Vector3=v.site("village"+str(i),POS[i],Vector2(4.48,3.98),HOMES[i])
		buildings.append(at)
		var a:=A.new()
		a.cottage(i)
		v.g.panorama.attach(A.instance(self,a.finish(),at),i)
		A.wall(self,at,4.16,3.54)
	var square:=A.new()
	square.soft(Vector3(5.25,.04,-1.34),4.3,.074,2.4,.4,Color("#ebc581"))
	for j in 2:
		var x:=4.01+2.49*j
		square.shape("post",Vector3(x,.51,-1.36),Vector3(.1,1.01,.1),A.BEAM)
		square.shape("post",Vector3(x,.72,-1.36),Vector3(1.02,.12,1.02),A.DAWN)
		square.orb(Vector3(x,1.71,-1.36),1.81,.69,1.81,A.RUBY if j else A.MINT)
		square.orb(Vector3(x,2.07,-1.36),.17,.23,.17,A.DAWN)
		for s in [-1,1]:
			square.soft(Vector3(x,.25,-1.36+.77*s),.61,.45,.39,.07,A.WOOD)
		A.wall(self,Vector3(x,0,-1.36),.99,1.85)
	A.instance(self,square.finish())
	river()
	for i in 4:
		var p:Vector3=[Vector3(-4.1,0,1.75),Vector3(-4.13,0,8.17),Vector3(-9.02,0,-5.24),Vector3(-9.4,0,8.91)][i]
		var plant:=A.new()
		plant.orb(Vector3.UP*.43,1.15,.88,1.2,A.LEAF)
		for j in 9:plant.orb(Vector3(cos(j*2.4)*.36,.74+sin(j)*.123,sin(j*2.4)*.4),.192,.21,.19,A.RUBY)
		berries.append(A.instance(self,plant.finish(),p))
		berries[-1].visible=town.berries[i]<=0.
	grid.region=Rect2i(-37,-27,75,55)
	grid.cell_size=Vector2(.5,.5)
	grid.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	for x in range(-37,38):
		for z in range(-27,28):
			var p:=Vector2(x*.5,z*.5)
			var solid:=absf(p.x-A.BANK)<2. and absf(p.y-A.CROSS[0])>1. and absf(p.y-A.CROSS[1])>1.
			for at in buildings:
				if absf(at.x-p.x)<2.43 and absf(at.z-p.y)<2.05:solid=true
			if absf(p.y+1.36)<1.36 and (absf(p.x-4.01)<.88 or absf(p.x-6.50)<.88):solid=true
			grid.set_point_solid(Vector2i(x,z),solid)
	for i in 8:
		var person:=Person.new()
		add_child(person)
		person.dress("customer",(i*5+1)%12)
		person.position=door([0,5,1,1,5,0,0,5][i])+Vector3(.62*(i%3-1),0,.38*(i%2))
		people.append({"node":person,"path":PackedVector2Array(),"pause":0.,"phase":-1})
	last_slot=-1
func river()->void:
	var pool:=MeshInstance3D.new()
	pool.mesh=PlaneMesh.new()
	pool.mesh.size=Vector2(3.55,33)
	add_child(pool)
	pool.position=Vector3(A.BANK,-.121,2.)
	water=ShaderMaterial.new()
	water.shader=preload("res://shaders/mirror_pool.gdshader")
	water.set_shader_parameter("wetness",.98)
	pool.material_override=water
	var a:=A.new()
	for i in 9:
		var p:=Vector3(A.BANK+(i-4)*.53,.61+.13*sin(i),-11.92)
		a.orb(p,1.65,3.58+cos(i),1.85,Color("#8d9996"))
		if i<2 or i>6:a.orb(p+Vector3.UP*1.52,1.36,1.34,1.7,A.LEAF)
		else:
			a.soft(p+Vector3(0,.29,.97),.61,2.51,.21,.09,Color("#5ecdd6"),Vector3(-.14,0,0))
			a.orb(p+Vector3(0,1.46,.75),.7,.54,.91,Color("#9be1dd"))
	for i in 17:
		var pos:=Vector3(A.BANK+sin(i*2.78)*1.17,.08,-10.67+.34*cos(i))
		var splash:=A.new()
		splash.orb(Vector3.ZERO,.32,.36,.53,Color("#ecfffa"))
		stones.append(A.instance(self,splash.finish(),pos))
	A.instance(self,a.finish())
	var duck:=A.new()
	duck.duck()
	var mesh:=duck.finish()
	for i in 5:
		var b:=A.instance(self,mesh)
		if i%3:b.scale=Vector3.ONE*.62
		birds.append(b)
	var float_art:=A.new()
	float_art.orb(Vector3.ZERO,.21,.29,.21,A.RUBY)
	float_art.orb(Vector3.UP*.055,.23,.066,.23,A.DAWN)
	float_art.rod(Vector3.ZERO,Vector3.UP*.35,.055,A.SAFFRON)
	for i in 11:
		var ang:=TAU*i/11.
		float_art.shape("box",Vector3(.49*cos(ang),0,.49*sin(ang)),Vector3(.043,.056,.19),A.DAWN,Vector3(0,-ang,0))
	bobber=A.instance(self,float_art.finish())
	bobber.hide()
func project(p:Vector3)->Vector3:
	if absf(p.x-A.BANK)<2.63:p.z=maxf(-10.1,p.z)
	if absf(p.x-A.BANK)<1.91 and absf(p.z-A.CROSS[0])>1.1 and absf(p.z-A.CROSS[1])>1.1:
		if absf(p.z-A.CROSS[0])<1.46:p.z=A.CROSS[0]+signf(p.z-A.CROSS[0])*1.1
		elif absf(p.z-A.CROSS[1])<1.46:p.z=A.CROSS[1]+signf(p.z-A.CROSS[1])*1.1
		else:p.x=A.BANK+(-1.91 if p.x<A.BANK else 1.91)
	return p
func door(i:int)->Vector3:return buildings[i]+Vector3(0,0,2.63)
func clock()->float:return fmod(town.clock,240.)
func time_label()->String:
	var z:=int(clock()*6)
	return "%02d∶%02d  ·  Рыба %d  ·  Ягоды %d"%[z/60,z%60,d.fish,d.forage]
func waypoint(i:int,slot:int)->Vector3:
	match slot:
		0:return door([0,5,1,1,5,0,0,5][i])
		1:return door(2 if i%2 else 4)
		2:return door(JOBS[i])
		3:return Vector3(2.+1.06*i,0,.65)
		_:return Vector3(-3.52+(i%2)*1.16,0,2.34+1.84*(i/2))
func tick(dt:float,p:Vector3)->void:
	town.clock+=dt
	var t:=clock()
	var slot:=0 if t<59. or t>=213. else (1 if t<90. else (2 if t<138. else (3 if t<172. else 4)))
	for i in 8:
		var ch:Dictionary=people[i]
		var n=ch.node
		var stage:int=slot
		if ch.phase!=stage:
			ch.phase=stage
			var start:=Vector2(n.position.x,n.position.z)
			var goal:=waypoint(i,stage)+Vector3((i%3-1)*.52,0,.48*(i%2))
			ch.path=grid.get_point_path(Vector2i((start*2.).round()),Vector2i((Vector2(goal.x,goal.z)*2.).round()),true)
		ch.pause-=dt
		if ch.pause>0 or ch.path.is_empty():
			n.locomotion(0.)
			continue
		# A path node within reach must not add an extra stride in place.
		var step:=Vector3.ZERO
		while not ch.path.is_empty():
			step=Vector3(ch.path[0].x,0,ch.path[0].y)-n.position
			if step.length()>=.10:break
			ch.path.remove_at(0)
			step=Vector3.ZERO
		if not step.is_zero_approx():
			step=step.limit_length(dt*(1.46+.062*i))
			n.position+=step
			n.rotation.y=lerp_angle(n.rotation.y,atan2(step.x,step.z),.22)
		n.locomotion(step.length()/(3.*maxf(dt,.00001)*n.scale.z))
		if ch.path.is_empty():n.action(&"Interact")
	for i in 4:
		town.berries[i]=maxf(0.,town.berries[i]-dt)
		berries[i].visible=town.berries[i]<=0.
	if line:
		bit-=dt
		if p.distance_to(cast_at)>1.52 or bit< -2.6:
			reset_cast()
			v.e.say("Рыба сорвалась. Забросьте ещё раз.")
		elif bit<=0. and bit+dt>0.:
			v.m.audio.cue("pick")
			v.e.say("Клюёт! Нажмите «Подсечь»",2.5)
func animate(dt:float)->void:
	var t:float=v.frame_t
	water.set_shader_parameter("hero",v.g.player.position)
	water.set_shader_parameter("water_time",t)
	for i in stones.size():stones[i].position.y=.016+.285*absf(sin(t*4.77+i*3.1))
	for i in birds.size():
		var a:=t*.42-i*.57
		var z:=1.01 if i<3 else -7.65
		birds[i].position=Vector3(A.BANK+.89*sin(a),.046+.023*sin(a*7.),z+1.86*cos(a))
		birds[i].rotation.y=atan2(.89*cos(a),-1.86*sin(a))
	if line:
		bobber.position.y=.045+.052*sin(4*t)
		bobber.scale=Vector3.ONE*(1.36+.22*sin(t*16.) if bit<=0. else .71)
func near(p:Vector3)->int:
	for i in 6:
		if door(i).distance_to(p)<1.75:return i
	return -1
func neighbor(p:Vector3)->int:
	var closest:=1.88
	var index:=-1
	for i in people.size():
		var length:float=people[i].node.position.distance_to(p)
		if length<closest:
			index=i
			closest=length
	return index
func berry(p:Vector3)->int:
	for i in 4:
		if berries[i].visible and berries[i].position.distance_to(p)<1.17:return i
	return -1
func waterside(p:Vector3)->bool:return absf(p.x-A.BANK)<3.15 and p.z> -9.83
func prompt(p:Vector3)->String:
	if line:return "Подсечь!" if bit<=0 else "Ждать клёва"
	if berry(p)>=0:return "Взять ягоды"
	if waterside(p):return "Забросить"
	var id:=near(p)
	if id in [2,3,4]:return ["Кафе","В ателье","Рынок"][id-2]
	var who:=neighbor(p)
	if who>=0:return "Привет · "+NAMES[who]
	return "Жители"
func reset_cast()->void:
	bobber.hide()
	line=false
func use(p:Vector3)->void:
	if line and p.distance_to(cast_at)>1.52:reset_cast()
	if line:
		if bit>0.:
			v.e.say("Поплавок пока стоит. Подождите.")
			return
		reset_cast()
		d.fish+=1
		town.catch+=1
		v.increase("fish")
		v.c.trail_event("fish")
		v.g.player.body.action(&"Cheer")
		v.e.say(["Окунь","Карась","Форель"][int(town.catch)%3]+"  ·  На кухню или на рынок")
		v.m.audio.cue("coin")
	elif berry(p)>=0:
		var picked:=berry(p)
		town.berries[picked]=24.
		berries[picked].hide()
		d.forage+=2
		v.e.say("Лесные ягоды +2")
		v.g.player.body.handoff()
	elif waterside(p):
		line=true
		bit=1.43+.4*(int(town.catch)%4)
		cast_at=p
		var at:=Vector3(A.BANK,.05,p.z)
		for z in A.CROSS:
			if absf(at.z-z)<1.84:at.z=z+2.05
		bobber.position=at
		bobber.show()
		v.g.player.body.handoff()
		v.e.say("Дождитесь всплеска и подсеките")
	elif near(p)==3:v.ui.show_page("Ателье")
	elif near(p) in [2,4]:v.ui.show_page("Местный рынок")
	else:
		var id:=neighbor(p)
		if id<0:v.ui.show_page("Встречи")
		else:talk(id)
	v.e.save()
func talk(id:int)->void:
	if id<0 or id>=people.size():return
	var ch=people[id]
	if ch.node.position.distance_to(v.local())>2.65:
		v.find_resident(id)
		return
	ch.pause=5.
	ch.node.rotation.y=atan2(v.local().x-ch.node.position.x,v.local().z-ch.node.position.z)
	ch.node.action(&"Cheer")
	v.g.player.body.action(&"Interact")
	v.roll()
	greet(id)
	if str(town.errands[id])!=v.data.tasks.day:
		v.increase("friend")
		town.errands[id]=v.data.tasks.day
		v.m.change_money(4)
	if v.ui.modal.visible and v.ui.page=="Знакомства":v.ui.rebuild()
	else:v.ui.close()
	v.e.say(NAMES[id]+"   ·   %d/5   "%town.hearts[id]+CHAT[id],4.7)
	v.e.save()
func sale(key:String,price:int)->void:
	if d[key]<1 or near(v.local()) not in [2,4]:return
	d[key]-=1
	town.orders+=1
	v.m.change_money(price)
	v.m.audio.cue("coin")
	v.e.save()
	v.ui.rebuild()
func menu(page:String)->void:
	if page=="Знакомства":
		friendship()
	elif page=="Встречи":
		if v.zone!=0:
			v.ui.primary17("Поехать в Речную слободу",v.start.bind(0))
			return
		v.ui.tip17("Речная слобода   ·   "+time_label(),"Выберите жителя. Стрелка покажет, где он сейчас. Выполняйте просьбы, чтобы получить подарок за дружбу.","valley")
		for i in people.size():
			var row:=HBoxContainer.new()
			row.add_theme_constant_override("separation",10)
			v.ui.body.add_child(row)
			var action:String="Поговорить" if beside(i) else "Найти"
			var contact:Button=v.ui.button(row,NAMES[i]+"   ·   "+action,talk.bind(i))
			contact.name="Visit"+str(i)
			contact.size_flags_horizontal=Control.SIZE_EXPAND_FILL
			v.ui.Paper.skin(contact,v.ui.Paper.PALE,v.ui.Paper.LINE,v.ui.Paper.INK)
			var note:Button=v.ui.button(row,"Просьбы   ·   %d/3"%town.gifts[i],profile.bind(i))
			note.name="Story"+str(i)
			note.custom_minimum_size.x=331
			v.ui.Paper.skin(note,Color("#e1efd9"),Color("#acd2a8"),v.ui.Paper.INK)
		v.ui.info("Здания   ·   Показать дорогу",29)
		for i in [4,2,3,0,1,5]:v.option(HOMES[i]+"   ·   "+str(ceili(door(i).distance_to(v.local())))+" м",v.aim.bind(door(i)))
	else:
		var shop:=near(v.local())
		if shop==2:
			v.ui.info("Кафе у воды   ·   Соберите свежие продукты для повара")
			v.option("Рыбный обед  ·  1 рыба и 1 порция ягод → 42 монеты",lunch,d.fish>0 and d.forage>0)
		else:v.ui.info("Рынок   ·   Рыба %d   ·   Ягоды %d"%[d.fish,d.forage])
		v.option("Сдать рыбу   ·   +15 монет",sale.bind("fish",15),d.fish>0)
		v.option("Сдать ягоды   ·   +6 монет",sale.bind("forage",6),d.forage>0)
		v.option("Посмотреть карту",v.ui.show_page.bind("Встречи"))
func lunch()->void:
	if d.fish<1 or d.forage<1 or near(v.local())!=2:return
	d.forage-=1
	sale("fish",42)

# Affinity is earned in play. The existing once-per-calendar-day pocket
# money remains separate, so greetings can never be farmed by repeated taps.
const ROLES:=["Повар","Садовник","Портниха","Торговец","Рыбачка","Пекарь","Ткачиха","Смотритель моста"]
const TOKENS:=["Семейный рецепт","Лейка из меди","Алая лента","Старинные весы","Перламутровый крючок","Форма для хлеба","Коврик с маками","Фонарик у моста"]
const REQUESTS:=[[0,1,6],[14,15,16],[2,4,14],[1,7,10],[13,10,6],[1,0,8],[4,2,3],[14,13,9]]
const TALES:=[
	["Бабушка записала рецепт пирога на салфетке. Дождь смыл последнюю строчку.","Добавлю молоко и взобью яйцо. Кажется, теперь узнаю аромат!","Мы раздали пирог у моста. Даже крошки ушли уткам."],
	["Сажаю кусты там, где весной затопило берег. Самые крепкие побеги растут у воды.","Под ягодами проклюнулись первые семена. Оставлю просвет для солнца.","Теперь вдоль реки цветёт целая дорожка. Моя лейка пригодится тебе."],
	["Шью костюм для праздника. По вечерам на площади прохладно, ищу мягкую подкладку.","Пух и шерсть прекрасно сочетаются. Чем бы покрасить ленту?","Ягодная краска дала глубокий алый цвет. Возьми ленту на память!"],
	["Первую лавку я открыл на старой телеге. На ней остался крючок для корзины.","Сделал новую витрину. Самое трудное — собрать утренний набор для путешественников.","Путники возвращаются за корзинкой с завтраком. Научить тебя взвешивать сыр?"],
	["Хочу вернуть форель к водопаду. Ищу место, где вода прохладнее.","Я отметила заводь у моста. От горячего чая на рассвете теплеют руки.","В заводи целая стайка мальков! Теперь рыбачу ниже по течению."],
	["Мечтаю, чтобы весь посёлок просыпался от запаха свежего хлеба.","Тесто поднялось, осталась начинка. У Лады припасено кое-что сладкое.","В шесть утра перед пекарней уже стояла очередь. Первый каравай для тебя!"],
	["На старом гобелене бабушки выцвели облака. Хочу вплести в них белый пух.","Новая пряжа почти готова. Для мягкости я вымачиваю нити в козьем молоке.","Получилось как на утреннем небе! Этот маленький коврик я соткала для тебя."],
	["Когда туман застилает реку, гости теряют поворот к мосту. Нужен маячок.","Нашёл старый фонарь в рыбацкой сети. Осталось зажечь его на закате.","Теперь и в тумане виден путь домой. Запасной фонарь оставлю тебе."]]
func friend_day()->int:
	return floori(town.clock/240.)
func beside(id:int)->bool:
	return v.zone==0 and id>=0 and id<people.size() and people[id].node.position.distance_to(v.local())<=2.65
func unlock(id:int)->void:
	if town.hearts[id]<5 or town.tokens[id]:return
	town.tokens[id]=true
	v.c.change_gems(2)
	v.m.audio.cue("coin")
func profile(id:int)->void:
	if v.zone!=0 or id<0 or id>=8:return
	chat=id
	v.ui.show_page("Знакомства")
	v.ui.scroll.scroll_vertical=0
func greet(id:int)->void:
	if town.greeted[id]==friend_day():return
	town.greeted[id]=friend_day()
	town.chats[id]+=1
	town.hearts[id]=mini(5,town.hearts[id]+1)
	v.shift.event("friend")
	unlock(id)
func gift(id:int,expected:int)->void:
	if not beside(id) or expected!=town.gifts[id] or expected>=3 or town.chats[id]<1:return
	var k:int=REQUESTS[id][expected]
	if v.ranch.stock(k)<1:return
	v.ranch.spend(k,1)
	town.gifts[id]+=1
	town.hearts[id]=mini(5,town.hearts[id]+1)
	unlock(id)
	v.g.player.body.handoff()
	people[id].node.action(&"Cheer")
	people[id].pause=4.
	v.m.audio.cue("pick")
	v.e.save()
	v.ui.rebuild()
func friendship()->void:
	if v.zone!=0 or people.size()!=8:return
	v.ui.info("Памятные подарки   ·   %d/8"%town.tokens.count(true),28)
	if chat>=0:
		var id:=chat
		var stage:int=town.gifts[id]
		var close:=beside(id)
		v.ui.info("%s   ·   %s   ·   Дружба %d/5"%[NAMES[id],ROLES[id],town.hearts[id]],28)
		v.ui.info(TALES[id][mini(2,stage)],25)
		if town.tokens[id]:v.ui.info("На память   ·   "+TOKENS[id]+"   ·   Получено 2 кристалла",24)
		else:v.ui.info("Раз в игровой день разговор даёт +1 дружбы. Помогайте соседям и получайте памятные подарки за 5 очков дружбы.",23)
		var visited:bool=town.greeted[id]==friend_day()
		v.option(("Поговорить" if not visited else "Уже говорили сегодня") if close else "Найти   ·   "+NAMES[id],talk.bind(id),not visited or not close)
		if stage<3:
			var k:int=REQUESTS[id][stage]
			var qty:int=v.ranch.stock(k)
			v.ui.info("Просьба %d из 3   ·   %s   %d/1"%[stage+1,v.ranch.item(k),qty],24)
			var label:="Передать   ·   +1 дружбы"
			if not close:label="Подойдите к жителю"
			elif town.chats[id]<1:label="Сначала познакомьтесь"
			elif town.hearts[id]>=5:label="Выполнить просьбу   ·   Дружба 5/5"
			v.option(label,gift.bind(id,stage),close and qty>0 and town.chats[id]>0)
		else:v.ui.info("Все три просьбы выполнены",24)
	v.ui.info("Жители Речной слободы",26)
	for i in 8:
		var note:String=TOKENS[i] if town.tokens[i] else "Просьбы %d/3"%town.gifts[i]
		v.option("%s   ·   %s   ·   %d/5\n%s"%[NAMES[i],ROLES[i],town.hearts[i],note],profile.bind(i))
	if v.ui.trail.is_empty() or v.ui.trail.back().name!="Встречи":
		v.option("Жители и лавки",v.ui.show_page.bind("Встречи"))
