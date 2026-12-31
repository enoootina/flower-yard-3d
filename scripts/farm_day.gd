extends Node3D
## Local choices travel with the region. The train ledger belongs to the shared profile.
const Art=preload("res://scripts/market_art.gd")
const District=preload("res://scripts/district_art.gd")
const Library=preload("res://scripts/model_library.gd")
const GATE:=Vector3(19.2,0,-2.25)
var m
var state:={"feature":-1,"days":0,"ad_day":-1,"plant":-1,"gate":false,"silver":false,"silver_day":-1,"spicy":false,"special_jars":0,"cart":[],"trophies":[],"decor":-1}
var watch:Node3D
var watch_delivery:=false

var auto_load:=0.
var shelf_gesture:=false
const Cart=preload("res://scripts/handcart.gd")
var cart:Cart
var towing:=false:
	set(value):
		if value==towing:return
		if value:
			ensure_cart()
			if not can_take_cart():return
			var player=m.game.player
			var toward:Vector3=cart.position-player.position
			if toward.length_squared()>.04:player.look.rotation.y=atan2(toward.x,toward.z)
		towing=value
		if cart:cart_pose()
		auto_load=0.
		clock=0.
		m.game.player.grip_cart(value)
		if value:align_cart()
var depot_lock:=false
var board:Label3D
var context:=Button.new()
var clock:=0.
var previous_day:=0.
var dispatch:Dictionary={}
var custom_patch
var silver_patch
var firefly:Node3D
var regulars:={}
var shelves:Node3D
var plaza:Node3D
var train:Node3D
var departure_time:=0.
var station:Node3D
var delegates:Node3D
const STATION:=Vector3(-9.05,0,19.52)
const ENGINE:=Vector3(-7.,0,21.4)
const LIVERY:=[Color("#cc5275"),Color("#e79b38"),Color("#508e9e")]
var gate:Node3D
var barriers:Array[Rect2]=[]
var gatewall:StaticBody3D

var photo_time:=0.
var hold_kind:=-1
var hold_clock:=0.
var roof_parts:Array[GeometryInstance3D]=[]
var awnings:Array[Node3D]=[]

var water_props:Node3D
var snow_glow:Node3D

var cart_boxes:Array[Node3D]=[]
var latest_photo:ImageTexture
var dampness:=0.

func setup(owner_market)->void:
	m=owner_market
	regulars=state.get("regulars",{})
	state["regulars"]=regulars
	restore_jars()
	if m.campaign.profile.get("train_rewarded",false):place_station()
	previous_day=m.campaign.day
	board=m.sign_at(Vector3(-2.36,1.05,19.67),"",.006)
	var easel:=Art.new()
	for side in [-1,1]:easel.shape("box",Vector3(.34*side,.56,0),Vector3(.08,1.1,.09),Art.WALNUT,Vector3(0,0,.1*side))
	easel.slab(Vector3(0,.88,0),1.26,.16,.74,.042,Art.HONEY,Art.WALNUT)
	easel.shape("box",Vector3(0,.51,.084),Vector3(1.11,.591,.022),Color("#245549"))
	easel.slab(Vector3(0,.925,0),1.38,.26,.062,.047,Art.CREAM,Art.HONEY)
	for s in [-1,1]:
		easel.shape("petal",Vector3(.326*s,.475,.107),Vector3(.268,.097,.038),Color("#aed67a"),Vector3(0,0,s*.44))
		easel.shape("petal",Vector3(.321*s,.59,.107),Vector3(.18,.075,.038),Color("#79b768"),Vector3(0,0,-s*.3))
	for i in 6:
		var a:=i*TAU/6.
		easel.shape("petal",Vector3(.123*cos(a),.52+.123*sin(a),.109),Vector3(.164,.102,.049),Art.CREAM,Vector3(0,0,a))
	easel.shape("petal",Vector3(0,.52,.139),Vector3(.147,.147,.053),Art.HONEY)
	Art.instance(self,easel.finish(),Vector3(-2.36,0,19.67))
	board.position+=Vector3.BACK*.13
	shelves=Node3D.new()
	add_child(shelves)
	shelves.position=m.DOCK+Vector3(-1.49,0,.40)
	shelves.scale.x=.74
	var stones:=Art.new()
	for i in 5:stones.shape("round",m.WELL+Vector3(.15+i*.13,.022,.78+.12*sin(i)),Vector3(.45,.018,.33),Color("#718e80"))
	Art.instance(self,stones.finish())
	m.hud.add_child(context)
	context.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)
	context.offset_left=-325
	context.offset_right=-24
	context.offset_top=357
	context.offset_bottom=443
	context.add_theme_font_size_override("font_size",25)
	context.pressed.connect(interact)
	context.hide()
	m.hud.polish_button(context,true)
	for n in m.game.get_tree().get_nodes_in_group("yard_roof"):
		if n is GeometryInstance3D and not roof_parts.has(n):roof_parts.append(n)
		for mesh in n.find_children("*","MeshInstance3D",true,false):roof_parts.append(mesh)
	draw_trophies()

func fade_roof(r:MeshInstance3D,covered:bool)->void:
	var level:=lerpf(float(r.get_meta("cut",0.)),.75 if covered else 0.,.55)
	if level<.025:
		if r.has_meta("roof_original"):
			for i in r.mesh.get_surface_count():r.set_surface_override_material(i,r.get_meta("roof_original")[i])
			r.material_override=r.get_meta("roof_top")[0]
			r.remove_meta("roof_original")
			r.remove_meta("roof_top")
		r.set_meta("cut",0.)
		return
	if not r.has_meta("roof_original"):
		var originals:Array=[]
		var top:=r.material_override
		r.set_meta("roof_top",[top])
		r.material_override=null
		for i in r.mesh.get_surface_count():
			originals.append(r.get_surface_override_material(i))
			var base:Material=top if top else r.get_active_material(i)
			var mat:=ShaderMaterial.new()
			mat.shader=preload("res://shaders/roof_cutaway.gdshader")
			if base is BaseMaterial3D:
				mat.set_shader_parameter("dye",base.albedo_color)
				mat.set_shader_parameter("painted",base.vertex_color_use_as_albedo)
				if base.albedo_texture:mat.set_shader_parameter("roof_print",base.albedo_texture)
			else:mat.set_shader_parameter("painted",true)
			r.set_surface_override_material(i,mat)
		r.set_meta("roof_original",originals)
	for i in r.mesh.get_surface_count():r.get_surface_override_material(i).set_shader_parameter("cut",level)
	r.set_meta("cut",level)

