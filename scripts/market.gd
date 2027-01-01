extends Node3D
const SaveSlots=preload("res://scripts/start17_slots.gd")
const Motor=preload("res://scripts/motor28.gd")
const Facades=preload("res://scripts/market_folio.gd")
const Kiosks=preload("res://scripts/heirloom.gd")
const AtelierView=preload("res://scripts/atelier_view.gd")
const Atelier=preload("res://scripts/atelier.gd")
const District=preload("res://scripts/district_art.gd")
const Library=preload("res://scripts/model_library.gd")
const Models=preload("res://scripts/procedural_meshes.gd")
const Props=preload("res://scripts/world_props.gd")
const Art=preload("res://scripts/market_art.gd")
const Badge=preload("res://scripts/market_badge.gd")
const LANE_CAPACITY:=6
const LINE_GAP:=1.30
const RUN_COST:=[50,110,220,400,700]
const Actor=preload("res://scripts/market_actor.gd")
const Pad=preload("res://scripts/purchase_pad.gd")
const Routes=preload("res://scripts/market_navigation.gd")
const Crew=preload("res://scripts/market_crew.gd")
var daylife:=preload("res://scripts/farm_day.gd").new()
var campaign:=preload("res://scripts/season.gd").new()
var TYPES:Array=campaign.GOODS[0]
var hedge:=Node3D.new()
var fixtures:={}
var artisans:={}
var life:=preload("res://scripts/yard_life.gd").new()
const ARTISAN_RATE:=2.0
const ARTISAN_WAGES:={"mill":120,"jam":180,"kettle":250,"perfume":600}
const ARTISAN_NAMES:={"mill":"Нанять флориста","jam":"Нанять варщика","kettle":"Нанять медовара","perfume":"Нанять парфюмера"}
var boat:Node3D
var lanterns:Array=[]
var light_clock:=0.
var region_menu
var rare_nodes:Array=[null,null]
const PRICES:=[5,5,5,35,50,45,65,120]
const COST:=[0,25,60,100,180,200,280,1200]
const LIMIT:=[10,20,35,60,80,100]
const STORAGE_COST:=[100,250,500,900,1500]
const STRIDE_COST:=[160,320,590,950,1500]
const HIRE:=[[120,250,450,800,1150,1550],[200,350,600,950,1300,1750]]
const DOCK:=Vector3(-8.475,0,-6.314)
const MILL:=Vector3(-0.3,0,-7.21)
const KITCHEN:=Vector3(2.1,0,-7.252)
const WELL:=Vector3(10.365,0,-6.258)
const TREASURY:=Vector3(-11.25,0,-1.876)
const STORE_PAD:=Vector3(-5.46,0,-7.084)
const DOG_PRICE:=5000
const FREIGHT:=Vector3(-11.175,0,3.668)
const CAFE:=Vector3(4.5,0,-7.658)
const Roads=preload("res://scripts/avenues.gd")
const ENTRY:=Vector3(-.72,0,Roads.ENTRY_Z)
var old_market:=false
var pavement:MeshInstance3D
var pavement_sector:=-1
var pavement_region:=-1
const SAVE:="user://courtyard-trade.cfg"
var game
var offline_credit:=0
var offline_seconds:=0
var suspended_at:=0
var equity_clock:=0.
var money:=30
var earned:=0
const PLANT_COST:=[75,180,360,650,1100]
var storage_tier:=0
var stride:=0
var goods:=[0,0,0,0,0,0,0,0]
var shops:Array=[]
var pads:Dictionary={}
var completed_pads:Dictionary={}
var visitors:Array=[]
var workers:Array=[]
var treasury:=preload("res://scripts/treasury.gd").new()
var dog_owned:=false
var dog:Node3D
var shop_views:Array=[]
var stocks:Array=[]
var blooms_now:=0
var freight_goal:=[6,4,0,0,0,0,0,0]
var loaded:=[0,0,0,0,0,0,0,0]
var freight_clock:=60.0
var truck_pause:=0.
var boat_wait_span:=5.
var departing_crates:=0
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
var depot_plate:Badge
var depot_sign:Label3D
var water_icon:=Node3D.new()
var workshop_sign:Label3D
var truck_sign:Label3D
var first_sale_guest:Node3D
var first_sale_left:=0.
var nearest_pad:Node3D
var hud
var audio:=preload("res://scripts/farm_audio.gd").new()
var routes:=Routes.new()
var crew:=Crew.new()
var growth:=preload("res://scripts/growth.gd").new()
var room_art:=AtelierView.new()
var stock25:=preload("res://scripts/stock25.gd").new()
var readouts:={}
var bottle_badge:MeshInstance3D
var bottle_time:=0.
var apiary:Node3D
var porter_at_dock:=false
var coffeemaker:Node3D
var worktable:Node3D
var legacy_layout:=false
var initialized:=false
var save_path:=SAVE
var saving:=true
var booth_tints:=[Color("#ec849b"),Color("#bd98ee"),Color("#ff8b6a"),Color("#e9bf68"),Color("#e58699"),Color.GOLD,Color.CORAL,Color.PLUM]

func start(owner_game,enable_save:bool) -> void:
	game=owner_game
	hud=game.controls
	saving=enable_save
	crew.market=self
	campaign.m=self
	campaign.guild.setup(self)
	add_child(hedge)
	for k in TYPES.size():
		shops.append({"open":k==0,"width":1,"seller":false,"stock":0,"lanes":[[],[],[]]})
		shop_views.append(null)
		stocks.append(null)
	var saved:=ConfigFile.new()
	var loaded:=saving and saved.load(save_path)==OK
	if saving and FileAccess.file_exists(save_path):
		# Reloading from a different scene can bypass the title screen.
		# Never autosave over a known incomplete modern farm.
		var modern:=SaveSlots.is_modern(saved)
		if not loaded or (modern and SaveSlots.summary(saved).is_empty()):
			loaded=SaveSlots.repair(save_path) and saved.load(save_path)==OK
			if not loaded:
				saving=false
				saved.clear()
				if get_tree().current_scene==game:get_tree().change_scene_to_file.call_deferred("res://scenes/title.tscn")
	if loaded:
		campaign.region=saved.get_value("atlas","region",0)
		campaign.slots=saved.get_value("atlas","slots",{})
		campaign.profile.merge(saved.get_value("atlas","profile",{}),true)
		game.set_meta("yard_region",campaign.region)
		restore(saved)
	game.set_meta("yard_region",campaign.region)
	if saving:preload("res://scripts/start17_prefs.gd").apply(save_path,campaign.profile)
	campaign.guild.prepare()
	TYPES=campaign.GOODS[campaign.region]
	dog_owned=dog_owned or campaign.profile.pet
	game.player.harvested.connect(manual_pick)
	if campaign.deals.is_empty():
		for i in campaign.offer_count():campaign.replace_offer(i)
	add_child(audio)
	audio.set_enabled(campaign.profile.sound_on)
	game.set_wide_view(campaign.profile.wide_view,true)
	campaign.rewards_changed.connect(hud.queue_redraw)
	hud.bind_market(self)
	depot_plate=Badge.new()
	depot_plate.setup(self,DOCK+Vector3(0,3.54,-2.14),2.85,.45,"Центральный склад",.25)
	depot_sign=depot_plate.lettering
	jam_sign=workshop_board("jam")
	workshop_sign=workshop_board("mill")
	var freight_board:=Badge.new()
	freight_board.setup(self,FREIGHT+Vector3(.34,1.64,.35),3.10,.85,"",.22)
	truck_sign=freight_board.lettering
	truck_sign.set_meta("board",freight_board)
	fixtures["aisles"]=Models.instance(self,Props.new().service_walks())
	room_art.setup(self,"barn",campaign.region,DOCK+Vector3.FORWARD*1.61)
	stock25.setup(self)
	var nav:=routes
	add_child(nav)
	var blocked:Array[Rect2]=[]
	for rect in game.footprints:blocked.append(rect)
	for k in shops.size():
		var at:=stall(k)
		blocked.append(Rect2(Vector2(at.x-1.10,at.z-.71),Vector2(2.20,1.42)))
	blocked.append(Rect2(MILL.x-.90,MILL.z-1.69,1.8,1.18))
	blocked.append(Rect2(CAFE.x-.47,CAFE.z-1.37,.94,.88))
	blocked.append(Rect2(KITCHEN.x-.43,KITCHEN.z-1.29,.86,.75))
	daylife.barriers=blocked.duplicate()
	nav.configure(blocked)
	treasury.collected.connect(func():audio.cue("coin"))
	add_child(treasury)
	treasury.position=TREASURY
	if dog_owned:spawn_dog()
	game.player.add_child(water_icon)
	var drop:=Models.new()
	drop.shape("round",Vector3.ZERO,Vector3(.19,.27,.19),Color("#62d9f4"))
	drop.shape("round",Vector3(.025,.11,0),Vector3(.09,.17,.09),Color("#a8efff"))
	Models.instance(water_icon,drop.finish())
	water_icon.position=Vector3(.46,2.1,0)
	water_icon.hide()
	game.player.inventory_changed.connect(func(_n:int):dirty=true)
	for k in shops.size():
		if shops[k].open:open_booth(k)
	refresh_facilities()
	refresh_pads()
	if saving and saved.has_section("farm"):
		for w in saved.get_value("farm","crew",[]):
			var actor=hire(w.role,w.get("shop",-1))
			crew.introduce(actor,workers.size()-1,w)
			actor.position=expanded_position(w.at) if legacy_layout else w.at
			if old_market:
				actor.position=Roads.migrate(actor.position)
				for k in shops.size():
					var local:Vector3=actor.position-stall(k)
					if shops[k].open and absf(local.x)<1.36 and absf(local.z)<1.04:actor.position=desk(k)
			actor.actions=w.actions
			actor.rest=w.rest
			if actor.rest=="coffee":actor.cooldown=clampf(float(w.get("coffee_time",0.)),0.,.85)
			actor.cart=w.get("cart",false)
			actor.bag=w.bag
			actor.delivering=w.get("delivering",false)
			if actor.role=="porter" and actor.rest=="":
				# Resume an explicit one-time instruction, including its pickup
				# phase. Never take the same goods out of the store a second time.
				var parcel=w.get("courier",{})
				if (parcel is Dictionary and parcel.get("id","") in ["truck","mill","jam","kettle","perfume"]
						and parcel.get("k",-1) in range(8) and parcel.get("qty") is int
						and parcel.qty>0 and parcel.get("taken") is bool):
					if (parcel.taken and actor.bag.count(parcel.k)>0) or (not parcel.taken and actor.bag.is_empty()):
						daylife.dispatch[actor]=parcel.duplicate()
				elif w.get("truck_sku",-1) in actor.bag and truck_pause<=0:
					actor.job=crew.job("truck",w.truck_sku,loading_point())
			crew.show_pack(actor)
		treasury.set_amount(saved_treasury(saved))
		for k in saved.get_value("farm","bag",[]):game.player.collect(k,game.player.position)
		for id in pads:
			var deposits:Dictionary=saved.get_value("farm","deposits",{})
			var due:int=deposits.get(id,pads[id].price)
			if deposits.has(id) and campaign.prestige>=2 and not saved.has_section_key("farm","linear_prices"):
				# Keep previous payments in full when converting a high-prestige farm.
				var old:=roundi(pads[id].price*pow(2.,campaign.prestige)/(1+campaign.prestige))
				due=pads[id].price-maxi(0,old-due)
			pads[id].remaining=0 if pads[id].price==0 else clampi(due,1,pads[id].price)
			pads[id].refresh()
	apply_sector()
	region_menu=preload("res://scripts/campaign_menu.gd").new()
	hud.add_child(region_menu)
	region_menu.setup(self)
	hud.update_insets()
	if saving:
		if saved.has_section_key("farm","guests"):restore_guests(saved.get_value("farm","guests"))
		else:
			for i in 3:client_spawn(true)
	refresh_status()
	add_child(life)
	life.setup(self)
	add_child(daylife)
	daylife.setup(self)
	growth.setup(self)
	initialized=true
	if saving and saved.has_section("farm"):
		offline_credit=int(saved.get_value("farm","offline_credit",0))
		offline_seconds=int(saved.get_value("farm","offline_seconds",0))
		offline_since(int(saved.get_value("farm","last_seen",0)))
		if offline_credit>0:region_menu.show_page("С возвращением")
	# Older completed trains had no payout. Commit the ledger and gems together.
	if daylife.reward_train():save_game()

func pitch(k:int)->int:
	return daylife.state["stalls"][k] if daylife.state.has("stalls") else k
func stall(k:int)->Vector3:
	# Two cross passages divide the flower, pantry and perfumery counters.
	return Roads.stand(pitch(k))
func desk(k:int)->Vector3:return stall(k)+Vector3(1.34,0,-.83)
func freight_open()->bool:return campaign.sector>=2 and shops[2].open

# Give the active cart or trailer priority over automatic transfers. A parked
# vehicle still carries the goods, but must not block a porter indefinitely.
func freight_room(k:int,include_parked:=false)->int:
	var n:int=freight_goal[k]-loaded[k]
	if n<=0:return 0
	if include_parked or daylife.towing:n-=daylife.state.cart.count(k)
	var tech=game.machines
	if (include_parked or tech.active=="tractor") and tech.state.get("shipping",false):
		n-=tech.state.load.count(k)
	return maxi(0,n)

# Calculate a new withdrawal from the warehouse. Never count the calling
# worker's own reservation twice, or stock already en route to a workshop.
func freight_remaining(k:int,except_carrier=null)->int:
	var n:=freight_room(k,except_carrier==null)
	if n<=0:return 0
	for w in workers:
		if w==except_carrier or w.role!="porter" or w.rest!="":continue
		if daylife.dispatch.has(w):
			var order:Dictionary=daylife.dispatch[w]
			if order.id=="truck" and order.k==k:
				n-=w.bag.count(k) if order.taken else order.qty
		elif w.job.get("verb","")=="take" and w.job.get("dest","")=="truck" and w.job.k==k:
			n-=w.job.units
		elif w.job.get("verb","")=="truck" or (w.job.is_empty() and w.delivering):
			n-=w.bag.count(k)
		if n<=0:return 0
	return n
func sign_at(at:Vector3,value:String,pixel:float)->Label3D:
	var tag:=Label3D.new()
	add_child(tag)
	tag.position=at
	tag.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	tag.no_depth_test=true
	tag.outline_size=11
	tag.outline_modulate=Color("#35483f")
	tag.modulate=Color("#fff6d8")
	tag.font_size=42
	tag.pixel_size=pixel
	tag.text=value
	return tag
func change_money(n:int)->void:
	money+=n
	if game and game.expansion.ready:game.expansion.economy.change(n)
	hud.balance=money
	hud.queue_redraw()
	dirty=true
var patrol_clock:=0.
func patrol(dt:float)->void:
	if not campaign.free or not campaign.profile.get("patrol",true):return
	patrol_clock-=dt
	if patrol_clock>0:return
	patrol_clock=9.
	if not workers.any(func(w):return w.role=="gatherer" and w.rest==""):return
	for bush in game.bushes:
		if bush.visible and bush.infested and bush.clearing<=0:
			bush.clear_swarm(false)
			dirty=true
			return

func pest_reward()->void:
	campaign.record_stat(3)
	change_money(10)
