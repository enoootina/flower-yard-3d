extends Node3D
## Durable state is written on purchase. Construction teams and moving boards
## are visual effects only, so a save during the build can safely reopen.
const Art=preload("res://scripts/town_art.gd")
const Facades=preload("res://scripts/market_folio.gd")
const Builder=preload("res://scripts/character_visual.gd")
const SITES:=["open0","open1","open2","open3","open4","open5","open6","open7","mill","jam","hive","kettle","perfume","coffee"]
const SHOP_TITLES:=["Лоток","Прилавок","Киоск","Павильон","Магазин"]
const WORK_TITLES:=["Место мастера","Полки для сырья","Мастерская","Цех","Дом мастера"]
const COST:=[45,120,280,560]
const DURATION:=4.25
const RETAIL:=["open0","open1","open2","open3","open4","open5","open6","open7"]
var m
var preview:Node3D
var view:Dictionary={}
var sites:Dictionary={}

func setup(market)->void:
	m=market
	name="BuildingGrowth"
	m.add_child(self)
	var state:Dictionary=m.daylife.state
	if not state.get("buildings") is Dictionary:state["buildings"]={}
	if not state.get("growth_tips") is Dictionary:state["growth_tips"]={}
	for id in SITES:
		if state.buildings.has(id):
			var rank=state.buildings[id]
			state.buildings[id]=clampi(rank,1,5) if rank is int else 1
	refresh()

func built(id:String)->bool:
	if id in RETAIL:return m.shops[id.right(1).to_int()].open
	if id=="coffee":return m.coffee
	return id in SITES and m.workshop_built(id)

func level(id:String)->int:
	if not built(id):return 0
	return m.daylife.state.buildings.get(id,1)

func cost(id:String)->int:
	var current:=level(id)
	if current<=0 or current>=5:return 0
	return m.campaign.challenge(COST[current-1])

func bonus(id:String)->float:
	if not m:return 1.
	return 1.+.05*(int(m.daylife.state.buildings.get(id,1))-1)

func receipt(k:int,value:int,preview:=false)->int:
	var extra:=int(m.daylife.state.buildings.get(RETAIL[k],1))-1
	if extra<=0:return value
	# Keep fractions of a coin across receipts. Small flower orders must earn
	# the same cumulative bonus as one large purchase.
	var tips:Dictionary=m.daylife.state.growth_tips
	var twentieths:=value*extra+clampi(int(tips.get(k,0)),0,19)
	if not preview:tips[k]=twentieths%20
	return value+floori(twentieths/20.)

func building(id:String)->Node3D:
	if id in RETAIL:return m.shop_views[id.right(1).to_int()]
	match id:
		"hive":return m.apiary
		"coffee":return m.coffeemaker
		"store":return m.room_art
		"fountain":return m.game.fountain_view
	return m.workshop_model(id)

func title(id:String)->String:
	if id in RETAIL:return m.TYPES[id.right(1).to_int()]
	var r:int=m.campaign.region
	match id:
		"mill":return ["Стол флориста","Стол для миксов","Мастерская венков"][r]
		"jam":return ["Варенье","Фруктовый бар","Зимний джем"][r]
		"hive":return ["Пасека","Ванильная пасека","Хвойная пасека"][r]
		"kettle":return ["Медоварня","Нектар","Зимний настой"][r]
		"coffee":return "Кофе"
	return ["Парфюмерия","Эликсиры","Бальзамы"][r]

func menu(ui)->void:
	for group in 2:
		var count:=0
		for site in SITES:
			var id:String=site
			if not built(id) or (id in RETAIL)!=(group==0):continue
			if count==0:ui.info("Лавки   ·   +5% к выручке" if group==0 else "Производство   ·   +5% к скорости",30)
			count+=1
			offer(ui,id)
		if group==1 and count==0:ui.info("После открытия мастерской здесь появятся её улучшения.",23)

