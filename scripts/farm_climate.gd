extends Node3D
## One agricultural year spans four existing farm days. The local ledger pauses
## with the market. Botany never takes an ingredient out of a campaign recipe.
const Art=preload("res://scripts/quarter_art.gd")
const SEASON:=["Весна","Лето","Осень","Зима"]
const CROP:=["Первоцвет","Подсолнух","Хризантема","Морозник"]
const SPECIAL:=[3,1,4,7]
const VALUE:=[15,18,21,24]
const REGROW:=22.
const LIMIT:=18
const SITES:=[Vector3(-5.25,0,-5.05),Vector3(-3.31,0,-4.73),Vector3(-6.48,0,-4.25),Vector3(-11.98,0,-.32)]
const LAWN:=[
	["#477844","#327655","#a37738","#88adb2"],
	["#d7ad64","#c8944f","#c87d45","#86aca1"],
	["#89b39c","#79b3a5","#a9a59a","#a7c7da"]]
const GRASS:=[
	["#acc95b","#98c359","#dbbd5e","#e2f5fc"],
	["#ebdb9f","#edc881","#f5b670","#dbe4c8"],
	["#d5e5c7","#badfc6","#f2dec0","#e7f2fa"]]
const DUSK:=Color("#ff9853")
const MOON:=Color("#9db2ff")
const COOL:=Color("#a1baeb")
const HEAT_CHANCE:=[.4,.78,.08,.28]
const RAIN_CHANCE:=[.4,.22,.82,.78]
var g
var m
var c
var state:Dictionary
var bed:MeshInstance3D
var sprig:MeshInstance3D
var sign_text:Label3D
var rendered:=-1
var hold:=0.
var previous_rain:=false
var rainbow_time:=0.
var rainbow:MeshInstance3D
var update_wait:=0.
var details:={}
var lamps:={}
var carpet:PlaneMesh
var daylight:=0.
var night:=0.
var haze:=0.
var lighting26=preload("res://scripts/lighting26.gd").new()

func setup(game)->void:
	g=game
	m=g.market
	c=m.campaign
	g.add_child(self)
	name="Climate"
	var data:Dictionary=m.daylife.state
	if not data.get("almanac") is Dictionary:data.almanac={}
	state=data.almanac
	state.merge({"reserve":[0,0,0,0],"flowers":[0,0,0,0],"seconds":0.,"last":index()})
	if not state.reserve is Array or state.reserve.size()!=4:state.reserve=[0,0,0,0]
	if not state.flowers is Array or state.flowers.size()!=4:state.flowers=[0,0,0,0]
	for k in 4:
		state.reserve[k]=clampi(int(state.reserve[k]),0,LIMIT)
		state.flowers[k]=maxi(0,int(state.flowers[k]))
	state.seconds=clampf(float(state.seconds),0.,REGROW)
	var location:Vector3=SITES[-1]
	for pos in SITES:
		if not data.get("decorations",[]).any(func(item):return item.at.distance_to(pos)<1.6):
			location=pos
			break
	bed=Art.instance(self,Art.mesh_for_season("bed"),location)
	sprig=Art.instance(bed,Art.mesh_for_season("crop",index()),Vector3.UP*.268)
	sign_text=m.sign_at(location+Vector3.UP*1.52,"",.0054)
	sign_text.hide()
	carpet=PlaneMesh.new()
	carpet.size=Vector2(3.21,3.21)
	var glow:=ShaderMaterial.new()
	glow.shader=preload("res://shaders/lantern_pool.gdshader")
	carpet.material=glow
	rainbow=Art.instance(self,Art.mesh_for_season("arc"))
	rainbow.material_override=rainbow.mesh.surface_get_material(0).duplicate()
	rainbow.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rainbow.hide()
	previous_rain=rainy()
	plant()
	lighting26.setup(g)
	light()
	set_process(false)

func index()->int:
	if not m:return 0
	return posmod(int(m.daylife.state.get("days",0)),4)
func occupies(v:Vector3)->bool:return bed and v.distance_squared_to(bed.position)<2.25
func rainy()->bool:return c.weather=="Дождь" and c.region!=2
func retail(k:int,amount:int)->int:
	return amount+roundi(amount*.20) if k==SPECIAL[index()] else amount
func price(k:int)->int:
	return VALUE[k]+(VALUE[k]/2 if index()==k else 0)
func worth()->int:
	var total:=0
	for k in 4:total+=price(k)*int(state.reserve[k])
	return total
func sell()->void:
	if g.estate.inside:return
	var total:=worth()
	if total<=0:return
	state.reserve.fill(0)
	m.change_money(total)
	c.on_revenue(total)
	c.record_stat(6,total)
	m.audio.cue("coin")
	c.announce("Сезонные цветы · +%d монет"%total)
	m.save_game()