func add_pad(id:String,at:Vector3,title:String,price:int)->void:
	price=campaign.challenge(roundi(price*(1. if id in ["gate","fountain","coffee"] else campaign.COST[campaign.level])))
	if pads.has(id):
		var existing=pads[id]
		existing.remaining=maxi(0,price-(existing.price-existing.remaining))
		existing.price=price
		existing.refresh()
		return
	if completed_pads.has(id):
		var next=completed_pads[id]
		completed_pads.erase(id)
		next.position=at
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
	if id.begins_with("seller") or id.begins_with("lane"):pad.scale.x=.92
	pad.paid.connect(bought)
	pads[id]=pad
func refresh_pads()->void:
	if storage_tier<5:add_pad("store",STORE_PAD,"Амбар +",STORAGE_COST[storage_tier])
	if campaign.sector>=2 and shops[2].open and not jam:add_pad("jam",KITCHEN,["Варка варенья","Фруктовый бар","Варка джема"][campaign.region],150)
	if campaign.sector>=1 and not florist:add_pad("mill",MILL,["Стол флориста","Стол для миксов","Мастерская венков"][campaign.region],80)
	if campaign.level>=2 and not coffee and shops[2].open:add_pad("coffee",CAFE,"Кофемашина",450)
	for station in ARTISAN_WAGES:
		var built:bool=workshop_built(station)
		if built and not campaign.hired_artisans.has(station):
			var at:=workshop_location(station)
			add_pad("hire_"+station,at+Vector3(-1.65,0,1.50),ARTISAN_NAMES[station],ARTISAN_WAGES[station])
	for k in shops.size():
		var s:Dictionary=shops[k]
		if not s.open:
			if campaign.sector>=[0,0,1,1,2,3,3,4][k] and (k!=3 or florist) and (k!=4 or jam) and (k not in [5,6] or campaign.structures.has("kettle")) and (k!=6 or campaign.level>=4) and (k!=7 or campaign.structures.has("perfume")):add_pad("open%d"%k,stall(k),TYPES[k],COST[k])
			continue
		if not s.seller:add_pad("seller%d"%k,stall(k)+Vector3(0,0,-1.38),"Продавец",85+k*25)
		if s.width<mini(3,campaign.level+1):add_pad("lane%d"%k,stall(k)+Vector3(0,0,-2.94),"Очередь +",[95,235][s.width-1])
	if campaign.gate_ready():
		add_pad("gate",Roads.gate_at(campaign.sector),"Расширить территорию",0)
		if orchard and pavement_sector==campaign.sector:orchard.ready_light(true)
	for id in ["hive","kettle","perfume","fountain"]:
		if campaign.structures.has(id) or campaign.sector<(4 if id in ["perfume","fountain"] else 3):continue
		if id=="fountain" and (campaign.level<6 or campaign.fountain>=3):continue
		var cost:int={"hive":180,"kettle":220,"perfume":950,"fountain":[2000,5000,10000][mini(2,campaign.fountain)]}[id]
		add_pad(id,facility_at(id),{"hive":"Пасека","kettle":"Медоварня","perfume":"Фабрика духов","fountain":"Фонтан"}[id],cost)

static func expanded_position(at:Vector3)->Vector3:
	return Vector3(at.x*1.5,at.y,at.z*1.4)

static func facility_at(id:String)->Vector3:
	return expanded_position({"hive":Vector3(7,0,-5.7),"kettle":Vector3(9.4,0,-.2),"perfume":Vector3(15,0,-4.6),"fountain":Vector3(11,0,-4.6)}[id])

static func clear_for_bush(at:Vector3)->bool:
	for station in ["kettle","perfume"]:
		var site:=facility_at(station)
		if at.distance_to(site)<2.5 or at.distance_to(site+Vector3.FORWARD*.93)<2.5:return false
	return true

# Pay the same outstanding deposit as the physical pad. An old card cannot
# charge a later tier, or a different balance than the one the player saw.
func expand_storage(tier:int,due:int)->void:
	if tier!=storage_tier or tier>=5 or not pads.has("store"):return
	var pad=pads.store
	if due!=pad.remaining or due<0 or money<due:return
	pad.remaining=0
	change_money(-due)
	bought(pad)

func bought(pad)->void:
	var id:String=pad.code
	var old_annex:Mesh=room_art.tier_view.mesh if id=="store" and is_instance_valid(room_art.tier_view) else null
	pads.erase(id)
	pad.hide()
	completed_pads[id]=pad
	if id=="gate":
		campaign.sector+=1
		if campaign.sector==2:truck_pause=2.5
		campaign.income=0
		apply_sector(true)
	elif id=="fountain":
		campaign.fountain+=1
		apply_sector()
	elif id in ["hive","kettle","perfume"]:
		campaign.structures[id]=true
		apply_sector()
	elif id.begins_with("hire_"):
		var station:=id.trim_prefix("hire_")
		campaign.hired_artisans[station]=true
		staff_workshop(station,workshop_model(station))
	elif id=="store":storage_tier+=1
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
			shop_views[k].scale.x=.768+.055*(shops[k].width-1)
			shop_views[k].mesh=Facades.checkout(campaign.region,k,shops[k].width)
			mark_queue(k)
		else:
			shops[k].seller=true
			hire("seller",k)
	refresh_facilities()
	refresh_pads()
	if pads.has(id):pads[id].wait_exit=true
	growth.build(id)
	if old_annex and growth.sites.has(id):growth.seam(growth.sites[id],old_annex)
	dirty=true
	refresh_status()
	save_game()

func open_booth(k:int)->void:
	var at:=stall(k)
	var offset:Vector3=game.player.position-at
	if absf(offset.x)<1.40 and absf(offset.z)<1.0:
		game.player.position=desk(k)
	var model:=Models.instance(self,Facades.checkout(campaign.region,k,shops[k].width),at)
	model.scale=Vector3(.768+.055*(shops[k].width-1),.85,.78)
	var canopy:=Models.instance(model,Facades.facade(campaign.region,k,1),Vector3.ZERO)
	canopy.name="Shopfront"
	canopy.scale.y=2.946/maxf(.25,canopy.get_aabb().size.y)
	var circle:=Models.new()
	for j in 12:
		var a:=TAU*j/12.
		circle.shape("round",Vector3(.463*cos(a),.084,.463*sin(a)),Vector3(.098,.034,.099),Color("#fff6bf"))
	Models.instance(self,circle.finish(),desk(k))
	var porch:=Props.new()
	for i in 10:porch.slab(Vector3((i-4.5)*.24,.088,-.91),.232,1.15,.048,.024,Props.OAK.lightened(.11+.035*(i%3)),Props.OAK)
	daylife.booth(model,k)
	var deck:=Models.instance(self,porch.finish(),at)
	if initialized:
		deck.scale.x=.01
		deck.create_tween().tween_property(deck,"scale:x",1.,.35)
	shop_views[k]=model
	mark_queue(k)
	var lamp:=Models.new()
	lamp.shape("round",Vector3.ZERO,Vector3(.22,.31,.22),Color("#ffe3a2"))
	var lantern:=Models.instance(self,lamp.finish(),at+Vector3(-.900,1.39,.293))
	var mat:=StandardMaterial3D.new()
	mat.albedo_color=Color("#ffdd8a")
	mat.emission=Color("#ffb85b")
	mat.emission_enabled=true
	mat.emission_energy_multiplier=3.
	lantern.material_override=mat
	lanterns.append(lantern)
	var pool:=OmniLight3D.new()
	pool.light_color=Color("#ffbe6a")
	pool.light_energy=.78
	pool.omni_range=2.86
	pool.position=Vector3(.51,.43,.98)
	lantern.add_child(pool)
	game.boundary(at+Vector3.UP*.50,Vector3(2.21,1.,1.35))
	model.name="Store%d"%k
	var display:=preload("res://scripts/market_counter.gd").new()
	add_child(display)
	display.kind=k
	display.rotation.y=model.rotation.y
	display.position=at+Vector3(-.21,.86,.181).rotated(Vector3.UP,model.rotation.y)
	stocks[k]=display
	if campaign.shelves.has(k):add_sidecase(k)
	display.sync(shops[k].stock,false)
func mark_queue(k:int)->void:
	var booth:Node3D=shop_views[k]
	var marks:=booth.get_node_or_null("QueueInlay") as MeshInstance3D
	if not marks:
		marks=MeshInstance3D.new()
		marks.name="QueueInlay"
		booth.add_child(marks)
		marks.top_level=true
		marks.global_transform=Transform3D(Basis.IDENTITY,stall(k))
		marks.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var painter:=preload("res://scripts/hedge28.gd").new()
	# A small sandstone forecourt grows with the open lanes.
	var apron_width:float=1.48+1.15*(shops[k].width-1)
	# One planted edge frames the queue. The other side is the exit aisle.
	for i in LANE_CAPACITY:
		var z:=1.65+LINE_GAP*i
		var x:float=-apron_width*.5-.16-.22*pow(float(i)/(LANE_CAPACITY-1),2.)
		painter.section(x,z,LINE_GAP,i,booth_tints[k])
	var slot_mesh:=Models.new()
	slot_mesh.slab(Vector3(0,.084,0),.64,.63,.025,.13,Color("#d4c997"),Color("#caba90"))
	for side in [-1,1]:slot_mesh.shape("round",Vector3(side*.11,.10,0),Vector3(.09,.014,.17),Color("#b9b08a"))
	var mesh:=slot_mesh.finish()
	for old in marks.get_children():old.free()
	for lane in shops[k].width:
		var positions:=MultiMesh.new()
		positions.transform_format=MultiMesh.TRANSFORM_3D
		positions.mesh=mesh
		positions.instance_count=LANE_CAPACITY
		for i in LANE_CAPACITY:
			var at:=Vector3((lane-.5*(shops[k].width-1))*1.15,0,1.65+LINE_GAP*i)
			positions.set_instance_transform(i,Transform3D(Basis.IDENTITY,at))
		var layer:=MultiMeshInstance3D.new()
		layer.multimesh=positions
		marks.add_child(layer)
		positions.visible_instance_count=mini(LANE_CAPACITY,shops[k].lanes[lane].size())
	var step:=Vector3(2.42,.06,Roads.exit_z(pitch(k))-stall(k).z)
	marks.mesh=painter.row(step,campaign.shelves.has(k))
	if pavement and pavement_sector==campaign.sector and pavement_region==campaign.region:lay_paths()

func update_stock(k:int,customer:Node3D=null)->void:
	stocks[k].sync(shops[k].stock,true,customer)
func product(parent:Node3D,k:int)->Node3D:
	return preload("res://scripts/produce.gd").place(parent,k)
func workshop_built(id:String)->bool:
	if id=="jam":return jam
	if id=="mill":return florist
	return campaign.structures.has(id)

func workshop_location(id:String)->Vector3:
	if id=="jam":return KITCHEN
	if id=="mill":return MILL
	return facility_at(id)

func workshop_model(id:String)->Node3D:
	if id=="mill":return worktable
	if id=="jam":return stove
	return fixtures.get(id)

func staff_workshop(id:String,station:Node3D)->void:
	if artisans.has(id) or not campaign.hired_artisans.has(id):return
	# Use the same boot support and contact shadows as the walking staff.
	# Artisan identity, workpiece sockets and saves still belong to the visual.
	var stand:=Actor.new()
	add_child(stand)
	stand.setup(id,station.position+Vector3(-1.07,0,.38))
	stand.rotation.y=1.92
	var person:=stand.skin
	person.name={"mill":"Florist","jam":"JamCook","kettle":"HoneyMaker","perfume":"Perfumer"}[id]
	artisans[id]=person
	var workpiece:=product(person,{"mill":3,"jam":4,"kettle":5,"perfume":7}[id])
	workpiece.name="Workpiece"
	workpiece.position=Vector3(.012,{"mill":.948,"jam":.954,"kettle":.996,"perfume":1.038}[id],.341)
	workpiece.scale=Vector3.ONE*.64
	preload("res://scripts/work_contact.gd").work(person,workpiece)

func artisan_rate(id:String,source:="")->float:
	return game.machines.rate(id if source.is_empty() else source)*growth.bonus(id if source.is_empty() else source)*(1.75 if life.helping==id else 1.0)*(ARTISAN_RATE if campaign.hired_artisans.has(id) else 1.0)*(1.5 if campaign.exhibition(2) else 1.)

func work_gesture(id:String)->void:
	if artisans.has(id):
		var artisan_view:Node3D=artisans[id]
		var batches:=int(artisan_view.get_meta("batches",0))+1
		artisan_view.set_meta("batches",batches)
		if batches%6==0:
			var prop:=Models.instance(self,District.goods(self,{"jam":4,"mill":3,"kettle":5,"perfume":7}[id]),to_local(artisan_view.global_position)+Vector3(.31,.98,.12))
			var aside:=prop.create_tween()
			aside.tween_property(prop,"rotation:z",-.65,.22)
			aside.tween_property(prop,"position",prop.position+Vector3(.29,-.20,-.16),.31)
			aside.tween_callback(prop.queue_free)
		artisans[id].action(&"Interact")
		var artisan:Node3D=artisans[id]
		var gesture:=artisan.create_tween().set_trans(Tween.TRANS_SINE)
		gesture.tween_property(artisan,"rotation:z",{"mill":-.048,"kettle":.036,"jam":.029,"perfume":-.031}[id],.33)
		gesture.tween_property(artisan,"rotation:z",0.,.39)
		var tool:Node3D=artisan.get_node_or_null("Workpiece")
		if tool:
			artisans[id].look_at_point(tool.global_position,.72)
			var rest:Vector3=tool.get_meta("home",tool.position)
			tool.set_meta("home",rest)
			var motion:Tween=tool.get_meta("gesture") if tool.has_meta("gesture") else null
			if motion and motion.is_valid():motion.kill()
			motion=tool.create_tween().set_trans(Tween.TRANS_SINE)
			tool.set_meta("gesture",motion)
			var up:float={"mill":.101,"kettle":.068,"jam":.074,"perfume":.144}[id]
			var tilt:Vector3={"mill":Vector3(.084,.28,.16),"kettle":Vector3(.044,-.23,-.063),"jam":Vector3(.05,.34,.049),"perfume":Vector3(-.147,-.188,.02)}[id]
			motion.tween_property(tool,"position",rest+Vector3(.025,up,.017),.35)
			motion.parallel().tween_property(tool,"rotation",tilt,.35)
			motion.tween_property(tool,"position",rest,.37)
			motion.parallel().tween_property(tool,"rotation",Vector3.ZERO,.37)

func finish_product(id:String,k:int,away:=false)->void:
	daylife.finished(k)
	if away:return
	if id in ["kettle","perfume"]:game.machines.dispatch(id,k,true)
	if k==7 and id=="perfume":
		bottle_time=1.05
		if not bottle_badge:
			bottle_badge=Models.instance(self,District.goods(self,7))
			bottle_badge.name="ReadyBottle"
			bottle_badge.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			bottle_badge.hide()
	var station:Node3D=workshop_model(id)
	if not station:return
	var item:=Models.instance(self,District.goods(self,k))
	if k==3 and daylife.state.get("silver_sale",false):
		var star:=Models.new()
		star.shape("round",Vector3.UP*.13,Vector3(.26,.08,.23),Color("#e7e2ff"))
		Models.instance(item,star.finish())
	if k==7 and daylife.state.spicy:daylife.spice_shelf(item)
	var start:=workshop_location(id)+Vector3(.38,.655,-.375)
	var end:=workshop_location(id)+Vector3(.78,.55,-.36)
	if id=="mill" and campaign.region==0:
		var ribbon:=Models.new()
		for side in [-1,1]:
			ribbon.shape("round",Vector3(.06*side,.02,0),Vector3(.15,.047,.07),Color("#f5bc76"),Vector3(0,0,.4*side))
		var bow:=Models.instance(item,ribbon.finish())
		bow.scale=Vector3.ONE*.06
		bow.create_tween().tween_property(bow,"scale",Vector3.ONE,.22)
	var tween:=item.create_tween()
	item.position=start
	tween.tween_interval(.22 if id=="mill" else .08)
	tween.tween_method(func(t:float):
		item.position=start.lerp(end,t)+Vector3.UP*.39*sin(PI*t)
		item.scale=Vector3.ONE*lerpf(.82,.54,t),0.,1.,.36)
	tween.tween_callback(item.queue_free)