func offer(ui,id:String)->Button:
	var row:=HBoxContainer.new()
	row.add_theme_constant_override("separation",12)
	ui.body.add_child(row)
	var large:bool=m.campaign.profile.get("ui15",1)==2
	var btn:Button=ui.button(row,"",request.bind(ui,id))
	btn.name="Upgrade_"+id
	btn.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	ui.Paper.skin(btn,ui.Paper.PALE,Color("#8ab494"),ui.Paper.INK)
	ui.Paper.weight(btn,31 if large else 28)
	var map:Button=ui.button(row,"На карте",show_site.bind(ui,id))
	map.name="Show_"+id
	map.custom_minimum_size.x=168
	map.icon=ui.Paper.seal("route")
	map.expand_icon=true
	map.vertical_icon_alignment=VERTICAL_ALIGNMENT_TOP
	map.icon_alignment=HORIZONTAL_ALIGNMENT_CENTER
	map.add_theme_constant_override("icon_max_width",62)
	ui.Paper.skin(map,Color("#e1efd9"),Color("#acd2a8"),ui.Paper.INK,23,5,7)
	ui.Paper.weight(map,28 if large else 26)
	ui.task_readouts.append(render_offer.bind(btn,map,id))
	return btn

func render_offer(btn:Button,map:Button,id:String)->void:
	var rank:=level(id)
	var tiers:=SHOP_TITLES if id in RETAIL else WORK_TITLES
	var effect:="Выручка" if id in RETAIL else ("Восстановление" if id=="coffee" else "Скорость")
	var amount:=cost(id)
	# All states occupy the same three lines, including the final upgrade.
	var text:="%s · %s %d/5\n%s +%d%%"%[title(id),tiers[rank-1],rank,effect,(rank-1)*5]
	if rank<5:text+=" → +%d%%"%(rank*5)
	var busy:=sites.has(id)
	if busy:
		text+="\nСтройка %d%%"%floori(100.*sites[id].time/DURATION)
		if rank<5:text+=" · Далее %d монет"%amount
	elif rank==5:
		text+="\nМаксимальный уровень"
	elif amount>m.money:
		text+="\n%d монет · Не хватает %d"%[amount,amount-m.money]
	else:
		text+="\n%s · Купить за %d монет"%[tiers[rank],amount]
	btn.text=text
	btn.disabled=busy or amount<=0 or m.money<amount
	map.text="Смотреть" if busy else "На карте"

func request(ui,id:String)->void:
	buy(id)
	ui.refresh()

func show_site(ui,id:String)->void:
	m.game.expansion.leave_farm_views()
	var at:Vector3=m.desk(id.right(1).to_int()) if id in RETAIL else (m.CAFE if id=="coffee" else m.workshop_location(id))
	ui.mark(at)
	if sites.has(id):
		m.daylife.watch=null
		preview=sites[id].root

func buy(id:String)->bool:
	var amount:=cost(id)
	if amount<=0 or m.money<amount or sites.has(id) or not building(id):return false
	var rank:=level(id)+1
	m.change_money(-amount)
	m.daylife.state.buildings[id]=rank
	var canopy:MeshInstance3D=building(id).get_child(0) if id in RETAIL and rank==2 else null
	var prior:Mesh=view[id].mesh if view.has(id) else (canopy.mesh if canopy else null)
	attach(id)
	build(id)
	if sites.has(id) and prior:seam(sites[id],prior,canopy)
	m.audio.cue("wrap")
	m.campaign.announce("%s · %d/5 · +%d%%"%[title(id),rank,(rank-1)*5])
	m.save_game()
	return true

func refresh()->void:
	for id in SITES:
		if built(id) and level(id)>1:attach(id)