var hidden_farmer:ShaderMaterial
var highlighting:=false

# Keep the jewellery, roof and all the wares opaque. If the camera ray
# touches a shop, draw a warm translucent silhouette over the awning.
func behind_shop()->void:
	var g=m.game
	var hero=g.player
	var occluded:=false
	if not g.estate.inside and not g.overview:
		# Legs can disappear behind the sign while the farmer is still
		# completely identifiable. Only mark an obstructed upper body.
		var head:Vector3=hero.global_position+Vector3.UP*1.25
		var ray:Vector3=g.camera.global_basis.z*6.
		for awn in awnings:
			if not is_instance_valid(awn) or not awn.is_visible_in_tree() or awn.global_position.distance_squared_to(head)>20.:continue
			var bounds:AABB=awn.global_transform*awn.get_aabb()
			if bounds.intersects_segment(head,head+ray)!=null:
				occluded=true
				break
	if occluded==highlighting:return
	highlighting=occluded
	if occluded and not hidden_farmer:
		hidden_farmer=ShaderMaterial.new()
		hidden_farmer.shader=preload("res://shaders/through28.gdshader")
		hidden_farmer.render_priority=61
	for item in [hero.body.suit,hero.body.cap,hero.body.face,hero.basket]:
		if is_instance_valid(item):item.material_overlay=hidden_farmer if occluded else null

func booth(view:Node3D,_k:int)->void:
	var awn:MeshInstance3D=view.get_child(0)
	# A fixed canopy must stay solid when the player walks along the back.
	awnings.append(awn)

func near(p:Vector3,r:=1.8)->bool:return m.game.player.position.distance_squared_to(p)<r*r

func target_station()->String:
	for id in ["mill","jam","kettle","perfume"]:
		if m.workshop_built(id) and near(m.workshop_location(id)):return id
	return "truck" if m.freight_open() and near(m.loading_point()) else ""

func short_buyer():
	for k in m.shops.size():
		if not near(m.desk(k),1.2):continue
		for lane in m.shops[k].lanes:
			if lane.is_empty():continue
			var c=lane[0]
			if not c.vip and not c.leaving and c.entry_step>=2 and c.position.distance_to(m.queue_spot(c,0))<.38 and m.shops[k].stock>0 and m.shops[k].stock<c.order:return c
	return null

func ensure_cart()->void:
	if cart or not m.freight_open():return
	cart=Cart.new()
	add_child(cart)
	cart.build()
	cart.position=m.DOCK+Vector3(.74,0,1.22)
	for i in 3:
		var box:=Art.instance(cart,Cart.A.model("tote"),Vector3(0,.468+i*.231,0))
		box.scale=Vector3(1.40,1.38,1.59)
		var sample:=Art.instance(box,District.goods(m.game,0),Vector3.UP*.068)
		sample.scale=Vector3.ONE*.65
		cart_boxes.append(box)
	cart_pose()
	refresh_cart()

func cart_pose()->void:
	cart.park(not towing)
	for i in cart_boxes.size():
		cart_boxes[i].position=Vector3(0,.468+i*.231,0) if towing else Vector3(.10,.674+i*.231,-.028)

func align_cart(distance:=0.,turn:=0.)->void:
	if not towing or not cart:return
	var p=m.game.player
	cart.global_transform=p.look.global_transform.translated_local(Vector3.BACK*Cart.OFFSET)
	if not m.campaign.profile.calm:cart.roll(distance,turn)
	# Keep the action on the button in step with the front axle. At high
	# walking speeds a 150 ms world refresh misses a whole crate length.
	if not m.hud.modal_open() and visible:
		var action:=cart_action()
		if context.text!=action:context.text=action

func cart_match()->int:
	var count:=0
	for k in 8:count+=mini(state.cart.count(k),maxi(0,m.freight_goal[k]-m.loaded[k]))
	return count

func cart_target()->String:
	if state.cart.is_empty() or cart_match()==0:return "Склад"
	var dest:="Пандус" if m.campaign.lots.has("ramp") else ("Катер" if m.campaign.region==1 else "Фура")
	if m.truck_pause>0:return "%s · %d с"%[dest,ceili(m.truck_pause)]
	return dest

func cart_action()->String:
	var action:=("Выгрузить · %d/12" if can_unload_cart() else "Оставить · %d/12")%state.cart.size()
	return action+"\n→ "+cart_target()

func refresh_cart()->void:
	for i in cart_boxes.size():
		var box:=cart_boxes[i]
		var j:=4*i
		box.visible=state.cart.size()>j
		if box.visible:
			var sample:MeshInstance3D=box.get_child(0)
			sample.mesh=District.goods(m.game,state.cart[j])
	clock=0.

func can_take_cart()->bool:
	return cart!=null and not towing and m.game.machines.active=="" and near(cart.position,1.85) and m.freight_open()

func at_dock()->bool:
	if not m.freight_open():return false
	if towing:return near(m.DOCK) or cart.position.distance_to(m.DOCK)<1.50
	return near(m.DOCK) and (not cart or cart.position.distance_to(m.DOCK)<2.95)

func at_truck()->bool:
	for site in [m.loading_point(),m.FREIGHT]:
		if near(site) or (towing and cart.position.distance_to(site)<1.48):return true
	return false

func can_unload_cart()->bool:
	return towing and at_truck() and m.truck_pause<=0. and state.cart.any(func(k):return m.loaded[k]<m.freight_goal[k])

func can_load_cart()->bool:
	if not at_dock() or state.cart.size()>=12:return false
	for k in 8:
		if m.campaign.available(k)>0 and m.freight_remaining(k)>0:return true
	return false