func workshop_board(id:String)->Label3D:
	if not readouts.has(id):
		var panel:=Badge.new()
		var height:float={"mill":2.65,"jam":2.25,"kettle":2.39,"perfume":2.81}[id]
		var at:=workshop_location(id)+Vector3(0,height,-1.47)
		panel.setup(self,at,2.77,.435,"",.229)
		panel.no_depth_test=true
		panel.lettering.no_depth_test=true
		panel.hide()
		panel.lettering.hide()
		readouts[id]=panel
	return readouts[id].lettering

func refresh_facilities()->void:
	if storage_tier!=int(room_art.get_meta("tier",-1)):
		room_art.set_meta("tier",storage_tier)
		room_art.expand(storage_tier)
		room_art.inspect_stock(goods,LIMIT[storage_tier])
		stock25.sync(goods,LIMIT[storage_tier])
	if florist and not worktable:
		worktable=AtelierView.new()
		worktable.setup(self,"mill",campaign.region,MILL+Vector3.FORWARD*1.10)
		staff_workshop("mill",worktable)
		game.boundary(worktable.position+Vector3.UP*.4,Vector3(1.65,.8,1.08))
	if jam and not stove:
		stove=AtelierView.new()
		stove.setup(self,"jam",campaign.region,KITCHEN+Vector3.FORWARD*.97)
		staff_workshop("jam",stove)
		game.boundary(stove.position+Vector3.UP*.42,Vector3(.86,.84,.75))
	if coffee and not coffeemaker:
		coffeemaker=AtelierView.new()
		coffeemaker.setup(self,"coffee",campaign.region,CAFE+Vector3.FORWARD*.93)
		game.boundary(coffeemaker.position+Vector3.UP*.48,Vector3(.90,.96,.75))

func refresh_status()->void:
	dress_districts()
	for k in shops.size():
		if not shop_views[k]:continue
		var marks:Node=shop_views[k].get_node("QueueInlay")
		for lane in marks.get_child_count():marks.get_child(lane).multimesh.visible_instance_count=mini(LANE_CAPACITY,shops[k].lanes[lane].size())
	hud.pad_title=""
	nearest_pad=null
	var nearest_dist:=12.25
	for p in pads.values():
		var ds:float=p.position.distance_squared_to(game.player.position)
		if p.visible and ds<nearest_dist:
			nearest_dist=ds
			nearest_pad=p
	for pad in pads.values():
		var delta:Vector3=game.player.position-pad.position
		var near_pad:bool=pad.contains_feet(delta) if pad.code=="gate" else absf(delta.x)<.72 and absf(delta.z)<.55
		if not daylife.towing and pad.visible and near_pad:
			hud.pad_title=({"hire_jam":"Автоподача · 2,5 → 1,25 с","hire_mill":"Автоподача · 2 → 1 с","hire_kettle":"Соты 6 → 3 с · мёд 2,5 → 1,25 с","hire_perfume":"Духи · 3 → 1,5 с"}.get(pad.code,pad.title))
			break
	hud.depot_near=game.player.position.distance_squared_to(DOCK)<1.55*1.55
	if coffeemaker and not coffeemaker.has_meta("signed"):
		sign_at(CAFE+Vector3(0,2.04,-1.22),"Кофе",.005)
		coffeemaker.set_meta("signed",true)
	if hud.pad_title.is_empty():
		for id in ["mill","jam","hive","kettle","perfume"]:
			if not workshop_built(id):continue
			var site:=workshop_location(id)
			if game.player.position.distance_to(site)<1.9:hud.pad_title=workshop_hint(id)
	# One legible recipe, above the active machine, never behind hats.
	for id in readouts:
		var panel:Sprite3D=readouts[id]
		var label:Label3D=readouts[id].lettering
		var pos:=workshop_location(id)
		panel.visible=workshop_built(id) and game.player.position.distance_squared_to(pos)<10.24
		label.visible=panel.visible
		if id=="perfume" and bottle_badge:
			bottle_badge.visible=panel.visible and bottle_time>0.
			if bottle_badge.visible:
				var art_size:=.84/maxf(.03,bottle_badge.mesh.get_aabb().size.y)
				bottle_badge.scale=Vector3.ONE*art_size
				bottle_badge.position=panel.position+game.camera.global_basis.y*.75-bottle_badge.mesh.get_aabb().get_center()*art_size
		if not panel.visible:continue
		if id=="perfume" and bottle_time>0.:
			label.text="Готово · +1"
		elif id=="jam":
			label.text="%s %d/3 → %s %d/6"%[order_icon(2),jam_input,order_icon(4),jam_output]
		elif id=="mill":
			label.text="%s %d/2 + %s %d/2 → %s %d/6"%[order_icon(0),inputs[0],order_icon(1),inputs[1],order_icon(3),output]
		else:
			label.text=workshop_hint(id)
		var count:=maxi(1,label.text.length())
		var w:=clampf(count*.145,2.31,4.52)
		panel.scale.x=w/3.6
		label.pixel_size=minf(.242,(w-.20)/(count*.61))/64.
	truck_sign.visible=freight_open()
	truck_sign.get_meta("board").visible=truck_sign.visible
	if freight_open():truck_sign.text=("%s · %d с\n%s"%["Катер" if campaign.region==1 else "Фура",ceili(freight_clock),visual_manifest()]) if truck_pause<=0 else ("Следующий рейс · %d с"%ceili(truck_pause))
	if freight_open() and truck_pause>0 and not campaign.freight_receipt.is_empty():truck_sign.text+="\n"+campaign.freight_receipt
	if freight_open() and game.player.position.distance_to(loading_point())<3.6:
		if truck_pause<=0 and loaded.any(func(n):return n>0):truck_sign.text+="\nОплата за полный груз"
		elif campaign.region==1 and truck_pause<=0:truck_sign.text+="\n"+boat_preview()
	if freight_open():
		var rows:=truck_sign.text.count("\n")+1
		truck_sign.get_meta("board").scale.y=(.20+rows*.32)/1.28
		var longest:=0
		for line in truck_sign.text.split("\n"):longest=maxi(longest,line.length())
		truck_sign.pixel_size=minf(.22,4.7/maxi(1,longest))/64.
	hud.balance=money
	hud.queue_redraw()
	hud.update_menu()

func saved_treasury(cfg:ConfigFile)->int:
	if cfg.has_section_key("farm","treasury"):
		return maxi(0,int(cfg.get_value("farm","treasury")))
	var total:=0
	for pile in cfg.get_value("farm","cash",[]):
		if pile is Dictionary:total+=maxi(0,int(pile.get("value",0)))
	return total

func record_use(k:int,destination:String)->void:
	if k in [3,5,6]:campaign.last_use[k]=destination

func perfume_honey()->int:return 6 if daylife.state.spicy else 5

func drop_cash(at:Vector3,value:int,sku:=-1)->void:
	var receipt:=campaign.sale(value)
	if sku>=0 and game.expansion.ready:game.expansion.economy.sale(sku,receipt)
	campaign.on_revenue(receipt)
	treasury.deposit(at,receipt,0. if at==FREIGHT else .88)
	dirty=true

func pickup()->void:
	var paid:int=treasury.collect(game.player)
	if paid>0:
		change_money(paid)
		if OS.get_name()=="Android" and campaign.profile.vibrate:Input.vibrate_handheld(15)
	elif dog:
		paid=treasury.collect(dog)
		if paid>0:change_money(paid)

func estate_available()->bool:
	return shops.all(func(s):return s.open)

func buy_dog()->void:
	if dog_owned or not estate_available() or money<DOG_PRICE:return
	change_money(-DOG_PRICE)
	dog_owned=true
	campaign.profile.pet=true
	spawn_dog()
	save_game()

func spawn_dog()->void:
	dog=preload("res://scripts/estate_dog.gd").new()
	add_child(dog)
	dog.position=DOCK+Vector3(.27,0,.42)

func hire(role:String,k:=-1):
	var w:=Actor.new()
	add_child(w)
	w.setup(role,desk(k) if role=="seller" else DOCK+Vector3(.30,0,.28))
	w.shop_id=k
	crew.introduce(w,workers.size())
	workers.append(w)
	dirty=true
	return w
func hire_cap(role:int)->int:
	if role==1 and campaign.prestige>0 and campaign.legacy_choice==1 and campaign.level==0:return 1
	return [[0,0],[3,2],[4,3],[4,4],[5,5],[6,6],[6,6]][campaign.level][role]

func hire_cost(role:int)->int:
	var count:=0
	for w in workers:
		if w.role==["gatherer","porter"][role]:count+=1
	var cap:=hire_cap(role)
	if role==1 and campaign.prestige>0 and campaign.legacy_choice==1 and campaign.level==0 and count==0:return campaign.challenge(HIRE[1][0])
	return campaign.challenge(HIRE[role][count]) if count<cap and campaign.sector>=1 else -1
func buy_staff(role:int)->void:
	var cost:=hire_cost(role)
	if cost<0 or money<cost:return
	change_money(-cost)
	hire(["gatherer","porter"][role])
	save_game()
func planting_cost()->int:
	var tier:int=game.planted_rows
	if tier>=PLANT_COST.size() or campaign.sector<game.ROW_SECTORS[tier]:return -1
	return campaign.challenge(PLANT_COST[tier])

func buy_planting()->void:
	var cost:=planting_cost()
	if cost<0 or money<cost:return
	change_money(-cost)
	game.plant_rows(game.planted_rows+1)
	apply_sector()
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
	campaign.return_goods()
	life.deliver_family()
	game.machines.transfer()
	var player=game.player
	for k in shops.size():
		if not shops[k].open:continue
		if stocks[k].restock_pause<=0. and shops[k].stock<display_capacity(k):
			var by_hand:bool=minf(player.position.distance_to(desk(k)),player.position.distance_to(stall(k)+Vector3.BACK*1.12))<1.08 and player.unload(k,stall(k)+Vector3.UP*.55,stocks[k])
			if by_hand or (service(k) and retail_stock(k)>0):
				if k==7:daylife.move_jars(1,"basket" if by_hand else "store","sell")
				if not by_hand:
					goods[k]-=1
					record_use(k,"витрина")
				else:
					var attendant=available_seller(k)
					if attendant:
						attendant.rotation.y=atan2(player.position.x-attendant.position.x,player.position.z-attendant.position.z)
						attendant.skin.action(&"Interact")
				shops[k].stock+=1
				update_stock(k)
				dirty=true
	if not campaign.porch_light and player.position.distance_to(DOCK)<1.06 and not daylife.depot_lock and not hud.modal_open() and not daylife.towing:
		for k in TYPES.size():
			if goods[k]<LIMIT[storage_tier] and player.unload(k,DOCK):
				if k==7:daylife.move_jars(1,"basket","store")
				goods[k]+=1
				dirty=true
				break
	if florist and player.position.distance_to(MILL)<1.03:
		var fed:=false
		for k in 2:
			if inputs[k]<2 and (player.count_kind(k)>0 or campaign.available(k,true)>0):
				if not player.unload(k,MILL):goods[k]-=1
				inputs[k]+=1
				fed=true
				dirty=true
				break
		if not fed and (output>0 or campaign.available(3)>0) and player.collect(3,MILL):
			if output>0:output-=1
			else:goods[3]-=1
			dirty=true
	if jam and player.position.distance_to(KITCHEN)<.96:
		if jam_input<3 and (player.count_kind(2)>0 or campaign.available(2,true)>0):
			if not player.unload(2,KITCHEN):goods[2]-=1
			jam_input+=1
			dirty=true
		elif (jam_output>0 or campaign.available(4)>0) and player.collect(4,KITCHEN):
			if jam_output>0:jam_output-=1
			else:goods[4]-=1
			dirty=true
	for id in ["kettle","perfume"]:
		if not workshop_built(id) or player.position.distance_to(workshop_location(id))>1.3:continue
		for k in ([0 if campaign.recipe==0 else 2] if id=="kettle" else [3,6 if daylife.state.spicy else 5]):
			if goods[k]<LIMIT[storage_tier] and player.unload(k,workshop_location(id)):
				goods[k]+=1
				dirty=true
				break
	if freight_open() and truck_pause<=0 and minf(player.position.distance_to(FREIGHT),player.position.distance_to(loading_point()))<1.1:
		for k in TYPES.size():
			if loaded[k]<freight_goal[k] and player.count_kind(k)>0 and freight_remaining(k,player)>0 and player.unload(k,loading_point()):
				if k==7:daylife.move_jars(1,"basket","truck")
				loaded[k]+=1
				dirty=true
				break
	refresh_status()
func client_spawn(at_opening:=false)->bool:
	var best:=100
	var prefer_stock:=not at_opening and randf()<.75
	var choices:Array=[]
	for k in shops.size():
		if not shops[k].open:continue
		for n in shops[k].width:
			var length:int=shops[k].lanes[n].size()
			if length>=LANE_CAPACITY:continue
			if prefer_stock and (shops[k].stock==0 or not service(k)):length+=LANE_CAPACITY+1
			if length>best:continue
			if length<best:
				best=length
				choices.clear()
			choices.append(Vector2i(k,n))
	if choices.is_empty():return false
	var rare:=-1 if at_opening else campaign.guest_kind()
	var pick:=rare if rare>=0 else (-1 if at_opening else daylife.visitor_kind())
	if pick>=0:
		var preferred:Array=[]
		if shops[pick].open:
			for n in shops[pick].width:
				if shops[pick].lanes[n].size()<LANE_CAPACITY:preferred.append(Vector2i(pick,n))
		if not preferred.is_empty():
			var shortest:int=LANE_CAPACITY
			for lane in preferred:shortest=mini(shortest,shops[pick].lanes[lane.y].size())
			choices=preferred.filter(func(l):return shops[pick].lanes[l.y].size()==shortest)
	var chosen:Vector2i=choices.pick_random()
	if not at_opening and pick<0 and choices.size()>1 and game.expansion.ready:chosen=game.expansion.economy.choose(choices,chosen)
	var door:=Roads.entry(pitch(chosen.x))
	if not at_opening and visitors.any(func(v):return v.position.distance_to(door)<1.25):return false
	var c:=Actor.new()
	add_child(c)
	var lane:Array=shops[chosen.x].lanes[chosen.y]
	var palette:=range(Actor.Visual.CUSTOMER_COLORS.size())
	# Include the opposite lines in the comparison. The camera looks diagonally
	# across the market, so two offset neighbours can still look like twins.
	var row:=lane.size()
	for n in shops[chosen.x].width:
		var nearby:Array=shops[chosen.x].lanes[n]
		for i in range(maxi(0,row-(2 if n==chosen.y else 1)),mini(nearby.size(),row+2)):
			palette.erase(nearby[i].outfit)
	var regular:=rare<0 and ((pick==1 and chosen.x==1 and campaign.day<95 and not daylife.regulars.has("post")) or (pick==4 and chosen.x==4 and campaign.evening() and not daylife.regulars.has("cook")))
	c.setup("customer",door,(0 if pick==1 else 1) if regular else palette.pick_random())
	c.rotation.y=PI
	if pick>=0 and chosen.x==pick and not at_opening:c.set_meta("board_pause",.65)
	if regular:
		daylife.regulars["post" if pick==1 else "cook"]=true
		c.skin.regular_uniform(pick==1)
	c.shop_id=chosen.x
	c.lane=chosen.y
	c.order=randi_range(1,[4,4,4,5,6,6,6][campaign.level])
	if campaign.level==0 and campaign.sold[0]==0 and chosen.x==0:c.order=2
	if regular:c.order=1 if pick==1 else 2
	if campaign.exhibition(1):c.order=mini(display_capacity(chosen.x),2*c.order)
	c.vip=campaign.level>=2 and randf()<.15
	c.patience=25. if c.vip or campaign.level==4 else (18. if campaign.level>=5 else 0.)
	if rare==chosen.x:
		c.set_meta("special_guest",campaign.guest_name())
		campaign.visitor_count+=1
		campaign.visitor_clock=180.
		c.vip=true
		c.patience=60.
		c.order=2
		dirty=true
	visitors.append(c)
	shops[c.shop_id].lanes[c.lane].append(c)
	if at_opening:
		c.entry_step=2
		c.position=queue_spot(c,best)
		c.rotation.y=PI
	return true
