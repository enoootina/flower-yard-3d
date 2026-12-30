extends Node3D
## A side order uses the free part of warehouse stock only, then plays out in the square.
const Art=preload("res://scripts/heirloom.gd")
const Sakura=preload("res://scripts/hanami_art.gd")
const Guest=preload("res://scripts/character_visual.gd")
const SITE:=Vector3(31.2,0,-5.7)
const THEMES:=["Свадьба","День рождения","Цветочная выставка","Новогодняя ярмарка","Праздник мёда"]
const GOALS:=["Соберите букеты для арки и украсьте столы.","Сложите сладости и букеты в подарочные коробки.","Выведите Золотую зарю в японском саду и подготовьте витрину.","Заполните прилавки ярмарки и украсьте ёлку.","Подготовьте дегустацию двух видов мёда."]
const NEED:=[{3:5,1:4},{4:4,3:2},{0:4,1:4,2:4},{4:3,7:2},{5:4,6:3}]
const COLORS:=["#ec8eab","#f17847","#9756c7","#da374c","#f2aa24"]
const PRIZE:=[340,370,700,560,540]
const TASKS:=[["Украсить арку","Накрыть столы","Встретить гостей"],["Упаковать подарки","Развесить шары","Зажечь свечи"],["Выставить сорта","Открыть стенд","Пригласить жюри"],["Развесить гирлянды","Зажечь ёлку","Открыть ярмарку"],["Открыть банки","Накрыть столы","Начать дегустацию"]]
const SPOTS:=[Vector3(-2.3,0,-.8),Vector3(2.24,0,-.8),Vector3(0,0,1.8)]
var g
var m
var c
var ui
var data:Dictionary
var venue:Node3D
var party:Array=[]
var streamers:Array=[]
var elapsed:=0.
var effect:=0.
var touch:=0.
var next_scan:=0.
var sign:Label3D
var arrow:MeshInstance3D
var current_key:=""

func setup(game)->void:
	g=game
	g.add_child(self)
	position=SITE
	m=g.market
	c=m.campaign
	ui=m.region_menu
	data=m.daylife.state.get("parties",{"id":-1,"step":0,"wins":[0,0,0,0,0]})
	m.daylife.state.parties=data
	if not c.profile.has("party_cups"):c.profile["party_cups"]=[0,0,0,0,0]
	refresh_stage()

func ready_for(id:int)->bool:
	if id<0 or id>=5 or c.sector!=4 or data.id>=0 or effect>0:return false
	if id==2 and g.estate.data.stock[6]==0:return false
	for k in NEED[id]:
		if c.available(k)<NEED[id][k]:return false
	return true

func menu()->void:
	ui.info("Праздничная площадь   ·   "+c.REGIONS[c.region],28)
	if c.sector<4:ui.info("Откройте пятый участок фермы. Площадь находится справа от фонтана.")
	if data.id>=0:
		var id:int=data.id
		ui.info(THEMES[id]+"  ·  "+GOALS[id])
		ui.info("Материалы уже на площади. Постойте на каждой золотой метке около секунды.")
		ui.button(ui.body,"%d/3 · %s"%[data.step+1,TASKS[id][data.step]],route)
		return
	ui.info("Берём только свободные товары со склада. После подготовки в трёх точках пройдёт праздник. За первую победу каждого вида в регионе +3 💎.")
	if c.sector==4:ui.button(ui.body,"Показать площадь",ui.mark.bind(SITE+Vector3.BACK*2.7))
	for n in 5:
		var id:int=n
		ui.info(THEMES[id]+"  ·  "+str(data.wins[id])+" проведено",29)
		ui.info(GOALS[id] if c.region==0 or id==2 else "Соберите местные товары для праздника.")
		var recipe:Label=ui.info("")
		var start:Button=ui.button(ui.body,"",launch.bind(id))
		ui.task_readouts.append(func():
			var items:=PackedStringArray()
			for k in NEED[id]:items.append("%s %d/%d"%[m.TYPES[k],c.available(k),NEED[id][k]])
			if id==2:items.append("Золотая заря %d/1"%g.estate.data.stock[6])
			recipe.text="   ·   ".join(items)
			start.disabled=not ready_for(id)
			start.text="Гости на площади" if effect>0. else ("Подготовить праздник  ·  награда "+str(PRIZE[id])+" монет"))

