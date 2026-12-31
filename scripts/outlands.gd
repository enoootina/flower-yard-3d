extends Node3D
## The three districts share a ledger, never a scene. Time only advances
## through Valley.passive. A road crossing or a cast is never saved mid-action.
const Art=preload("res://scripts/lakeside_art.gd")
const Motor=preload("res://scripts/motor28.gd")
const Person=preload("res://scripts/character_visual.gd")
const GOODS:=["Яблоки","Груши","Вишни","Сок","Орхидеи"]
const BASE:=[8,9,10,46,74]
const DELAY:=[4.,7.,13.,21.]
const MULT:=[.8,1.,1.22,1.51]
const CARS:=["Автомобиль","Трактор"]
const CAR_COST:=[160,270]
const TINT:=["Коралловый","Бирюзовый","Янтарный","Синий","Розовый"]
const BLOOM:=["Розовый рассвет","Янтарная звезда","Лунная роса"]
const SHORE:=Vector3(0,0,6.6)
const MOOR:=Vector3(0,0,2.7)
const GOLD:=[Vector3(-10.,0,-5.),Vector3(3.2,0,-10.),Vector3(-14.,0,-9.),Vector3(-6.,0,2.),Vector3(-4.,0,-9.6)]
const FINDS:=["Серебряная брошь","Фарфоровый кит","Золотая ракушка","Компас капитана","Старая карта"]
const MARKET:={"auction":"Аукцион","garage":"Гараж","caravan":"Караван","shop":"Свои лавки","shop1":"Свои лавки","shop2":"Свои лавки"}
var v
var m
var c
var ui
var p
var d:Dictionary
var points:={}
var signs:={}
var moving:={}
var hosts:=[]
var stream:ShaderMaterial
var fishing:=false
var line:=0.
var casting:=Vector3.ZERO
var afloat:=false
var riding:=false
var to:=-1
var swerve:=0.
var wheel_yaw:=0.
var suspension:=preload("res://scripts/living15_ride.gd").new()
var progress:=0.
var bonus:=0
var vehicle_yaw:=0.
var last_bag:=-1
var t:=0.
var stopped:=false
func setup(valley)->void:
	v=valley
	m=v.m
	p=v.g.player
	c=v.c
	ui=v.ui
	while v.data.visits.size()<6:v.data.visits.append(0)
	if not v.data.get("hinter") is Dictionary:v.data.hinter={}
	d=v.data.hinter
	d.merge({"stock":[0,0,0,0,0],"trees":[0.,0.,0.,0.,0.,0.,0.,0.,0.],"press":-1.,"glass":-1.,"blooms":0,"rent":[0.,0.],"finds":0,"coins":0,"vehicle":-1,"tune":[0,0],"color":[0,1],"road":0,"shops":1,"shelf":[0,0,0,0,0],"price":[1,1,1,1,1],"queue":0,"wait":0.,"sold":0,"revenue":0,"offers":0,"lots":0,"nextbid":0,"barter":0})
func credit(amount:int)->void:
	m.change_money(amount)
	c.on_revenue(amount)
	c.record_stat(6,amount)
func event(name_id:String,n:=1)->void:
	if c.has_method("trail_event"):c.trail_event(name_id,n)
	m.dirty=true
func tell(msg:String,reopen:=false)->void:
	v.e.say(msg,2.7)
	m.audio.cue("coin")
	if reopen and ui.modal.visible:ui.rebuild()
	v.e.save()
	update_props()
func sprout(id:String,a,at:Vector3)->MeshInstance3D:
	var item:=Art.instance(self,a.finish(),at)
	if id!="":moving[id]=item
	return item
func site(id:String,title:String,at:Vector3,size:Vector2)->void:
	points[id]=at+Vector3.BACK*(size.y*.5+1.)
	signs[id]=title
	Art.wall(self,at,size.x,size.y)
func guest(at:Vector3,idx:int)->void:
	var h:=Person.new()
	add_child(h)
	h.dress("customer",idx)
	h.position=at
	h.rotation.y=-.32
	hosts.append(h)
func build(season:int)->void:
	# Fixed terrain must not inherit decorations placed in a different district.
	v.editor.overlay.hide()
	var terrain:=Art.new()
	terrain.coast(v.zone,season)
	sprout("",terrain,Vector3.ZERO)
	t=0.
	if v.zone==3:orchard()
	if v.zone==4:lake()
	if v.zone==5:town()
	update_props()
func clear_map()->void:
	if riding or afloat:p.look.show()
	afloat=false
	riding=false
	fishing=false
	v.editor.overlay.show()
	points.clear()
	signs.clear()
	hosts.clear()
	moving.clear()
	stream=null
	for obj in get_children():
		remove_child(obj)
		obj.queue_free()