const ORDER_ICONS:=[["🌸","🪻","🌺","💐","🍓","🍯","🍯","⚗"],["🥭","🥥","🍍","🥗","🥤","🌼","🥥","⚗"],["🌲","🍒","🌹","🌿","🍓","🍯","🍵","⚗"]]
func order_icon(k:int)->String:return ORDER_ICONS[campaign.region][k] if k<8 else "⬡"

func queue_spot(c,index:int)->Vector3:
	var x:float=(float(c.lane)-.5*(shops[c.shop_id].width-1))*1.15
	return stall(c.shop_id)+Vector3(x,0,1.65+LINE_GAP*index)
# Recipe comparisons use the same pricing as a regular customer. Actual
# sales commit shop fractions and consume special bottles at the call site.
func checkout_price(k:int,units:int,multiplier:int,premium:int,preview:=false)->int:
	var retail:int=premium+units*PRICES[k]*multiplier*(3 if k in [5,6] and campaign.exhibition(0) else 1)
	if multiplier==1:
		retail=game.climate.retail(k,retail)
		if campaign.free or campaign.prestige>0:retail+=roundi(retail*.03*campaign.guild.reputation())
	if campaign.level==5 and campaign.rush_won and not campaign.free:retail*=2
	return retail_price(k,retail,true,preview)

func retail_price(k:int,value:int,onsite:bool,preview:=false)->int:
	value=game.expansion.retail(k,game.expansion.economy.price(k,value))
	if game.edition.ready:
		var chapter:float=game.edition.story.bonus(k) if onsite else 1.
		value=roundi(value*chapter*game.edition.company.rate())
	return growth.receipt(k,value,preview)

func clients(dt:float)->void:
	for display in stocks:
		if display:display.restock_pause=maxf(0.,display.restock_pause-dt)
	spawn_clock-=dt
	if spawn_clock<=0:
		var lanes:=0
		for shop in shops:
			if shop.open:lanes+=int(shop.width)
		spawn_clock=maxf(.45,1.20/sqrt(float(maxi(lanes,1)))/campaign.traffic()) if client_spawn() else .24
	for c in visitors.duplicate():
		var k:int=c.shop_id
		var queue:Array=shops[k].lanes[c.lane]
		if c.vip and not c.leaving:
			c.patience-=dt
			if c.patience<=0.:
				campaign.missed+=1
				if game.expansion.ready:game.expansion.economy.miss(k)
				queue.erase(c)
				c.leaving=true
				c.skin.expression("sad")
				c.exit_step=1 if c.position.z<stall(k).z+2. else 2
				c.tag("",Color.WHITE)
		if c.leaving:
			var viewing:bool=c.purchased and campaign.shelves.has(k)
			if c.cooldown>0:
				if c.purchased and c.exit_step==0:c.skin.rotation.x=lerpf(c.skin.rotation.x,0.,minf(1.,dt*5.))
				c.cooldown-=dt
				if c.purchased and c.exit_step==0 and c.cooldown<.45:c.rotation.y=lerp_angle(c.rotation.y,.55,1.-exp(-6.*dt))
			elif c.walk(Roads.outgoing(pitch(k),c.exit_step,c.position),dt,c.visitor_speed(2.8)):
				if c.exit_step==0:queue.erase(c)
				c.exit_step+=1
				if c.exit_step==3 and viewing and not visitors.any(func(v):return v!=c and v.shop_id==k and v.exit_step==3 and v.cooldown>0.):
					c.cooldown=1.15
					c.admire_purchase()
				if c.exit_step==Roads.EXIT_STEPS:
					visitors.erase(c)
					c.queue_free()
			continue
		var index:=queue.find(c)
		var slot:=queue_spot(c,index)
		if c.vip and (index>0 or c.entry_step<2):
			# The crown marks moving VIPs. A time card only appears on a queue mark.
			var seated:bool=c.entry_step==2 and c.position.distance_squared_to(slot)<.004
			c.tag(("◆" if c.has_meta("special_guest") else "★")+" %d"%ceili(c.patience) if seated else "",Color("#eaa337"))
		if c.entry_step==1 and c.get_meta("board_pause",0.)>0.:
			c.set_meta("board_pause",maxf(0.,float(c.get_meta("board_pause"))-dt))
			c.rotation.y=atan2(daylife.board.position.x-c.position.x,daylife.board.position.z-c.position.z)
			c.skin.locomotion(0.)
			continue
		if c.entry_step<2:
			var goal:=Vector3(Roads.entry(pitch(k)).x if c.entry_step==0 else slot.x,0,Roads.arrival(pitch(k)))
			if c.walk(goal,dt,c.visitor_speed(2.6)):
				c.entry_step+=1
			continue
		if index>0:
			var prev=queue[index-1]
			if prev.entry_step<2:
				c.skin.locomotion(0.)
				continue
			slot.z=maxf(slot.z,prev.position.z+LINE_GAP)
		if index==1 and queue[0].leaving:
			var front:Vector3=queue[0].position-c.position
			c.rotation.y=lerp_angle(c.rotation.y,atan2(front.x,front.z),1.-exp(-5.*dt))
			c.skin.locomotion(0.)
			continue
		var arrived:bool=c.walk(slot,dt,c.visitor_speed(2.2))
		if arrived:
			c.skin.position.z=lerpf(c.skin.position.z,-.20 if campaign.weather=="Дождь" and index==0 else 0.,.12)
			c.wait_in_line(index,dt)
			if index==0:
				var to_tray:Vector3=stall(k)-c.position
				c.rotation.y=lerp_angle(c.rotation.y,atan2(to_tray.x,to_tray.z),1.-exp(-8.*dt))
		if arrived and index==0:
			if shops[k].stock<c.order and not c.get_meta("shortage_seen",false):
				campaign.shortage[k]=int(campaign.shortage.get(k,0))+1
				c.set_meta("shortage_seen",true)
			if not c.vip and c.patience>0:
				c.patience-=dt
				if c.patience<=0:
					campaign.missed+=1
					if game.expansion.ready:game.expansion.economy.miss(k)
					c.leaving=true
					c.skin.expression("sad")
					c.tag("",Color.WHITE)
					continue
			c.order_goods(k,shops[k].stock,shops[k].width)
			c.tag("×%d"%c.order,booth_tints[k],true)
			if shops[k].stock>=c.order and service(k):
				if not c.has_meta("choosing"):
					c.set_meta("choosing",0.)
					c.skin.look_at_point(to_global(stall(k)+Vector3.UP*.91),.55)
					c.skin.action(&"Interact")
				var choosing:=float(c.get_meta("choosing"))+dt
				c.set_meta("choosing",choosing)
				if choosing<crew.delay(available_seller(k),.36)*game.expansion.economy.wait_scale(k):continue
				if campaign.level==0 and campaign.sold[0]==0 and k==0:
					first_sale_guest=c
					first_sale_left=.85
				c.purchased=true
				c.skin.expression("joy")
				audio.cue("wrap")
				shops[k].stock-=c.order
				update_stock(k,c)
				var multiplier:=4 if c.has_meta("special_guest") else (3 if c.vip else 1)
				campaign.retail(k,c.order)
				var retail:=checkout_price(k,c.order,multiplier,daylife.premium(k,c.order,"sell"))
				if game.edition.ready:game.edition.story.sale(k,c.order,c.has_meta("special_guest"))
				drop_cash(stall(k),retail,k)
				campaign.record_stat(1)
				if c.has_meta("special_guest"):
					campaign.visitor_sales+=1
					campaign.change_gems(2)
					campaign.announce("%s · цена ×4 · +2 💎"%c.get_meta("special_guest"))
				elif c.vip:campaign.change_gems(1)
				c.leaving=true
				c.cooldown=1.65
				c.skin.handoff()
				c.tag("",Color.WHITE)
				var seller=available_seller(k)
				if seller:
					seller.skin.look_at_point(c.global_position+Vector3.UP*1.27,.85)
					seller.skin.action(&"Interact")
					crew.record(seller)
		elif not c.vip:c.tag("",Color.WHITE)
		elif index==0:c.tag("",Color.WHITE)
func industry(dt:float,away:=false)->void:
	var belt=game.machines
	var run_mill:bool=campaign.hired_artisans.has("mill") or belt.enabled("mill")
	if florist and run_mill and output>0 and goods[3]<LIMIT[storage_tier]:
		var moved:=mini(output,LIMIT[storage_tier]-int(goods[3]))
		output-=moved
		goods[3]+=moved
		if not away:belt.dispatch("mill",3,true)
		dirty=true
	if florist and output<6:
		if run_mill and campaign.available(0,true)+int(inputs[0])>=2 and campaign.available(1,true)+int(inputs[1])>=2:
			for k in 2:
				var missing:=maxi(0,2-int(inputs[k]))
				goods[k]-=missing
				inputs[k]+=missing
				if missing>0:
					if not away:belt.dispatch("mill",k)
					dirty=true
		if crafting<0 and inputs[0]>=2 and inputs[1]>=2:
			inputs[0]-=2
			inputs[1]-=2
			if not away:audio.cue("craft")
			if not away:work_gesture("mill")
			crafting=2.
			dirty=true
		if crafting>=0:
			crafting-=dt*artisan_rate("mill")*(1.+.2*campaign.profile.talents[3])
			if crafting<=0:
				output+=1
				campaign.record_collection(3)
				finish_product("mill",3,away)
				crafting=-1.
				dirty=true
	if jam and (campaign.hired_artisans.has("jam") or belt.enabled("jam")):
		var moved:=mini(jam_output,LIMIT[storage_tier]-int(goods[4]))
		if moved>0:
			jam_output-=moved
			goods[4]+=moved
			if not away:belt.dispatch("jam",4,true)
			dirty=true
		var missing:=maxi(0,3-jam_input)
		if jam_output<6 and campaign.available(2,true)>=missing:
			goods[2]-=missing
			jam_input+=missing
			if missing>0:
				if not away:belt.dispatch("jam",2)
				dirty=true
	if jam and jam_output<6:
		if jam_time<0 and jam_input>=3:
			jam_input-=3
			if not away:audio.cue("craft")
			if not away:work_gesture("jam")
			jam_time=2.5
			dirty=true
		if jam_time>=0:
			jam_time-=dt*artisan_rate("jam")*(1.+.2*campaign.profile.talents[3])
			if jam_time<=0:
				jam_output+=1
				campaign.record_collection(4)
				finish_product("jam",4,away)
				jam_time=-1.
				dirty=true
	if away or not freight_open():return
	if truck_pause>0:
		truck_pause-=dt
		if truck_pause<=0:freight_clock=60.+belt.extra_time()
		return
	# Reading the optional first-load lesson cannot cost a shipment.
	# Filled orders may still leave and earn their normal reward.
	if campaign.shipments==0 and region_menu.page=="Первые шаги" and loaded!=freight_goal:return
	freight_clock-=dt
	if loaded==freight_goal or freight_clock<=0:
		var upcoming:=next_boat_manifest() if campaign.region==1 else []
		departing_crates=loaded_crates()
		campaign.freight_receipt="Отправлено %d/%d · %s"%[int(loaded.reduce(func(a,b):return a+b,0)),int(freight_goal.reduce(func(a,b):return a+b,0)),"оплачено" if loaded==freight_goal else "без оплаты"]
		if loaded==freight_goal:
			var value:=0
			for k in loaded.size():value+=int(loaded[k])*int(PRICES[k])
			drop_cash(FREIGHT,belt.freight_value(2*(value+daylife.premium(7,loaded[7],"truck"))))
			campaign.shipments+=1
			campaign.trail_event("freight")
			if campaign.shipments==1:freight_goal=[18,14,0,0,0,0,0,0] if campaign.region==1 else [12,10,0,0,0,0,0,0]
			campaign.record_stat(2)
			campaign.change_gems(2)
		if not upcoming.is_empty():freight_goal=upcoming
		daylife.clear_jars("truck")
		loaded=[0,0,0,0,0,0,0,0]
		truck_pause=(maxf(5.,80.-fmod(campaign.day,80.)) if campaign.region==1 else 5.)
		boat_wait_span=truck_pause
		if belt.state.get("shipping",false) and not belt.on_manifest():belt.state.shipping=false
		dirty=true
func tick(dt:float)->void:
	first_sale_left=maxf(0.,first_sale_left-dt)
	bottle_time=maxf(0.,bottle_time-dt)
	daylife.tick(dt)
	growth.tick(dt)
	life.tick(dt)
	world_tick(dt)
	room_art.approach(porter_at_dock or game.player.position.distance_squared_to(DOCK)<3.54,campaign.profile.calm,dt)
	for id in pads.keys():
		if not hud.panel.visible and (not region_menu or not region_menu.modal.visible) and pads.has(id) and pads[id].visible:pads[id].tick(dt,game.player,self)
	if game.player.position.distance_to(WELL)<1.8:water=15
	else:water=maxf(0,water-dt)
	water_icon.visible=water>0
	if water>0:
		for bush in game.bushes:
			if bush.position.distance_squared_to(game.player.position)<1.6 and bush.age<bush.REGROW:bush.water()
	patrol(dt)
	if campaign.level>=1 and campaign.weather!="Дождь" and shops[1].open:
		pest_timer-=dt
		if pest_timer<=0:
			var clean:Array=game.bushes.filter(func(b):return b.visible and not b.infested)
			clean.shuffle()
			for i in mini(clean.size(),randi_range(1,2)):clean[i].infest()
			pest_timer=randf_range(25,35)
	routes.index_actors(workers,visitors)
	for i in workers.size():
		var w=workers[i]
		if campaign.celebration>1. and w.rest=="":
			var a:=PI*(.12+.76*(i+.5)/workers.size())
			var spot:Vector3=facility_at("fountain")+Vector3(cos(a)*3.2,0,2.+sin(a)*2.1)
			if w.walk(spot,dt,3.8) and not w.get_meta("cheered",false):
				w.skin.action(&"Cheer")
				w.set_meta("cheered",true)
		elif not daylife.courier(w,dt):crew.tick(w,dt)
	clients(dt)
	industry(dt)
	if dog:dog.approach(TREASURY+Vector3(.20,0,.40) if treasury.amount>0 else (game.player.position+Vector3.RIGHT*.7 if daylife.photo_time>0 else (TREASURY+Vector3.FORWARD*.65 if campaign.weather=="Дождь" else DOCK+Vector3(.27,0,.42))),dt)
	pickup()
	throttle-=dt
	if throttle<=0:
		transfer()
		throttle=.15
		update_compass()
	save_clock+=dt
	if dirty and save_clock>=10.:
		save_game()
		save_clock=0.
