extends Node3D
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
const ENTRY:=Vector3(-.72,0,20.)
const SAVE:="user://courtyard-trade.cfg"
var game
var plaza_surface:MeshInstance3D
var rain_stones:StandardMaterial3D
var stones_wet:=false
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
var room_art:=Node3D.new()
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
	add_child(hedge)
	for k in TYPES.size():
		shops.append({"open":k==0,"width":1,"seller":false,"stock":0,"lanes":[[],[],[]]})
		shop_views.append(null)
		stocks.append(null)
	var saved:=ConfigFile.new()
	if saving and saved.load(save_path)==OK:
		campaign.region=saved.get_value("atlas","region",0)
		campaign.slots=saved.get_value("atlas","slots",{})
		campaign.profile.merge(saved.get_value("atlas","profile",{}),true)
		game.set_meta("yard_region",campaign.region)
		restore(saved)
	game.set_meta("yard_region",campaign.region)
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
	var nameplate:=Badge.new()
	nameplate.setup(self,DOCK+Vector3(0,1.95,-.48),2.85,.45,"Центральный склад",.25)
	depot_sign=nameplate.lettering
	jam_sign=sign_at(KITCHEN+Vector3(0,1.52,-.65),"",.005)
	workshop_sign=sign_at(MILL+Vector3(0,1.7,-.68),"",.0054)
	var freight_board:=Badge.new()
	freight_board.setup(self,FREIGHT+Vector3(.34,1.64,.35),3.10,.85,"",.22)
	truck_sign=freight_board.lettering
	truck_sign.set_meta("board",freight_board)
	plaza_surface=Models.instance(self,Props.new().plaza_walk())
	rain_stones=plaza_surface.mesh.surface_get_material(0).duplicate() as StandardMaterial3D
	rain_stones.albedo_color=Color("#b7c3bb")
	rain_stones.roughness=.54
	fixtures["aisles"]=Models.instance(self,Props.new().service_walks())
	add_child(room_art)
	room_art.position=DOCK-Vector3(-5.65,0,-4.51)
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
			actor.position=expanded_position(w.at) if legacy_layout else w.at
			actor.actions=w.actions
			actor.rest=w.rest
			actor.cart=w.get("cart",false)
			actor.bag=w.bag
			actor.delivering=w.get("delivering",false)
			crew.show_pack(actor)
		treasury.set_amount(saved_treasury(saved))
		for k in saved.get_value("farm","bag",[]):game.player.collect(k,game.player.position)
		for id in pads:
			pads[id].remaining=clampi(saved.get_value("farm","deposits",{}).get(id,pads[id].price),1,pads[id].price)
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
	initialized=true
	if saving and saved.has_section("farm"):
		offline_credit=int(saved.get_value("farm","offline_credit",0))
		offline_seconds=int(saved.get_value("farm","offline_seconds",0))
		offline_since(int(saved.get_value("farm","last_seen",0)))
		if offline_credit>0:region_menu.show_page("С возвращением")

func stall(k:int)->Vector3:
	# Two cross passages divide the flower, pantry and perfumery counters.
	var x:float=[-9.,-4.65,-.30,4.35,8.70,13.05,17.40,22.64][k]
	return Vector3(x,0,6.272 if k<3 else (6.99 if k<7 else 7.57))
func desk(k:int)->Vector3:return stall(k)+Vector3(.88,0,-1.16)
func freight_open()->bool:return campaign.sector>=2 and shops[2].open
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
	hud.balance=money
	hud.queue_redraw()
	dirty=true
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
	if campaign.sector>=2 and shops[2].open and not jam:add_pad("jam",KITCHEN,"Варка варенья",150)
	if campaign.sector>=1 and not florist:add_pad("mill",MILL,"Стол флориста",80)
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
	if campaign.gate_ready():add_pad("gate",Vector3(campaign.EAST[campaign.sector]-.88,0,12.77),"Расширить территорию",0)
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

func bought(pad)->void:
	var id:String=pad.code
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
			shop_views[k].scale.x=.72+.08*(shops[k].width-1)
			mark_queue(k)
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
	var offset:Vector3=game.player.position-at
	if absf(offset.x)<1.40 and absf(offset.z)<1.0:
		game.player.position=desk(k)
	var model:=Models.instance(self,Props.new().flower_counter(booth_tints[k]),at)
	model.scale=Vector3(.72+.08*(shops[k].width-1),.85,.78)
	Models.instance(model,District.mesh_for(["stall%d"%(0 if k<=2 else (1 if k<=6 else 2)),"islandstall","winterstall"][campaign.region]))
	var flags:=Models.instance(model,District.mesh_for("flags%d"%k),Vector3(0,2.13,-.45))
	flags.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	flags.material_override=District.cloth_material()
	if k==0:model.rotation.y=.20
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
	var lantern:=Models.instance(self,lamp.finish(),at+Vector3(-.89,1.12,-.45))
	var mat:=StandardMaterial3D.new()
	mat.albedo_color=Color("#ffdd8a")
	mat.emission=Color("#ffb85b")
	mat.emission_enabled=true
	mat.emission_energy_multiplier=3.
	lantern.material_override=mat
	lanterns.append(lantern)
	game.boundary(at+Vector3.UP*.50,Vector3(2.21,1.,1.35))
	var label:=sign_at(at+Vector3(-.22,1.34,-.51),TYPES[k],.0058)
	label.modulate=booth_tints[k]
	var display:=preload("res://scripts/market_counter.gd").new()
	add_child(display)
	display.kind=k
	display.rotation.y=model.rotation.y
	display.position=at+Vector3(-.21,.86,.06).rotated(Vector3.UP,model.rotation.y)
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
	var painter:=Models.new()
	# A small sandstone forecourt grows with the open lanes.
	var apron_width:float=1.48+1.15*(shops[k].width-1)
	var depth:=1.52+LINE_GAP*(LANE_CAPACITY-1)
	var middle:=1.65+LINE_GAP*(LANE_CAPACITY-1)*.5
	for tile in LANE_CAPACITY*2:
		var tile_z:=middle-depth*.5+(tile+.5)*depth/(LANE_CAPACITY*2)
		painter.slab(Vector3(0,.052,tile_z),apron_width,depth/(LANE_CAPACITY*2)-.009,.025,.034,Color("#bdab8f").lightened(.014*(tile%2)),Color("#ac987d"))
	# One planted edge frames the queue. The other side is the exit aisle.
	for i in LANE_CAPACITY:
		var z:=1.65+LINE_GAP*i
		var x:float=-apron_width*.5-.16-.22*pow(float(i)/(LANE_CAPACITY-1),2.)
		painter.slab(Vector3(x,.21,z),.31,.86,.16,.07,Color("#b68656"),Color("#976d47"))
		painter.slab(Vector3(x,.42,z),.37,.91,.22,.11,Color("#94bb64"),Color("#54824d"))
		painter.slab(Vector3(x,.21,z+LINE_GAP*.35),.32,LINE_GAP*.72,.16,.07,Color("#a98155"),Color("#826244"))
		painter.shape("round",Vector3(x,.35,z+.42),Vector3(.49,.31,.84),Color("#69985b"))
		for j in 3:
			painter.shape("round",Vector3(x+.045*sin(i+j),.44,z+(j-1)*.20),Vector3(.12,.085,.12),booth_tints[k].lightened(.28))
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
	if campaign.shelves.has(k):
		painter.slab(Vector3(1.48,.06,14.68-stall(k).z),1.22,1.04,.05,.22,Color("#d9caae"),Color("#a39476"))
	marks.mesh=painter.finish()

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
	var person:=preload("res://scripts/character_visual.gd").new()
	person.name={"mill":"Florist","jam":"JamCook","kettle":"HoneyMaker","perfume":"Perfumer"}[id]
	add_child(person)
	person.position=station.position+Vector3(-1.07,0,.38)
	person.rotation.y=1.92
	person.dress(id)
	artisans[id]=person
	var workpiece:=product(person,{"mill":3,"jam":4,"kettle":5,"perfume":7}[id])
	workpiece.name="Workpiece"
	workpiece.position=Vector3(.27,.87,.27)
	workpiece.scale=Vector3.ONE*.64