func orchard()->void:
	for kind in 3:
		var trunk:=Art.new()
		trunk.fruit_tree(kind,false)
		var mesh:=trunk.finish()
		var crop:=Art.new()
		crop.fruit_tree(kind,true)
		var bloom:=crop.finish()
		for j in 3:
			var id:="tree%d"%(kind*3+j)
			var pos:=Vector3(13*(kind-1)+3.27*(j-1),0,-10.13 if j==1 else -6.9)
			site(id,GOODS[kind],pos,Vector2(.94,.94))
			Art.instance(self,mesh,pos)
			moving[id]=Art.instance(self,bloom,pos)
	var a:=Art.new()
	a.juice_bar()
	var mill:=Vector3(-13,0,3.8)
	sprout("",a,mill)
	site("press","Соковыжималка",mill,Vector2(5.79,4.46))
	a=Art.new()
	a.gear_wheel()
	sprout("gear",a,mill+Vector3(-1.48,1.27,1.74))
	a=Art.new()
	a.preserve(0,4,Vector3.ZERO,1.67)
	sprout("juice",a,mill+Vector3(.58,2.09,2.23))
	a=Art.new()
	a.glasshouse()
	var glass_at:=Vector3(13,0,3.8)
	sprout("",a,glass_at)
	site("glass","Теплица",glass_at,Vector2(6.39,4.32))
	for i in 3:
		a=Art.new()
		a.orchid(i)
		sprout("orchid%d"%i,a,glass_at+Vector3(0,.502,2.092))
	var stall:=Art.new()
	stall.well(0)
	sprout("",stall,Vector3(0,0,3.8))
	Art.wall(self,Vector3(0,0,3.8),2.52,2.43)
	guest(mill+Vector3(1.37,.19,.41),5)
func hull(motor:bool)->Mesh:
	# The lake controller measures course from +X, unlike the +Z garage.
	if motor:return Motor.fitted(Motor.part(21,1),3.49,PI*.5)
	var hull_art:=Art.new()
	hull_art.launch_boat()
	return hull_art.finish()

func lake()->void:
	points={"pier":SHORE,"fish":Vector3(-11,0,6.6)}
	signs={"pier":"Лодочный причал","fish":"Рыбалка"}
	var pool:=MeshInstance3D.new()
	pool.mesh=PlaneMesh.new()
	pool.mesh.size=Vector2(25.06,18.79)
	add_child(pool)
	pool.position=Vector3(-5.4,.066,-3.3)
	stream=ShaderMaterial.new()
	stream.shader=preload("res://shaders/mirror_pool.gdshader")
	stream.set_shader_parameter("wetness",.9)
	pool.material_override=stream
	var a:=Art.new()
	a.jetty_sign()
	sprout("",a,Vector3(-12.61,0,6.17))
	var motor:bool=d.get("boat",false)
	var boat:=Art.instance(self,hull(motor),MOOR)
	moving.boat=boat
	boat.set_meta("motor",motor)
	boat.rotation.y=PI*.5
	vehicle_yaw=PI*.5
	a=Art.new()
	a.chest()
	sprout("treasure",a,chest_at())
	a=Art.new()
	a.orb(Vector3.ZERO,.248,.278,.248,Art.RUBY)
	a.orb(Vector3.UP*.054,.259,.095,.259,Art.DAWN)
	a.rod(Vector3.ZERO,Vector3.UP*.36,.049,Art.IRON)
	sprout("float",a,Vector3.ZERO).hide()
	for i in 2:
		var cabin:=Vector3(14,0,-8.8+10.4*i)
		a=Art.new()
		a.cottage(i)
		a.light_post(Vector3(2.62,0,1.32))
		sprout("",a,cabin)
		site("cabin%d"%i,"Домик %d"%(i+1),cabin,Vector2(4.44,3.65))
		guest(cabin+Vector3(-1.64,.04,2.48),4+i*3)
func town()->void:
	var pos:=Vector3(-13,0,-8.6)
	var a:=Art.new()
	a.wagon()
	sprout("",a,pos)
	site("caravan","Купеческий караван",pos,Vector2(5.14,2.83))
	guest(pos+Vector3(.97,.43,.137),3)
	pos.x=0.
	a=Art.new()
	a.trading_hall()
	sprout("",a,pos)
	site("auction","Аукцион орхидей",pos,Vector2(6.11,4.36))
	guest(pos+Vector3(-1.81,0,2.78),6)
	pos.x=13.
	a=Art.new()
	a.auto_house()
	sprout("",a,pos)
	site("garage","Автосалон и гараж",pos,Vector2(6.73,4.43))
	display_car()
	for j in 3:
		var key:String=["shop","shop1","shop2"][j]
		var at:=Vector3([0,-13,13][j],0,3.8)
		a=Art.new()
		a.kiosk(j)
		sprout(key,a,at)
		a=Art.new()
		for i in 3:a.crate(Vector3((i-1)*1.31,0,0),i)
		sprout("crates%d"%j,a,at)
		site(key,["Моя лавка","Западный филиал","Восточный филиал"][j],at,Vector2(5.25,3.48))
		guest(at+Vector3(0,.193,.18),1+3*j)
func display_car()->void:
	if moving.has("vehicle"):
		moving.vehicle.hide()
		moving.vehicle.queue_free()
	var kind:=maxi(0,d.vehicle)
	moving.vehicle=Art.instance(self,Motor.road(kind,d.color[kind],true),Vector3(12.65,.161,-8.39))
	moving.vehicle.rotation.y=-.578