func sync_visible_actors()->void:
	# Evaluate visibility after positioning the camera, before animation
	# playback. A rapid zoom can reveal a walker between compass ticks.
	var cam:Camera3D=game.camera
	for stream in [visitors,workers]:
		for actor in stream:
			var p:Vector3=actor.global_position
			var visible_now:=cam.is_position_in_frustum(p+Vector3.UP) or cam.is_position_in_frustum(p) or cam.is_position_in_frustum(p+Vector3.UP*2.)
			if actor.skin.animator.active!=visible_now:actor.skin.animator.active=visible_now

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
func save_game()->bool:
	if not saving:return false
	var cfg:=ConfigFile.new()
	cfg.set_value("atlas","region",campaign.region)
	cfg.set_value("atlas","slots",campaign.slots)
	cfg.set_value("atlas","profile",campaign.profile)
	var crops:Array=[]
	var annex_crops:Array=[]
	for b in game.bushes:
		if b.has_meta("custom"):continue
		var list:=annex_crops if b.has_meta("annex") else crops
		list.append([b.age,b.watered,b.infested])
	cfg.set_value("farm","annex_crops",annex_crops)
	var staff:Array=[]
	for w in workers:
		staff.append({"assignment":w.get_meta("assignment",0),"grade":w.get_meta("grade",0),"xp":w.get_meta("xp",0),"personality":w.get_meta("personality",0),"worker_name":w.get_meta("worker_name"),"skill":w.get_meta("skill"),"cart":w.cart,"role":w.role,"shop":w.shop_id,"at":w.position,"actions":w.actions,"rest":w.rest,"bag":w.bag.duplicate(),"delivering":w.delivering})
		if w.rest=="coffee":staff.back()["coffee_time"]=w.cooldown
		if w.get_meta("to_mill",false) and not w.bag.is_empty():staff.back()["to_mill"]=true
		if daylife.dispatch.has(w):staff.back()["courier"]=daylife.dispatch[w].duplicate()
		elif w.job.get("verb","")=="truck":staff.back()["truck_sku"]=w.job.k
	var slots:Array=[]
	for s in shops:slots.append([s.open,s.width,s.seller,s.stock])
	var deposits:={}
	for id in pads:deposits[id]=pads[id].remaining
	var inventory:Array=[]
	for item in game.player.bundles:inventory.append(item.get_meta("kind"))
	var data:={"money":money,"earned":earned,"storage":storage_tier,"stride":stride,"goods":goods,"mode":mode,"florist":florist,"coffee":coffee,"inputs":inputs,"output":output,"craft":crafting,"loaded":loaded,"clock":freight_clock,"pause":truck_pause,"crew":staff,"treasury":treasury.amount,"dog_owned":dog_owned,"shops":slots,"deposits":deposits,"bag":inventory,"jam":jam,"jam_input":jam_input,"jam_output":jam_output,"jam_time":jam_time,"crops":crops,"water":water,"pests_in":pest_timer}
	data["yard_day"]=daylife.state
	data["expansion15"]=game.expansion.data
	data["last_seen"]=int(Time.get_unix_time_from_system())
	data["offline_credit"]=offline_credit
	data["offline_seconds"]=offline_seconds
	data["next_task"]=next_task_title()
	data["receipt_version"]=1
	data["linear_prices"]=true
	data["boat_wait_span"]=boat_wait_span
	data["departing_crates"]=departing_crates
	data["freight_goal"]=freight_goal
	data["planted_rows"]=game.planted_rows
	data["campaign"]=campaign.snapshot()
	data["guests"]=guest_snapshot()
	data["layout_version"]=2
	data["avenues_version"]=1
	data["player"]=game.expansion.world.return_at if game.expansion.ready and game.expansion.world.active else (game.estate.remember() if game.estate.g else game.player.position)
	data["spawn"]=spawn_clock
	for key in data:cfg.set_value("farm",key,data[key])
	dirty=not SaveSlots.write_game(cfg,save_path)
	return not dirty
func restore(d:ConfigFile)->void:
	var expansion_save=d.get_value("farm","expansion15",{})
	if expansion_save is Dictionary:game.expansion.data=expansion_save
	daylife.state.merge(d.get_value("farm","yard_day",{}),true)
	var saved_cart=daylife.state.get("cart",[])
	daylife.state.cart=saved_cart.filter(func(k):return k is int and k>=0 and k<8).slice(0,12) if saved_cart is Array else []
	game.plant_rows(clampi(d.get_value("farm","planted_rows",0),0,PLANT_COST.size()))
	var state:Dictionary=d.get_value("farm","campaign",{})
	if d.has_section("farm"):campaign.starting_difficulty=int(state.get("starting_difficulty",0))
	campaign.restore(state)
	game.player.position=d.get_value("farm","player",game.player.position)
	legacy_layout=d.get_value("farm","layout_version",1)<2
	if legacy_layout and d.has_section_key("farm","player"):game.player.position=expanded_position(game.player.position)
	old_market=d.has_section("farm") and d.get_value("farm","avenues_version",0)<1
	if old_market:
		if d.has_section_key("farm","player"):game.player.position=Roads.migrate(game.player.position)
		Roads.relocate_items(daylife.state,campaign.profile)
	spawn_clock=d.get_value("farm","spawn",0.)
	dog_owned=d.get_value("farm","dog_owned",false)
	money=maxi(0,d.get_value("farm","money",30))
	earned=d.get_value("farm","earned",0)
	if not d.has_section_key("farm","receipt_version"):
		var pending:=saved_treasury(d)
		earned+=pending
		campaign.income+=pending
	storage_tier=clampi(d.get_value("farm","storage",0),0,5)
	stride=clampi(d.get_value("farm","stride",0),0,5)
	goods=d.get_value("farm","goods",goods)
	while goods.size()<8:goods.append(0)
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
	var plan=d.get_value("farm","freight_goal",[12,10,0,0,0,0,0,0] if d.has_section_key("farm","loaded") else freight_goal)
	var cargo=d.get_value("farm","loaded",loaded)
	# Old manifests predate the eight-product catalogue. Both sides of the
	# comparison must have the same number of slots before a trip can finish.
	freight_goal=plan if plan is Array and not plan.is_empty() else [6,4,0,0,0,0,0,0]
	loaded=cargo if cargo is Array else []
	freight_goal.resize(8)
	loaded.resize(8)
	for k in 8:
		freight_goal[k]=maxi(0,freight_goal[k]) if freight_goal[k] is int else 0
	if freight_goal.all(func(x):return x==0):freight_goal=[6,4,0,0,0,0,0,0]
	for k in 8:loaded[k]=clampi(loaded[k],0,freight_goal[k]) if loaded[k] is int else 0
	var parked=daylife.state.get("motor",{})
	if tutorial_boat() and loaded.all(func(n):return n==0) and daylife.state.cart.is_empty() and not (parked is Dictionary and parked.get("shipping",false)):
		freight_goal=[6,4,0,0,0,0,0,0]
	freight_clock=d.get_value("farm","clock",60.)
	truck_pause=d.get_value("farm","pause",0.)
	departing_crates=clampi(d.get_value("farm","departing_crates",0),0,8)
	boat_wait_span=d.get_value("farm","boat_wait_span",maxf(5.,truck_pause+2.5))
	water=clampf(d.get_value("farm","water",0.),0.,15.)
	pest_timer=clampf(d.get_value("farm","pests_in",30.),0.,35.)
	build_annex()
	var crops:Array=d.get_value("farm","crops",[]).duplicate()
	crops.append_array(d.get_value("farm","annex_crops",[]))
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
		shops[k].stock=clampi(slots[k][3],0,display_capacity(k))
	if d.has_section_key("farm","goods") and not state.has("collected"):
		# Older farms did not track production by level. Credit only stock still present.
		for k in goods.size():campaign.record_collection(k,int(goods[k])+int(shops[k].stock))
		for k in d.get_value("farm","bag",[]):campaign.record_collection(k)
		for worker in d.get_value("farm","crew",[]):
			for k in worker.get("bag",[]):campaign.record_collection(k)
		campaign.record_collection(0,inputs[0])
		campaign.record_collection(1,inputs[1])
		campaign.record_collection(2,jam_input)
		campaign.record_collection(3,output)
		campaign.record_collection(4,jam_output)
		campaign.record_collection(8,campaign.comb)
	if state.is_empty():
		campaign.sector=2 if jam or shops[4].open else (1 if florist or shops[2].open else 0)
		campaign.income=earned
func next_task_title()->String:
	if campaign.free:return campaign.guild.next_hint()
	for row in campaign.goals():
		if not row.ok:return row.label
	return "Выручка уровня"

func offline_since(last:int)->void:
	var seconds:=clampi(int(Time.get_unix_time_from_system())-last,0,14400)
	if last<=0 or seconds<=120 or workers.is_empty():return
	offline_seconds+=seconds
	offline_credit+=floori(seconds/60.*2.*workers.size()*(1.+campaign.prestige*.25))
	save_game()

func claim_offline()->void:
	if offline_credit<=0:return
	change_money(offline_credit)
	offline_credit=0
	offline_seconds=0
	save_game()

func _notification(what:int)->void:
	if initialized and what==NOTIFICATION_APPLICATION_PAUSED:suspended_at=int(Time.get_unix_time_from_system())
	if initialized and what==NOTIFICATION_APPLICATION_RESUMED and suspended_at>0:
		if game.estate.chosen>=0:game.estate.cancel_edit()
		if game.estate.g:
			game.estate.timers(maxf(0.,Time.get_unix_time_from_system()-float(game.estate.data.stamp)))
			game.estate.data.stamp=Time.get_unix_time_from_system()
			game.estate.roll_date()
			if game.estate.inside:game.estate.refresh_beds()
		offline_since(suspended_at)
		suspended_at=0
		if offline_credit>0:region_menu.show_page("С возвращением")
	if initialized and what in [NOTIFICATION_APPLICATION_PAUSED,NOTIFICATION_WM_CLOSE_REQUEST]:
		save_game()

func manual_pick(k:int)->void:
	audio.cue("pick")
	campaign.record_stat(0)
	campaign.record_collection(k)
	if randf()<.1*campaign.profile.talents[2] and game.player.collect(k,game.player.position):
		campaign.record_stat(0)
		campaign.record_collection(k)

var orchard:Roads.Gate
var gate_reveal:Tween

func showing_new_plot()->bool:
	return gate_reveal!=null and gate_reveal.is_running()

var paved_lanes:Array=[]
func lay_paths()->void:
	var widths:=[0,0,0,0,0,0,0,0]
	for k in shops.size():
		if shops[k].open:widths[pitch(k)]=shops[k].width
	if widths==paved_lanes and pavement_sector==campaign.sector and pavement_region==campaign.region:return
	paved_lanes=widths
	pavement_sector=campaign.sector
	pavement_region=campaign.region
	var mesh:=Roads.new().grounds(pavement_sector,pavement_region,widths,game.paving)
	if not pavement:
		pavement=Models.instance(self,mesh)
		pavement.name="MarketAvenues"
	else:pavement.mesh=mesh

var solid_sites:Dictionary={}

func update_site_bounds()->void:
	# Leave each activation point in front of its model. Only register
	# permanent structures after purchase, once per loaded farm.
	var changed:=false
	for id in ["hive","kettle","perfume","fountain"]:
		if solid_sites.has(id):continue
		if id=="fountain":
			if campaign.fountain<=0:continue
		elif not campaign.structures.has(id):continue
		var at:=facility_at(id)+Vector3.FORWARD*1.05
		var size:=Vector3(1.55,1.14,1.)
		if id=="hive":
			at=game.hive.position+Vector3.FORWARD*.21
			size=Vector3(.88,.9,.42)
		elif id=="fountain":
			at=game.fountain_view.position
			size=Vector3(1.4,.95,1.32)
		game.boundary(at+Vector3.UP*size.y*.5,size)
		var bounds:Rect2=game.footprints.back()
		daylife.barriers.append(bounds)
		solid_sites[id]=true
		changed=true
	if changed:
		var obs:Array[Rect2]=daylife.barriers.duplicate()
		if daylife.gatewall:obs.append(Rect2(daylife.GATE.x-1.,daylife.GATE.z-.125,2.,.25))
		routes.configure(obs)

func apply_sector(reveal:=false)->void:
	update_site_bounds()
	game.set_meta("yard_region",campaign.region)
	if not pavement or pavement_sector!=campaign.sector or pavement_region!=campaign.region:
		if orchard:
			if reveal and not campaign.profile.get("calm",false):
				orchard.reparent(self)
				gate_reveal=orchard.open()
				if game.graphics_level()>0:
					for i in 22:
						var at:=orchard.position+Vector3(.37,1.36,1.34*(1. if i%2 else -1.))
						var velocity:=Vector3(1.+2.13*cos(i*2.4),1.9+.61*(i%5),2.27*sin(i*2.4))
						game.effects.emit_piece(at,velocity,[Color("#ff8ca3"),Color("#fff8cf"),Color("#ffc548")][i%3],.93+.09*(i%3),.18,true)
			else:orchard.free()
			orchard=null
		if campaign.sector<4:
			orchard=Roads.Gate.new()
			hedge.add_child(orchard)
			orchard.build(campaign.EAST[campaign.sector],campaign.region,campaign.sector)
	if orchard:orchard.ready_light(pads.has("gate"))
	lay_paths()
	game.mark_nectar_strip()
	fixtures["aisles"].visible=campaign.sector>=3
	if campaign.region==2:
		if not fixtures.has("glasshouse"):
			fixtures["glasshouse"]=Models.instance(self,Props.new().glasshouse(false))
			var front:=Models.instance(fixtures.glasshouse,Props.new().glasshouse(true))
			front.name="Front"
		var center:=Vector3.ZERO
		var count:=0
		for bush in game.bushes:
			if bush.get_meta("nectar",false):
				center+=bush.position
				count+=1
		if count>0:
			center/=count
			fixtures["glasshouse"].position=center
			var radius:=Vector3(1.,1.,1.)
			for bush in game.bushes:
				if bush.get_meta("nectar",false):
					var delta:Vector3=(bush.position-center).abs()
					radius.x=maxf(radius.x,(delta.x+.6)/1.17)
					radius.z=maxf(radius.z,(delta.z+.6)/1.4)
			fixtures["glasshouse"].scale=radius
	if campaign.fountain>=2 and not fixtures.has("ribbons"):
		fixtures["ribbons"]=Models.instance(self,Props.new().fountain_finishing(),game.fountain_view.position)
	var closest:=INF
	for bush in game.bushes:
		var was_visible:bool=bush.visible
		bush.visible=campaign.sector>=bush.get_meta("sector",1 if bush.kind==2 else 0)
		bush.regional_crop(campaign.region)
		if reveal and bush.visible and not was_visible:
			bush.scale=Vector3.ONE*.15
			var emerge:Tween=bush.create_tween()
			emerge.tween_interval(fposmod(bush.position.x*.09+bush.position.z*.05,.48))
			emerge.tween_property(bush,"scale",Vector3.ONE,.55).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		var dist:float=bush.position.distance_squared_to(game.hive.position)
		if bush.visible and dist<closest:
			closest=dist
			nectar_destination=bush.position+Vector3.UP*.7
	game.hive.visible=campaign.structures.has("hive")
	game.fountain_view.visible=campaign.fountain>0
	game.fountain_view.scale=Vector3(1.,.32,1.) if campaign.fountain==1 else Vector3.ONE*(1.3 if campaign.fountain==2 else 1.65)
	for id in ["kettle","perfume"]:
		if campaign.structures.has(id) and not fixtures.has(id):
			var view:=AtelierView.new()
			view.setup(self,id,campaign.region,facility_at(id)+Vector3.FORWARD*1.05)
			fixtures[id]=view
			staff_workshop(id,view)
			workshop_board(id)
	dress_districts()
	if campaign.region==1 and not boat:
		boat=Models.instance(self,Kiosks.piece("boat",1))
	var shade:Color=[Color("#589a57"),Color("#dfac6c"),Color("#a7c7da")][campaign.region]
	game.land.ground_mat.set_shader_parameter("plot_edge",campaign.EAST[campaign.sector])
	game.land.ground_mat.set_shader_parameter("island",campaign.region==1)
	game.land.ground_mat.set_shader_parameter("meadow_dark",shade)
	game.land.ground_mat.set_shader_parameter("meadow_light",shade.lerp(Color("#a1cb60"),.82) if campaign.region==0 else shade.lightened(.47))

