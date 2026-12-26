extends Node3D
const Library=preload("res://scripts/model_library.gd")
const Models=preload("res://scripts/procedural_meshes.gd")
const Props=preload("res://scripts/world_props.gd")
const Art=preload("res://scripts/market_art.gd")
const Badge=preload("res://scripts/market_badge.gd")
const Actor=preload("res://scripts/market_actor.gd")
const Pad=preload("res://scripts/purchase_pad.gd")
const Routes=preload("res://scripts/market_navigation.gd")
const Crew=preload("res://scripts/market_crew.gd")
const TYPES:=["Пионы","Фиалки","Маки","Букеты","Варенье"]
const PRICES:=[5,5,5,35,50]
const COST:=[0,25,60,100,180]
const LIMIT:=[10,20,35,60,80,100]
const STORAGE_COST:=[100,250,500,900,1500]
const STRIDE_COST:=[160,320,590,950,1500]
const HIRE:=[[120,250,450,800,1150,1550],[200,350,600,950,1300,1750]]
const DOCK:=Vector3(-5.65,0,-4.51)
const MILL:=Vector3(-.2,0,-5.15)
const KITCHEN:=Vector3(3.43,0,.56)
const FREIGHT:=Vector3(-7.12,0,.54)
const CAFE:=Vector3(3.0,0,-5.47)
const ENTRY:=Vector3(0,0,10.05)
const SAVE:="user://courtyard-trade.cfg"
var game
var money:=30
var earned:=0
var storage_tier:=0
var stride:=0
var goods:=[0,0,0,0,0]
var shops:Array=[]
var pads:Dictionary={}
var completed_pads:Dictionary={}
var visitors:Array=[]
var workers:Array=[]
var piles:Dictionary={}
var shop_views:Array=[]
var stocks:Array=[]
var freight_goal:=[12,10,0,0,0]
var loaded:=[0,0,0,0,0]
var freight_clock:=60.0
var truck_pause:=0.
var florist:=false
var jam:=false
var jam_input:=0
var jam_output:=0
var jam_time:=-1.
var stove:Node3D
var jam_sign:Label3D
var coffee:=false
var inputs:=[0,0]
var output:=0
var crafting:=-1.
var mode:=0
var water:=0.
var pest_timer:=30.
var throttle:=0.
var save_clock:=0.
var spawn_clock:=0.
var dirty:=false
var depot_sign:Label3D
var water_icon:=Node3D.new()
var workshop_sign:Label3D
var truck_sign:Label3D
var hud
var crew:=Crew.new()
var room_art:=Node3D.new()
var coffeemaker:Node3D
var worktable:Node3D
var cash_mesh:Mesh
var save_path:=SAVE
var saving:=true
var booth_tints:=[Color("#ec849b"),Color("#bd98ee"),Color("#ff8b6a"),Color("#e9bf68"),Color("#e58699")]