func update_props()->void:
	if moving.is_empty() or riding:return
	if v.zone==3:
		for i in 9:moving["tree%d"%i].visible=d.trees[i]==0.
		for i in 3:
			var art:MeshInstance3D=moving["orchid%d"%i]
			art.visible=d.glass>=0 and d.blooms%3==i
			art.scale=Vector3.ONE*(.36+.64*clampf(1.-d.glass/18.,0.,1.))
		moving.juice.visible=d.press==0.
	elif v.zone==4:
		for i in 2:hosts[i].visible=d.rent[i]>0.
		moving.treasure.visible=afloat and chest_at().distance_to(v.local())<4.4
		moving.treasure.position=chest_at()
	elif v.zone==5:
		for i in 3:
			var open:bool=i<d.shops
			moving[["shop","shop1","shop2"][i]].visible=open
			moving["crates%d"%i].visible=not open
			hosts[i+2].visible=open
func animate(dt:float)->void:
	if moving.is_empty():return
	t+=dt
	var calm:bool=c.profile.calm
	if riding:
		moving.vehicle.rotation.y=lerp_angle(moving.vehicle.rotation.y,PI-wheel_yaw,1.-exp(-5.*dt))
		moving.vehicle.position=v.local()+Vector3.UP*.067
		suspension.update(dt,-wheel_yaw,c.evening() or c.weather=="Дождь",calm)
		return
	if v.zone==3:
		if not calm:
			moving.gear.rotation.z-=dt*(4.1 if d.press>0. else .22)
			moving.juice.position.y=2.09+.18*sin(3.*t)
	elif v.zone==4:
		var motor:bool=d.get("boat",false)
		if moving.boat.get_meta("motor",false)!=motor:
			moving.boat.mesh=hull(motor)
			moving.boat.set_meta("motor",motor)
		var at:Vector3=v.local() if afloat else MOOR
		if afloat and p.velocity.length()>.05:vehicle_yaw=atan2(-p.velocity.z,p.velocity.x)
		moving.boat.rotation.y=lerp_angle(moving.boat.rotation.y,vehicle_yaw,1.-exp(-5.*dt))
		moving.boat.position=at+Vector3.UP*(-.11 if calm else -.11+.052*cos(t*3.1))
		var lift:=.057*clampf(p.velocity.length()*.237,0.,1.) if motor and afloat else 0.
		moving.boat.rotation.z=0. if calm else .035*sin(t*2.35)+lift
		moving.treasure.position.y=.095 if calm else .096+.143*sin(t*4.11)
		stream.set_shader_parameter("hero",v.g.player.global_position)
		stream.set_shader_parameter("water_time",0. if calm else t)
		if fishing:
			moving["float"].position.y=.17+(.085*sin(t*14.) if line<=0. else .038*sin(t*4.))
			moving["float"].scale=Vector3.ONE*(1.63 if line<=0. else 1.)
	elif v.zone==5 and not calm:
		moving.vehicle.rotation.y=-.578+.345*sin(t*.71)

func project(point:Vector3)->Vector3:
	var pos:=point.clamp(Vector3(-20.32,0,-15.31),Vector3(20.32,0,15.31))
	if v.zone!=4:return pos
	if afloat:return pos.clamp(Vector3(-16.15,0,-11.08),Vector3(5.38,0,3.28))
	if pos.x> -18.22 and pos.x<7.36 and pos.z> -12.98 and pos.z<6.36:
		if absf(pos.x)<1.17 or absf(pos.x+11.)<1.17:
			pos.z=maxf(pos.z,4.48) if pos.z>2.91 else minf(pos.z,-12.98)
		else:
			var edge:=minf(minf(7.36-pos.x,pos.x+18.22),minf(pos.z+12.98,6.36-pos.z))
			if is_equal_approx(edge,7.36-pos.x):pos.x=7.36
			elif is_equal_approx(edge,pos.x+18.22):pos.x=-18.22
			elif is_equal_approx(edge,pos.z+12.98):pos.z=-12.98
			else:pos.z=6.36
	return pos
func nearby(pos:Vector3)->String:
	var closest:=2.05
	var key:=""
	for id in points:
		var dist:float=points[id].distance_to(pos)
		if dist<closest:
			key=id
			closest=dist
	return key
func here(id:String)->bool:return points.has(id) and nearby(v.local())==id and not riding and not afloat
func tick(dt:float,pos:Vector3)->void:
	if v.zone!=4:return
	if afloat:
		if moving.treasure.visible!=(chest_at().distance_to(pos)<4.4):update_props()
		if not stopped and pos.distance_to(MOOR)>4.:
			stopped=true
			event("boat")
			v.e.save()
	if fishing:
		if casting.distance_to(pos)>1.62:
			release_line()
			return
		var prev:=line
		line-=dt
		if prev>0. and line<=0.:
			v.e.say("Клюёт! Нажмите «Подсечь»",2.4)
			v.update_ui()
		if line< -3.2:
			release_line()
			v.e.say("Ушла! Забросьте ещё раз")