var station_trays:Dictionary={}
var freight_crates:Array[Node3D]=[]
var bee_views:Array[Node3D]=[]
var fair_display:Node3D
var last_fair:=-2
func dress_districts()->void:
	if freight_open() and not fixtures.has("pier"):
		if campaign.region!=1:Facades.delivery(game.truck)
		fixtures["pier"]=Models.instance(self,District.mesh_for("pier" if campaign.region==1 else "dock"),Vector3(-11.74,0,2.1) if campaign.region==1 else Motor.RAMP)
		if campaign.region==1:
			Models.instance(fixtures.pier,District.mesh_for("harbour"))
			Models.instance(fixtures.pier,District.mesh_for("islandwalk"),Vector3(0,0,1.6))
		for i in 8:
			var crate:=Models.instance(self,District.mesh_for("crate") if campaign.region==1 else Motor.produce_box())
			if campaign.region!=1:
				var label:=Models.instance(crate,District.goods(self,0),Vector3.UP*.152)
				label.scale=Vector3.ONE*1.082
			freight_crates.append(crate)
	for id in ["hive","perfume","freight"]:
		if (freight_open() if id=="freight" else workshop_built(id)) and not fixtures.has("path_"+id):
			build_landmark_path(id)
	if game.hive.visible and not fixtures.has("bees_meter"):
		fixtures["bees_meter"]=sign_at(game.hive.position+Vector3.UP*2.35,"",.006)
	if game.hive.visible and bee_views.is_empty():
		apiary=AtelierView.new()
		apiary.setup(game.hive,"hive",campaign.region,Vector3(0,0,-.55))
		var bee:=Atelier.new().bake("bee",0)
		for i in 6:bee_views.append(Models.instance(self,bee))
	if campaign.level==6 and not fixtures.has("festival_board"):
		fixtures["festival_board"]=sign_at(game.fountain_view.position+Vector3(-1.40,1.22,2.95),"",.006)
	if campaign.fountain>0 and not fixtures.has("square"):
		fixtures["square"]=Models.instance(self,District.mesh_for("square"),game.fountain_view.position)
	if campaign.fountain>0 and not fixtures.has("avenue"):
		var avenue:=Models.instance(self,District.mesh_for("avenue"),game.fountain_view.position)
		fixtures["avenue"]=avenue
		for i in 2:
			var showpiece:=Models.instance(avenue,District.goods(self,3 if i==0 else 7),Vector3(-1.37 if i==0 else 1.37,.71,2.95))
			showpiece.scale=Vector3.ONE*1.35
	if campaign.region==2 and not fixtures.has("snow_roof"):
		game.land.snowy_woods()
		var path:=Models.new()
		for id in ["mill","jam","kettle","perfume"]:
			var pos:=workshop_location(id)
			for i in 12:
				var p:=pos+Vector3(.20*sin(i*.36)+(i%2-.5)*.24,.037,1.35+i*.28)
				path.shape("round",p,Vector3(.19,.012,.34),Color("#aebbb4"),Vector3(0,.24*sin(i),0))
		fixtures["snow_roof"]=Models.instance(self,path.finish())

func district_tick()->void:
	if campaign.level==6 and not fixtures.has("festival_board"):dress_districts()
	if fixtures.has("festival_board"):
		var board:Label3D=fixtures.festival_board
		board.visible=game.player.position.distance_to(board.position)<5.
		if board.visible:board.text="Фонтан %d/3 · %d/%d\n%s %d · %s %d · %s %d"%[campaign.fountain,earned,campaign.challenge(campaign.GOALS[6]),order_icon(3),campaign.royal[0],order_icon(5),campaign.royal[1],order_icon(7),campaign.royal[2]]
	var night:float=campaign.day
	var idx:=campaign.fair_kind if campaign.free and campaign.fair_left>0 else -1
	if idx!=last_fair:
		last_fair=idx
		if fair_display:fair_display.queue_free();fair_display=null
		if idx>=0:fair_display=Models.instance(self,District.mesh_for("fair%d"%idx),game.fountain_view.position+Vector3(-2.2,0,.75))
	if fixtures.has("glasshouse"):
		var house:Node3D=fixtures.glasshouse
		var p:=house.to_local(game.player.position)
		house.get_node("Front").visible=absf(p.x)>1.65 or absf(p.z)>2.
	for i in bee_views.size():
		var hive:Vector3=game.hive.position+Vector3(0,1.68,-.46)
		var patch:Vector3=nectar_destination
		var t:=.5+.5*sin(night*.75+i)
		var bee:Node3D=bee_views[i]
		var velocity:Vector3=(patch-hive)*cos(night*.75+i)
		bee.rotation.y=atan2(velocity.z,-velocity.x)
		bee.rotation.z=.174*sin(night*8.+i)
		bee.visible=not campaign.profile.calm or i<2
		bee.position=hive.lerp(patch,t)+Vector3(cos(night+i)*.42,.22*sin(t*PI)+.093*sin(night*4.+i),sin(night+i)*.302)
	var manifest_slots:=[]
	for k in freight_goal.size():
		if freight_goal[k]>0:manifest_slots.append(k)
	var hatch:=0.
	if campaign.region!=1 and not freight_crates.is_empty():
		var cargo:=loaded_crates()>0 if truck_pause<=0. else departing_crates>0
		hatch=Motor.loading(cargo,truck_pause,boat_wait_span-truck_pause)
		Motor.shutter(game.truck,hatch)
	for i in freight_crates.size():
		var box:=freight_crates[i]
		var group:=i%2
		box.visible=boat_wait_span-truck_pause<2.5 and i<departing_crates
		if truck_pause<=0 and group<manifest_slots.size():
			var sku:int=manifest_slots[group]
			box.visible=floori(i/2.)<ceili(4.*loaded[sku]/float(freight_goal[sku]))
		if campaign.region!=1 and hatch<=0.:box.hide()
		if box.visible:
			var base:Vector3=boat.position if campaign.region==1 else game.truck.position
			if campaign.region==1:
				# The two .52-wide crates sit side by side on the aft deck.
				box.position=base+Vector3(.43+(i%2)*.54,.55+floori(i/4.)*.32,(floori(i/2.)%2-.5)*.47)
			else:
				box.scale=Vector3.ONE*Motor.CRATE_SCALE
				box.position=base+Motor.crate_offset(i,hatch)
				if truck_pause<=0 and group<manifest_slots.size() and box.get_meta("sku",-1)!=manifest_slots[group]:
					box.set_meta("sku",manifest_slots[group])
					box.get_child(0).mesh=District.goods(self,manifest_slots[group])
func loaded_crates()->int:
	var units:=0
	var requested:=0
	for k in loaded.size():
		units+=int(loaded[k])
		requested+=int(freight_goal[k])
	return clampi(ceili(float(units)*8./maxi(1,requested)),0,8)

var nectar_destination:=Vector3.ZERO

func event_meadow()->Vector3:
	var candidates:Array=[]
	for x in range(-10,ceili(campaign.EAST[campaign.sector])-1,2):
		for z in [-9.1,-5.1,-2.8,-.4]:
			var p:=Vector3(x,0,z)
			if Roads.TOWN_SQUARE.grow(.75).has_point(Vector2(x,z)) or game.climate.occupies(p):continue
			if not clear_for_bush(p) or p.distance_to(game.player.position)<2.:continue
			if game.footprints.any(func(r):return r.grow(.9).has_point(Vector2(x,z))):continue
			if game.bushes.any(func(b):return b.visible and b.position.distance_squared_to(p)<1.70):continue
			if pads.values().any(func(b):return b.position.distance_squared_to(p)<2.):continue
			if rare_nodes.any(func(n):return n!=null and n.position.distance_squared_to(p)<4.):continue
			if p.distance_to(TREASURY)<2. or p.distance_to(DOCK)<2. or p.distance_to(WELL)<2.:continue
			if absf(x-(DOCK.x-1.))<1.3 or absf(x-WELL.x)<1.3:continue
			candidates.append(p)
	return Vector3.INF if candidates.is_empty() else candidates.pick_random()

func process_late(dt:float,away:=false)->void:
	var speed:float=dt*(1.+.2*campaign.profile.talents[3])
	if campaign.structures.has("hive"):
		var blooms:=0
		for b in game.bushes:
			if b.visible and not b.infested and b.age>=b.REGROW:blooms+=1
		blooms_now=blooms
		if fixtures.has("bees_meter"):fixtures.bees_meter.text="✿".repeat(mini(5,blooms))+"○".repeat(maxi(0,5-blooms))
		if blooms>=5 and campaign.comb<12:
			campaign.industry_clocks[0]+=dt*artisan_rate("kettle","hive")
			if campaign.industry_clocks[0]>=6.:
				campaign.comb+=1
				campaign.record_collection(8)
				campaign.record_stat(5)
				campaign.industry_clocks[0]=0.
	if campaign.structures.has("kettle"):
		var k:=5+campaign.recipe
		var flower:=0 if k==5 else 2
		if campaign.alternate and campaign.industry_clocks[1]==0. and (daylife.amount(flower)==0 or goods[k]>=LIMIT[storage_tier]):
			var other:=1-campaign.recipe
			if daylife.amount(2 if other==1 else 0)>0 and goods[5+other]<LIMIT[storage_tier]:
				campaign.recipe=other
				k=5+other
				flower=2 if other==1 else 0
		if campaign.comb>0 and daylife.amount(flower)>0 and goods[k]<LIMIT[storage_tier]:
			if campaign.industry_clocks[1]==0.:
				if not away:work_gesture("kettle")
				if not away and not campaign.profile.calm:
					var honeycomb:=Models.instance(self,District.goods(self,8),facility_at("hive")+Vector3.UP)
					var pickup:=honeycomb.create_tween()
					pickup.tween_property(honeycomb,"position",facility_at("kettle")+Vector3.UP*1.3,.55).set_trans(Tween.TRANS_SINE)
					pickup.tween_callback(honeycomb.queue_free)
			campaign.industry_clocks[1]+=speed*artisan_rate("kettle")
			if campaign.industry_clocks[1]>=2.5:
				campaign.comb-=1
				if not away and not daylife.state.get("supplies",{}).get(flower,0):game.machines.dispatch("kettle",flower)
				daylife.consume(flower)
				if not away:audio.cue("craft")
				goods[k]+=1
				campaign.record_collection(k)
				finish_product("kettle",k,away)
				campaign.industry_clocks[1]=0.
				if campaign.alternate:campaign.recipe=1-campaign.recipe
	if campaign.structures.has("perfume") and goods[7]<LIMIT[storage_tier] and not campaign.perfume_reserved and daylife.amount(3)>0 and daylife.amount(6 if daylife.state.spicy else 5)>0:
		for ingredient in [3,perfume_honey()]:
			if not away and not daylife.state.get("supplies",{}).get(ingredient,0):game.machines.dispatch("perfume",ingredient)
			daylife.consume(ingredient)
		record_use(3,"фабрика")
		record_use(perfume_honey(),"фабрика")
		campaign.perfume_reserved=true
		if not away:work_gesture("perfume")
		dirty=true
	if campaign.perfume_reserved and goods[7]<LIMIT[storage_tier]:
		campaign.industry_clocks[2]+=speed*artisan_rate("perfume")
		if campaign.industry_clocks[2]>=(4.5 if daylife.state.spicy else 3.):
			campaign.perfume_reserved=false
			if not away:audio.cue("craft")
			goods[7]+=1
			campaign.record_collection(7)
			finish_product("perfume",7,away)
			campaign.record_stat(9)
			campaign.industry_clocks[2]=0.