func launch(id:int)->void:
	if not ready_for(id):return
	for k in NEED[id]:
		m.goods[k]-=NEED[id][k]
		if k==7:m.daylife.move_jars(NEED[id][k],"store","")
		m.record_use(k,"праздник")
	if id==2:g.estate.data.stock[6]-=1
	data.id=id
	data.step=0
	refresh_stage()
	route()
	g.estate.save()

func route()->void:
	if data.id<0:return
	ui.mark(SITE+SPOTS[data.step])
	c.announce(TASKS[data.id][data.step]+" · идите к метке")
func advance()->void:
	if data.id<0:return
	touch=0
	var id:int=data.id
	data.step+=1
	m.audio.cue("wrap")
	if data.step<3:
		c.focus=SITE+SPOTS[data.step]
		c.announce(TASKS[id][data.step])
	else:
		data.wins[id]+=1
		c.profile.party_cups[id]+=1
		if data.wins[id]==1:c.change_gems(3)
		m.change_money(PRIZE[id])
		c.on_revenue(PRIZE[id])
		c.record_stat(6,PRIZE[id])
		c.focus=Vector3.INF
		m.audio.cue("win")
		c.announce(THEMES[id]+" · +%d монет"%PRIZE[id])
		data.last=id
		data.id=-1
		data.step=0
		effect=15.
	refresh_stage()
	g.estate.save()

func decor(id:int,stage:int)->Mesh:
	var a=Art.new()
	var col:=Color(COLORS[id])
	a.soft(Vector3(0,.09,-2.14),6.53,.145,2.77,.25,Color("#d49c66"))
	a.soft(Vector3(0,.174,-2.08),6.22,.033,2.45,.16,col.lightened(.42))
	for x in [-3.1,3.1]:
		for z in [-3.5,2.74]:
			var p:=Vector3(x,.02,z)
			a.rod(p,p+Vector3.UP*2.85,.128,Art.WOOD)
			a.orb(p+Vector3.UP*2.91,.32,.41,.32,Art.GOLD)
			a.soft(p+Vector3.UP*.15,.42,.3,.44,.07,Art.DARK)
		a.rod(Vector3(x,2.77,-3.49),Vector3(x,2.41,-.38),.044,Art.DARK)
		a.rod(Vector3(x,2.77,2.72),Vector3(x,2.41,-.38),.044,Art.DARK)
		for j in 10:
			var z:float=-3.25+j*.62
			a.orb(Vector3(x,2.32+.113*absf(z+.38),z),.19,.25,.19,Art.PALE if j%2 else col)
	for i in 12:
		var x:float=(i-5.5)*.51
		a.soft(Vector3(x,2.55+.035*x*x,-3.36),.46,.53,.114,.046,col if i%2 else Art.PALE,Vector3(0,0,.13*x))
	if stage>0:
		if id==3:
			for i in 4:
				a.orb(Vector3(0,.71+i*.53,-2.57),2.3-.42*i,1.78,2.3-.42*i,Color("#26735f").lightened(.05*i))
				for j in 8:a.orb(Vector3(cos(j*.78)*(1.12-.21*i),.76+i*.53,-2.57+sin(j*.78)*(1.12-.21*i)),.2,.23,.2,col if j%2 else Art.GOLD)
			a.orb(Vector3(0,3.24,-2.57),.47,.5,.5,Art.GOLD)
		else:
			for x in [-1,1]:
				a.rod(Vector3(x*1.6,.1,-2.55),Vector3(x*1.6,2.,-2.55),.18,Art.PALE)
				a.rod(Vector3(x*1.6,2.,-2.55),Vector3(0,2.8,-2.55),.18,Art.PALE)
			for i in 13:
				var p:=Vector3((i-6)*.278,2.81-absf(i-6)*.126,-2.46)
				if id==1:a.orb(p,.49,.59,.56,col if i%2 else Art.GOLD)
				else:a.rosette(i%3 if id!=0 else 0,p,.64)
	if stage>1:
		for x in [-2.49,2.49]:
			a.soft(Vector3(x,.39,.68),1.31,.78,1.86,.13,Art.PALE)
			a.soft(Vector3(x,.78,.68),1.4,.15,1.94,.08,col)
			for i in 3:
				var p:=Vector3(x,.89,i*.47+.19)
				if id==1:
					a.soft(p+Vector3.UP*.18,.4,.36,.38,.04,col.lightened(.08*i))
					a.soft(p+Vector3.UP*.19,.095,.43,.42,.01,Art.PALE)
				elif id in [0,2]:a.rosette(i,p+Vector3.UP*.15,.61,true)
				else:a.preserve(0,5 if id==4 else 4,p,.76)
	return a.finish()