func artisan_rate(id:String)->float:
	return (1.75 if life.helping==id else 1.0)*(ARTISAN_RATE if campaign.hired_artisans.has(id) else 1.0)*(1.5 if campaign.exhibition(2) else 1.)

func work_gesture(id:String)->void:
	if artisans.has(id):
		var artisan_view:Node3D=artisans[id]
		var batches:=int(artisan_view.get_meta("batches",0))+1
		artisan_view.set_meta("batches",batches)
		if batches%6==0:
			var prop:=Models.instance(self,District.goods(self,{"jam":4,"mill":3,"kettle":5,"perfume":7}[id]),artisan_view.position+Vector3(.31,.98,.12))
			var aside:=prop.create_tween()
			aside.tween_property(prop,"rotation:z",-.65,.22)
			aside.tween_property(prop,"position",prop.position+Vector3(.29,-.20,-.16),.31)
			aside.tween_callback(prop.queue_free)
		artisans[id].action(&"Interact")
		var artisan:Node3D=artisans[id]
		var gesture:=artisan.create_tween()
		gesture.tween_property(artisan,"rotation:z",{"mill":-.17,"kettle":.22,"jam":.16,"perfume":-.11}[id],.27)
		gesture.tween_property(artisan,"rotation:z",0.,.26)
		var tool:Node3D=artisan.get_node_or_null("Workpiece")
		if tool:
			var tween:=tool.create_tween()
			tool.rotation=Vector3.ZERO
			tween.tween_property(tool,"rotation",Vector3(.18,.8,.44) if id=="mill" else (Vector3(.06,1.8,.12) if id in ["kettle","jam"] else Vector3(.85,0,0)),.4)
			tween.tween_property(tool,"rotation",Vector3.ZERO,.28)

func finish_product(id:String,k:int)->void:
	daylife.finished(k)
	var station:Node3D=workshop_model(id)
	if not station:return
	var item:=Models.instance(self,District.goods(self,k))
	if k==3 and daylife.state.get("silver_sale",false):
		var star:=Models.new()
		star.shape("round",Vector3.UP*.13,Vector3(.26,.08,.23),Color("#e7e2ff"))
		Models.instance(item,star.finish())
	if k==7 and daylife.state.spicy:daylife.spice_shelf(item)
	var start:=workshop_location(id)+Vector3(.78,.74,.77)
	var end:=workshop_location(id)+Vector3(.79,.68,.42)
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
		item.scale=Vector3.ONE*lerpf(1.25,.58,t),0.,1.,.36)
	tween.tween_callback(item.queue_free)

func refresh_facilities()->void:
	if storage_tier!=int(room_art.get_meta("tier",-1)):
		for child in room_art.get_children():child.free()
		room_art.set_meta("tier",storage_tier)
		for i in storage_tier:
			var at:=Vector3(-6.97+(i%3)*.65,0,-5.24-(i/3)*.56)
			Library.place(room_art,"bushel",at)
		if storage_tier>=2:
			Models.instance(room_art,District.mesh_for("loading_canopy"),Vector3(-7.04,0,-5.24))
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
		worktable=Models.instance(self,Props.new().craft_bench("mill"),MILL+Vector3(0,0,-1.10))
		worktable.scale=Vector3(.65,.65,.65)
		staff_workshop("mill",worktable)
		game.boundary(worktable.position+Vector3.UP*.4,Vector3(1.65,.8,1.08))
	if jam and not stove:
		var b:=Props.new()
		b.board(0,.27,0,.86,.54,.75,Color("#8b7163"))
		b.shape("round",Vector3.UP*.72,Vector3(.79,.48,.70),Color("#aa7752"))
		b.shape("post",Vector3.UP*.89,Vector3(.64,.035,.61),Color("#ac3656"))
		stove=Models.instance(self,b.finish(),KITCHEN+Vector3(0,0,-.92))
		staff_workshop("jam",stove)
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
		if pad.visible and absf(delta.x)<.72 and absf(delta.z)<.55:
			hud.pad_title=({"hire_jam":"Автоподача · 2,5 → 1,25 с","hire_mill":"Автоподача · 2 → 1 с","hire_kettle":"Соты 6 → 3 с · мёд 2,5 → 1,25 с","hire_perfume":"Духи · 3 → 1,5 с"}.get(pad.code,pad.title))
			break
	hud.depot_near=game.player.position.distance_squared_to(DOCK)<1.55*1.55
	if coffeemaker and not coffeemaker.has_meta("signed"):
		sign_at(CAFE+Vector3(0,1.50,-.93),"Кофе",.005)
		coffeemaker.set_meta("signed",true)
	if hud.pad_title.is_empty():
		for id in ["mill","jam","hive","kettle","perfume"]:
			if not workshop_built(id):continue
			var site:=workshop_location(id)
			if game.player.position.distance_to(site)<1.9:hud.pad_title=workshop_hint(id)
	jam_sign.visible=jam and game.player.position.distance_to(KITCHEN)<3.2
	if jam:jam_sign.text="%s %d/3 → %s %d/6"%[order_icon(2),jam_input,order_icon(4),jam_output]
	workshop_sign.visible=florist and game.player.position.distance_to(MILL)<3.2
	if florist:workshop_sign.text="%s %d/2 + %s %d/2 → %s %d/6"%[order_icon(0),inputs[0],order_icon(1),inputs[1],order_icon(3),output]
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