func start(owner_game,enable_save:bool) -> void:
	game=owner_game
	hud=game.controls
	saving=enable_save
	crew.market=self
	for k in TYPES.size():
		shops.append({"open":k==0,"width":1,"seller":false,"stock":0,"lanes":[[],[],[]]})
		shop_views.append(null)
		stocks.append(null)
	var saved:=ConfigFile.new()
	if saving and saved.load(save_path)==OK: restore(saved)
	hud.bind_market(self)
	var nameplate:=Badge.new()
	nameplate.setup(self,DOCK+Vector3(0,1.95,-.48),2.85,.45,"Центральный склад",.25)
	depot_sign=nameplate.lettering
	jam_sign=sign_at(KITCHEN+Vector3(0,1.52,-.65),"",.005)
	workshop_sign=sign_at(MILL+Vector3(0,1.7,-.68),"",.0054)
	truck_sign=sign_at(FREIGHT+Vector3(-.50,1.65,0),"",.0051)
	add_child(room_art)
	var nav:=Routes.new()
	add_child(nav)
	var blocked:Array[Rect2]=[]
	for rect in game.footprints:blocked.append(rect)
	for k in shops.size():
		var at:=stall(k)
		blocked.append(Rect2(Vector2(at.x-1.10,at.z-.71),Vector2(2.20,1.42)))
	blocked.append(Rect2(-1.1,-7.2,1.8,1.18))
	blocked.append(Rect2(2.53,-6.95,.94,.88))
	blocked.append(Rect2(3.0,-.73,.86,.75))
	nav.configure(blocked)
	cash_mesh=Art.model("cash")
	game.player.add_child(water_icon)
	var drop:=Models.new()
	drop.shape("round",Vector3.ZERO,Vector3(.19,.27,.19),Color("#62d9f4"))
	drop.shape("round",Vector3(.025,.11,0),Vector3(.09,.17,.09),Color("#a8efff"))
	Models.instance(water_icon,drop.finish())
	water_icon.position=Vector3(.46,2.1,0)
	water_icon.hide()
	game.player.inventory_changed.connect(func(_n:int):dirty=true)
	for bush in game.bushes:bush.cleared.connect(pest_reward)
	for k in shops.size():
		if shops[k].open:open_booth(k)
	refresh_facilities()
	refresh_pads()
	if saving and saved.has_section("farm"):
		for w in saved.get_value("farm","crew",[]):
			var actor=hire(w.role,w.get("shop",-1))
			actor.position=w.at
			actor.actions=w.actions
			actor.rest=w.rest
			actor.bag=w.bag
			crew.show_pack(actor)
		for pile in saved.get_value("farm","cash",[]):drop_cash(pile.at,pile.value)
		for k in saved.get_value("farm","bag",[]):game.player.collect(k,game.player.position)
		for id in pads:
			pads[id].remaining=clampi(saved.get_value("farm","deposits",{}).get(id,pads[id].price),1,pads[id].price)
			pads[id].refresh()
	refresh_status()

func stall(k:int)->Vector3:return Vector3(-6.+3.*k,0,4.14)
func till(k:int)->Vector3:return stall(k)+Vector3(0,0,-1.31)
func desk(k:int)->Vector3:return stall(k)+Vector3(.0,0,-1.16)
func freight_open()->bool:return shops[2].open
func sign_at(at:Vector3,value:String,pixel:float)->Label3D:
	var tag:=Label3D.new()
	add_child(tag)
	tag.position=at
	tag.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	tag.outline_size=9
	tag.outline_modulate=Color("#35483f")
	tag.modulate=Color("#fff6d8")
	tag.font_size=42
	tag.pixel_size=pixel
	tag.text=value
	return tag
func change_money(n:int)->void:
	money+=n
	if n>0:earned+=n
	hud.balance=money
	hud.queue_redraw()
	dirty=true
func pest_reward()->void:change_money(10)
func add_pad(id:String,at:Vector3,title:String,price:int)->void:
	if pads.has(id):return
	if completed_pads.has(id):
		var next=completed_pads[id]
		completed_pads.erase(id)
		next.price=price
		next.remaining=price
		next.hold=0
		next.pulse=0
		next.refresh()
		next.show()
		pads[id]=next
		return
	var pad:=Pad.new()
	add_child(pad)
	pad.setup(id,at,title,price)
	pad.paid.connect(bought)
	pads[id]=pad
func refresh_pads()->void:
	if storage_tier<5:add_pad("store",DOCK+Vector3(2.0,0,-.12),"Амбар +",STORAGE_COST[storage_tier])
	if shops[2].open and not jam:add_pad("jam",KITCHEN,"Варка варенья",150)
	if not florist:add_pad("mill",MILL,"Стол флориста",80)
	if not coffee and shops[2].open:add_pad("coffee",CAFE,"Кофемашина",450)
	for k in shops.size():
		var s:Dictionary=shops[k]
		if not s.open:
			if k<3 or (k==3 and florist) or (k==4 and jam):add_pad("open%d"%k,till(k),TYPES[k],COST[k])
			continue
		if not s.seller:add_pad("seller%d"%k,stall(k)+Vector3(-.85,0,-2.36),"Продавец",85+k*25)
		if s.width<3:add_pad("lane%d"%k,stall(k)+Vector3(.85,0,-2.36),"Очередь +",[95,235][s.width-1])