func attach(id:String)->void:
	var root:=building(id)
	if not root:return
	var rank:=level(id)
	if rank<2:return
	if view.has(id) and view[id].get_meta("rank")==rank:return
	var shell:=Facades.upgrade(id,m.campaign.region,rank)
	if not view.has(id):
		view[id]=Art.instance(root,shell)
		view[id].name="Renovation"
		m.daylife.roof_parts.append(view[id])
	else:
		view[id].mesh=shell
	view[id].set_meta("rank",rank)
	if id in RETAIL:
		var canopy:=root.get_child(0) as MeshInstance3D
		canopy.mesh=Facades.facade(m.campaign.region,id.right(1).to_int(),rank)
		canopy.scale.y=3.012/maxf(.25,canopy.get_aabb().size.y)

func build(id:String)->void:
	var code:=id
	if id.begins_with("lane"):code="open"+id.right(1)
	if code not in SITES and code not in ["store","fountain"]:return
	var owner_node:=building(code)
	if not is_instance_valid(owner_node):return
	var target:Node3D=view.get(code)
	if code=="store":target=m.room_art.tier_view
	elif id==code and code in SITES and not target:target=owner_node
	construction(code,owner_node.global_position,target)

func crew_member(parent:Node3D,where:Vector3,suit:String)->Builder:
	var worker:=Builder.new()
	parent.add_child(worker)
	worker.dress(suit)
	worker.position=where
	worker.cap.mesh=Art.new().part("helmet",0)
	worker.scale=Vector3.ONE*.789
	return worker

func construction(id:String,at:Vector3,target:Node3D=null)->void:
	if sites.has(id):finish_site(id)
	if m.campaign.profile.calm:return
	var site:=Node3D.new()
	add_child(site)
	site.global_position=at
	site.name="Works_"+id
	var frame:=Art.instance(site,Art.new().part("scaffold",0))
	var span:=1.52 if id in ["store","fountain"] else (.61 if id=="coffee" else 1.)
	frame.scale=Vector3(span,.05,span)
	var wagon:=Art.instance(site,Art.new().part("cart",0))
	var wheels:Array=[]
	for s in [-1,1]:
		wheels.append(Art.instance(wagon,Art.new().part("wheel",0),Vector3(s*.409,.265,-.066)))
	var driver:=crew_member(wagon,Vector3(0,0,1.314),"porter")
	driver.rotation.y=PI
	var boards:Array=[]
	for i in 3:
		boards.append(Art.instance(site,Art.new().part("load",0)))
	var worker:=crew_member(site,Vector3(1.29*span,.037,.97*span),"customer")
	worker.rotation.y=-2.539
	var grip:=worker.shopping_hand
	var hammer:=Art.instance(grip,Art.new().part("hammer",0))
	hammer.rotation.z=-.74
	var shine:=Art.instance(site,Art.new().part("sparks",0))
	shine.hide()
	var project:={"root":site,"span":span,"time":0.,"frame":frame,"cart":wagon,"driver":driver,"worker":worker,"hammer":hammer,"shine":shine,"wheels":wheels,"boards":boards,"target":target,"height":target.scale.y if target else 1.}
	sites[id]=project
	animate(project,0.)

# Retain the old facade until each new board replaces it. Separate display
# meshes avoid touching data shared by another farm, the stock or cutaway.
func seam(job:Dictionary,prior:Mesh,canopy:MeshInstance3D=null)->void:
	var target:MeshInstance3D=canopy if canopy else job.target
	job["skin_target"]=target
	var bounds:=prior.get_aabb().merge(target.mesh.get_aabb())
	job["edge"]=Vector2(bounds.position.y-.094,bounds.end.y+.094)
	job["faces"]=[]
	var pose:=target.global_transform
	if not canopy:pose.basis.y=pose.basis.y.normalized()*target.get_parent().global_transform.basis.y.length()*job.height
	for old in [true,false]:
		var surface:=Art.instance(job.root,prior if old else target.mesh)
		surface.global_transform=pose
		var shader:=ShaderMaterial.new()
		shader.shader=preload("res://shaders/upgrade_seam.gdshader")
		var finish:=surface.mesh.surface_get_material(0) as ShaderMaterial
		if finish and finish.shader==preload("res://shaders/folio.gdshader"):
			shader.set_shader_parameter("illustrated",true)
			shader.set_shader_parameter("atlas",finish.get_shader_parameter("atlas"))
		shader.set_shader_parameter("old_skin",old)
		shader.set_shader_parameter("edge",job.edge.x)
		surface.material_override=shader
		job.faces.append(shader)
	target.hide()