func interact()->void:
	if m.hud.modal_open():return
	if towing:
		if can_unload_cart():unload_cart()
		else:towing=false
		return
	if can_take_cart():
		towing=true
		return
	var c=short_buyer()
	if c:
		c.order=m.shops[c.shop_id].stock
		m.save_game()
	elif context.text=="Витрина дня":m.region_menu.show_page("Сад и торговля")
	elif not target_station().is_empty():
		var id:=target_station()
		if not send_porter(id):m.region_menu.show_page("Люди и доставка")
	else:m.region_menu.show_page("Двор")

func send_porter(id:String)->bool:
	var plan:=dispatch_plan(id)
	if not plan.has("worker"):return false
	var worker=plan.worker
	worker.job={}
	dispatch[worker]=plan.job
	m.dirty=true
	return true

# Display only an offer the courier can actually fulfil. Recompute the plan
# at release, before assigning a worker or touching an inventory.
func dispatch_plan(id:String)->Dictionary:
	var best
	var distance:=INF
	for w in m.workers:
		if w.role!="porter" or w.rest!="" or not w.bag.is_empty() or dispatch.has(w):continue
		var d:float=w.position.distance_squared_to(m.DOCK)
		if d<distance:
			distance=d
			best=w
	if not best:return {"reason":"Все грузчики заняты или отдыхают"}
	var kinds:Array
	match id:
		"mill":kinds=[0,1]
		"jam":kinds=[2]
		"kettle":kinds=[0 if m.campaign.recipe==0 else 2]
		"perfume":kinds=[3,6 if state.spicy else 5]
		_:kinds=range(8)
	for k in kinds:
		var needed:=1
		if id=="truck":needed=m.freight_remaining(k,best)
		if id=="mill":needed=2-int(m.inputs[k])
		if id=="jam":needed=3-m.jam_input
		if needed<=0 or m.campaign.available(k,id!="truck")<=0:continue
		var job:={"id":id,"k":k,"qty":mini(needed,best.CAPACITY),"taken":false}
		return {"worker":best,"job":job,"qty":mini(job.qty,m.campaign.available(k,id!="truck"))}
	return {"reason":"Нет подходящего товара или места"}

func courier(w,dt:float)->bool:
	if not dispatch.has(w):return false
	if w.rest!="":
		dispatch.erase(w)
		return false
	var d:Dictionary=dispatch[w]
	var k:int=d.k
	var dest:Vector3=m.loading_point() if d.id=="truck" else m.workshop_location(d.id)
	if w.walk(dest if d.taken else m.DOCK,dt,m.crew.walk_rate(w)):
		if not d.taken:
			var qty:=mini(d.qty,m.campaign.available(k,d.id!="truck"))
			if d.id=="truck":qty=mini(qty,m.freight_remaining(k,w))
			if qty<=0:dispatch.erase(w);return false
			m.goods[k]-=qty
			if k==7:move_jars(qty,"store",w.get_meta("cargo_id"))
			for i in qty:w.bag.append(k)
			d.taken=true
		else:
			var n:int=w.bag.count(k)
			match d.id:
				"truck":
					n=mini(n,m.freight_room(k)) if m.truck_pause<=0 else 0
					m.loaded[k]+=n
					if k==7:move_jars(n,w.get_meta("cargo_id"),"truck")
				"mill":
					n=mini(n,2-m.inputs[k])
					m.inputs[k]+=n
				"jam":
					n=mini(n,3-m.jam_input)
					m.jam_input+=n
				_:
					# These two processors draw from shared supply. Stage the delivered
					# unit separately so retail cannot take it before the next batch.
					var bin:Dictionary=state.get("supplies",{})
					bin[k]=int(bin.get(k,0))+n
					state["supplies"]=bin
			for i in n:w.bag.erase(k)
			dispatch.erase(w)
			m.crew.record(w)
		m.crew.show_pack(w)
		m.dirty=true
	return true

func amount(k:int)->int:return m.campaign.available(k,true)+int(state.get("supplies",{}).get(k,0))
func consume(k:int)->void:
	if state.get("supplies",{}).get(k,0)>0:state.supplies[k]-=1
	else:m.goods[k]-=1

func withdraw(k:int)->bool:
	if not near(m.DOCK) or m.campaign.available(k)<=0:return false
	if not m.game.player.collect(k,m.DOCK+Vector3.UP*.8):return false
	m.goods[k]-=1
	if k==7:move_jars(1,"store","basket")
	depot_lock=true
	m.dirty=true
	return true

func unload_cart()->void:
	for k in state.cart.duplicate():
		if m.truck_pause<=0 and m.loaded[k]<m.freight_goal[k]:
			m.loaded[k]+=1
			if k==7:move_jars(1,"cart","truck")
			state.cart.erase(k)
	refresh_cart()
	m.save_game()

func return_cart()->void:
	if not at_dock() or state.cart.is_empty():return
	towing=false
	for k in state.cart.duplicate():
		if m.goods[k]>=m.LIMIT[m.storage_tier]:continue
		m.goods[k]+=1
		if k==7:move_jars(1,"cart","store")
		state.cart.erase(k)
	refresh_cart()
	m.dirty=true
	m.save_game()

# Only at the warehouse. Return outdated items after the manifest changes,
# respecting storage capacity and the batch history of individual jars.
func sort_cart()->bool:
	if not at_dock() or state.cart.is_empty():return false
	var changed:=false
	for k in 8:
		var extra:int=state.cart.count(k)-maxi(0,m.freight_goal[k]-m.loaded[k])
		var amount:=mini(extra,m.LIMIT[m.storage_tier]-m.goods[k])
		if amount<=0:continue
		if k==7:move_jars(amount,"cart","store")
		m.goods[k]+=amount
		for j in amount:state.cart.erase(k)
		changed=true
	return changed

func load_cart(smart:=false)->void:
	if not at_dock():return
	var changed:=smart and sort_cart()
	var chosen:=-1
	var amount:=0
	if state.cart.size()<12:
		for k in 8:
			var n:=mini(4,mini(12-state.cart.size(),mini(m.campaign.available(k),m.freight_remaining(k))))
			if n<=amount:continue
			chosen=k
			amount=n
			if not smart or amount==4:break
	if chosen>=0:
		m.goods[chosen]-=amount
		if chosen==7:move_jars(amount,"store","cart")
		for i in amount:state.cart.append(chosen)
		changed=true
	if changed:
		refresh_cart()
		m.dirty=true
		m.save_game()