func bought(pad)->void:
	var id:String=pad.code
	pads.erase(id)
	pad.hide()
	completed_pads[id]=pad
	if id=="store":storage_tier+=1
	elif id=="mill":florist=true
	elif id=="jam":jam=true
	elif id=="coffee":coffee=true
	else:
		var k:=id.right(1).to_int()
		if id.begins_with("open"):
			shops[k].open=true
			open_booth(k)
		elif id.begins_with("lane"):
			shops[k].width+=1
			shop_views[k].scale.x=.72+.08*(shops[k].width-1)
		else:
			shops[k].seller=true
			hire("seller",k)
	refresh_facilities()
	refresh_pads()
	if pads.has(id):pads[id].wait_exit=true
	dirty=true
	refresh_status()
	save_game()

func open_booth(k:int)->void:
	var at:=stall(k)
	var model:=Library.place(self,"stall_base",at)
	model.scale=Vector3(.72+.08*(shops[k].width-1),.85,.78)
	shop_views[k]=model
	Models.instance(self,Art.model("pallet"),cash_spot(till(k)))
	game.boundary(at+Vector3.UP*.50,Vector3(2.21,1.,1.35))
	var label:=sign_at(at+Vector3(0,1.65,-.08),TYPES[k],.0058)
	label.modulate=booth_tints[k]
	var display:=Node3D.new()
	add_child(display)
	display.position=at+Vector3(-.55,.65,.56)
	stocks[k]=display
	update_stock(k)
func update_stock(k:int)->void:
	var node:Node3D=stocks[k]
	while node.get_child_count()<shops[k].stock:
		var i:=node.get_child_count()
		var item:=product(node,k)
		item.position=Vector3((i%5)*.24,.05+floori(i/5.)*.17,.08*(i%2))
		item.scale=Vector3.ONE*.6
	while node.get_child_count()>shops[k].stock:
		var child:=node.get_child(-1)
		node.remove_child(child)
		child.queue_free()
func product(parent:Node3D,k:int)->Node3D:
	return preload("res://scripts/produce.gd").place(parent,k)
func refresh_facilities()->void:
	if storage_tier!=int(room_art.get_meta("tier",-1)):
		for child in room_art.get_children():child.free()
		room_art.set_meta("tier",storage_tier)
		for i in storage_tier:
			var at:=Vector3(-6.97+(i%3)*.65,0,-5.24-(i/3)*.56)
			Library.place(room_art,"bushel",at)
		if storage_tier>=2:
			var wing:=Library.place(room_art,"warehouse",Vector3(-6.9,0,-6.54))
			wing.scale=Vector3(.58,.65,.72)
		if storage_tier>0:
			var flags:=Models.new()
			flags.shape("post",Vector3(-5.65,2.65,-6.12),Vector3(.05,1.25,.05),Color("#946746"))
			for i in storage_tier:
				var p:=Vector3(-5.65,3.22-i*.17,-6.12)
				flags.triangle(p,p+Vector3(.5,-.13,.08),p+Vector3(0,-.18,.01),booth_tints[i%4])
			Models.instance(room_art,flags.finish())
	if florist and not worktable:
		worktable=Library.place(self,"stall_base",MILL+Vector3(0,0,-1.10))
		worktable.scale=Vector3(.65,.65,.65)
		game.boundary(worktable.position+Vector3.UP*.4,Vector3(1.65,.8,1.08))
	if jam and not stove:
		var b:=Props.new()
		b.board(0,.27,0,.86,.54,.75,Color("#8b7163"))
		b.shape("round",Vector3.UP*.72,Vector3(.79,.48,.70),Color("#aa7752"))
		b.shape("post",Vector3.UP*.89,Vector3(.64,.035,.61),Color("#ac3656"))
		stove=Models.instance(self,b.finish(),KITCHEN+Vector3(0,0,-.92))
		game.boundary(stove.position+Vector3.UP*.42,Vector3(.86,.84,.75))
	if coffee and not coffeemaker:
		var b:=Props.new()
		b.board(0,.43,0,.94,.86,.75,Color("#76543d"))
		b.board(0,1.,0,.65,.28,.49,Color("#6da39a"))
		b.board(0,1.22,-.13,.52,.33,.23,Color("#d49c6a"))
		b.shape("post",Vector3(0,1.20,.12),Vector3(.20,.17,.20),Color("#fff0c8"))
		coffeemaker=Models.instance(self,b.finish(),CAFE+Vector3(0,0,-.93))
		game.boundary(coffeemaker.position+Vector3.UP*.48,Vector3(.90,.96,.75))