func finish_site(id:String)->void:
	var job:Dictionary=sites[id]
	if is_instance_valid(job.target):
		job.target.scale.y=job.height
		if job.has("faces") and is_instance_valid(job.skin_target):job.skin_target.show()
	job.root.hide()
	if preview==job.root:preview=null
	job.root.queue_free()
	sites.erase(id)
	# Release the button on the last construction frame, before the next tap.
	if id in SITES and m.region_menu.modal.visible:m.region_menu.refresh()

func tick(dt:float)->void:
	if sites.is_empty():return
	if preview and (m.game.player.motion_input.length()>.05 or m.hud.modal_open()):preview=null
	for id in sites.keys():
		var job:Dictionary=sites[id]
		job.time+=dt
		if m.campaign.profile.calm or job.time>=DURATION:
			finish_site(id)
		else:animate(job,dt)

func animate(job:Dictionary,dt:float)->void:
	var t:float=job.time
	var span:float=job.span
	var enter:=smoothstep(0.,1.15,t)
	var leave:=smoothstep(3.21,DURATION,t)
	var travel:=1.-enter+leave
	var height:=smoothstep(.72,1.65,t)*(1.-smoothstep(3.,3.84,t))
	var rise:=preload("res://scripts/field_effects.gd").rise(t)
	if job.has("faces"):
		var edge:=lerpf(job.edge.x,job.edge.y,smoothstep(.88,3.54,t))
		for mat in job.faces:mat.set_shader_parameter("edge",edge)
	if is_instance_valid(job.target) and job.get("skin_target")!=job.target:job.target.scale.y=job.height*(.038+.962*rise)
	job.frame.scale.y=maxf(.01,height)
	job.frame.visible=height>.01
	var driver=job.driver
	var before:Vector3=driver.global_position
	job.cart.position=Vector3(-1.32*span,0,.916*span+travel*1.35)
	for w in job.wheels:w.rotation.x=travel*5.92
	var fade:=clampf(1.-travel*travel*travel,.004,1.)
	job.cart.scale=Vector3.ONE*fade
	job.worker.scale=Vector3.ONE*(.79*fade)
	# The driver rides the cart transform, including the scale-in at the
	# edge of the scene. Ignore the first placement and the tiny silhouette.
	var distance:=before.distance_to(driver.global_position) if dt>.00001 and fade>.1 else .0
	driver.locomotion(distance/(3.*maxf(dt,.00001)*driver.global_basis.z.length()))
	if t>=1.15 and t-dt<1.15:
		job.driver.action(&"Interact")
	if t>=3.21 and t-dt<3.21:
		job.worker.action(&"Cheer")
	for i in 3:
		var begin:=1.05+i*.50
		var amount:=smoothstep(begin,begin+.677,t)
		var plank:Node3D=job.boards[i]
		plank.visible=amount<.997
		if not plank.visible:continue
		plank.scale=Vector3.ONE*(fade*(1.-amount*.54))
		var from:Vector3=job.cart.position+Vector3.UP*(.571+(.131*(2-i)))*fade
		var to:=Vector3(.66*span,.68+.58*i,.12)
		plank.position=from.lerp(to,amount)+Vector3.UP*.96*sin(amount*PI)
		plank.rotation.y=amount*PI*.52
		if t>=begin+.37 and t-dt<begin+.37:job.worker.action(&"Interact")
	job.hammer.rotation.z=-.74+.621*sin(clampf((t-.86)*4.,0.,9.)*PI)
	job.shine.visible=t>3.1
	if job.shine.visible:
		var completion:=smoothstep(3.1,4.1,t)
		job.shine.position.y=1.04+completion*1.35
		job.shine.scale=Vector3.ONE*(1.-.998*completion*completion)