func panel(ui)->void:
	if g.estate.inside:return
	var status:Label=ui.info("",25)
	var map:Button=ui.button(ui.body,"",ui.mark.bind(bed.position))
	var sell_all:Button=ui.button(ui.body,"",sell)
	ui.task_readouts.append(func():
		status.text="%s  ·  %d с до смены сезона\nВ лавке +20%% · %s (обычные продажи)\nЦветы растут по очереди. Подойдите к круглой клумбе и постойте рядом. Свежие цветы стоят дороже."%[SEASON[index()],ceili(240.-c.day),m.TYPES[SPECIAL[index()]]]
		map.text="К клумбе · %s · "%CROP[index()]+("созреет через %d с"%ceili(state.seconds) if state.seconds>0. else "цветёт")
		var rows:=PackedStringArray()
		for j in 4:rows.append("%s   %d × %d"%[CROP[j],state.reserve[j],price(j)])
		sell_all.text="Продать всё за %d монет\n"%worth()+"   ·   ".join(rows.slice(0,2))+"\n"+"   ·   ".join(rows.slice(2,4))
		sell_all.disabled=worth()==0)

func plant()->void:
	var s:=index()
	if state.last!=s:
		state.last=s
		state.seconds=0.
		hold=0.
		m.dirty=true
	if rendered!=s:
		rendered=s
		sprig.mesh=Art.mesh_for_season("crop",s)
		g.land.canopy_mat.set_shader_parameter("quarter",s)
		g.land.blade_mat.set_shader_parameter("quarter",s)
	ground_tones()

func ground_tones()->void:
	g.land.ground_mat.set_shader_parameter("meadow_dark",Color(LAWN[c.region][rendered]))
	g.land.ground_mat.set_shader_parameter("meadow_light",Color(GRASS[c.region][rendered]))

func bed_tick(dt:float)->void:
	if rendered!=index():plant()
	var distance:float=g.player.position.distance_squared_to(bed.position)
	var close:bool=distance<1.38 and g.machines.active=="" and not g.controls.modal_open()
	state.seconds=maxf(0.,state.seconds-dt*(1.55 if rainy() else 1.))
	var full:bool=state.reserve[rendered]>=LIMIT
	if close and state.seconds<=0. and not full:
		hold+=dt
		if hold>=.38:
			hold=0.
			state.reserve[rendered]+=1
			state.flowers[rendered]+=1
			c.trail_event("bloom")
			state.seconds=REGROW
			m.dirty=true
			m.audio.cue("pick")
			c.announce("%s +1 · продажа в дневнике"%CROP[rendered])
	else:hold=0.
	sprig.scale=Vector3.ONE*(.08+.92*smoothstep(.04,1.,1.-state.seconds/REGROW))
	sign_text.visible=distance<6.25 and not g.controls.modal_open() and not g.has_meta("filming")
	if sign_text.visible:
		sign_text.text=CROP[rendered]+(" · в дневник" if full else (" · %d с"%ceili(state.seconds) if state.seconds>0. else " · сбор"))

func light()->void:
	if not g:return
	var t:float=c.light_time26()
	var wet:bool=c.weather=="Дождь" or c.weather=="Снег"
	var dawn:=1.-smoothstep(0.,37.,t)+smoothstep(219.,240.,t)
	var sunset:=smoothstep(122.,155.,t)*(1.-smoothstep(155.,185.,t))
	night=smoothstep(158.,187.,t)*(1.-smoothstep(217.,240.,t))
	daylight=smoothstep(135.,157.,t)*(1.-smoothstep(229.,240.,t))
	var noon:=Color("#ffe0a6") if c.weather=="Зной" else (Color("#daecff") if index()==3 else Color("#fff0d6"))
	var morning:=noon.lerp(Color("#ffc390"),dawn*.57)
	g.sun.light_color=morning.lerp(DUSK,sunset).lerp(MOON,night)
	g.sun.light_energy=maxf(.21,1.0-.328*sunset-.639*night-.125*dawn-(.087 if wet else 0.))
	var sky:Environment=g.get_world_3d().environment
	if sky:
		var air:=Color("#b7cfd6") if wet or c.region==2 else Color("#ffe6cf")
		var base:Color=[Color("#b8cfe9"),Color("#b8dbc9"),Color("#aec7df")][c.region]
		haze=.00155+.00175*dawn+.00125*float(wet)
		sky.fog_light_color=air.lerp(Color("#ffd9c6"),dawn).lerp(Color("#e89a8e"),sunset).lerp(Color("#293770"),night)
		sky.ambient_light_color=base.lerp(Color("#d1aac2"),sunset).lerp(COOL,night)
		sky.ambient_light_energy=.331-.035*night+.021*dawn+.035*float(wet)
		sky.tonemap_exposure=.875+.066*night-.032*sunset
		sky.fog_density=haze
	ground_tones()
	for i in m.lanterns.size():
		var lamp=m.lanterns[i]
		var close:bool=g.focus.distance_squared_to(lamp.position)<110.
		lamp.visible=daylight>.12 or c.region==2 or (c.celebration>0 and 7.-c.celebration>i*.16)
		lamp.get_child(0).visible=close and int(c.profile.get("detail",1))>0
		lamp.get_child(0).light_energy=.58+.55*night
	if m.orchard:
		var pool:OmniLight3D=m.orchard.glow
		pool.visible=daylight>.1 and g.focus.distance_squared_to(pool.global_position)<137. and g.graphics_level()>0
		pool.light_energy=daylight*(1.13+night*.53)
	station_lights()
	lighting26.update(self)
	preload("res://scripts/light_style33.gd").apply(self)