func refresh_status()->void:
	hud.pad_title=""
	for pad in pads.values():
		var delta:Vector3=game.player.position-pad.position
		if absf(delta.x)<.72 and absf(delta.z)<.55:
			hud.pad_title=pad.title
			break
	hud.depot_near=game.player.position.distance_squared_to(DOCK)<1.55*1.55
	if coffeemaker and not coffeemaker.has_meta("signed"):
		sign_at(CAFE+Vector3(0,1.50,-.93),"Кофе",.005)
		coffeemaker.set_meta("signed",true)
	jam_sign.visible=jam
	if jam:jam_sign.text="Варка • %d/3 М\nВаренье %d/6"%[jam_input,jam_output]
	workshop_sign.visible=florist
	if florist:workshop_sign.text="Флорист • %d/2 П + %d/2 Ф\nБукеты %d/6"%[inputs[0],inputs[1],output]
	truck_sign.visible=freight_open()
	if freight_open():truck_sign.text=("Фура • %d с\nП %d/12  Ф %d/10"%[ceili(freight_clock),loaded[0],loaded[1]]) if truck_pause<=0 else "Фура в пути"
	hud.balance=money
	hud.queue_redraw()
	hud.update_menu()

func cash_spot(at:Vector3)->Vector3:
	# Leave the seller's standing point clear. Old saves keep the logical till key.
	return at+Vector3(.61,0,-.04)

func drop_cash(at:Vector3,value:int)->void:
	if value<=0:return
	if not piles.has(at):
		var anchor:=Node3D.new()
		add_child(anchor)
		anchor.position=cash_spot(at)
		if at==FREIGHT and not has_node("FreightPallet"):
			var pallet:=Models.instance(self,Art.model("pallet"),anchor.position)
			pallet.name="FreightPallet"
		var bills:=Models.instance(anchor,cash_mesh,Vector3.UP*.65)
		bills.scale=Vector3.ONE*2
		bills.rotation.y=-.14
		var seal:=Art.new()
		seal.shape("post",Vector3.ZERO,Vector3(.068,.015,.068),Art.CREAM)
		var gold:=Models.instance(bills,seal.finish(),Vector3(0,.181,0))
		var glow:=StandardMaterial3D.new()
		glow.albedo_color=Art.CREAM
		glow.emission_enabled=true
		glow.emission=Art.HONEY
		glow.emission_energy_multiplier=1.65
		gold.material_override=glow
		var fall:=bills.create_tween().set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
		fall.tween_property(bills,"position:y",.17,.30)
		fall.tween_callback(func():
			var bob:=bills.create_tween().set_loops().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
			bob.tween_property(bills,"position:y",.27,.65)
			bob.tween_property(bills,"position:y",.17,.65))
		piles[at]={"value":0,"node":anchor,"bills":bills}
	piles[at].value+=value
	piles[at].bills.scale.y=2.*minf(1.7,1.+piles[at].value*.005)
	dirty=true
func pickup()->void:
	for at in piles.keys():
		if game.player.position.distance_to(cash_spot(at))>.87:continue
		var pile:Dictionary=piles[at]
		piles.erase(at)
		change_money(pile.value)
		var t:Tween=pile.node.create_tween()
		t.tween_property(pile.node,"position",game.player.position+Vector3.UP*.95,.19)
		t.tween_callback(pile.node.queue_free)
		if OS.get_name()=="Android":Input.vibrate_handheld(15)
func hire(role:String,k:=-1):
	var w:=Actor.new()
	add_child(w)
	w.setup(role,desk(k) if role=="seller" else DOCK+Vector3(.30,0,.28))
	w.shop_id=k
	workers.append(w)
	dirty=true
	return w