func world_tick(dt:float)->void:
	campaign.tick(dt)
	daylife.advance_day(campaign.day)
	game.climate.advance(dt)
	var player=game.player
	player.position.x=clampf(player.position.x,-12.24,campaign.EAST[campaign.sector]-.24)
	player.position.z=clampf(player.position.z,-15.23,22.25)
	light_clock-=dt
	if light_clock<=0.:
		light_clock=.16
		room_art.inspect_stock(goods,LIMIT[storage_tier])
		stock25.sync(goods,LIMIT[storage_tier])
		porter_at_dock=false
		for worker in workers:
			if worker.position.distance_squared_to(DOCK)<3.:
				porter_at_dock=true
				break
		for id in ["mill","jam","kettle","perfume"]:
			if workshop_built(id):station_readout(id)
		game.climate.light()
	for b in game.bushes:
		b.hot=campaign.weather=="Зной"
		b.growth=campaign.growth()*(1.8 if campaign.region==2 and campaign.heat>0 and b.get_meta("nectar",false) else 1.)
	treasury.radius=1.12+.32*campaign.profile.talents[0]
	if campaign.boost>0 and campaign.boost_kind==2:treasury.radius=40.
	player.has_speed_boost=campaign.boost>0 and campaign.boost_kind==0
	player.speed_tier=campaign.speed_tier
	game.truck.visible=freight_open() and campaign.region!=1
	var away:float=clampf(1.-absf(truck_pause-2.5)/2.5,0.,1.)
	if campaign.region==1 and truck_pause>2.5:
		# The departure duration is stored separately so a reload during low tide
		# resumes the same crossing instead of teleporting the hull.
		var elapsed:=maxf(0.,boat_wait_span-truck_pause)
		away=smoothstep(0.,2.5,elapsed)
	var truck_x:float=game.truck.position.x
	game.truck.position=Vector3(Motor.BERTH_X-12.*smoothstep(0.,1.,away),0,game.land.TRUCK_Z)
	if campaign.region!=1 and freight_open():Motor.drive(game.truck,truck_x)
	if boat:
		boat.visible=freight_open()
		# The keel starts .099 above the model origin. Keep it below the
		# lagoon (-.025) throughout the bob and clear the end of the pier.
		boat.position=Vector3(-14.24-12.*smoothstep(0.,1.,away),-.192+.05*sin(campaign.day*2.),game.land.TRUCK_Z)
	district_tick()
	var wet:=campaign.weather=="Дождь"
	if not fixtures.has("well_ripple"):
		var ring:=TorusMesh.new()
		ring.inner_radius=.37
		ring.outer_radius=.40
		ring.rings=18
		ring.ring_segments=4
		var aqua:=StandardMaterial3D.new()
		aqua.albedo_color=Color("#99d3d4")
		ring.material=aqua
		fixtures["well_ripple"]=Models.instance(self,ring,WELL+Vector3(.88,.046,.68))
	var ripple:Node3D=fixtures.well_ripple
	ripple.visible=wet and not campaign.profile.calm
	if ripple.visible:ripple.scale=Vector3.ONE*(.09+.9*fmod(campaign.day,1.))
	game.paving.material_override.set_shader_parameter("wet",campaign.stone_wet26(daylife.dampness))
	game.land.ground_mat.set_shader_parameter("wet",1. if campaign.weather=="Дождь" else 0.)
	if campaign.gate_ready() and not pads.has("gate"):refresh_pads()
	equity_clock+=dt
	if equity_clock>=2.:
		if not campaign.free and earned<campaign.challenge(campaign.GOALS[campaign.level]) and campaign.requirements().all(func(ok):return ok):campaign.revenue_wait+=equity_clock
		equity_clock=0.
	process_late(dt)
	var calm:bool=campaign.profile.calm
	if worktable:worktable.spin(2.-crafting,crafting>=0,calm)
	if stove:stove.spin(2.5-jam_time,jam_time>=0,calm)
	if fixtures.has("kettle"):fixtures.kettle.spin(campaign.industry_clocks[1],life.active("kettle"),calm)
	if fixtures.has("perfume"):fixtures.perfume.spin(campaign.industry_clocks[2],campaign.perfume_reserved and goods[7]<LIMIT[storage_tier],calm)
	if coffeemaker:coffeemaker.spin(campaign.day,true,calm)
	for i in 2:
		campaign.rare_clocks[i]-=dt
		if campaign.rare_clocks[i]>0:continue
		if rare_nodes[i]==null:
			var art:=Art.new()
			if i==0:
				art.shape("round",Vector3.ZERO,Vector3(.06,.065,.30),Color("#81522f"))
			else:art.crystal_bloom()
			var spot:=event_meadow()
			if not spot.is_finite():
				campaign.rare_clocks[i]=5.
				continue
			rare_nodes[i]=Models.instance(self,art.finish(),spot+Vector3.UP*.8)
			rare_nodes[i].set_meta("origin",spot)
			if i==0:decorate_butterfly(rare_nodes[i])
			elif not campaign.profile.calm:
				var glints:=Props.motes(Color("#69ffef"))
				glints.position.y=.6
				glints.name="Glints"
				rare_nodes[i].add_child(glints)
		var node:Node3D=rare_nodes[i]
		node.position.y=.8+.1*sin(campaign.day*3.)
		if i==1:
			if node.has_node("Glints"):node.get_node("Glints").emitting=not campaign.profile.calm
			if not campaign.profile.calm:node.rotation.y=campaign.day*.9
		if i==0:
			node.position.y=1.7
			var origin:Vector3=node.get_meta("origin")
			node.position.x=origin.x+sin(campaign.day*.65)*.54
			node.position.z=origin.z+.42*sin(campaign.day*1.3)
			node.rotation.y=atan2(1.30*cos(campaign.day*.65),.884*cos(campaign.day*1.3))
			var flap:=.68+.54*sin(campaign.day*16.)
			node.get_node("LeftWing").rotation.z=-flap
			node.get_node("RightWing").rotation.z=flap
		if Vector2(player.position.x,player.position.z).distance_squared_to(Vector2(node.position.x,node.position.z))<1.26:
			if i==1:
				campaign.rare_hold+=dt
				if campaign.rare_hold<1.5:continue
				campaign.rare_hold=0.
				campaign.change_gems(1)
				audio.cue("coin")
				while player.bundles.size()<player.CAPACITY:
					var flower:=randi_range(0,1 if campaign.sector==0 else 2)
					if not player.collect(flower,node.position):break
					campaign.record_collection(flower)
			else:
				campaign.boost=25.
				campaign.boost_kind=randi_range(0,2)
			campaign.record_stat(7+i)
			node.queue_free()
			rare_nodes[i]=null
			campaign.rare_clocks[i]=randf_range(90.,120.) if i==0 else randf_range(120.,180.)
		elif i==1:campaign.rare_hold=0
	dirty=true

func guest_snapshot()->Array:
	var rows:Array=[]
	for c in visitors:
		var d:Dictionary={"position":c.position,"outfit":c.outfit,"regular":c.skin.regular,"shortage_seen":c.get_meta("shortage_seen",false),"purchased":c.purchased}
		if c.has_meta("special_guest"):d.special_guest=c.get_meta("special_guest")
		for key in ["shop_id","lane","order","leaving","cooldown","entry_step","exit_step","patience","vip"]:d[key]=c.get(key)
		rows.append(d)
	return rows

func restore_guests(rows:Array)->void:
	for d in rows:
		var c:=Actor.new()
		add_child(c)
		c.setup("customer",expanded_position(d.position) if legacy_layout else d.position,d.get("outfit",-1))
		if d.get("regular","") in ["post","cook"]:c.skin.regular_uniform(d.regular=="post")
		for key in d:
			if key in ["shortage_seen","special_guest"]:c.set_meta(key,d[key])
			elif key not in ["position","outfit","purchased","regular"]:c.set(key,d[key])
		if old_market:Roads.move_customer(c)
		visitors.append(c)
		if d.get("purchased",false):c.carry_purchase(c.shop_id)
		elif c.leaving:c.skin.expression("sad")
		if not c.leaving or c.exit_step==0:shops[c.shop_id].lanes[c.lane].append(c)

func travel(index:int)->void:
	if index==campaign.region or (not campaign.profile.mastered.has(true) and campaign.prestige==0) or not saving:return
	var profile:Dictionary=campaign.profile.duplicate(true)
	if not profile.unlocked[index]:
		var cost:int=0 if profile.mastered[index-1] else [0,15,30][index]
		if profile.gems<cost:return
		profile.gems-=cost
		profile.unlocked[index]=true
	dirty=true
	save_game()
	var cfg:=ConfigFile.new()
	if dirty or cfg.load(save_path)!=OK:return
	var current:={}
	for key in cfg.get_section_keys("farm"):current[key]=cfg.get_value("farm",key)
	var slots:Dictionary=campaign.slots.duplicate(true)
	slots[campaign.region]=current
	cfg.erase_section("farm")
	if slots.get(index,{}).is_empty():
		SaveSlots.new_region(cfg)
	else:
		for key in slots[index]:cfg.set_value("farm",key,slots[index][key])
	cfg.set_value("atlas","profile",profile)
	cfg.set_value("atlas","slots",slots)
	cfg.set_value("atlas","region",index)
	if SaveSlots.write_game(cfg,save_path):
		saving=false
		get_tree().reload_current_scene.call_deferred()

func run_upgrade_cost()->int:
	var t:=campaign.speed_tier
	if t>=mini(RUN_COST.size(),campaign.level+1):return -1
	return campaign.challenge(roundi(RUN_COST[t]*campaign.COST[campaign.level]))

func buy_run_upgrade()->void:
	var cost:=run_upgrade_cost()
	if cost<0 or money<cost:return
	change_money(-cost)
	campaign.speed_tier+=1
	game.player.speed_tier=campaign.speed_tier
	save_game()

func start_new_season(choice:int=0)->void:
	if not saving or not campaign.guild.finished():return
	# Keep the entire pre-season farm, independent of manual and daily copies.
	var kit=game.valley.kit
	if not save_game() or not kit.copy(save_path,kit.path(9)):
		kit.msg="Не удалось сохранить копию. Сезон не изменён."
		region_menu.show_page("Копии")
		return
	# Reset only the active farm. The shared passport and other regional slots survive.
	var cfg:=ConfigFile.new()
	var slots:=campaign.slots.duplicate(true)
	slots.erase(campaign.region)
	var next_profile:=campaign.profile.duplicate(true)
	# This plot is cleared for prestige. Return owned objects to the shared
	# inventory in the new save only, so a failed write cannot duplicate them.
	if next_profile.has("garden_v1"):
		for item in daylife.state.get("decorations",[]):
			next_profile.garden_v1.rewards.append(item.id)
	cfg.set_value("atlas","region",campaign.region)
	cfg.set_value("atlas","profile",next_profile)
	cfg.set_value("atlas","slots",slots)
	SaveSlots.new_region(cfg)
	cfg.set_value("farm","storage",1 if choice==0 else 0)
	cfg.set_value("farm","money",30+50*campaign.profile.talents[1])
	cfg.set_value("farm","campaign",{"prestige":campaign.prestige+1,"starting_difficulty":campaign.starting_difficulty,"legacy_choice":clampi(choice,0,2)})
	if SaveSlots.write_game(cfg,save_path):
		saving=false
		get_tree().reload_current_scene.call_deferred()
	else:
		kit.msg="Не удалось начать сезон. Предыдущий прогресс сохранён."
		region_menu.show_page("Копии")


func decorate_butterfly(butterfly:MeshInstance3D)->void:
	butterfly.scale=Vector3.ONE*2.8
	for side in [-1,1]:
		var art:=Models.new()
		for lobe in 2:
			var at:=Vector3(side*(.15 if lobe==0 else .094),0,.085 if lobe==0 else -.084)
			var dims:=Vector3(.27,.045,.23) if lobe==0 else Vector3(.16,.038,.17)
			art.shape("round",at,dims,Color("#af6437"))
			art.shape("round",at+Vector3.UP*.009,dims*.86,Color("#ffcc48"))
			art.shape("round",at+Vector3(side*.04,.025,.02),Vector3(.055,.014,.046),Color("#fff2ac"))
		var wing:=Models.instance(butterfly,art.finish())
		wing.name="LeftWing" if side<0 else "RightWing"
	var sparkles:=Props.motes(Color("#ffcd4c"),true)
	butterfly.add_child(sparkles)
	sparkles.emitting=not campaign.profile.calm
	var ring:=MeshInstance3D.new()
	var torus:=TorusMesh.new()
	torus.inner_radius=.14
	torus.outer_radius=.16
	torus.rings=24
	torus.ring_segments=6
	var gold:=StandardMaterial3D.new()
	gold.albedo_color=Color("#ffcf61")
	gold.emission_enabled=true
	gold.emission=Color("#ffbb38")
	torus.material=gold
	ring.mesh=torus
	butterfly.add_child(ring)
	ring.position.y=(.04-1.7)/2.8

func display_capacity(k:int)->int:return 15 if campaign.shelves.has(k) else 10

func add_sidecase(k:int)->void:
	var tray:Node3D=stocks[k]
	if tray.get_meta("sidecase",false):return
	var ext:=Models.instance(self,District.mesh_for("sidecase"),tray.position+Vector3(-1.10,-.86,0).rotated(Vector3.UP,tray.rotation.y))
	ext.rotation.y=tray.rotation.y
	tray.set_meta("sidecase",true)

func widen_display(k:int)->void:
	if not shops[k].open or campaign.shelves.has(k):return
	var cost:=campaign.challenge(95)
	if money<cost:return
	change_money(-cost)
	campaign.shelves[k]=true
	mark_queue(k)
	add_sidecase(k)
	growth.construction("open%d"%k,stall(k))
	save_game()

func freight_plan(premium:bool)->Array:
	if premium and campaign.structures.has("perfume") and daylife.state.spicy:return [0,0,0,2,0,0,0,3]
	if campaign.region==1:return [0,0,0,8,6,0,0,0] if premium and jam else [18,14,0,0,0,0,0,0]
	return [0,0,0,4,3,0,0,0] if premium and jam else [12,10,0,0,0,0,0,0]

func can_choose_freight()->bool:
	return campaign.shipments>0 and daylife.state.cart.is_empty() and not game.machines.state.get("shipping",false) and not loaded.any(func(n):return n>0)

func choose_freight(premium:bool)->void:
	if not can_choose_freight():return
	freight_goal=freight_plan(premium)
	save_game()

func visual_manifest()->String:
	# Android can omit colour emoji from a 3D label. Keep each cargo
	# name with its actual count when wrapping the longer orders.
	var line:=""
	var rows:=PackedStringArray()
	for item in manifest().split(" · ",false):
		if not line.is_empty() and line.length()+3+item.length()>23:
			rows.append(line)
			line=""
		line+=(" · " if not line.is_empty() else "")+item
	if not line.is_empty():rows.append(line)
	return "\n".join(rows)

func manifest()->String:
	var parts:=PackedStringArray()
	for k in freight_goal.size():
		if freight_goal[k]>0:parts.append("%s %d/%d"%[TYPES[k],loaded[k],freight_goal[k]])
	return " · ".join(parts)

func retail_stock(k:int)->int:
	# Production and delivery commitments are additive. A policy and a
	# production focus protecting the same two units must not double-count.
	return mini(campaign.available(k),maxi(0,campaign.available(k,true)-protected_input(k)))

func protected_input(k:int)->int:
	if mode!=2:return 0
	if campaign.structures.has("perfume") and k in [3,perfume_honey()]:return 2
	if campaign.structures.has("kettle") and k==(0 if campaign.recipe==0 else 2):return 2
	if florist and k in [0,1]:return 2
	if jam and k==2:return 3
	return 0

func stock_need(k:int)->int:
	if k in [0,1] and florist and goods[3]<2 and (shops[3].open or campaign.structures.has("perfume")):return maxi(0,4-int(goods[k]))
	if k==(0 if campaign.recipe==0 else 2) and campaign.structures.has("kettle") and goods[5+campaign.recipe]<2:return maxi(0,3-int(goods[k]))
	if k==2 and jam and goods[4]==0:return maxi(0,3-int(goods[k]))
	return 0