func passive(dt:float)->void:
	var refresh:=false
	for key in ["press","glass"]:
		if d[key]>0.:
			d[key]=maxf(0.,d[key]-dt)
			refresh=refresh or d[key]==0.
	for row in [d.trees,d.rent]:
		for i in row.size():
			if row[i]<=0.:continue
			row[i]=maxf(0.,row[i]-dt)
			refresh=refresh or row[i]==0.
	if d.wait>0.:
		d.wait=maxf(0.,d.wait-dt)
		if d.wait==0.:trade()
	if refresh:update_props()
func prompt(pos:Vector3)->String:
	if riding:return "В пути  ·  %d%%"%int(progress*100.)
	if fishing:return "Подсечь" if line<=0. else "Ждать клёва"
	if afloat:
		if pos.distance_to(chest_at())<1.88:return "Поднять клад"
		return "Причалить" if pos.distance_to(MOOR)<2.13 else "Забросить"
	var id:=nearby(pos)
	if id.begins_with("tree"):
		var i:=int(id.substr(4))
		return GOODS[i/3] if d.trees[i]==0. else "Ещё %d с"%ceili(d.trees[i])
	if id in ["press","glass"]:
		if d[id]==0.:return "Взять сок" if id=="press" else "Срезать"
		if d[id]>0.:return "Ещё %d с"%ceili(d[id])
		return "Выжать сок" if id=="press" else "Полить"
	if id=="pier":return "В лодку"
	if id=="fish":return "Забросить"
	if id.begins_with("cabin"):return "Сдать домик"
	return MARKET.get(id,"Карта")
func heading()->String:
	if riding:return "%s   ·   Ящиков %d/5"%[v.ZONES[to],bonus]
	if afloat:return "Управляйте лодкой  ·  До клада %d м"%ceili(v.local().distance_to(chest_at()))
	if v.zone==3:return "Сад   ·   Плоды %d   ·   Сок %d   ·   Орхидеи %d"%[fruits(),d.stock[3],d.stock[4]]
	if v.zone==4:return "Озеро   ·   Рыба %d   ·   Клады %d/5"%[v.data.fish,mini(5,d.finds)]
	return "Торговый городок   ·   Продажи %d   ·   Лавки %d/3"%[d.sold,d.shops]
func use(pos:Vector3)->void:
	if riding:return
	if fishing:cast();return
	if afloat:
		if pos.distance_to(chest_at())<1.88:recover()
		elif pos.distance_to(MOOR)<2.13:moor()
		else:cast()
		return
	var id:=nearby(pos)
	if id.begins_with("tree"):pick(int(id.substr(4)))
	elif id=="press":press()
	elif id=="glass":glass()
	elif id=="pier":board()
	elif id=="fish":cast()
	elif id.begins_with("cabin"):ui.show_page("Прокат")
	elif id in MARKET:ui.show_page(MARKET[id])
	else:ui.show_page("Окрестности")
func fruits()->int:return d.stock[0]+d.stock[1]+d.stock[2]
func trio()->bool:return d.stock[0]>0 and d.stock[1]>0 and d.stock[2]>0
func pick(i:int)->void:
	if i<0 or i>8 or not here("tree%d"%i) or d.trees[i]>0.:return
	d.trees[i]=24.
	d.stock[i/3]+=2
	event("fruit",2)
	p.body.action(&"Interact")
	tell(GOODS[i/3]+"  +2")
func press()->void:
	if not here("press") or d.press>0.:return
	if d.press==0.:
		d.press=-1.
		d.stock[3]+=1
		event("juice")
		tell("Готов свежий сок  +1")
		return
	if not trio():
		v.e.say("Нужны яблоко, груша и вишня")
		return
	for j in 3:d.stock[j]-=1
	d.press=8.
	tell("Сок будет готов через 8 секунд")
func glass()->void:
	if not here("glass") or d.glass>0.:return
	if d.glass==0.:
		d.glass=-1.
		var title:String=BLOOM[d.blooms%3]
		d.blooms+=1
		d.stock[4]+=1
		event("greenhouse")
		tell("Орхидея  ·  "+title)
		return
	d.glass=18.
	p.body.action(&"Interact")
	tell("Орхидея расцветёт через 18 секунд")
func board()->void:
	if not here("pier"):return
	afloat=true
	stopped=false
	release_line()
	p.position=v.ORIGIN+MOOR
	p.look.hide()
	v.aim(chest_at())
	v.e.say("Ведите лодку к золотому кругу")
func moor()->void:
	if not afloat:return
	release_line()
	afloat=false
	p.look.show()
	vehicle_yaw=PI*.5
	p.position=v.ORIGIN+SHORE
	v.target=Vector3.INF
	ui.close()
	update_props()