func title(menu,label:String,action:Callable,enabled:=true)->Button:
	var btn:Button=menu.button(menu.body,label,action)
	btn.disabled=not enabled
	return btn

func dispatch_button(ui,id:String)->void:
	var name:String=m.game.machines.title("freight") if id=="truck" else m.growth.title(id)
	var b:Button=ui.button(ui.body,"",func():
		send_porter(id)
		ui.refresh())
	b.name="Dispatch_"+id
	ui.task_readouts.append(func():
		for w in dispatch:
			if dispatch[w].id==id:
				b.text=name+"   ·   В пути\n"+str(w.get_meta("worker_name"))+" везёт товар"
				b.disabled=true
				return
		var plan:=dispatch_plan(id)
		b.disabled=not plan.has("worker")
		if b.disabled:b.text=name+"\n"+plan.reason
		else:b.text="Отправить   ·   "+name+"\n%s × %d"%[m.TYPES[plan.job.k],plan.qty])

func dispatch_page(ui)->void:
	var nav=m.game.expansion.nav
	nav.team_bar()
	var porter:bool=m.workers.any(func(w):return w.role=="porter")
	if not porter:
		ui.tip17("Нужен грузчик","Грузчик сам отвозит товар со склада. После найма можно назначить ему срочный рейс.","cart")
		nav.recruitment()
	else:
		ui.info("Куда везти товар в первую очередь",28)
		nav.choose(["По очереди","На рейс","В мастерские"],m.mode,nav.priority,"Priority")
		var stops:=0
		for id in ["truck","mill","jam","kettle","perfume"]:
			if not (m.freight_open() if id=="truck" else m.workshop_built(id)):continue
			if stops==0:ui.info("Срочный рейс   ·   Выберите один пункт",27)
			stops+=1
			dispatch_button(ui,id)
		if stops==0:ui.info("Пока грузчики наполняют лавки. Срочные рейсы откроются с первой мастерской или поставкой.",24)
	if m.freight_open():
		title(ui,"Моя тележка   ·   %d/12   ›"%state.cart.size(),ui.show_page.bind("Моя тележка"))
		if at_dock():
			title(ui,"Загрузить ящик в тележку",func():load_cart();ui.rebuild(),can_load_cart())
			if not state.cart.is_empty():
				var fits:bool=state.cart.any(func(k):return m.goods[k]<m.LIMIT[m.storage_tier])
				title(ui,"Вернуть груз на склад" if fits else "На складе нет места",func():return_cart();ui.rebuild(),fits)
	title(ui,"Запасы и резервы   ›",ui.show_page.bind("Запасы"))
	for w in m.workers:
		if w.role!="gatherer":continue
		title(ui,"Следить за сборщиком   ·   "+str(w.get_meta("worker_name")),func():watch=w;watch_delivery=false;ui.close())

func crops(ui)->void:
	var c=m.campaign
	if state.ad_day==state.days and state.feature>=0:
		ui.tip17("Сегодня на витрине   ·   "+str(m.TYPES[state.feature]),"Этот товар будут чаще спрашивать. Следующий выбор завтра.","shop")
	else:
		ui.tip17("Витрина дня","Выберите товар, чтобы люди чаще его покупали. Бесплатно один раз за игровой день.","shop")
		var grid:=GridContainer.new()
		grid.columns=2
		grid.add_theme_constant_override("h_separation",12)
		grid.add_theme_constant_override("v_separation",10)
		ui.body.add_child(grid)
		for k in 8:
			if not m.shops[k].open:continue
			var b:Button=ui.button(grid,"Рекламировать\n"+str(m.TYPES[k]),set_feature.bind(k,ui))
			b.name="Advertise%d"%k
			b.size_flags_horizontal=Control.SIZE_EXPAND_FILL
			b.custom_minimum_size.y=103
			ui.Paper.skin(b,ui.Paper.PALE,ui.Paper.LINE,ui.Paper.INK)
	if c.sector>=1:
		ui.info("Свободная грядка   ·   Выберите сорт",28)
		var crop:Label=ui.info("",25)
		ui.task_readouts.append(func():
			crop.text="Посадка бесплатна" if state.plant<0 else "Растут "+str(m.TYPES[state.plant])
			if state.has("next_plant"):crop.text+="   ·   После сбора "+str(m.TYPES[state.next_plant]))
		m.game.expansion.nav.choose([m.TYPES[0],m.TYPES[1],m.TYPES[2]],state.get("next_plant",state.plant),sow.bind(ui),"PlantChoice")
	else:ui.info("Свободная грядка откроется во втором секторе.",24)
	if c.structures.has("perfume") and c.level>=4:
		title(ui,"Аромат   ·   "+("Пряный" if state.spicy else "Свежий")+"\n"+("Дождитесь готовой партии" if c.perfume_reserved else "Сменить рецепт"),func():state.spicy=not state.spicy;m.save_game();ui.rebuild(),not c.perfume_reserved)