func drop_cash(at:Vector3,value:int)->void:
	var receipt:=campaign.sale(value)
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
	var player=game.player
	for k in shops.size():
		if not shops[k].open:continue
		if stocks[k].restock_pause<=0. and shops[k].stock<display_capacity(k):
			var by_hand:bool=minf(player.position.distance_to(desk(k)),player.position.distance_to(stall(k)+Vector3.BACK*1.12))<1.08 and player.unload(k,stall(k)+Vector3.UP*.55,stocks[k])
			if by_hand or (service(k) and campaign.available(k)>0 and goods[k]>protected_input(k)):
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
	if player.position.distance_to(DOCK)<1.06 and not daylife.depot_lock and not hud.modal_open() and not daylife.towing:
		for k in TYPES.size():
			if goods[k]<LIMIT[storage_tier] and player.unload(k,DOCK):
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
			if loaded[k]<freight_goal[k] and player.unload(k,loading_point()):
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
	if choices.is_empty() or not at_opening and visitors.any(func(v):return v.position.distance_to(ENTRY)<1.3):return false
	var pick:=-1 if at_opening else daylife.visitor_kind()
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
	var c:=Actor.new()
	add_child(c)
	var lane:Array=shops[chosen.x].lanes[chosen.y]
	var palette:=range(Actor.Visual.CUSTOMER_COLORS.size())
	for i in range(maxi(0,lane.size()-2),lane.size()):palette.erase(lane[i].outfit)
	var regular:=(pick==1 and chosen.x==1 and campaign.day<95 and not daylife.regulars.has("post")) or (pick==4 and chosen.x==4 and campaign.evening() and not daylife.regulars.has("cook"))
	c.setup("customer",ENTRY,(0 if pick==1 else 1) if regular else palette.pick_random())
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
				queue.erase(c)
				c.leaving=true
				c.exit_step=1 if c.position.z<stall(k).z+2. else 2
				c.tag("",Color.WHITE)
		if c.leaving:
			var side_x:float=stall(k).x+2.10
			var viewing:bool=c.purchased and campaign.shelves.has(k)
			var pause_at:=Vector3(side_x-.62,0,14.68) if viewing else Vector3(side_x,0,15.46)
			var path:=[Vector3(c.position.x,0,stall(k).z+.98),Vector3(side_x,0,stall(k).z+.98),pause_at,Vector3(.72,0,15.46),Vector3(.72,0,20.)]
			if c.cooldown>0:
				if c.purchased and c.exit_step==0:c.skin.rotation.x=lerpf(c.skin.rotation.x,0.,minf(1.,dt*5.))
				c.cooldown-=dt
				if c.purchased and c.exit_step==0 and c.cooldown<.45:c.rotation.y=lerp_angle(c.rotation.y,.55,1.-exp(-6.*dt))
			elif c.walk(path[c.exit_step],dt,2.8):
				if c.exit_step==0:queue.erase(c)
				c.exit_step+=1
				if c.exit_step==3 and viewing and not visitors.any(func(v):return v!=c and v.shop_id==k and v.exit_step==3 and v.cooldown>0.):
					c.cooldown=1.15
					c.admire_purchase()
				if c.exit_step==path.size():
					visitors.erase(c)
					c.queue_free()
			continue
		var index:=queue.find(c)
		var slot:=queue_spot(c,index)
		if c.vip and (index>0 or c.entry_step<2):
			c.tag("★ %d с"%ceili(c.patience),Color("#eaa337"))
		if c.entry_step==1 and c.get_meta("board_pause",0.)>0.:
			c.set_meta("board_pause",maxf(0.,float(c.get_meta("board_pause"))-dt))
			c.rotation.y=atan2(daylife.board.position.x-c.position.x,daylife.board.position.z-c.position.z)
			c.skin.locomotion(0.)
			continue
		if c.entry_step<2:
			var goal:=Vector3(-.72,0,16.55) if c.entry_step==0 else Vector3(slot.x,0,16.55)
			if c.walk(goal,dt,2.6):
				c.position=goal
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
		var arrived:bool=c.walk(slot,dt,2.2)
		if arrived:
			c.position=slot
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
					c.leaving=true
					c.tag("",Color.WHITE)
					continue
			c.order_goods(k,shops[k].stock)
			c.tag(("    × %d"%c.order)+(" ★" if c.vip else "")+(" · %d"%ceili(c.patience) if c.patience>0 else ""),booth_tints[k],true)
			if shops[k].stock>=c.order and service(k):
				if not c.has_meta("choosing"):
					c.set_meta("choosing",0.)
					c.skin.action(&"Interact")
				var choosing:=float(c.get_meta("choosing"))+dt
				c.set_meta("choosing",choosing)
				if choosing<.36:continue
				if campaign.level==0 and campaign.sold[0]==0 and k==0:
					first_sale_guest=c
					first_sale_left=.85
				c.purchased=true
				audio.cue("wrap")
				shops[k].stock-=c.order
				update_stock(k,c)
				drop_cash(stall(k),daylife.premium(k,c.order)+c.order*PRICES[k]*(3 if c.vip else 1)*(3 if k in [5,6] and campaign.exhibition(0) else 1))
				campaign.retail(k,c.order)
				campaign.record_stat(1)
				if c.vip:campaign.change_gems(1)
				c.leaving=true
				c.cooldown=1.65
				c.skin.action(&"Interact")
				c.tag("",Color.WHITE)
				var seller=available_seller(k)
				if seller:
					seller.skin.action(&"Interact")
					crew.record(seller)
		elif not c.vip:c.tag("",Color.WHITE)
		elif index==0:c.tag("★ %d с"%ceili(c.patience),Color("#eaa337"))