func hire_cost(role:int)->int:
	var count:=0
	for w in workers:
		if w.role==["gatherer","porter"][role]:count+=1
	return HIRE[role][count] if count<HIRE[role].size() else -1
func buy_staff(role:int)->void:
	var cost:=hire_cost(role)
	if cost<0 or money<cost:return
	change_money(-cost)
	hire(["gatherer","porter"][role])
	save_game()
func buy_stride()->void:
	if stride==5 or money<STRIDE_COST[stride]:return
	change_money(-STRIDE_COST[stride])
	stride+=1
	save_game()
func set_mode(n:int)->void:
	mode=n
	for w in workers:
		if w.role=="porter":w.job={}
	dirty=true
	save_game()

func available_seller(k:int):
	for w in workers:
		if w.role=="seller" and w.shop_id==k and w.rest=="" and w.position.distance_to(desk(k))<.46:return w
	return null
func service(k:int)->bool:
	return game.player.position.distance_to(desk(k))<1.10 or available_seller(k)!=null
func transfer()->void:
	var player=game.player
	for k in shops.size():
		if not shops[k].open:continue
		if shops[k].stock<10:
			var by_hand:bool=minf(player.position.distance_to(desk(k)),player.position.distance_to(stall(k)+Vector3.BACK*1.12))<1.08 and player.unload(k,stall(k)+Vector3.UP*.55)
			if by_hand or (service(k) and goods[k]>0):
				if not by_hand:goods[k]-=1
				shops[k].stock+=1
				update_stock(k)
				dirty=true
	if player.position.distance_to(DOCK)<1.06:
		for k in TYPES.size():
			if goods[k]<LIMIT[storage_tier] and player.unload(k,DOCK):
				goods[k]+=1
				dirty=true
				break
	if florist and player.position.distance_to(MILL)<1.03:
		var fed:=false
		for k in 2:
			if inputs[k]<2 and (player.count_kind(k)>0 or goods[k]>0):
				if not player.unload(k,MILL):goods[k]-=1
				inputs[k]+=1
				fed=true
				dirty=true
				break
		if not fed and output>0 and player.collect(3,MILL):
			output-=1
			dirty=true
	if jam and player.position.distance_to(KITCHEN)<.96:
		if jam_input<3 and (player.count_kind(2)>0 or goods[2]>0):
			if not player.unload(2,KITCHEN):goods[2]-=1
			jam_input+=1
			dirty=true
		elif jam_output>0 and player.collect(4,KITCHEN):
			jam_output-=1
			dirty=true
	if freight_open() and truck_pause<=0 and player.position.distance_to(FREIGHT)<1.1:
		for k in TYPES.size():
			if loaded[k]<freight_goal[k] and player.unload(k,FREIGHT):
				loaded[k]+=1
				dirty=true
				break
	refresh_status()
func client_spawn()->void:
	var best:=4
	var choices:Array=[]
	for k in shops.size():
		if not shops[k].open:continue
		for n in shops[k].width:
			var length:int=shops[k].lanes[n].size()
			if length>=3 or length>best:continue
			if length<best:
				best=length
				choices.clear()
			choices.append(Vector2i(k,n))
	if choices.is_empty():return
	var chosen:Vector2i=choices.pick_random()
	var c:=Actor.new()
	add_child(c)
	c.setup("customer",ENTRY)
	c.shop_id=chosen.x
	c.lane=chosen.y
	c.order=randi_range(1,4)
	visitors.append(c)
	shops[c.shop_id].lanes[c.lane].append(c)
func queue_spot(c,index:int)->Vector3:
	var x:float=(float(c.lane)-.5*(shops[c.shop_id].width-1))*.73
	return stall(c.shop_id)+Vector3(x,0,1.22+.91*index)
