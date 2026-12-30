extends RefCounted
## District improvements stay in the farm slot. The original village uses its
## existing work orders and capacity upgrades, never a second purchase.
const Facade=preload("res://scripts/architecture16_art.gd")
const Ground=preload("res://shaders/architecture16_land.gdshader")
const PHASE:=["Основание","Озеленение","Фонари и отделка","Реконструкция","Фирменный стиль"]
var g
var x:
	get:return g.expansion
var m:
	get:return g.market
var stages:Dictionary={}
var clock:=0.
var glow:StandardMaterial3D

func setup(game)->void:
	g=game
	g.edition.data.merge({"facades":{}})
	if not g.edition.data.facades is Dictionary:g.edition.data.facades={}
	stages=g.edition.data.facades
	for key in stages.keys():
		if not key is int or key<8 or key>34 or not stages[key] is int:
			stages.erase(key)
		else:stages[key]=clampi(stages[key],1,5)
	glow=StandardMaterial3D.new()
	glow.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color=Color("#ffe6a1")
	glow.emission_enabled=true
	glow.emission=Color("#ffbc57")
	glow.emission_energy_multiplier=.45

func rank(n:int)->int:return stages.get(n,1)
func factor(n:int)->float:return 1.+(rank(n)-1)*.05 if n>=8 and n<=30 else 1.
func cost(n:int)->int:
	if n<8 or n>34 or rank(n)>=5:return 0
	return (9+n)*[2,4,7,11][rank(n)-1]*[1,2,3][m.campaign.region]

func visited(n:int)->bool:
	return x.unlocked(n) and (n in x.data.seen or n in x.shared.get("network",{}).get("visited",[]))

func complete(n:int)->bool:
	match n:
		31:return x.world.build_step(n)>=2
		32,33:return x.world.build_step(n)>0
	return true

func buy(n:int,expected:int)->bool:
	var fee:=cost(n)
	if expected!=rank(n) or fee<=0 or m.money<fee or not visited(n) or not complete(n):return false
	m.change_money(-fee)
	stages[n]=expected+1
	var w=x.world
	if is_instance_valid(w.tile) and w.zone==w.region(n):
		var site=w.tile.get_node_or_null("Site%d"%n)
		if site:mount(site,n)
	m.audio.cue("wrap")
	m.campaign.announce("%s · %s · %d/5"%[x.title(n),PHASE[expected],rank(n)])
	m.save_game()
	return true

func request(n:int,expected:int)->void:
	buy(n,expected)
	m.region_menu.rebuild()

func offer(btn:Button,n:int)->void:
	var grade:=rank(n)
	var text:="%s   ·   %d/5"%[x.title(n),grade]
	if grade<5:
		text+="\n%s   ·   %d монет"%[PHASE[grade],cost(n)]
	else:text+="\nГотово"
	if n<=30:
		text+="\nЦена продажи +%d%%"%[(grade-1)*5]
		if grade<5:text+=" → +%d%%"%(grade*5)
	else:text+="   ·   Только декор"
	btn.text=text
	btn.disabled=grade>=5 or m.money<cost(n)

func site_link(ui,n:int)->void:
	if not visited(n):return
	if not complete(n):
		ui.info("Отделка откроется после постройки.",23)
		return
	ui.info("Улучшить здание" if rank(n)<5 else "Здание улучшено",26)
	add_offer(ui,n)

func add_offer(ui,n:int)->void:
	var btn:Button=ui.button(ui.body,"",request.bind(n,rank(n)))
	offer(btn,n)
	ui.task_readouts.append(offer.bind(btn,n))