func page(ui)->void:
	var c=m.campaign
	if ui.page=="Двор":
		for item in ["Люди и доставка","Сад и торговля","Площадь и вокзал"]:title(ui,item,ui.show_page.bind(item))
	elif ui.page=="Люди и доставка":
		dispatch_page(ui)
	elif ui.page=="Сад и торговля":
		crops(ui)
	elif ui.page=="Площадь и вокзал":
		if state.gate:ui.info("Восточная калитка открыта")
		elif c.structures.has("perfume"):title(ui,"Открыть восточную калитку · %d ●"%c.challenge(200),open_gate.bind(ui),m.money>=c.challenge(200))
		if c.free:
			title(ui,"Праздничное фото" if near(m.game.fountain_view.position,5.) else "К фонтану для фото",func():
				if not near(m.game.fountain_view.position,5.):ui.mark(m.game.fountain_view.position+Vector3.BACK*2.7);return
				ui.close()
				photo_time=3.6
				m.campaign.celebration=7.
				m.festival_crowd()
				m.hud.get_parent().hide())
			if latest_photo:title(ui,"Посмотреть снимок",show_photo.bind(ui))
			if c.fair_wins>0:
				ui.info("Оформление площади   ·   Бесплатно",26)
				for i in 3:title(ui,["Длинный стол","Скамьи под цветами","Чайная площадка"][i]+("   ✓" if state.decor==i else ""),decorate.bind(i,ui),state.decor!=i)
		if c.profile.mastered[2] or c.profile.get("train_rewarded",false):
			var ledger:Array=[6,6,6] if c.profile.get("train_rewarded",false) else c.profile.get("train",[0,0,0])
			ui.info("Королевский поезд · %d/3 вагонов"%ledger.count(6))
			for r in 3:
				ui.info("%s · %s %d/6"%[c.REGIONS[r],c.GOODS[r][TRAIN_GOODS[r]],ledger[r]])
			if ledger.count(6)==3:
				ui.info("Поезд отправлен! Получено %d 💎 за три региона."%TRAIN_PRIZE)
				title(ui,"К памятной вывеске",ui.mark.bind(STATION))
				if not c.profile.calm:
					title(ui,"Посмотреть отправку ещё раз",replay_train.bind(ui),departure_time<=0.)
			else:
				var k:int=TRAIN_GOODS[c.region]
				var n:=mini(6-int(ledger[c.region]),c.available(k))
				ui.info("За полный состав +%d 💎 один раз."%TRAIN_PRIZE)
				if ledger[c.region]==6:ui.info("Ваш вагон готов. Остальные загрузите в экспедициях.")
				else:title(ui,"Погрузить · %s × %d"%[m.TYPES[k],n] if n>0 else "На складе нет свободного товара",deliver_train.bind(ui),n>0)
		if not c.free and not c.structures.has("perfume") and not c.profile.mastered[2]:ui.info("Калитка открывается с парфюмерией, площадь — после фестиваля.")


func show_photo(ui)->void:
	var view:=TextureRect.new()
	ui.body.add_child(view)
	view.texture=latest_photo
	view.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	view.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	view.custom_minimum_size.y=640

func set_feature(k:int,ui)->void:
	if state.ad_day==state.days or not m.shops[k].open:return
	state.feature=k
	state.ad_day=state.days
	m.save_game()
	if ui.modal.visible:ui.rebuild()

func sow(k:int,ui)->void:
	if not custom_patch or k not in [0,1,2]:return
	if k==state.plant:
		state.erase("next_plant")
	elif state.plant>=0 and custom_patch.age>.5:
		state["next_plant"]=k
	else:
		state.erase("next_plant")
		state.plant=k
		replant(k)
	m.save_game()
	if ui.modal.visible:ui.rebuild()

func replant(k:int)->void:
	var b=custom_patch
	for child in b.get_children():child.free()
	b.crop_region=0
	b.thaw=null
	b.sweep=null
	b.cut_time=1.
	b.infested=false
	b.plant(k,m.game.bud_meshes[k],m.game.bloom_meshes[k])
	b.regional_crop(m.campaign.region)
	b.cut()

func open_gate(ui)->void:
	var price:int=m.campaign.challenge(200)
	if state.gate or not m.campaign.structures.has("perfume") or m.money<price:return
	m.change_money(-price)
	state.gate=true
	gate_layout()
	m.save_game()
	if ui.modal.visible:ui.rebuild()

func gate_layout()->void:
	if gatewall:gatewall.queue_free();gatewall=null
	if gate:gate.queue_free();gate=null
	var a:=Art.new()
	for side in [-1,1]:a.shape("post",Vector3(side*.96,.56,0),Vector3(.16,1.12,.16),Art.WALNUT)
	for side in [-1,1]:a.shape("round",Vector3(side*.96,1.16,0),Vector3(.30,.26,.30),Art.HONEY)
	gate=Art.instance(self,a.finish(),GATE)
	var door:=Library.place(gate,"gate",Vector3(-.967,0,-.93) if state.gate else Vector3.ZERO)
	door.rotation.y=0. if state.gate else PI/2
	var obs:Array[Rect2]=barriers.duplicate()
	if not state.gate:
		gatewall=StaticBody3D.new()
		add_child(gatewall)
		gatewall.position=GATE
		var sh:=CollisionShape3D.new()
		var box:=BoxShape3D.new()
		box.size=Vector3(2.,2.,.25)
		sh.shape=box
		gatewall.add_child(sh)
		obs.append(Rect2(GATE.x-1.,GATE.z-.125,2.,.25))
	m.routes.configure(obs)

func decorate(i:int,ui)->void:
	if not m.campaign.free or m.campaign.fair_wins<=0:return
	state.decor=i
	refresh_plaza()
	m.save_game()
	if ui.modal.visible:ui.rebuild()

func refresh_plaza()->void:
	if plaza:plaza.free()
	var art:=Art.new()
	var wood:=Color("#946849")
	var option:int=state.decor
	for side in [-1,1]:
		art.slab(Vector3(side*.7,.43,0),.38,1.8,.09,.04,wood,Art.WALNUT)
		for z in [-.63,.63]:art.shape("post",Vector3(side*.7,.22,z),Vector3(.12,.45,.12),wood)
	if option!=1:
		art.slab(Vector3.UP*.76,1.05,1.95,.11,.08,Art.CREAM,wood)
		for i in 3:art.shape("post",Vector3(.25,.87,(i-1)*.52),Vector3(.13,.14,.13),Color("#92b2ad"))
	else:
		art.shape("post",Vector3(0,1.,-.8),Vector3(.27,2.,.27),wood)
		for i in 6:art.shape("round",Vector3(.62*cos(i),2.1+.2*sin(i),-.8+.56*sin(i)),Vector3(1.25,1.04,1.3),Color("#dfacb5"))
	plaza=Art.instance(self,art.finish(),m.game.fountain_view.position+Vector3(-3.2,0,1.6))
	if option==2:
		var lamp:=OmniLight3D.new()
		plaza.add_child(lamp)
		lamp.position.y=1.6
		lamp.omni_range=3.
		lamp.light_color=Color("#ffce88")
	var guest=m.Actor.Visual.new()
	plaza.add_child(guest)
	guest.dress("customer",3)
	guest.position=Vector3(.97,0,.60)
	guest.rotation.y=-PI/2
	guest.action(&"Interact")