func industry(dt:float)->void:
	if florist and campaign.hired_artisans.has("mill") and output>0 and goods[3]<LIMIT[storage_tier]:
		var moved:=mini(output,LIMIT[storage_tier]-int(goods[3]))
		output-=moved
		goods[3]+=moved
		dirty=true
	if florist and output<6:
		if campaign.hired_artisans.has("mill") and campaign.available(0,true)+int(inputs[0])>=2 and campaign.available(1,true)+int(inputs[1])>=2:
			for k in 2:
				var missing:=maxi(0,2-int(inputs[k]))
				goods[k]-=missing
				inputs[k]+=missing
		if crafting<0 and inputs[0]>=2 and inputs[1]>=2:
			inputs[0]-=2
			inputs[1]-=2
			audio.cue("craft")
			work_gesture("mill")
			crafting=2.
			dirty=true
		if crafting>=0:
			crafting-=dt*artisan_rate("mill")*(1.+.2*campaign.profile.talents[3])
			if crafting<=0:
				output+=1
				campaign.record_collection(3)
				finish_product("mill",3)
				crafting=-1.
				dirty=true
	if jam and campaign.hired_artisans.has("jam"):
		var moved:=mini(jam_output,LIMIT[storage_tier]-int(goods[4]))
		if moved>0:
			jam_output-=moved
			goods[4]+=moved
			dirty=true
		var missing:=maxi(0,3-jam_input)
		if jam_output<6 and campaign.available(2,true)>=missing:
			goods[2]-=missing
			jam_input+=missing
	if jam and jam_output<6:
		if jam_time<0 and jam_input>=3:
			jam_input-=3
			audio.cue("craft")
			work_gesture("jam")
			jam_time=2.5
			dirty=true
		if jam_time>=0:
			jam_time-=dt*artisan_rate("jam")*(1.+.2*campaign.profile.talents[3])
			if jam_time<=0:
				jam_output+=1
				campaign.record_collection(4)
				finish_product("jam",4)
				jam_time=-1.
				dirty=true
	if not freight_open():return
	if truck_pause>0:
		truck_pause-=dt
		if truck_pause<=0:freight_clock=60
		return
	freight_clock-=dt
	if loaded==freight_goal or freight_clock<=0:
		var upcoming:=next_boat_manifest() if campaign.region==1 else []
		departing_crates=loaded_crates()
		campaign.freight_receipt="Отправлено %d/%d · %s"%[int(loaded.reduce(func(a,b):return a+b,0)),int(freight_goal.reduce(func(a,b):return a+b,0)),"оплачено" if loaded==freight_goal else "без оплаты"]
		if loaded==freight_goal:
			var value:=0
			for k in loaded.size():value+=int(loaded[k])*int(PRICES[k])
			drop_cash(FREIGHT,2*(value+daylife.premium(7,loaded[7])))
			campaign.shipments+=1
			if campaign.shipments==1:freight_goal=[18,14,0,0,0,0,0,0] if campaign.region==1 else [12,10,0,0,0,0,0,0]
			campaign.record_stat(2)
			campaign.change_gems(2)
		if not upcoming.is_empty():freight_goal=upcoming
		loaded=[0,0,0,0,0,0,0,0]
		truck_pause=(maxf(5.,80.-fmod(campaign.day,80.)) if campaign.region==1 else 5.)
		boat_wait_span=truck_pause
		dirty=true
func tick(dt:float)->void:
	first_sale_left=maxf(0.,first_sale_left-dt)
	daylife.tick(dt)
	life.tick(dt)
	world_tick(dt)
	for id in pads.keys():
		if not hud.panel.visible and (not region_menu or not region_menu.modal.visible) and pads.has(id) and pads[id].visible:pads[id].tick(dt,game.player,self)
	if game.player.position.distance_to(WELL)<1.8:water=15
	else:water=maxf(0,water-dt)
	water_icon.visible=water>0
	if water>0:
		for bush in game.bushes:
			if bush.position.distance_squared_to(game.player.position)<1.6 and bush.age<bush.REGROW:bush.water()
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
func update_compass()->void:
	var camera=game.camera
	# Stop evaluating offscreen character skeletons. Navigation and trade keep running.
	for stream in [visitors,workers]:
		for actor in stream:
			var onscreen:bool=camera.is_position_in_frustum(actor.position+Vector3.UP)
			actor.skin.animator.active=onscreen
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
	for w in workers:staff.append({"cart":w.cart,"role":w.role,"shop":w.shop_id,"at":w.position,"actions":w.actions,"rest":w.rest,"bag":w.bag.duplicate(),"delivering":w.delivering})
	var slots:Array=[]
	for s in shops:slots.append([s.open,s.width,s.seller,s.stock])
	var deposits:={}
	for id in pads:deposits[id]=pads[id].remaining
	var inventory:Array=[]
	for item in game.player.bundles:inventory.append(item.get_meta("kind"))
	var data:={"money":money,"earned":earned,"storage":storage_tier,"stride":stride,"goods":goods,"mode":mode,"florist":florist,"coffee":coffee,"inputs":inputs,"output":output,"craft":crafting,"loaded":loaded,"clock":freight_clock,"pause":truck_pause,"crew":staff,"treasury":treasury.amount,"dog_owned":dog_owned,"shops":slots,"deposits":deposits,"bag":inventory,"jam":jam,"jam_input":jam_input,"jam_output":jam_output,"jam_time":jam_time,"crops":crops,"water":water,"pests_in":pest_timer}
	data["yard_day"]=daylife.state
	data["last_seen"]=int(Time.get_unix_time_from_system())
	data["offline_credit"]=offline_credit
	data["offline_seconds"]=offline_seconds
	data["next_task"]=next_task_title()
	data["receipt_version"]=1
	data["boat_wait_span"]=boat_wait_span
	data["departing_crates"]=departing_crates
	data["freight_goal"]=freight_goal
	data["planted_rows"]=game.planted_rows
	data["campaign"]=campaign.snapshot()
	data["guests"]=guest_snapshot()
	data["layout_version"]=2
	data["player"]=game.player.position
	data["spawn"]=spawn_clock
	for key in data:cfg.set_value("farm",key,data[key])
	if cfg.save(save_path+".tmp")==OK and DirAccess.rename_absolute(save_path+".tmp",save_path)==OK:dirty=false