func panel(ui,_page:String)->void:
	ui.button(ui.body,"Лавки, мастерские и склад"+("\nВернуться на ферму" if x.world.active else ""),ui.show_page.bind("Постройки"))
	var label:Label=ui.info("")
	ui.task_readouts.append(func():label.text="В кошельке %d монет"%m.money)
	ui.info("Предприятия районов",30)
	if x.unlocked(8):
		ui.info("Посетите предприятие, чтобы открыть его улучшения. Каждый этап меняет облик и добавляет 5% к цене продажи в этом регионе.",23)
	if x.unlocked(31):ui.info("У новых построек после уровня 30 меняется только облик.",23)
	var w=x.world
	var zones:=range(w.ZONES.size())
	if w.active and w.zone>=0:
		zones.erase(w.zone)
		zones.push_front(w.zone)
	for z in zones:
		var started:=false
		for n in w.SITES[z]:
			if not x.unlocked(n):continue
			if not started:
				started=true
				ui.info(w.ZONES[z],27)
			if visited(n) and complete(n):add_offer(ui,n)
			else:ui.button(ui.body,("Посетить" if not visited(n) else "Построить")+"   ·   "+x.title(n),x.open_site.bind(n))
	if not x.unlocked(8):ui.info("Первый район откроется на уровне 8.",24)
	ui.button(ui.body,"Карта районов",ui.show_page.bind("Районы"))

func night()->bool:
	return m.campaign.day>=145. and m.campaign.day<232.

func light_part(parent:Node3D,model:Mesh)->void:
	var lights:=parent.get_node_or_null("Lights16") as MeshInstance3D
	if not lights:
		lights=Facade.instance(parent,model)
		lights.name="Lights16"
		lights.material_override=glow
		lights.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	else:lights.mesh=model
	lights.visible=night()

func mount(house:MeshInstance3D,n:int)->void:
	if not g or not complete(n):return
	var grade:=rank(n)
	var part:=house.get_node_or_null("Facade") as MeshInstance3D
	if grade>=2:
		if not part:
			part=Facade.instance(house,Facade.details16(n,grade))
			part.name="Facade"
		else:part.mesh=Facade.details16(n,grade)
		part.material_override=house.material_override
		# Include new tower silhouettes in the same cutaway as the base.
		for sight in x.world.cutaways:
			if sight.node==house:
				sight.bounds=house.transform*house.get_aabb().merge(part.get_aabb())
				break
	elif part:part.free()
	if Facade.lit(n,grade):light_part(house,Facade.details16(n,grade,true))
	else:
		var old:=house.get_node_or_null("Lights16")
		if old:old.free()

func ground(land_mesh:MeshInstance3D,simple:bool)->void:
	if not g:return
	land_mesh.name="Turf16"
	tune(land_mesh,simple)
	light_part(land_mesh.get_parent(),Facade.details16(0,0,true))

func tune(land_mesh:MeshInstance3D,simple:bool)->void:
	if simple or not g.land.ground_mat:
		if land_mesh.material_override:land_mesh.material_override=null
		return
	var surface:=land_mesh.material_override as ShaderMaterial
	if not surface:
		surface=ShaderMaterial.new()
		surface.shader=Ground
		surface.set_shader_parameter("turf_noise",g.land.ground_mat.get_shader_parameter("turf_noise"))
		land_mesh.material_override=surface
	var day:float=m.campaign.day
	var intensity:=smoothstep(145.,162.,day)*(1.-smoothstep(220.,232.,day))
	surface.set_shader_parameter("lanterns",intensity)
	surface.set_shader_parameter("wet",1. if m.campaign.weather=="Дождь" else 0.)

func tick(dt:float)->void:
	var w=x.world
	if not w.active or w.riding or not is_instance_valid(w.tile):return
	clock-=dt
	if clock>0.:return
	clock=.22
	var lit:=night()
	var terrain=w.tile.get_node_or_null("Turf16")
	if terrain:tune(terrain,w.low_detail())
	var lamps=w.tile.get_node_or_null("Lights16")
	if lamps:lamps.visible=lit
	for n in w.SITES[w.zone]:
		var site=w.tile.get_node_or_null("Site%d"%n)
		if not site:continue
		var lights=site.get_node_or_null("Lights16")
		if lights:lights.visible=lit and not site.material_override