const TRAIN_GOODS:=[3,6,3]
const TRAIN_PRIZE:=15
func reward_train()->bool:
	var c=m.campaign
	if c.profile.get("train_rewarded",false) or c.profile.get("train",[]).count(6)!=3:return false
	c.profile["train_rewarded"]=true
	place_station()
	c.change_gems(TRAIN_PRIZE)
	c.announce("Поезд отправлен · +%d 💎"%TRAIN_PRIZE)
	m.dirty=true
	return true

func deliver_train(ui)->void:
	var c=m.campaign
	if not c.profile.mastered[2] or c.profile.get("train_rewarded",false):return
	var counts:Array=c.profile.get("train",[0,0,0])
	var k:int=TRAIN_GOODS[c.region]
	var n:=mini(6-int(counts[c.region]),c.available(k))
	if n<=0:return
	m.goods[k]-=n
	counts[c.region]+=n
	c.profile["train"]=counts
	var complete:=reward_train()
	m.save_game()
	if complete:
		m.audio.cue("win")
		if not c.profile.calm:ui.close()
		play_departure()
	else:build_train()
	if ui.modal.visible:ui.rebuild()

func place_station()->void:
	if is_instance_valid(station):return
	var art:=District.new()
	for side in [-1,1]:
		art.shape("post",Vector3(.82*side,.74,0),Vector3(.13,1.48,.13),Art.WALNUT)
		art.shape("round",Vector3(.82*side,1.49,0),Vector3.ONE*.2,Art.HONEY)
	art.slab(Vector3(0,.35,.15),2.16,.52,.45,.09,Art.TEAL,Art.WALNUT)
	art.slab(Vector3(0,.59,.15),2.25,.57,.07,.07,Art.HONEY,Art.WALNUT)
	art.flower_head(0,Vector3(-.69,.67,.15),1.27)
	art.fruit(1,2,Vector3(0,.83,.15),1.)
	art.fruit(2,0,Vector3(.69,.66,.15),1.4)
	station=Art.instance(self,art.finish(),STATION)
	station.name="ThreeFarms"
	station.rotation.y=.46
	var sign:=preload("res://scripts/market_badge.gd").new()
	sign.setup(station,Vector3(0,1.55,0),2.65,.85,"Королевский поезд\nТри фермы вместе",.225)

func replay_train(ui)->void:
	if departure_time>0. or not m.campaign.profile.get("train_rewarded",false):return
	ui.close()
	play_departure()

func play_departure()->void:
	if departure_time>0.:return
	if m.campaign.profile.calm:
		clear_departure()
		return
	build_train()
	departure_time=6.
	delegates=Node3D.new()
	add_child(delegates)
	for r in 3:
		var team:=Node3D.new()
		delegates.add_child(team)
		team.name="Farm%d"%r
		team.set_meta("yard_region",r)
		team.position=Vector3(-6.48+1.49*r,0,19.36-(.18 if r==1 else 0.))
		var worker:=preload("res://scripts/character_visual.gd").new()
		team.add_child(worker)
		worker.dress(["mill","kettle","porter"][r])
		worker.rotation.y=.43
		var art:=District.new()
		art.slab(Vector3(0,.13,0),1.34,.98,.17,.1,LIVERY[r],Art.WALNUT)
		art.shape("post",Vector3(-.55,.47,.3),Vector3(.21,.56,.21),Art.CREAM)
		art.shape("post",Vector3(-.55,.72,.3),Vector3(.32,.08,.32),Art.HONEY)
		if r==0:art.flower_head(0,Vector3(-.55,.79,.3),1.05)
		else:art.fruit(r,2 if r==1 else 0,Vector3(-.55,.96 if r==1 else .76,.3),1.12)
		Art.instance(team,art.finish())
		worker.position.y=.2
	for worker in m.workers:
		if worker.rest=="":worker.skin.action(&"Cheer")

func clear_departure()->void:
	departure_time=0.
	if is_instance_valid(delegates):delegates.queue_free()
	if is_instance_valid(train):train.queue_free()
	delegates=null
	train=null

func departure_tick(dt:float)->void:
	if departure_time<=0.:return
	var before:=6.-departure_time
	departure_time=maxf(0.,departure_time-dt)
	if departure_time<=0. or m.campaign.profile.calm:
		clear_departure()
		return
	var t:=6.-departure_time
	# Keep the engine, farewell and camera on the same clock, including pauses.
	var travel:=maxf(0.,t-2.1)
	train.position.x=ENGINE.x-1.28*travel*travel
	for r in 3:
		var worker=delegates.get_child(r).get_child(0)
		var cue:=.7+.3*r
		if (before<cue and t>=cue) or (before<cue+2.55 and t>=cue+2.55):worker.action(&"Cheer")
		worker.rotation.y=.43-.96*smoothstep(2.6,4.7,t)

func build_train()->void:
	if is_instance_valid(train):train.free()
	var art:=Art.new()
	var counts:Array=[6,6,6] if m.campaign.profile.get("train_rewarded",false) else m.campaign.profile.get("train",[0,0,0])
	for i in 4:
		var x:=i*1.35
		var col:Color=Art.TEAL if i==0 else LIVERY[i-1]
		art.slab(Vector3(x,.48,0),1.22,.78,.28,.09,col,Art.WALNUT)
		art.slab(Vector3(x,.63,0),1.26,.83,.06,.05,Art.CREAM,Art.HONEY)
		for s in [-1,1]:
			for side in [-1,1]:
				var hub:=Vector3(x+.37*s,.25,.36*side)
				art.shape("round",hub,Vector3(.4,.4,.14),Color("#343343"))
				art.shape("round",hub+Vector3.BACK*.06*side,Vector3(.24,.24,.08),Art.HONEY)
		if i==0:
			art.shape("round",Vector3(x-.21,.79,0),Vector3(.95,.49,.59),Art.TEAL)
			art.shape("post",Vector3(x-.38,1.12,0),Vector3(.21,.49,.21),Art.WALNUT)
			art.shape("post",Vector3(x-.38,1.35,0),Vector3(.33,.1,.33),Art.HONEY)
			art.shape("box",Vector3(x+.31,.97,0),Vector3(.53,.69,.65),Color("#b94143"))
			art.shape("box",Vector3(x+.31,1.08,0),Vector3(.34,.34,.68),Color("#9de0df"))
			art.slab(Vector3(x+.31,1.34,0),.78,.91,.12,.08,Art.TEAL,Art.HONEY)
	train=Art.instance(self,art.finish(),ENGINE)
	for r in 3:
		var car:=Node3D.new()
		train.add_child(car)
		car.position.x=(r+1)*1.35
		car.set_meta("yard_region",r)
		for j in counts[r]:
			var parcel:=Art.instance(car,District.goods(car,TRAIN_GOODS[r]),Vector3((j%3-1)*.39,.69,.36*floori(j/3.)-.18))
			parcel.scale=Vector3.ONE*.82