func restore(d:ConfigFile)->void:
	daylife.state.merge(d.get_value("farm","yard_day",{}),true)
	game.plant_rows(clampi(d.get_value("farm","planted_rows",0),0,PLANT_COST.size()))
	var state:Dictionary=d.get_value("farm","campaign",{})
	if d.has_section("farm"):campaign.starting_difficulty=int(state.get("starting_difficulty",0))
	campaign.restore(state)
	game.player.position=d.get_value("farm","player",game.player.position)
	legacy_layout=d.get_value("farm","layout_version",1)<2
	if legacy_layout and d.has_section_key("farm","player"):game.player.position=expanded_position(game.player.position)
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
	freight_goal=d.get_value("farm","freight_goal",[12,10,0,0,0,0,0,0] if d.has_section_key("farm","loaded") else freight_goal)
	loaded=d.get_value("farm","loaded",loaded)
	while loaded.size()<8:loaded.append(0)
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
	if not d.has_section_key("farm","campaign"):
		campaign.sector=2 if jam or shops[4].open else (1 if florist or shops[2].open else 0)
		campaign.income=earned
func next_task_title()->String:
	if campaign.free:return "Фестивальная площадь"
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

func apply_sector(reveal:=false)->void:
	game.set_meta("yard_region",campaign.region)
	for child in hedge.get_children():child.free()
	if campaign.sector<4:
		var b:=Models.new()
		for i in 36:
			var at:=Vector3(campaign.EAST[campaign.sector],.35,-11.4+i*.82)
			b.shape("round",at,Vector3(.58,.78,1.05),Color("#438055").lightened(.025*(i%3)))
		Models.instance(hedge,b.finish())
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
			fixtures[id]=Models.instance(self,Props.new().craft_bench(id),facility_at(id)+Vector3.FORWARD*.93)
			fixtures[id].scale=Vector3.ONE*.65
			staff_workshop(id,fixtures[id])
			sign_at(facility_at(id)+Vector3.UP*1.35,"Медоварня" if id=="kettle" else "Парфюмерия",.005)
	dress_districts()
	if campaign.region==1 and not boat:
		var hull:=Models.new()
		hull.slab(Vector3.UP*.46,2.95,1.10,.28,.40,Color("#dca96c"),Color("#317f80"))
		hull.slab(Vector3.UP*.53,2.78,1.01,.07,.35,Color("#ffdea2"),Color("#f0ce99"))
		hull.shape("box",Vector3(-.25,.84,0),Vector3(1.,.62,.76),Color("#92dadd"))
		hull.shape("box",Vector3(-.25,1.21,0),Vector3(1.17,.12,.92),Color("#fff1cc"))
		boat=Models.instance(self,hull.finish())
	var shade:Color=[Color("#396d47"),Color("#b38455"),Color("#98bfce")][campaign.region]
	game.land.ground_mat.set_shader_parameter("island",campaign.region==1)
	game.land.ground_mat.set_shader_parameter("meadow_dark",shade)
	game.land.ground_mat.set_shader_parameter("meadow_light",shade.lerp(Color("#79aa5a"),.75) if campaign.region==0 else shade.lightened(.47))

var station_trays:Dictionary={}
var freight_crates:Array[Node3D]=[]
var bee_views:Array[Node3D]=[]
var fair_display:Node3D
var last_fair:=-2
func dress_districts()->void:
	for id in ["mill","jam","kettle","perfume"]:
		var station:=workshop_model(id)
		if station and not station.has_meta("silhouette"):
			var fixture:=Models.instance(station,District.mesh_for(id),Vector3(-.28,0,-.86))
			fixture.rotation.y=.25
			fixture.scale=Vector3.ONE*(1.60 if id=="perfume" else (1.22 if id=="mill" else 1.14))
			if campaign.region==2:
				Models.instance(fixture,District.mesh_for("wintergallery"))
			if id=="perfume":
				var glass:=Models.instance(fixture,District.mesh_for("glasslights"))
				glass.material_override=District.conservatory_glass()
			station.set_meta("silhouette",true)
	if freight_open() and not fixtures.has("pier"):
		fixtures["pier"]=Models.instance(self,District.mesh_for("pier" if campaign.region==1 else "dock"),Vector3(-11.74,0,2.1))
		if campaign.region==1:
			Models.instance(fixtures.pier,District.mesh_for("harbour"))
			Models.instance(fixtures.pier,District.mesh_for("islandwalk"),Vector3(0,0,1.6))
		for i in 8:
			var crate:=Models.instance(self,District.mesh_for("crate"))
			freight_crates.append(crate)
	for id in ["hive","perfume","freight"]:
		if (freight_open() if id=="freight" else workshop_built(id)) and not fixtures.has("path_"+id):
			build_landmark_path(id)
	if game.hive.visible and not fixtures.has("bees_meter"):
		fixtures["bees_meter"]=sign_at(game.hive.position+Vector3.UP*2.35,"",.006)
	if game.hive.visible and bee_views.is_empty():
		Models.instance(game.hive,District.mesh_for("hive"))
		Models.instance(game.hive,District.mesh_for("orchard"),Vector3(0,0,-1.27))
		var art:=Models.new()
		art.shape("round",Vector3.ZERO,Vector3(.13,.085,.085),Color("#efb24c"))
		for side in [-1,1]:art.shape("round",Vector3(0,.055,side*.039),Vector3(.07,.035,.075),Color("#d5f3f0"))
		var bee:=art.finish()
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
		Models.instance(self,path.finish())
		fixtures["snow_roof"]=Models.instance(self,District.mesh_for("winterbarn"),DOCK+Vector3.FORWARD*1.61)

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
		var hive:Vector3=game.hive.position+Vector3.UP*.95
		var patch:Vector3=nectar_destination
		var t:=.5+.5*sin(night*.75+i)
		bee_views[i].position=hive.lerp(patch,t)+Vector3(cos(night+i)*.16,.2*sin(t*PI)+.07*sin(night*4.+i),sin(night+i)*.16)
	var manifest_slots:=[]
	for k in freight_goal.size():
		if freight_goal[k]>0:manifest_slots.append(k)
	for i in freight_crates.size():
		var box:=freight_crates[i]
		var group:=i%2
		box.visible=boat_wait_span-truck_pause<2.5 and i<departing_crates
		if truck_pause<=0 and group<manifest_slots.size():
			var sku:int=manifest_slots[group]
			box.visible=floori(i/2.)<ceili(4.*loaded[sku]/float(freight_goal[sku]))
		if box.visible:
			var base:Vector3=boat.position if campaign.region==1 else game.truck.position
			var x:=.48+(i%2)*.44 if campaign.region==1 else -1.05+(i%3)*.39
			box.position=base+Vector3(x,(.56 if campaign.region==1 else .78)+floori(i/(4. if campaign.region==1 else 6.))*.32,(floori(i/(2. if campaign.region==1 else 3.))%2-.5)*.47)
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
			if not clear_for_bush(p) or p.distance_to(game.player.position)<2.:continue
			if game.footprints.any(func(r):return r.grow(.9).has_point(Vector2(x,z))):continue
			if game.bushes.any(func(b):return b.visible and b.position.distance_squared_to(p)<1.70):continue
			if pads.values().any(func(b):return b.position.distance_squared_to(p)<2.):continue
			if rare_nodes.any(func(n):return n!=null and n.position.distance_squared_to(p)<4.):continue
			if p.distance_to(TREASURY)<2. or p.distance_to(DOCK)<2. or p.distance_to(WELL)<2.:continue
			if absf(x-(DOCK.x-1.))<1.3 or absf(x-WELL.x)<1.3:continue
			candidates.append(p)
	return Vector3.INF if candidates.is_empty() else candidates.pick_random()