func station_lights()->void:
	for id in ["mill","jam","coffee","kettle","perfume","store"]:
		if not lamps.has(id):
			if daylight<.1:continue
			var root:Node3D=m.growth.building(id)
			if not root:continue
			var pos:=Vector3(1.33,1.87,.879) if id=="store" else Vector3(.78,1.41,.63)
			if id=="coffee":pos=Vector3(.34,1.202,.40)
			var window:=Art.instance(root,Art.mesh_for_season("bracket"),pos)
			window.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var glow:=Art.instance(window,carpet,Vector3(-pos.x,.077-pos.y,.82))
			glow.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			lamps[id]=window
		var lamp:MeshInstance3D=lamps[id]
		lamp.visible=daylight>.1 and g.focus.distance_squared_to(lamp.global_position)<310.
		if id=="store" and not lighting26.lamps.is_empty():lamp.hide()
		lamp.get_child(0).visible=int(c.profile.get("detail",1))>0

# Only visible, nearby customers wear the extra accessory mesh. Avoid a new
# skeleton or new animation per season, and cap draw calls even at 144 guests.
func seasonal_dress()->void:
	var remaining:int=[4,12,20][clampi(int(c.profile.get("detail",1)),0,2)]
	var keep:={}
	for v in m.visitors:
		if remaining<=0:break
		if not is_instance_valid(v) or v.vip or v.leaving:continue
		if g.focus.distance_squared_to(v.position)>105.:continue
		if not g.camera.is_position_in_frustum(v.position+Vector3.UP):continue
		var who=v.get_instance_id()
		# Guests with glasses or riding goggles wear a summer bloom
		# instead of a second frame in front of their eyes.
		var style:=4 if rendered==1 and v.skin.variant in [3,6,10] else rendered
		var trim:MeshInstance3D=details.get(who)
		if not is_instance_valid(trim):
			trim=Art.instance(v.skin.head_socket,Art.mesh_for_season("trim",style))
			trim.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			trim.name="SeasonalTrim"
			trim.transform=v.skin.face.transform
		elif trim.get_meta("style",-1)!=style:trim.mesh=Art.mesh_for_season("trim",style)
		trim.set_meta("style",style)
		keep[who]=trim
		remaining-=1
	for key in details:
		if not keep.has(key) and is_instance_valid(details[key]):details[key].queue_free()
	details=keep

func advance(dt:float)->void:
	if not g:return
	bed_tick(dt)
	update_wait-=dt
	if update_wait<=0.:
		update_wait=.45
		seasonal_dress()
	var wet:=rainy()
	if previous_rain and not wet and not c.evening():rainbow_time=14.
	previous_rain=wet
	if wet or c.evening():rainbow_time=0.
	if rainbow_time>0.:
		rainbow_time=maxf(0.,rainbow_time-dt)
		set_process(true)

func _process(_dt:float)->void:
	rainbow.visible=rainbow_time>0. and not g.estate.inside and not g.controls.modal_open() and not c.profile.calm
	if rainbow_time<=0.:set_process(false)
	if not rainbow.visible:return
	var view:=get_viewport().get_visible_rect().size
	var h:float=g.camera.size
	var w:float=h*view.x/maxf(view.y,1.)
	var radius:=minf(w*.46,h*.36)
	var centre:=Vector3(0,h*.30-radius*.44,-1.92)
	rainbow.global_transform=g.camera.global_transform*Transform3D(Basis.from_scale(Vector3(radius,radius*.57,1.)),centre)
	var opacity:=.67*smoothstep(0.,2.8,rainbow_time)*smoothstep(0.,1.4,14.-rainbow_time)
	rainbow.material_override.albedo_color=Color(1.,1.,1.,opacity)