func chest_at()->Vector3:return GOLD[d.finds%GOLD.size()]
func recover()->void:
	if not afloat or v.local().distance_to(chest_at())>=1.88:return
	var treasure:String=FINDS[d.finds%5]
	var amount:=35 if d.finds<5 else 17
	d.finds+=1
	d.coins+=amount
	credit(amount)
	if d.finds<=5:c.change_gems(1)
	event("treasure")
	v.aim(chest_at())
	tell("%s  ·  +%d монет"%[treasure,amount])
func release_line()->void:
	fishing=false
	if moving.has("float"):moving["float"].hide()
func cast()->void:
	if fishing:
		if line>0.:return
		release_line()
		v.data.fish+=1
		v.increase("fish")
		event("lakefish")
		p.body.action(&"Cheer")
		tell("Улов  ·  Рыба +1")
		return
	if not afloat and not here("fish"):return
	fishing=true
	line=1.36
	casting=v.local()
	var at:=casting+Vector3(0,0,-3.) if not afloat else casting+Vector3(2.13 if casting.x<0 else -2.13,0,0)
	moving["float"].position=at
	moving["float"].show()
	v.e.say("Ждите поклёвки",1.3)
func rent(i:int,use_juice:=false)->void:
	if i<0 or i>1 or not here("cabin%d"%i) or d.rent[i]>0.:return
	if use_juice or v.data.fish==0:
		if d.stock[3]==0:return
		use_juice=true
		d.stock[3]-=1
	else:v.data.fish-=1
	d.rent[i]=22.
	var pay:=82 if use_juice else 51
	credit(pay)
	event("cabin")
	ui.close()
	tell("Гости заселились  ·  +%d монет"%pay)

# Selling at auction is optional. Asking for another bid risks losing the
# leading bidder, never the flower. The next lot starts a fresh bidding round.
func bid()->int:return 73+7*(d.lots%3)+[0,14,31,59][d.nextbid]
func advance_bid()->void:
	if not here("auction") or d.stock[4]<1 or d.nextbid>=3:return
	d.offers+=1
	if d.nextbid>=1 and (d.offers*5+d.lots*11)%7==d.nextbid%7:
		d.nextbid=0
		ui.close()
		tell("Торги закончились. Орхидея осталась у вас")
		return
	d.nextbid+=1
	v.e.save()
	ui.rebuild()
func lot()->void:
	if not here("auction") or d.stock[4]<1:return
	var amount:=bid()
	d.stock[4]-=1
	d.lots+=1
	d.nextbid=0
	credit(amount)
	event("auction")
	hosts[1].action(&"Cheer")
	tell("Продано за %d монет"%amount,true)
func barter()->void:
	if not here("caravan") or fruits()<3:return
	for i in 3:
		var available:Array=d.stock.slice(0,3)
		var j:=available.find(available.max())
		d.stock[j]-=1
	var amount:=33 if d.barter%3<2 else 57
	d.barter+=1
	credit(amount)
	event("caravan")
	tell("Караван принял ящик  ·  +%d"%amount,true)
func buy_auto(i:int)->void:
	if not here("garage") or i<0 or i>1:return
	if d.tune[i]==0:
		if m.money<CAR_COST[i]:return
		m.change_money(-CAR_COST[i])
		d.tune[i]=1
	d.vehicle=i
	display_car()
	tell("Выбран транспорт  ·  "+CARS[i],true)
func customize(upgrade:bool)->void:
	var i:int=d.vehicle
	if not here("garage") or i<0:return
	if upgrade:
		var cost:int=90*d.tune[i]
		if m.money<cost or d.tune[i]>=3:return
		m.change_money(-cost)
		d.tune[i]+=1
	else:d.color[i]=(d.color[i]+1)%TINT.size()
	display_car()
	tell("Гараж  ·  "+CARS[i],true)
func store_here()->bool:return v.zone==5 and not riding and nearby(v.local()).begins_with("shop")
func expand()->void:
	if not store_here() or d.shops>=3 or m.money<d.shops*180:return
	m.change_money(-d.shops*180)
	d.shops+=1
	tell("Открыт новый филиал",true)
func value(i:int)->int:return roundi(BASE[i]*MULT[d.price[i]])
func set_price(i:int)->void:
	if not store_here() or i<0 or i>=5 or d.shelf[i]!=0:return
	d.price[i]=(d.price[i]+1)%4
	v.e.save()
	ui.rebuild()
func sale_time(price:int,shops:int)->float:
	return DELAY[price]/(1.+.45*(shops-1))
func queue_sale()->void:
	d.wait=0.
	for offset in 5:
		var idx:int=(d.queue+offset)%5
		if d.shelf[idx]<=0:continue
		d.queue=idx
		d.wait=sale_time(d.price[idx],d.shops)
		break
func supply(i:int,all_units:=false)->void:
	if not store_here() or i<0 or i>=5 or d.stock[i]<1:return
	var n:int=mini(12-d.shelf[i],d.stock[i] if all_units else 1)
	if n<=0:return
	d.stock[i]-=n
	d.shelf[i]+=n
	if i==4:d.nextbid=0
	if d.wait<=0.:queue_sale()
	tell("На полке  ·  %s +%d"%[GOODS[i],n],true)