func refresh_stage()->void:
	var key:="%d-%d-%d-%s"%[c.sector,data.id,data.step,effect>0]
	if key==current_key:return
	current_key=key
	party.clear()
	streamers.clear()
	if venue:venue.queue_free()
	venue=null
	if c.sector<4:return
	venue=Node3D.new()
	add_child(venue)
	var id:int=data.last if effect>0. else maxi(0,data.id)
	Art.instance(venue,decor(id,3 if effect>0 else data.step))
	if data.id>=0:
		sign=Label3D.new()
		venue.add_child(sign)
		sign.text=TASKS[id][data.step]
		sign.position=SPOTS[data.step]+Vector3.UP*1.84
		sign.billboard=BaseMaterial3D.BILLBOARD_ENABLED
		sign.no_depth_test=true
		sign.font_size=29
		sign.pixel_size=.0073
		var disc:=Art.new()
		for i in 14:disc.orb(Vector3(.81*cos(i*TAU/14.),.12,.81*sin(i*TAU/14.)),.24,.09,.24,Art.GOLD)
		arrow=Art.instance(venue,disc.finish(),SPOTS[data.step])
	if effect>0:
		for i in 8:
			var guest:=Guest.new()
			venue.add_child(guest)
			guest.dress("customer",i)
			guest.position=Vector3((i%4-1.5)*1.14,.2 if i<4 else .06,-1.92 if i<4 else .47)
			guest.rotation.y=.3*(1.5-i%4)
			guest.action(&"Cheer")
			guest.expression("joy")
			party.append(guest)
		if not c.profile.calm:
			var strip:=Art.new()
			strip.soft(Vector3.ZERO,.088,.145,.042,.008,Color(COLORS[id]).lightened(.28))
			var confetti:=strip.finish()
			for i in 34:streamers.append(Art.instance(venue,confetti))

func tick(dt:float)->void:
	elapsed+=dt
	next_scan-=dt
	if next_scan<=0:
		next_scan=.46
		refresh_stage()
	if not venue:return
	if data.id>=0:
		if not c.profile.calm:arrow.rotation.y=elapsed
		if g.player.position.distance_to(SITE+SPOTS[data.step])<1.12 and not m.hud.modal_open():
			touch+=dt
			if touch>=.84:advance()
		else:touch=0.
	if effect>0:
		effect=maxf(0.,effect-dt)
		if effect<=0:
			refresh_stage()
			return
		for i in party.size():
			var actor=party[i]
			if not c.profile.calm:
				actor.rotation.y=.38*sin(elapsed*3.+i)
				if fmod(elapsed+i*.43,2.61)<dt:actor.action(&"Cheer")
		for i in streamers.size():
			var item=streamers[i]
			item.position=Vector3(2.6*sin(i*8.46+elapsed*.45),4.-fmod(elapsed*1.26+i*.86,3.92),-.6+1.98*cos(i*2.4))
			item.rotation=Vector3(i+elapsed*2.,elapsed+i*1.5,.9)