func clients(dt:float)->void:
	spawn_clock-=dt
	if spawn_clock<=0:
		client_spawn()
		spawn_clock=2.7
	for c in visitors.duplicate():
		if c.leaving:
			if c.cooldown>0:
				c.cooldown-=dt
				continue
			if not c.past_aisle:
				var side:=1. if c.lane>=shops[c.shop_id].width/2.0 else -1.
				c.past_aisle=c.walk(stall(c.shop_id)+Vector3(1.22*side,0,1.35),dt,2.4)
				continue
			if c.walk(ENTRY,dt,2.4):
				visitors.erase(c)
				c.queue_free()
			continue
		var k:int=c.shop_id
		var queue:Array=shops[k].lanes[c.lane]
		var index:=queue.find(c)
		var arrived:bool=c.walk(queue_spot(c,index),dt,2.2)
		if arrived and index==0:
			c.tag("%s × %d"%[TYPES[k],c.order],booth_tints[k])
			if shops[k].stock>=c.order and service(k):
				delivery_anim(c,k)
				shops[k].stock-=c.order
				update_stock(k)
				drop_cash(till(k),c.order*PRICES[k])
				queue.pop_front()
				c.leaving=true
				c.cooldown=.7
				c.skin.action(&"Cheer")
				c.tag("",Color.WHITE)
				var seller=available_seller(k)
				if seller:crew.record(seller)
		else:c.tag("",Color.WHITE)
func industry(dt:float)->void:
	if florist and output<6:
		if crafting<0 and inputs[0]>=2 and inputs[1]>=2:
			inputs[0]-=2
			inputs[1]-=2
			crafting=2.
			dirty=true
		if crafting>=0:
			crafting-=dt
			if crafting<=0:
				output+=1
				crafting=-1.
				dirty=true
	if jam and jam_output<6:
		if jam_time<0 and jam_input>=3:
			jam_input-=3
			jam_time=2.5
			dirty=true
		if jam_time>=0:
			jam_time-=dt
			if jam_time<=0:
				jam_output+=1
				jam_time=-1.
				dirty=true
	if not freight_open():return
	if truck_pause>0:
		truck_pause-=dt
		if truck_pause<=0:freight_clock=60
		return
	freight_clock-=dt
	if loaded==freight_goal or freight_clock<=0:
		if loaded==freight_goal:drop_cash(FREIGHT,220)
		loaded=[0,0,0,0,0]
		truck_pause=5.
		dirty=true
func tick(dt:float)->void:
	for id in pads.keys():
		if not hud.panel.visible and pads.has(id):pads[id].tick(dt,game.player,self)
	if game.player.position.distance_to(Vector3(6.7,0,.1))<1.8:water=15
	else:water=maxf(0,water-dt)
	water_icon.visible=water>0
	if water>0:
		for bush in game.bushes:
			if bush.position.distance_squared_to(game.player.position)<1.6 and bush.age<bush.REGROW:bush.water()
	if shops[1].open:
		pest_timer-=dt
		if pest_timer<=0:
			var clean:Array=game.bushes.filter(func(b):return not b.infested)
			clean.shuffle()
			for i in mini(clean.size(),randi_range(1,2)):clean[i].infest()
			pest_timer=randf_range(25,35)
	for w in workers:crew.tick(w,dt)
	clients(dt)
	industry(dt)
	pickup()
	throttle-=dt
	if throttle<=0:
		transfer()
		throttle=.15
		update_compass()
	save_clock+=dt
	if dirty and save_clock>=2.:
		save_game()
		save_clock=0.
func update_compass()->void:
	var camera=game.camera
	var rect:=get_viewport().get_visible_rect().size
	var target= null
	var closest:=INF
	for w in workers:
		if w.rest!="sleep":continue
		var pt:Vector2=camera.unproject_position(w.position+Vector3.UP)
		if Rect2(Vector2(50,150),rect-Vector2(100,300)).has_point(pt):continue
		var distance:float=game.player.position.distance_squared_to(w.position)
		if distance<closest:
			target=pt
			closest=distance
	hud.sleep_point=target
	hud.queue_redraw()