func world_tick(dt:float)->void:
	campaign.tick(dt)
	var player=game.player
	player.position.x=clampf(player.position.x,-12.24,campaign.EAST[campaign.sector]-.24)
	player.position.z=minf(17.25,player.position.z)
	light_clock-=dt
	if light_clock<=0.:
		light_clock=.16
		for id in ["mill","jam","kettle","perfume"]:
			if workshop_built(id):station_readout(id)
		var daylight:=smoothstep(145.,155.,campaign.day)*(1.-smoothstep(230.,240.,campaign.day))
		game.sun.light_color=Color("#ffead4").lerp(Color("#efa184"),daylight)
		game.sun.light_energy=0.91-daylight*.37-(.14 if campaign.weather=="Дождь" else 0.)
		var sky:Environment=game.get_world_3d().environment
		if sky:
			var haze:=Color("#bed4da") if campaign.weather=="Дождь" or campaign.region==2 else Color("#edd4af")
			sky.fog_light_color=haze.lerp(Color("#d09895"),daylight*.64)
			sky.ambient_light_color=(Color("#aec7df") if campaign.region==2 else (Color("#b8dbc9") if campaign.region==1 else Color("#aec5ce"))).lerp(Color("#9fa8c8"),daylight)
			sky.fog_density=.0042 if campaign.weather=="Дождь" else .0027
		for i in lanterns.size():
			lanterns[i].visible=daylight>.12 or campaign.region==2 or (campaign.celebration>0 and 7.-campaign.celebration>i*.16)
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
	game.truck.position=Vector3(-9.72-12.*smoothstep(0.,1.,away),0,game.land.TRUCK_Z)
	if boat:
		boat.visible=freight_open()
		boat.position=Vector3(-13.65-12.*smoothstep(0.,1.,away),.12+.05*sin(campaign.day*2.),game.land.TRUCK_Z)
	district_tick()
	var hot:=campaign.weather=="Зной"
	if hot:game.sun.light_color=Color("#ffe0a6")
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
	var damp:=daylife.dampness>.015
	rain_stones.albedo_color=Color.WHITE.lerp(Color("#a9b5b3"),daylife.dampness)
	rain_stones.roughness=lerpf(.82,.43,daylife.dampness)
	if damp!=stones_wet:
		stones_wet=damp
		game.paving.material_override=rain_stones if damp else null
		plaza_surface.material_override=rain_stones if damp else null
	game.land.ground_mat.set_shader_parameter("wet",1. if campaign.weather=="Дождь" else 0.)
	if campaign.gate_ready() and not pads.has("gate"):refresh_pads()
	equity_clock+=dt
	if equity_clock>=2.:
		if not campaign.free and earned<campaign.challenge(campaign.GOALS[campaign.level]) and campaign.requirements().all(func(ok):return ok):campaign.revenue_wait+=equity_clock
		equity_clock=0.
	var speed:float=dt*(1.+.2*campaign.profile.talents[3])
	if campaign.structures.has("hive"):
		var blooms:=0
		for b in game.bushes:
			if b.visible and not b.infested and b.age>=b.REGROW:blooms+=1
		blooms_now=blooms
		if fixtures.has("bees_meter"):fixtures.bees_meter.text="✿".repeat(mini(5,blooms))+"○".repeat(maxi(0,5-blooms))
		if blooms>=5 and campaign.comb<12:
			campaign.industry_clocks[0]+=dt*artisan_rate("kettle")
			if campaign.industry_clocks[0]>=6.:
				campaign.comb+=1
				campaign.record_collection(8)
				campaign.record_stat(5)
				campaign.industry_clocks[0]=0.
	if campaign.structures.has("kettle"):
		var k:=5+campaign.recipe
		var flower:=0 if k==5 else 2
		if campaign.alternate and campaign.industry_clocks[1]==0. and (campaign.available(flower,true)==0 or goods[k]>=LIMIT[storage_tier]):
			var other:=1-campaign.recipe
			if campaign.available(2 if other==1 else 0,true)>0 and goods[5+other]<LIMIT[storage_tier]:
				campaign.recipe=other
				k=5+other
				flower=2 if other==1 else 0
		if campaign.comb>0 and daylife.amount(flower)>0 and goods[k]<LIMIT[storage_tier]:
			if campaign.industry_clocks[1]==0.:
				work_gesture("kettle")
				if not campaign.profile.calm:
					var honeycomb:=Models.instance(self,District.goods(self,8),facility_at("hive")+Vector3.UP)
					var pickup:=honeycomb.create_tween()
					pickup.tween_property(honeycomb,"position",facility_at("kettle")+Vector3.UP*1.3,.55).set_trans(Tween.TRANS_SINE)
					pickup.tween_callback(honeycomb.queue_free)
			campaign.industry_clocks[1]+=speed*artisan_rate("kettle")
			if campaign.industry_clocks[1]>=2.5:
				campaign.comb-=1
				daylife.consume(flower)
				audio.cue("craft")
				goods[k]+=1
				campaign.record_collection(k)
				finish_product("kettle",k)
				campaign.industry_clocks[1]=0.
				if campaign.alternate:campaign.recipe=1-campaign.recipe
	if campaign.structures.has("perfume") and goods[7]<LIMIT[storage_tier] and not campaign.perfume_reserved and daylife.amount(3)>0 and daylife.amount(6 if daylife.state.spicy else 5)>0:
		daylife.consume(3)
		daylife.consume(perfume_honey())
		record_use(3,"фабрика")
		record_use(perfume_honey(),"фабрика")
		campaign.perfume_reserved=true
		work_gesture("perfume")
		dirty=true
	if campaign.perfume_reserved and goods[7]<LIMIT[storage_tier]:
		campaign.industry_clocks[2]+=speed*artisan_rate("perfume")
		if campaign.industry_clocks[2]>=(4.5 if daylife.state.spicy else 3.):
			campaign.perfume_reserved=false
			audio.cue("craft")
			goods[7]+=1
			campaign.record_collection(7)
			finish_product("perfume",7)
			campaign.record_stat(9)
			campaign.industry_clocks[2]=0.
	Props.workshop_motion(worktable,crafting>=0,campaign.day,1.9,Color("#ffe09c"))
	Props.workshop_motion(stove,jam_time>=0,campaign.day,1.0,Color("#ffcfb4"))
	Props.workshop_motion(fixtures.get("kettle"),campaign.comb>0 and goods[0 if campaign.recipe==0 else 2]>0 and goods[5+campaign.recipe]<LIMIT[storage_tier],campaign.day,1.9,Color("#ffe9bb"))
	Props.workshop_motion(fixtures.get("perfume"),campaign.perfume_reserved and goods[7]<LIMIT[storage_tier],campaign.day,1.9,Color("#e7d4ff"))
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
		var d:Dictionary={"position":c.position,"outfit":c.outfit,"shortage_seen":c.get_meta("shortage_seen",false),"purchased":c.purchased}
		for key in ["shop_id","lane","order","leaving","cooldown","entry_step","exit_step","patience","vip"]:d[key]=c.get(key)
		rows.append(d)
	return rows