func draw_trophies()->void:
	for child in shelves.get_children():child.free()
	Art.instance(shelves,preload("res://scripts/joinery26.gd").display_seat())
	for k in state.trophies:
		var obj:=Art.instance(shelves,District.goods(m,k),Vector3(-.63+.39*[3,4,5,6,7].find(k),.78,0))
		obj.scale=Vector3.ONE*.78

func finished(k:int)->void:
	if not state.trophies.has(k):
		state.trophies.append(k)
		if shelves:draw_trophies()
	if k==3 and state.silver:
		state.silver=false
		state["silver_sale"]=true
	if k==7 and state.spicy:
		state.special_jars+=1
		state.jars["store"]=int(state.jars.get("store",0))+1

# The old counter did not distinguish a bottle on the shelf from one already
# sent by boat. Allocate legacy bottles only to stock that physically exists.
func restore_jars()->void:
	if state.has("jars"):return
	state["jars"]={}
	var left:=maxi(0,int(state.special_jars))
	var slots:={"sell":m.shops[7].stock,"truck":m.loaded[7],"cart":state.cart.count(7),"basket":m.game.player.count_kind(7),"store":m.goods[7]}
	for w in m.workers:slots[w.get_meta("cargo_id")]=w.bag.count(7)
	for key in slots:
		var n:=mini(left,slots[key])
		if n>0:state.jars[key]=n
		left-=n
	state.special_jars-=left

# Always move the spiced portion first within a stack. Empty destinations are
# consumption, including unremunerated shipments and the royal order.
func move_jars(n:int,origin:String,destination:String)->int:
	var shipped:=mini(n,int(state.jars.get(origin,0)))
	if shipped<=0:return 0
	state.jars[origin]-=shipped
	if state.jars[origin]==0:state.jars.erase(origin)
	if destination.is_empty():state.special_jars-=shipped
	else:state.jars[destination]=int(state.jars.get(destination,0))+shipped
	return shipped

func clear_jars(origin:String)->void:
	move_jars(int(state.jars.get(origin,0)),origin,"")

const SPICED_TIP:=40
func premium(k:int,n:int,origin:="store")->int:
	if k==3 and state.get("silver_sale",false):
		state["silver_sale"]=false
		return 35
	if k==7:return move_jars(n,origin,"")*SPICED_TIP
	return 0

func stock_buttons(ui,k:int)->void:
	var btn:Button=ui.button(ui.body,"Взять · "+str(m.TYPES[k]),func():pass)
	btn.set_meta("hold_stock",true)
	btn.button_down.connect(func():hold_clock=.45;hold_kind=k)
	btn.button_up.connect(func():
		if hold_kind==k and hold_clock>0 and not btn.get_meta("repeated",false) and not shelf_gesture:withdraw(k)
		hold_kind=-1
		btn.set_meta("repeated",false))
	btn.set_meta("sku",k)
	btn.add_to_group("stock_pulls")

func picture()->void:
	await RenderingServer.frame_post_draw
	if not is_inside_tree():return
	var shot:=get_viewport().get_texture().get_image()
	var filename:="flower-yard-%d.png"%int(Time.get_unix_time_from_system())
	var pw:=mini(shot.get_width(),floori(shot.get_height()*9./16.))
	var ph:=floori(pw*16./9.)
	shot=shot.get_region(Rect2i((shot.get_width()-pw)/2,(shot.get_height()-ph)/2,pw,ph))
	var err:=shot.save_png("user://"+filename)
	if err==OK:
		latest_photo=ImageTexture.create_from_image(shot)
		state["photo"]=filename
		m.save_game()
	m.hud.get_parent().show()
	m.region_menu.show_page("Площадь и вокзал")

# Roll over before any actions can save the new date with yesterday's stock.
func advance_day(hour:float)->void:
	if previous_day>hour:
		state.days+=1
		state.feature=-1
		regulars.clear()
		m.dirty=true
	previous_day=hour