func workshop_hint(id:String)->String:
	var k:int=0 if campaign.recipe==0 else 2
	match id:
		"hive":
			return "Цветёт %d/5 · соты %d/12"%[mini(blooms_now,5),campaign.comb]
		"mill":
			if crafting>=0:return "%s через %.1f с"%[TYPES[3],crafting/(artisan_rate(id)*(1.+.2*campaign.profile.talents[3]))]
			if output>=6:return "Выдача заполнена · %s"%TYPES[3]
			for i in 2:
				if inputs[i]+campaign.available(i,true)<2:return "Не хватает: %s × %d"%[TYPES[i],2-inputs[i]-campaign.available(i,true)]
			if not artisans.has(id):return "%s × 2 + %s × 2"%[TYPES[0],TYPES[1]]
		"jam":
			if jam_time>=0:return "%s через %.1f с"%[TYPES[4],jam_time/(artisan_rate(id)*(1.+.2*campaign.profile.talents[3]))]
			if jam_output>=6:return "Выдача заполнена · %s"%TYPES[4]
			if jam_input+campaign.available(2,true)<3:return "Не хватает: %s × %d"%[TYPES[2],3-jam_input-campaign.available(2,true)]
			if not artisans.has(id):return "Загрузите сырьё · "+str(TYPES[2])
		"kettle":
			if goods[5+campaign.recipe]>=LIMIT[storage_tier]:return "Ячейка заполнена · %s"%TYPES[5+campaign.recipe]
			if campaign.comb==0:return "Ждём соты · цветёт %d/5"%mini(blooms_now,5)
			if daylife.amount(k)==0:return "Нужен цветок · "+str(TYPES[k])
			return "%s через %.1f с"%[TYPES[5+campaign.recipe],(2.5-campaign.industry_clocks[1])/(artisan_rate(id)*(1.+.2*campaign.profile.talents[3]))]
		"perfume":
			if goods[7]>=LIMIT[storage_tier]:return "Ячейка заполнена · %s"%TYPES[7]
			if campaign.perfume_reserved:return "%s через %.1f с"%[TYPES[7],((4.5 if daylife.state.spicy else 3.)-campaign.industry_clocks[2])/(artisan_rate(id)*(1.+.2*campaign.profile.talents[3]))]
			if daylife.amount(3)==0 and campaign.delivery_reserve(3)>0 and goods[3]>0:return "Резерв фестиваля · %s"%TYPES[3]
			if daylife.amount(3)==0:return "Ждём %s · последнее: %s"%[TYPES[3],campaign.last_use.get(3,"—")]
			var honey:=6 if daylife.state.spicy else 5
			if daylife.amount(honey)==0 and campaign.delivery_reserve(honey)>0 and goods[honey]>0:return "Резерв фестиваля · %s"%TYPES[honey]
			if daylife.amount(honey)==0:return "Ждём %s · последнее: %s"%[TYPES[honey],campaign.last_use.get(honey,"—")]
	return "Готов к работе"

func protected_patch(b)->bool:
	return (b.has_meta("custom") and daylife.state.plant<0) or campaign.meadow and b.get_meta("nectar",false) and b.visible

func demand_target()->Vector3:
	if first_sale_left>0 and is_instance_valid(first_sale_guest):return first_sale_guest.position+Vector3.BACK*.3
	if campaign.focus.is_finite():
		var threshold:=1.15
		for k in shops.size():
			if campaign.focus.is_equal_approx(desk(k)):threshold=1.02
		for pad in pads.values():
			if pad.position.is_equal_approx(campaign.focus):
				threshold=.4
				break
		if game.player.position.distance_to(campaign.focus)>threshold:return campaign.focus
		campaign.focus=Vector3.INF
	if treasury.amount>0 and (campaign.level==0 or treasury.amount>=100):return TREASURY
	if campaign.level==0 and campaign.sold[0]>0 and not shops[1].open and pads.has("open1") and money>=pads.open1.remaining:return pads.open1.position
	for k in freight_goal.size():
		if freight_open() and truck_pause<=0 and loaded[k]<freight_goal[k] and game.player.count_kind(k)>0 and freight_remaining(k,game.player)>0:return loading_point()
	# Prefer a complete order. Within the same priority, walk to the nearest
	# counter. With a full mixed basket a partial delivery can unblock a lane.
	var best_score:=INF
	var destination:=Vector3.INF
	var full:bool=game.player.bundles.size()==game.player.CAPACITY
	for k in shops.size():
		if not shops[k].open:continue
		var carried:int=game.player.count_kind(k)
		for lane in shops[k].lanes:
			if lane.is_empty():continue
			var head=lane[0]
			if head.leaving:continue
			var missing:=maxi(0,head.order-int(shops[k].stock))
			if missing==0 and service(k):continue
			if missing>0 and (carried==0 or (carried<missing and not full)):continue
			var site:=desk(k)
			var score:float=game.player.position.distance_squared_to(site)
			if carried<missing:score+=10000.
			if score<best_score:
				best_score=score
				destination=site
	return destination

func festival_crowd()->void:
	var spot:=facility_at("fountain")+Vector3.BACK*1.1
	for i in 7:
		var guest:=preload("res://scripts/character_visual.gd").new()
		add_child(guest)
		guest.dress("customer",i%5)
		var angle:=PI*.12+i*PI*.13
		var place:=spot+Vector3(cos(angle),0,sin(angle))*2.2
		guest.position=place+Vector3.BACK*(2.+i*.12)
		guest.rotation.y=PI
		var arrival:=1.3+i*.09
		var departure:=1.4
		var exit:=place+Vector3.BACK*3.
		guest.locomotion(guest.position.distance_to(place)/(3.*arrival*guest.scale.z))
		var t:=guest.create_tween()
		t.tween_property(guest,"position",place,arrival)
		t.tween_callback(func():guest.locomotion(0.);guest.action(&"Cheer"))
		t.tween_interval(3.)
		t.tween_callback(func():guest.rotation.y=0.;guest.locomotion(place.distance_to(exit)/(3.*departure*guest.scale.z)))
		t.tween_property(guest,"position",exit,departure)
		t.tween_callback(guest.queue_free)


func loading_point()->Vector3:
	return life.RAMP_AT if campaign.lots.has("ramp") else FREIGHT

func buy_lot(id:String)->void:
	var cost:=campaign.challenge(350)
	if campaign.level<3 or id not in ["poppies","ramp"] or campaign.lots.has(id) or money<cost:return
	change_money(-cost)
	campaign.lots[id]=true
	build_annex()
	save_game()

func build_annex()->void:
	if campaign.lots.has("poppies") and not game.bushes.any(func(b):return b.has_meta("annex")):
		for i in 6:
			game.plant_bush(2,Vector3(5.6+(i%3)*.84,0,-6.73-floori(i/3.)*.92),2)
			game.bushes.back().set_meta("annex",true)
	if campaign.lots.has("ramp") and not fixtures.has("ramp"):
		fixtures.ramp=Models.instance(self,Motor.footway(life.RAMP_AT,FREIGHT))
		sign_at(life.RAMP_AT+Vector3.UP*.74,"Погрузка",.004)

func buy_cart()->void:
	if campaign.level<3 or money<campaign.challenge(400):return
	for w in workers:
		if w.role=="porter" and not w.cart:
			change_money(-campaign.challenge(400))
			w.cart=true
			crew.show_pack(w)
			save_game()
			return

func tutorial_boat()->bool:
	return campaign.region==1 and campaign.shipments==0 and not campaign.free

func next_boat_manifest()->Array:
	if tutorial_boat() and loaded!=freight_goal:return [6,4,0,0,0,0,0,0]
	if jam and freight_goal[0]>0:return [0,0,0,8,6,0,0,0]
	return [18,14,0,0,0,0,0,0]

func boat_preview()->String:
	var next:=next_boat_manifest() if truck_pause<=0 else freight_goal
	return "Следующий катер · "+plan_text(next)

func plan_text(next:Array)->String:
	var parts:=PackedStringArray()
	for k in next.size():
		if next[k]>0:parts.append("%s × %d"%[TYPES[k],next[k]])
	return " + ".join(parts)


func build_landmark_path(id:String)->void:
	if id=="freight" and campaign.region!=1:
		fixtures["path_freight"]=Models.instance(self,Motor.apron(),Vector3(Motor.BERTH_X,0,game.land.TRUCK_Z))
		return
	var art:=Models.new()
	var dest:=FREIGHT if id=="freight" else facility_at(id)
	var bend:=Vector3(dest.x,0,.83)
	for segment in [[Vector3(DOCK.x,0,.83),bend],[bend,dest+Vector3.BACK*1.35]]:
		var start:Vector3=segment[0]
		var end:Vector3=segment[1]
		var count:=maxi(1,ceili(start.distance_to(end)/2.3))
		for i in count:
			var at:=start.lerp(end,(i+.5)/count)
			if id=="freight":
				art.slab(at+Vector3.UP*.088,1.16,.65,.055,.09,Color("#a59179"),Color("#806d57"))
			elif id=="perfume":
				at+=Vector3.FORWARD*.52
				Models.Flora26.lavender(art,at+Vector3.RIGHT*.135)
			elif i%2==0:
				at+=Vector3.BACK*.48
				# Keep the marker clear of the trailer and its opening rear doors.
				if at.x<Motor.BERTH_X+2.644 and absf(at.z-game.land.TRUCK_Z)<1.17:continue
				art.shape("post",at+Vector3.UP*.30,Vector3(.075,.6,.075),Color("#795a40"))
				art.shape("round",at+Vector3.UP*.65,Vector3(.22,.25,.22),Color("#ffce64"))
				art.shape("round",at+Vector3.UP*.80,Vector3(.29,.08,.29),Color("#816541"))
	fixtures["path_"+id]=Models.instance(self,art.finish())

func station_readout(id:String)->void:
	# Bins and moving belt share the actual recipe and the output inventory.
	if not life.bins.has(id):life.update_bins(id)
	var tray:Node3D=life.bins[id]
	station_trays[id]=tray
	var keys:Array={"mill":[0,1],"jam":[2],"kettle":[0 if campaign.recipe==0 else 2,8],"perfume":[3,perfume_honey()]}[id]
	var small:bool=game.player.position.distance_squared_to(tray.position)<23.
	var hint:bool=small and not life.active(id) and fmod(campaign.day,4.)<2.
	for i in keys.size():
		var sku:int=keys[i]
		var count:int=0
		match id:
			"mill":count=inputs[i]
			"jam":count=jam_input
			"kettle":count=campaign.comb if sku==8 else daylife.amount(sku)
			"perfume":count=daylife.amount(sku)
		var ghost:=tray.get_node_or_null("Hint%d"%i) as MeshInstance3D
		if not hint or count>0:
			if ghost:ghost.hide()
			continue
		if not ghost:
			ghost=Models.instance(tray,District.goods(self,sku))
			ghost.set_meta("sku",sku)
			ghost.name="Hint%d"%i
			ghost.position=Vector3(-.885+.221*i,.552,.07)
			ghost.scale=Vector3.ONE*.57
			ghost.material_override=missing_material(sku)
			ghost.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if ghost.get_meta("sku",-1)!=sku:
			ghost.mesh=District.goods(self,sku)
			ghost.material_override=missing_material(sku)
			ghost.set_meta("sku",sku)
		ghost.show()

var ghost_ink:StandardMaterial3D
var ghost_product:StandardMaterial3D
func missing_material(sku:=8)->Material:
	if sku<8:
		if not ghost_product:
			ghost_product=StandardMaterial3D.new()
			ghost_product.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
			ghost_product.vertex_color_use_as_albedo=true
			ghost_product.vertex_color_is_srgb=true
			ghost_product.albedo_color=Color(1.,1.,1.,.51)
			ghost_product.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		return ghost_product
	if not ghost_ink:
		ghost_ink=StandardMaterial3D.new()
		ghost_ink.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
		ghost_ink.albedo_color=Color(.82,.88,.84,.48)
	return ghost_ink

func fit_fixed_signs()->void:
	var cam:Camera3D=game.camera
	var screen:=cam.get_viewport().get_visible_rect()
	var area:=screen.grow(-6.)
	if not game.has_meta("filming"):
		area=area.grow_individual(-hud.inset.x,-216.-hud.inset.y,-hud.end_inset.x,-141.-hud.end_inset.y)
	depot_plate.fit_in(cam,area)
	treasury.signboard.fit_in(cam,area)
	var center:=cam.unproject_position(daylife.board.global_position)
	var extent:=Vector2(1.7,.28)*screen.size.y/cam.size
	daylife.board.visible=area.encloses(Rect2(center-extent,2.*extent))
	if not campaign.profile.get("labels",false):
		if game.player.position.distance_squared_to(DOCK)>22. and not campaign.focus.is_equal_approx(DOCK) and not game.focus.is_equal_approx(depot_plate.position) and game.focus.distance_squared_to(DOCK)>12.:
			depot_plate.hide()
			depot_plate.lettering.hide()
		if game.player.position.distance_squared_to(TREASURY)>16. and treasury.amount==0:
			treasury.signboard.hide()
			treasury.signboard.lettering.hide()
		if game.player.position.distance_squared_to(daylife.board.position)>11.:daylife.board.hide()

# Keep the entire manifest in frame while the loading point is on screen.
func fit_manifest()->void:
	if not is_instance_valid(truck_sign) or not truck_sign.visible:return
	var board:Sprite3D=truck_sign.get_meta("board")
	var anchor:=FREIGHT+Vector3(.34,1.64,.35)
	var cam:Camera3D=game.camera
	# Billboard above the parked rig. Its vertical offset stays in the
	# camera plane, even if the player rotates towards the back of the cab.
	if campaign.region!=1:
		anchor=Vector3(Motor.BERTH_X-2.36,1.96,game.land.TRUCK_Z)+cam.global_basis.y*.86
	var screen:=cam.get_viewport().get_visible_rect().size
	var center:=cam.unproject_position(anchor)
	var edge:=Vector2(1.55,board.scale.y*.64)*screen.y/cam.size+Vector2(4,4)
	edge=Vector2(minf(edge.x,screen.x*.5),minf(edge.y,screen.y*.5))
	var adjusted:=anchor
	if Rect2(Vector2.ZERO,screen).has_point(center):
		var inside:=center.clamp(edge,screen-edge)
		var unit:=screen.y/cam.size
		var rect:=Rect2(inside-edge,edge*2.)
		var avoid:=Rect2()
		# The front wheels reach the ramp before the player capsule does.
		# Keep the bill of goods clear of the cart as the camera turns.
		if daylife.towing and daylife.cart:
			var cargo:=cam.unproject_position(daylife.cart.global_position+Vector3.UP*.70)
			var farmer:=cam.unproject_position(game.player.global_position+Vector3.UP)
			avoid=Rect2(farmer,Vector2.ZERO).expand(cargo).grow(.94*unit)
		elif is_instance_valid(nearest_pad) and nearest_pad.is_visible_in_tree():
			# The clerk's price and the truck ticket coincide at the
			# starting camera angle. Keep both legible, including upgrades
			# with separate name and price signs.
			for sign_view in nearest_pad.signs:
				if not sign_view is Sprite3D or not sign_view.visible:continue
				var at:Vector2=cam.unproject_position(sign_view.global_position)
				var size:=Vector2(3.6*sign_view.scale.x,1.28*sign_view.scale.y)*unit
				var price:=Rect2(at-size*.5,size).grow(6.)
				avoid=avoid.merge(price) if avoid.has_area() else price
		if avoid.has_area() and avoid.intersects(rect):
			var top:float=hud.inset.y+306. if hud.is_visible_in_tree() else 10.
			var above:=avoid.position.y-edge.y-16.
			var below:=avoid.end.y+edge.y+16.
			var low:float=screen.y-hud.end_inset.y-155.-edge.y
			inside.y=above if above>=top+edge.y else minf(low,below)
			var shifted:=Rect2(inside-edge,edge*2.).grow(6.)
			for plate in [treasury.signboard,depot_plate]:
				if not plate.visible:continue
				var at:Vector2=cam.unproject_position(plate.global_position)
				var span:=Vector2(3.6*plate.scale.x,1.28*plate.scale.y)*unit
				if shifted.intersects(Rect2(at-span*.5,span)):
					plate.hide()
					plate.lettering.hide()
		adjusted=cam.project_position(inside,-cam.to_local(anchor).z)
	if truck_sign.position!=adjusted:
		truck_sign.position=adjusted
		board.position=adjusted