func restore_guests(rows:Array)->void:
	for d in rows:
		var c:=Actor.new()
		add_child(c)
		c.setup("customer",expanded_position(d.position) if legacy_layout else d.position,d.get("outfit",-1))
		for key in d:
			if key=="shortage_seen":c.set_meta(key,d[key])
			elif key not in ["position","outfit","purchased"]:c.set(key,d[key])
		visitors.append(c)
		if d.get("purchased",false):c.carry_purchase(c.shop_id)
		if not c.leaving or c.exit_step==0:shops[c.shop_id].lanes[c.lane].append(c)

func travel(index:int)->void:
	if index==campaign.region or (not campaign.profile.mastered.has(true) and campaign.prestige==0) or not saving:return
	var profile:Dictionary=campaign.profile.duplicate(true)
	if not profile.unlocked[index]:
		var cost:int=0 if profile.mastered[index-1] else [0,15,30][index]
		if profile.gems<cost:return
		profile.gems-=cost
		profile.unlocked[index]=true
	save_game()
	var cfg:=ConfigFile.new()
	if dirty or cfg.load(save_path)!=OK:return
	var current:={}
	for key in cfg.get_section_keys("farm"):current[key]=cfg.get_value("farm",key)
	var slots:Dictionary=campaign.slots.duplicate(true)
	slots[campaign.region]=current
	cfg.erase_section("farm")
	for key in slots.get(index,{}):cfg.set_value("farm",key,slots[index][key])
	cfg.set_value("atlas","profile",profile)
	cfg.set_value("atlas","slots",slots)
	cfg.set_value("atlas","region",index)
	if cfg.save(save_path+".tmp")==OK and DirAccess.rename_absolute(save_path+".tmp",save_path)==OK:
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
	if not saving or not campaign.free:return
	# Reset only the active farm. The shared passport and other regional slots survive.
	var cfg:=ConfigFile.new()
	var slots:=campaign.slots.duplicate(true)
	slots.erase(campaign.region)
	cfg.set_value("atlas","region",campaign.region)
	cfg.set_value("atlas","profile",campaign.profile)
	cfg.set_value("atlas","slots",slots)
	cfg.set_value("farm","storage",1 if choice==0 else 0)
	cfg.set_value("farm","money",30+50*campaign.profile.talents[1])
	cfg.set_value("farm","campaign",{"prestige":campaign.prestige+1,"starting_difficulty":campaign.starting_difficulty,"legacy_choice":clampi(choice,0,2)})
	if cfg.save(save_path+".tmp")==OK and DirAccess.rename_absolute(save_path+".tmp",save_path)==OK:
		saving=false
		get_tree().reload_current_scene.call_deferred()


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
	save_game()

func freight_plan(premium:bool)->Array:
	if premium and campaign.structures.has("perfume") and daylife.state.spicy:return [0,0,0,2,0,0,0,3]
	if campaign.region==1:return [0,0,0,8,6,0,0,0] if premium and jam else [18,14,0,0,0,0,0,0]
	return [0,0,0,4,3,0,0,0] if premium and jam else [12,10,0,0,0,0,0,0]