func trade()->void:
	var i:int=d.queue
	if d.shelf[i]>0:
		d.shelf[i]-=1
		var amount:=value(i)
		d.sold+=1
		d.revenue+=amount
		credit(amount)
		event("shop")
		if v.zone==5 and not riding:
			v.e.say("Продано  ·  %s  +%d"%[GOODS[i],amount])
			hosts[2+d.sold%d.shops].action(&"Cheer")
	d.queue=(i+1)%5
	queue_sale()
	v.e.save()

func go(dest:int)->void:
	if riding or d.vehicle<0 or v.zone<0 or dest==v.zone or dest<0 or dest>=v.ZONES.size() or v.editor.active:return
	ui.close()
	v.target=Vector3.INF
	v.g.controls.release()
	v.g.book.reset_view()
	v.clear_static()
	v.editor.overlay.hide()
	to=dest
	riding=true
	progress=0.
	swerve=0.
	wheel_yaw=0.
	bonus=0
	last_bag=-1
	var road:=Art.new()
	road.avenue()
	sprout("",road,Vector3.ZERO)
	moving.vehicle=Art.instance(self,Motor.road(d.vehicle,d.color[d.vehicle],false,false),Vector3(0,.067,0))
	moving.vehicle.rotation.y=PI
	suspension.attach(moving.vehicle,d.vehicle)
	for j in 5:
		var a:=Art.new()
		a.crate(Vector3.ZERO,j%3)
		sprout("pickup%d"%j,a,Vector3([-2.77,0.,2.77,0.,-2.77][j],.072,-8.-j*9.))
	p.position=v.ORIGIN
	p.look.hide()
	p.motion_input=Vector2.ZERO
	v.e.say("Ведите влево и вправо к ящикам")
	v.g.focus=p.position+Vector3(0,.68,-2.)
	v.g.position_camera()
	v.update_ui()
func road_speed(car:int,level:int)->float:
	return (6.72 if car==0 else 5.37)*(.79+.21*level)
func motor(dt:float)->void:
	if not riding or dt<=0.:return
	var left:float=p.motion_input.x
	p.motion_input=Vector2.ZERO
	if v.g.controls.modal_open():return
	var old_x:=swerve
	var old_z:float=v.local().z
	swerve=clampf(swerve+left*dt*6.67,-3.22,3.22)
	wheel_yaw=clampf((swerve-old_x)/dt*.039,-.26,.26)
	progress=minf(1.,progress+dt*road_speed(d.vehicle,d.tune[d.vehicle])/51.)
	p.position=v.ORIGIN+Vector3(swerve,0,-51.*progress)
	# Sweep the complete road segment, including a frame with several pickups.
	# Show collected cargo on the rear rack until the trip is settled.
	while last_bag<4:
		var item:MeshInstance3D=moving["pickup%d"%(last_bag+1)]
		var crossing:float=item.position.z+.77
		var distance:float=old_z-v.local().z
		if crossing<v.local().z or distance<=0.:break
		var x:=lerpf(old_x,swerve,clampf((old_z-crossing)/distance,0.,1.))
		if absf(item.position.x-x)<1.32:
			item.reparent(moving.vehicle,false)
			item.scale=Vector3.ONE*.398
			item.position=Vector3((bonus%3-(1. if bonus<3 else .5))*.429,.901+.267*(bonus/3),-1.05) if d.vehicle else Vector3((bonus%3-(1. if bonus<3 else .5))*.429,1.219,-1.084+.428*(bonus/3))
			bonus+=1
			m.audio.cue("coin")
		last_bag+=1
	v.ui_clock-=dt
	if v.ui_clock<=0.:
		v.ui_clock=.16
		v.update_ui()
	if progress>=1.:
		var total:=bonus*(5 if d.vehicle==0 else 9)
		if total>0:credit(total)
		d.road+=1
		event("drive")
		v.start(to)
		v.e.say("Прибытие  ·  %s   +%d"%[v.ZONES[to],total])

func target(id:String)->void:
	if points.has(id):v.aim(points[id])
func closest_tree(kind:int)->String:
	var best:=INF
	var found:=""
	for i in range(kind*3,kind*3+3):
		var id:="tree%d"%i
		var score:float=points[id].distance_to(v.local())+100.*d.trees[i]
		if score<best:
			best=score
			found=id
	return found
func go_to(id:String)->void:
	var area:=5 if id in MARKET else (4 if id in ["cabin0","cabin1","pier","fish"] else 3)
	if riding or v.editor.active:return
	if v.zone!=area:v.start(area)
	if v.zone==area:target(closest_tree(0) if id=="apples" else id)