func save_game()->void:
	if not saving:return
	var cfg:=ConfigFile.new()
	var crops:Array=[]
	for b in game.bushes:crops.append([b.age,b.watered,b.infested])
	var staff:Array=[]
	for w in workers:staff.append({"role":w.role,"shop":w.shop_id,"at":w.position,"actions":w.actions,"rest":w.rest,"bag":w.bag.duplicate()})
	var cash:Array=[]
	for at in piles:cash.append({"at":at,"value":piles[at].value})
	var slots:Array=[]
	for s in shops:slots.append([s.open,s.width,s.seller,s.stock])
	var deposits:={}
	for id in pads:deposits[id]=pads[id].remaining
	var inventory:Array=[]
	for item in game.player.bundles:inventory.append(item.get_meta("kind"))
	var data:={"money":money,"earned":earned,"storage":storage_tier,"stride":stride,"goods":goods,"mode":mode,"florist":florist,"coffee":coffee,"inputs":inputs,"output":output,"craft":crafting,"loaded":loaded,"clock":freight_clock,"pause":truck_pause,"crew":staff,"cash":cash,"shops":slots,"deposits":deposits,"bag":inventory,"jam":jam,"jam_input":jam_input,"jam_output":jam_output,"jam_time":jam_time,"crops":crops,"water":water,"pests_in":pest_timer}
	for key in data:cfg.set_value("farm",key,data[key])
	if cfg.save(save_path+".tmp")==OK and DirAccess.rename_absolute(save_path+".tmp",save_path)==OK:dirty=false
func restore(d:ConfigFile)->void:
	money=maxi(0,d.get_value("farm","money",30))
	earned=d.get_value("farm","earned",0)
	storage_tier=clampi(d.get_value("farm","storage",0),0,5)
	stride=clampi(d.get_value("farm","stride",0),0,5)
	goods=d.get_value("farm","goods",goods)
	mode=d.get_value("farm","mode",0)
	florist=d.get_value("farm","florist",false)
	jam=d.get_value("farm","jam",false)
	jam_input=d.get_value("farm","jam_input",0)
	jam_output=d.get_value("farm","jam_output",0)
	jam_time=d.get_value("farm","jam_time",-1.)
	coffee=d.get_value("farm","coffee",false)
	inputs=d.get_value("farm","inputs",inputs)
	output=d.get_value("farm","output",0)
	crafting=d.get_value("farm","craft",-1.)
	loaded=d.get_value("farm","loaded",loaded)
	freight_clock=d.get_value("farm","clock",60.)
	truck_pause=d.get_value("farm","pause",0.)
	water=clampf(d.get_value("farm","water",0.),0.,15.)
	pest_timer=clampf(d.get_value("farm","pests_in",30.),0.,35.)
	var crops:Array=d.get_value("farm","crops",[])
	for i in mini(crops.size(),game.bushes.size()):
		var bush=game.bushes[i]
		bush.age=clampf(crops[i][0],0.,bush.REGROW)
		bush.watered=crops[i][1]
		bush.flowers.visible=bush.age>=bush.REGROW
		bush.buds.visible=bush.age>=3.45 and bush.age<bush.REGROW
		if crops[i][2]:bush.infest()
	var slots:Array=d.get_value("farm","shops",[])
	for k in mini(slots.size(),shops.size()):
		shops[k].open=slots[k][0]
		shops[k].width=clampi(slots[k][1],1,3)
		shops[k].seller=slots[k][2]
		shops[k].stock=clampi(slots[k][3],0,10)
func _notification(what:int)->void:
	if game!=null and is_instance_valid(game) and is_inside_tree() and what in [NOTIFICATION_APPLICATION_PAUSED,NOTIFICATION_WM_CLOSE_REQUEST]:save_game()

func delivery_anim(customer,k:int)->void:
	var start:=stall(k)+Vector3(0,.82,.59)
	var finish:Vector3=customer.position+Vector3.UP*1.10
	for i in customer.order:
		var item:=product(self,k)
		item.scale=Vector3.ONE*.65
		item.position=start
		var t:=item.create_tween()
		t.tween_interval(i*.045)
		t.tween_property(item,"position",start.lerp(finish,.5)+Vector3.UP*.43,.14)
		t.tween_property(item,"position",finish,.14)
		t.tween_callback(item.queue_free)
