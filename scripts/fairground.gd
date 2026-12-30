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

func grand_price(id:int)->int:return PRIZE[id]*3+180
func batch(id:int,large:bool)->Dictionary:
	if not large:return NEED[id]
	var goods:Dictionary=NEED[id].duplicate()
	for k in goods:goods[k]*=2
	var bonus:int=[7,5,4,3,7][id]
	goods[bonus]=int(goods.get(bonus,0))+3
	return goods
# Staging removes small lots from storage without losing them if the event
# is cancelled. This also frees slots when a full warehouse blocks perfume.
func need(k:int)->int:
	if not data.has("packing"):return 0
	return maxi(0,int(data.packing.need.get(k,0))-int(data.packing.goods.get(k,0)))
func reserve(id:int,large:=false)->void:
	if not c.free or data.id>=0 or data.has("packing") or id<0 or id>=5:return
	data.packing={"id":id,"large":large,"need":batch(id,large).duplicate(),"goods":{}}
	pack()
	g.estate.save()
	if ui.page=="Праздники":ui.rebuild()
func pack()->void:
	if not data.has("packing"):return
	var moved:=false
	for k in data.packing.need:
		var n:=mini(need(k),c.free_for_fair(k))
		if n<=0:continue
		m.goods[k]-=n
		if k==7:m.daylife.move_jars(n,"store","on_square")
		data.packing.goods[k]=int(data.packing.goods.get(k,0))+n
		m.dirty=true
		moved=true
	if moved and ready_for(data.packing.id,data.packing.large):c.announce("Партия собрана   ·   "+str(THEMES[data.packing.id]))
func cancel_reserve()->void:
	if not data.has("packing"):return
	for k in data.packing.goods:
		var n:int=data.packing.goods[k]
		c.refunds[k]=int(c.refunds.get(k,0))+n
		if k==7:m.daylife.move_jars(n,"on_square","refund")
	data.erase("packing")
	c.return_goods()
	g.estate.save()
	if ui.page=="Праздники":ui.rebuild()
func ready_for(id:int,large:=false)->bool:
	if large and not c.free:return false
	if id<0 or id>=5 or c.sector!=4 or data.id>=0 or effect>0:return false
	if id==2 and g.estate.data.stock[6]==0:return false
	if data.has("packing"):
		if id!=data.packing.id or large!=data.packing.large:return false
		for k in data.packing.need:
			if need(k)>0:return false
		return true
	var needs:=batch(id,large)
	for k in needs:
		if c.available(k)<needs[k]:return false
	return true

func menu()->void:
	ui.info("Праздничная площадь   ·   "+c.REGIONS[c.region],28)
	if c.sector<4:ui.info("Откройте пятый участок фермы. Площадь находится справа от фонтана.")
	if data.id>=0:
		var id:int=data.id
		ui.info(("Большой заказ   ·   " if data.get("grand",false) else "")+THEMES[id]+"  ·  "+GOALS[id])
		ui.info("Материалы уже на площади. Постойте на каждой золотой метке около секунды.")
		ui.button(ui.body,"%d/3 · %s"%[data.step+1,TASKS[id][data.step]],route)
		return
	if data.has("packing"):
		var id:int=data.packing.id
		var large:bool=data.packing.large
		ui.info(("Большой заказ   ·   " if large else "")+THEMES[id],31)
		ui.info("Грузчики откладывают товары на площади. Лавки и цеха их не заберут. При отмене остаток вернётся на склад по мере освобождения места.",24)
		var status=ui.info("")
		var start=ui.button(ui.body,"Подготовить праздник   ·   %d монет"%(grand_price(id) if large else PRIZE[id]),launch.bind(id,large))
		ui.task_readouts.append(func():
			if not data.has("packing"):return
			var parts:=PackedStringArray()
			for k in data.packing.need:parts.append("%s   %d/%d"%[m.TYPES[k],data.packing.goods.get(k,0),data.packing.need[k]])
			if id==2:parts.append("Золотая заря %d/1"%g.estate.data.stock[6])
			status.text="\n".join(parts)
			start.disabled=not ready_for(id,large))
		ui.button(ui.body,"Отменить сбор и вернуть товары",cancel_reserve)
		return
	ui.info("Берём только свободные товары со склада. После подготовки в трёх точках пройдёт праздник. За первую победу каждого вида в регионе +3 💎.")
	if c.free:
		ui.info("Городские заказы требуют двойную партию и ещё три товара. Награда больше, три этапа подготовки сохраняются.",24)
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

		if c.free:
			ui.button(ui.body,"Копить для праздника",reserve.bind(id,false))
			var big=ui.button(ui.body,"",launch.bind(id,true))
			ui.task_readouts.append(func():
				var parts:=PackedStringArray()
				var bill:=batch(id,true)
				for k in bill:parts.append("%s %d/%d"%[m.TYPES[k],c.available(k),bill[k]])
				if id==2:parts.append("Золотая заря %d/1"%g.estate.data.stock[6])
				big.text="Большой заказ города   ·   %d монет\n"%grand_price(id)+"   ·   ".join(parts)
				big.disabled=not ready_for(id,true))
			ui.button(ui.body,"Копить для большого заказа",reserve.bind(id,true))

func launch(id:int,large:=false)->void:
	if not ready_for(id,large):return
	data.grand=large
	var bill:=batch(id,large)
	for k in bill:
		if not data.has("packing"):m.goods[k]-=bill[k]
		if k==7:m.daylife.move_jars(bill[k],"on_square" if data.has("packing") else "store","")
		m.record_use(k,"праздник")
	data.erase("packing")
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
		var grand:bool=data.get("grand",false)
		var gold:int=grand_price(id) if grand else PRIZE[id]
		m.change_money(gold)
		c.on_revenue(gold)
		c.record_stat(6,gold)
		c.trail_event("party")
		c.trail_event(c.guild.Book.KIND[id])
		if grand:
			c.trail_event("grand")
			c.change_gems(2)
		c.focus=Vector3.INF
		m.audio.cue("win")
		c.announce(THEMES[id]+" · +%d монет"%gold+(" · +2 💎" if grand else ""))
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
	if data.get("grand",false) and (data.id>=0 or effect>0.):
		for x in [-2.9,2.9]:
			a.rod(Vector3(x,0,-2.5),Vector3(x,3.54,-2.5),.084,Art.GOLD)
			a.orb(Vector3(x,3.66,-2.5),.43,.43,.43,Art.GOLD)
			for i in 6:
				a.orb(Vector3(x+.31*sin(i*1.6),2.+.24*i,-2.24+.22*cos(i*1.6)),.46,.57,.46,Art.GOLD if i%2 else col)
		for j in 17:
			a.orb(Vector3((j-8)*.35,3.2+.004*pow(j-8,2),-2.5),.14,.20,.14,Art.PALE if j%2 else Art.GOLD)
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
		pack()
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