func tick(dt:float)->void:
	departure_tick(dt)
	var c=m.campaign
	dampness=move_toward(dampness,1. if c.weather=="Дождь" else 0.,dt*(.24 if c.weather=="Дождь" else .042))
	if not near(m.DOCK):depot_lock=false
	if hold_kind>=0:
		if m.region_menu.page!="Запасы" or not m.hud.modal_open():hold_kind=-1
		else:
			hold_clock-=dt
			if hold_clock<=0:
				for btn in get_tree().get_nodes_in_group("stock_pulls"):
					if btn.get_meta("sku")==hold_kind and not shelf_gesture:
						btn.set_meta("repeated",true)
						withdraw(hold_kind)
				hold_clock=.14
	if photo_time>0:
		photo_time-=dt
		if photo_time<=0:picture()
	if m.region_menu.page!="Запасы":hold_kind=-1
	if is_instance_valid(watch):
		if watch.delivering:watch_delivery=true
		if m.game.player.motion_input.length()>.05 or (watch_delivery and watch.bag.is_empty()):watch=null
	if towing and cart and not m.hud.modal_open():
		auto_load-=dt
		if at_dock() and auto_load<=0.:
			load_cart(m.game.edition.cargo.d.get("smart",true))
			auto_load=.55
	clock-=dt
	if clock>0:return
	clock=.15
	if not latest_photo and state.has("photo") and FileAccess.file_exists("user://"+str(state.photo)):
		var im:=Image.load_from_file("user://"+str(state.photo))
		if im:latest_photo=ImageTexture.create_from_image(im)
	if c.sector>=1 and not custom_patch:
		m.game.plant_bush(maxi(0,state.plant),Vector3(3.35,0,-5.7),1)
		custom_patch=m.game.bushes.back()
		custom_patch.set_meta("custom",true)
		custom_patch.cut()
		custom_patch.age=clampf(state.get("bed_age",0.),0.,9.)
	if custom_patch and custom_patch.age<.5 and state.has("next_plant"):
		state.plant=state.next_plant
		state.erase("next_plant")
		replant(state.plant)
		m.dirty=true
	if c.structures.has("perfume") and not gate:gate_layout()
	if custom_patch:state["bed_age"]=custom_patch.age
	if state.decor>=0 and not plaza:refresh_plaza()
	if c.profile.mastered[2] and not c.profile.get("train_rewarded",false) and not train and c.profile.get("train",[]).count(6)<3:build_train()
	ensure_cart()
	board.text="Сегодня   "+m.order_icon(state.feature) if state.feature>=0 else "Витрина дня"
	var choice:=""
	if towing:choice=cart_action()
	elif can_take_cart():choice="Взять тележку"
	elif short_buyer():choice="Предложить остаток"
	elif not target_station().is_empty() and m.workers.any(func(w):return w.role=="porter" and w.rest=="" and not dispatch.has(w)):choice="Позвать грузчика"
	elif near(board.position,2.2):choice="Витрина дня"
	context.visible=not choice.is_empty() and not m.hud.modal_open()
	context.text=choice
	if context.visible:
		# Stay above the actual user-positioned control on the right edge.
		var top:float=m.hud.get_viewport_rect().size.y*.5+357.
		for button in [m.region_menu.nav,m.hud.toggle]:
			if not button.is_visible_in_tree():continue
			var rect:Rect2=button.get_global_rect()
			if rect.end.x>context.global_position.x:
				top=minf(top,rect.position.y-context.size.y-18.)
		if absf(context.global_position.y-top)>.5:context.global_position.y=top
	for r in roof_parts:
		if not is_instance_valid(r):continue
		var point:Vector3=m.game.player.global_position+Vector3.UP
		var screen:Vector2=m.game.camera.unproject_position(point)
		var center:Vector3=r.global_transform*r.get_aabb().get_center()
		var covers:bool=m.game.camera.unproject_position(center).distance_to(screen)<m.game.get_viewport().get_visible_rect().size.y*.08 and center.distance_to(m.game.camera.global_position)<point.distance_to(m.game.camera.global_position)
		fade_roof(r,covers)
	for a in awnings:a.scale.z=lerpf(a.scale.z,1.055 if c.weather=="Дождь" else 1.,.2)
	if c.evening() and state.days%3==0 and state.silver_day!=state.days and not silver_patch:
		for b in m.game.bushes:
			if b.visible and b.kind==1 and not b.infested:
				silver_patch=b
				var lights:=Art.new()
				for i in 6:lights.shape("round",Vector3(.4*cos(i),.72+.1*sin(i*3),.4*sin(i)),Vector3(.075,.075,.075),Color("#fff7ae"))
				lights.shape("round",Vector3.UP*.69,Vector3(.34,.13,.34),Color("#e2dafa"))
				firefly=Art.instance(b,lights.finish())
				break
	if silver_patch:
		firefly.rotation.y=c.day*1.6
		firefly.position.y=.08*sin(c.day*2.)
		if not c.evening() or state.silver_day==state.days:
			firefly.queue_free()
			silver_patch=null
	if c.region==1 and m.boat:
		if not water_props:
			var art:=Art.new()
			art.shape("round",Vector3.ZERO,Vector3(.36,.44,.36),Art.CREAM)
			art.shape("post",Vector3.UP*.06,Vector3(.37,.13,.37),Color("#d56a52"))
			water_props=Art.instance(self,art.finish(),m.FREIGHT+Vector3(-1.9,0,.8))
			marina_details()
		water_props.get_node("Reflection").global_position=m.boat.global_position+Vector3(.22,.015,.29)
		water_props.get_node("Reflection").global_position.y=.017
		get_node("PalmShade").rotation.y=.055*sin(c.day*.65)
		water_props.position.y=.15+.11*sin(c.day*2.)
		m.boat.rotation.z=.025*sin(c.day*1.7)
	if c.region==2 and not snow_glow:
		var art:=Art.new()
		for p in [m.DOCK,m.MILL,m.KITCHEN]:
			art.slab(p+Vector3(.44,.035,.16),.75,1.24,.015,.07,Color("#ffe6ad"),Color("#e7d19c"))
		snow_glow=Art.instance(self,art.finish())

func harvest(b)->void:
	if silver_patch==b and m.campaign.evening():
		state.silver=true
		state.silver_day=state.days

func visitor_kind()->int:
	var c=m.campaign
	if c.day<95 and m.shops[1].open and not regulars.has("post"):return 1
	if c.evening() and m.shops[4].open and not regulars.has("cook"):return 4
	return state.feature if randf()<.45 else -1

func spice_shelf(node:Node3D)->void:
	var a:=Art.new()
	a.shape("post",Vector3.UP*.15,Vector3(.32,.23,.27),Color("#995f50"))
	a.shape("post",Vector3.UP*.30,Vector3(.15,.10,.13),Art.HONEY)
	a.shape("round",Vector3.UP*.38,Vector3(.23,.075,.19),Color("#ba8756"))
	Art.instance(node,a.finish())

func marina_details()->void:
	var film:=Art.new()
	film.shape("round",Vector3.ZERO,Vector3(1.95,.016,.49),Color("#60aaa4"))
	var reflected:=Art.instance(water_props,film.finish())
	reflected.name="Reflection"
	var palm:=Art.new()
	for i in 7:
		var a:=i*.87
		var tip:=Vector3(cos(a),0,sin(a))
		var side:=Vector3(-tip.z,0,tip.x)*.16
		palm.triangle(Vector3.ZERO,tip*.85+side,tip*1.77,Color("#a69d70"))
		palm.triangle(Vector3.ZERO,tip*1.77,tip*.85-side,Color("#a69d70"))
	var shade:=Art.instance(self,palm.finish(),m.FREIGHT+Vector3(.12,.035,-1.23))
	shade.name="PalmShade"