func choose_freight(premium:bool)->void:
	if campaign.shipments==0 or loaded.any(func(n):return n>0):return
	freight_goal=freight_plan(premium)
	save_game()

func visual_manifest()->String:
	var parts:=PackedStringArray()
	for k in freight_goal.size():
		if freight_goal[k]>0:parts.append("%s %d/%d"%[order_icon(k),loaded[k],freight_goal[k]])
	return "   ".join(parts)

func manifest()->String:
	var parts:=PackedStringArray()
	for k in freight_goal.size():
		if freight_goal[k]>0:parts.append("%s %d/%d"%[TYPES[k],loaded[k],freight_goal[k]])
	return " · ".join(parts)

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
			if campaign.available(k,true)==0:return "Нужен цветок · "+str(TYPES[k])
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
		if game.player.position.distance_to(campaign.focus)>1.5:return campaign.focus
		campaign.focus=Vector3.INF
	if treasury.amount>0 and (campaign.level==0 or treasury.amount>=100):return TREASURY
	if campaign.level==0 and campaign.sold[0]>0 and not shops[1].open and pads.has("open1") and money>=pads.open1.remaining:return pads.open1.position
	for k in freight_goal.size():
		if freight_open() and truck_pause<=0 and loaded[k]<freight_goal[k] and game.player.count_kind(k)>0:return loading_point()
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
		guest.locomotion(.8)
		var t:=guest.create_tween()
		t.tween_property(guest,"position",place,1.3+i*.09)
		t.tween_callback(func():guest.locomotion(0.);guest.action(&"Cheer"))
		t.tween_interval(3.)
		t.tween_callback(func():guest.rotation.y=0.;guest.locomotion(.8))
		t.tween_property(guest,"position",place+Vector3.BACK*3.,1.4)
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
		var deck:=Art.new()
		for i in 11:
			var pos:=life.RAMP_AT.lerp(FREIGHT,i/10.)
			deck.slab(pos+Vector3.UP*.075,.90,.46,.075,.05,Art.HONEY,Art.WALNUT)
		fixtures.ramp=Models.instance(self,deck.finish())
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

func next_boat_manifest()->Array:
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
				for stem in 4:
					var pos:=at+Vector3(.09*stem,0,.045*(stem%2))
					art.shape("post",pos+Vector3.UP*.18,Vector3(.024,.36,.024),Color("#557957"))
					art.shape("round",pos+Vector3.UP*(.33+.045*sin(stem)),Vector3(.095,.21,.095),Color("#ac8ac5"))
			elif i%2==0:
				at+=Vector3.BACK*.48
				art.shape("post",at+Vector3.UP*.30,Vector3(.075,.6,.075),Color("#795a40"))
				art.shape("round",at+Vector3.UP*.65,Vector3(.22,.25,.22),Color("#ffce64"))
				art.shape("round",at+Vector3.UP*.80,Vector3(.29,.08,.29),Color("#816541"))
	fixtures["path_"+id]=Models.instance(self,art.finish())

func station_readout(id:String)->void:
	var keys:Array={"mill":[0,1,3],"jam":[2,4],"kettle":[8,0 if campaign.recipe==0 else 2,5+campaign.recipe],"perfume":[3,6 if daylife.state.spicy else 5,7]}[id]
	var stock:Array
	var busy:bool
	match id:
		"mill":
			stock=[inputs[0],inputs[1],output]
			busy=crafting>=0
		"jam":
			stock=[jam_input,jam_output]
			busy=jam_time>=0
		"kettle":
			stock=[campaign.comb,campaign.available(keys[1],true),goods[keys.back()]]
			busy=campaign.comb>0 and stock[1]>0 and stock.back()<LIMIT[storage_tier]
		_:
			stock=[daylife.amount(3),daylife.amount(keys[1]),goods[7]]
			busy=campaign.perfume_reserved
	if not station_trays.has(id):
		var tray:=Node3D.new()
		add_child(tray)
		tray.position=workshop_location(id)+Vector3(.15,0,.42)
		var art:=Models.new()
		art.slab(Vector3(0,.61,0),1.85,.54,.11,.08,Color("#bb925e"),Color("#795439"))
		for slot in keys.size():
			var x:=lerpf(-.64,.64,float(slot)/(keys.size()-1))
			var edge:=Color("#e9bf73") if slot==keys.size()-1 else Color("#926b48")
			art.slab(Vector3(x,.678,0),.55,.47,.055,.04,edge,Color("#6b5340"))
		for x in [-.7,.7]:art.shape("box",Vector3(x,.3,0),Vector3(.1,.6,.3),Color("#795439"))
		Models.instance(tray,art.finish())
		station_trays[id]=tray
	var tray:Node3D=station_trays[id]
	if id=="perfume":
		var batch:=tray.get_node_or_null("Batch") as Label3D
		if not batch:
			batch=sign_at(tray.position+Vector3(0,.98,.69),"",.0047)
			batch.reparent(tray,true)
			batch.name="Batch"
		batch.visible=game.player.position.distance_squared_to(tray.position)<10.
		if batch.visible:batch.text=workshop_hint(id)
	for i in keys.size():
		var sku:int=keys[i]
		var item:=tray.get_node_or_null("Slot%d"%i) as MeshInstance3D
		if not item:
			item=Models.instance(tray,District.goods(self,sku,sku<3))
			item.name="Slot%d"%i
			item.position=Vector3(lerpf(-.64,.64,float(i)/(keys.size()-1)),.71,0)
			item.scale=Vector3.ONE*.88
		if item.get_meta("sku",-1)!=sku:
			item.mesh=District.goods(self,sku,sku<3)
			item.set_meta("sku",sku)
		var required:=2 if id=="mill" else (3 if id=="jam" else 1)
		var missing:bool=i<keys.size()-1 and stock[i]<required and not busy
		item.visible=stock[i]>0 or (missing and game.player.position.distance_squared_to(tray.position)<23. and fmod(campaign.day,4.)<2.)
		item.material_override=missing_material() if missing and stock[i]==0 else null

var ghost_ink:StandardMaterial3D
func missing_material()->Material:
	if not ghost_ink:
		ghost_ink=StandardMaterial3D.new()
		ghost_ink.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
		ghost_ink.albedo_color=Color(.82,.88,.84,.48)
	return ghost_ink