func need_directions(page:String)->bool:
	var locations:={"Гараж":"garage","Прокат":"cabin0","Аукцион":"auction","Свои лавки":"shop","Караван":"caravan"}
	if not locations.has(page):return false
	var id:String=locations[page]
	if here(id) or (page=="Прокат" and here("cabin1")) or (page=="Свои лавки" and store_here()):return false
	var purpose:String={"Гараж":"Купите машину или трактор для поездок. Собирайте ящики в пути и получайте монеты.","Прокат":"Сдайте домик у озера. Для завтрака понадобится рыба или сок.","Аукцион":"Продайте орхидею, выращенную в теплице Фруктовой долины.","Свои лавки":"Выложите фрукты, сок или орхидеи на полку. Покупатели придут сами.","Караван":"Продавайте любые три фрукта за 33 монеты или больше."}[page]
	var area:=4 if page=="Прокат" else 5
	ui.tip17(v.ZONES[area],purpose,"route")
	ui.primary17(("Показать место" if v.zone==area else "Поехать бесплатно")+"   ·   "+page,go_to.bind(id))
	return true

func directory()->void:
	if v.zone>=3:
		var tip:String=[
			"Подойдите к дереву и нажмите на название плода. Три любых плода можно сдать каравану в городке за 33 монеты или больше.",
			"Сдайте домик за 51 монету с рыбой или за 82 с соком. С причала можно бесплатно отправиться за кладом.",
			"Продайте фрукты каравану, а орхидею — на аукционе. В своих лавках можно назначить цену и ждать покупателей."
		][v.zone-3]
		ui.tip17(v.ZONES[v.zone],tip,"valley")
		if not afloat:ui.info("Выберите место, чтобы увидеть стрелку",26)
		if v.zone==3:
			for i in 3:
				var id:=closest_tree(i)
				var left:int=ceili(d.trees[int(id.substr(4))])
				v.option(GOODS[i]+("  ·  Показать дерево" if left==0 else "  ·  Через %d с"%left),target.bind(id))
			var juice:="Яблоко, груша и вишня → сок за 8 с"
			if d.press>=0.:juice="Забрать сок" if d.press==0. else "Сок через %d с"%ceili(d.press)
			var orchid:="Полейте орхидею для аукциона"
			if d.glass>=0.:orchid="Срезать орхидею" if d.glass==0. else "Орхидея через %d с"%ceili(d.glass)
			v.option("Пресс   ·   "+juice,target.bind("press"))
			v.option("Теплица   ·   "+orchid,target.bind("glass"))
		elif afloat:
			v.option("Найти клад",v.aim.bind(chest_at()))
			v.option("Вернуться на причал",moor)
		else:
			for id in signs:
				if id in ["shop1","shop2"]:continue
				v.option(signs[id]+"   ·   %d м"%ceili(points[id].distance_to(v.local())),target.bind(id))
		if v.zone==4:
			ui.info("Отплывите на лодке от причала. Ищите золотой круг или забросьте удочку. Рыба пригодится для заселения гостей.",25)
			ui.info("Коллекция  ·  %d/5"%mini(d.finds,5))
			if d.finds>0:ui.info("   ·   ".join(FINDS.slice(0,mini(d.finds,5))),23)
		if d.vehicle>=0:v.option("Выбрать маршрут   ·   "+CARS[d.vehicle],ui.show_page.bind("Маршрут"))
	if v.zone<3:
		ui.tip17("Куда поехать бесплатно","Начните с фруктов. Отвезите их в городок для продажи или выжмите сок и угостите отдыхающих у озера.","route")
	else:ui.info("Поехать бесплатно",29)
	for i in 3:
		if v.zone==i+3:continue
		var desc:String=["Собрать фрукты и вырастить орхидею","Сдать домик или найти клад","Продать урожай и купить машину"][i]
		var title:String=v.ZONES[i+3]+"\n"+desc
		if i==0 and v.zone<3:ui.primary17(title,v.start.bind(i+3))
		else:v.option(title,v.start.bind(i+3))
	if v.zone>=0:v.option("Вернуться на ферму",v.leave)
	ui.info("Рыба   × %d   ·   Продажи лавок   %d монет"%[v.data.fish,d.revenue],27)
	var goods:=PackedStringArray()
	for i in 5:goods.append("%s × %d"%[GOODS[i],d.stock[i]])
	ui.info("В запасе   ·   "+"   ·   ".join(goods),24)
	var shelf:=PackedStringArray()
	for i in 5:
		if d.shelf[i]>0:shelf.append("%s × %d"%[GOODS[i],d.shelf[i]])
	if not shelf.is_empty():ui.info("На витрине   ·   "+"   ·   ".join(shelf),24)

func price_label(fee:int)->String:
	var shortfall:="   ·   Не хватает %d"%(fee-m.money) if m.money<fee else ""
	return "%d монет"%fee+shortfall

func market_page()->void:
	ui.tip17("Мои лавки   ·   %d/3   ·   %d монет"%[d.shops,m.money],"Выберите цену, пока полка пуста. Чем выше цена, тем дольше ждать. Продажи идут и в других районах.","shop")
	if d.shops<3:
		var preview:String="Лавки  %d → %d   ·   Продажа по обычной цене  %.1f → %.1f с"%[d.shops,d.shops+1,sale_time(1,d.shops),sale_time(1,d.shops+1)]
		ui.info(preview.replace(".",","))
		v.option("Открыть филиал   ·   "+price_label(d.shops*180),expand,m.money>=d.shops*180)
	ui.info("Продано %d на %d монет"%[d.sold,d.revenue])
	for i in 5:
		ui.info("%s   ·   Запас %d   ·   На полке %d/12"%[GOODS[i],d.stock[i],d.shelf[i]],26)
		var caption:="Цена %d монет   ·   %.1f с на продажу"%[value(i),sale_time(d.price[i],d.shops)]
		var row:=HBoxContainer.new()
		row.add_theme_constant_override("separation",10)
		ui.body.add_child(row)
		var price:Button=ui.button(row,caption.replace(".",",").replace("   ·   ","\n"),set_price.bind(i))
		price.disabled=d.shelf[i]>0
		price.custom_minimum_size.x=344
		ui.Paper.skin(price,ui.Paper.PALE,ui.Paper.LINE,ui.Paper.INK)
		for all_units in [false,true]:
			var add:Button=ui.button(row,"Заполнить" if all_units else "Выложить 1",supply.bind(i,all_units))
			add.size_flags_horizontal=Control.SIZE_EXPAND_FILL
			add.disabled=d.stock[i]<(2 if all_units else 1) or d.shelf[i]>=12
			ui.Paper.skin(add,ui.Paper.LEAF,ui.Paper.PINE,ui.Paper.PALE)
func menu(page:String)->void:
	if need_directions(page):return
	match page:
		"Окрестности":directory()
		"Прокат":
			var id:=nearby(v.local())
			if not id.begins_with("cabin"):return
			var i:=int(id.substr(5))
			ui.info("%s    ·   Сдать домик с завтраком"%signs[id],30)
			if d.rent[i]>0.:ui.info("Гости уедут через %d с"%ceili(d.rent[i]))
			else:
				v.option("1 рыба   →   51 монета",rent.bind(i,false),v.data.fish>0)
				v.option("1 сок   →   82 монеты",rent.bind(i,true),d.stock[3]>0)
		"Аукцион":
			ui.info("Аукцион орхидей    ·    В запасе %d"%d.stock[4],29)
			ui.info("Вырастите орхидею в теплице. Можно продать сразу или дождаться следующей ставки. Когда покупатели уходят, цветок остаётся у вас.",25)
			if d.stock[4]<=0:
				ui.primary17("К теплице   ·   Вырастить орхидею",go_to.bind("glass"))
			else:
				ui.info("Лучший покупатель   ·   "+["Мила","Лада","Лука","Аня"][d.nextbid])
				v.option("Продать орхидею   ·   %d монет"%bid(),lot)
				v.option("Следующая ставка   ·   %d/3"%d.nextbid,advance_bid,d.nextbid<3)
		"Караван":
			ui.info("Караван принимает любые три плода. За каждый третий ящик торговец платит больше.")
			v.option("Фрукты %d/3   ·   Продать за %d монет"%[fruits(),33 if d.barter%3<2 else 57],barter,fruits()>=3)
			if fruits()<3:ui.primary17("К яблоням   ·   Собрать фрукты",go_to.bind("apples"))
		"Гараж":
			ui.tip17("Гараж   ·   %d монет"%m.money,"Ведите влево и вправо, чтобы подобрать до 5 ящиков. Машина быстрее и приносит 5 монет за ящик, трактор — 9.","tractor")
			for i in 2:
				v.option(CARS[i]+("   ·   Купить за "+price_label(CAR_COST[i]) if d.tune[i]==0 else ("   ·   Выбран" if i==d.vehicle else "   ·   Выбрать")),buy_auto.bind(i),d.vehicle!=i and (d.tune[i]>0 or m.money>=CAR_COST[i]))
			if d.vehicle>=0:
				var step:int=d.tune[d.vehicle]
				v.option("Перекрасить   ·   "+TINT[d.color[d.vehicle]],customize.bind(false))
				if step<3:
					var timing:="Двигатель %d/3   ·   Время поездки  %.1f → %.1f с"%[step,51./road_speed(d.vehicle,step),51./road_speed(d.vehicle,step+1)]
					ui.info(timing.replace(".",","))
					v.option("Улучшить двигатель   ·   "+price_label(step*90),customize.bind(true),m.money>=step*90)
				else:ui.info("Двигатель   ·   Максимальный уровень")
				v.option("Выбрать маршрут",ui.show_page.bind("Маршрут"))
		"Маршрут":
			if d.vehicle<0 or v.zone<0:
				ui.tip17("Поездка за рулём","Сначала посетите городской гараж. Там можно выбрать транспорт и поехать за ящиками.","tractor")
				ui.primary17("В гараж",go_to.bind("garage"))
				return
			ui.info("%s   ·   Собирайте ящики по дороге"%CARS[d.vehicle],28)
			for i in v.ZONES.size():v.option(v.ZONES[i],go.bind(i),i!=v.zone)
		"Свои лавки":market_page()
	if page!="Окрестности" and (ui.trail.is_empty() or ui.trail.back().name!="Окрестности"):
		v.option("Карта района и запасы",ui.show_page.bind("Окрестности"))
	v.places_link()
