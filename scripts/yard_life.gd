extends Node3D
const District=preload("res://scripts/district_art.gd")
const Models=preload("res://scripts/procedural_meshes.gd")
const Art=preload("res://scripts/market_art.gd")
const Visual=preload("res://scripts/character_visual.gd")
const FAMILY_AT:=Vector3(-11.56,0,9.15)
const RAMP_AT:=Vector3(-9.85,0,-.52)
var market
var family_view:Node3D
var bins:={}
var lines:={}
var help_button:=Button.new()
var helping:=""
var help_time:=0.
var help_station:=""
var needs_release:=false
var day_button:=Button.new()
var display_clock:=0.

func setup(m)->void:
	market=m
	m.hud.add_child(help_button)
	help_button.text="Помочь · удерживать"
	help_button.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)
	help_button.offset_left=-325
	help_button.offset_right=-24
	help_button.offset_top=165
	help_button.offset_bottom=247
	help_button.add_theme_font_size_override("font_size",27)
	help_button.button_down.connect(func():
		if not needs_release and not help_station.is_empty():
			helping=help_station
			help_time=0.
			market.game.player.body.action(&"Interact"))
	help_button.button_up.connect(stop_help)
	help_button.hide()
	m.hud.add_child(day_button)
	day_button.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)
	day_button.offset_left=-325
	day_button.offset_right=-24
	day_button.offset_top=165
	day_button.offset_bottom=247
	day_button.text="Открыть склад"
	day_button.add_theme_font_size_override("font_size",27)
	day_button.pressed.connect(func():
		if at_festival():m.region_menu.show_page("Щит фестиваля")
		elif by_perfume():m.region_menu.show_page("Производство")
		else:m.region_menu.show_page("Запасы"))
	day_button.hide()

func by_perfume()->bool:return market.workshop_built("perfume") and market.game.player.position.distance_to(market.workshop_location("perfume"))<2.1

func at_festival()->bool:
	return market.campaign.level==6 and not market.campaign.free and market.game.player.position.distance_to(market.game.fountain_view.position+Vector3.BACK*2.9)<1.75

func stop_help()->void:
	helping=""
	help_time=0.
	needs_release=false

func active(id:String)->bool:
	match id:
		"mill":return market.crafting>=0 or market.inputs==[2,2]
		"jam":return market.jam_time>=0 or market.jam_input>=3
		"kettle":return market.campaign.comb>0 and market.campaign.available(0 if market.campaign.recipe==0 else 2,true)>0 and market.goods[5+market.campaign.recipe]<market.LIMIT[market.storage_tier]
		"perfume":return market.campaign.perfume_reserved or (market.daylife.amount(3)>0 and market.daylife.amount(6 if market.daylife.state.spicy else 5)>0 and market.goods[7]<market.LIMIT[market.storage_tier])
	return false

func tick(dt:float)->void:
	var c=market.campaign
	if not helping.is_empty():
		help_time+=dt
		if market.hud.modal_open() or market.game.player.position.distance_to(market.workshop_location(helping))>1.8:stop_help()
		elif help_time>=5.:
			helping=""
			needs_release=true
	for id in lines:
		var t:float=-1.
		var raw:int=0
		var finished:int=3
		match id:
			"mill":
				if market.crafting>=0:t=1.-market.crafting/2.
			"jam":
				raw=2
				finished=4
				if market.jam_time>=0:t=1.-market.jam_time/2.5
			"kettle":
				raw=8
				finished=5+c.recipe
				if c.industry_clocks[1]>0:t=c.industry_clocks[1]/2.5
			"perfume":
				raw=3
				finished=7
				if c.perfume_reserved:t=c.industry_clocks[2]/(4.5 if market.daylife.state.spicy else 3.)
		lines[id].follow(t,raw,finished)
	if c.level>=2:
		c.family_clock-=dt
		if c.family_clock<=0:
			if c.family_need.is_empty():
				var choices:=[[0,3],[1,3]]
				if market.jam:choices.append([1,4])
				if market.campaign.structures.has("kettle"):choices.append([3,5])
				if market.campaign.structures.has("perfume"):choices.append([5,7])
				var pair:Array=choices.pick_random()
				c.family_need={pair[0]:2,pair[1]:1}
				c.family_total=c.family_need.duplicate()
				c.family_clock=90.
			else:
				c.missed+=1
				c.family_need.clear()
				c.family_clock=75.
			market.dirty=true
		if not c.family_need.is_empty() and not family_view:family_arrives()
		if c.family_need.is_empty() and family_view:
			family_view.queue_free()
			family_view=null
	display_clock-=dt
	if display_clock>0:return
	display_clock=.2
	help_station=""
	for id in ["mill","jam","kettle","perfume"]:
		if not market.workshop_built(id):continue
		if not active(id) and short_material(id):
			c.idle[id]=float(c.idle.get(id,0.))+.2
		if market.game.player.position.distance_to(market.workshop_location(id))<1.6 and (active(id) or helping==id):help_station=id
		update_bins(id)
	day_button.visible=(market.hud.depot_near or at_festival() or by_perfume()) and not market.hud.modal_open()
	day_button.text="Щит фестиваля" if at_festival() else ("Резерв сырья" if by_perfume() else "Открыть склад")
	day_button.offset_top=254 if by_perfume() else 165
	day_button.offset_bottom=day_button.offset_top+82
	day_button.disabled=false
	help_button.visible=not help_station.is_empty() and not market.hud.modal_open()
	help_button.text=("Помогаю · %.1f с"%maxf(0.,5.-help_time)) if not helping.is_empty() else ("Отпусти кнопку" if needs_release else "Помочь · удерживать")
	if family_view:
		var parts:=PackedStringArray()
		for k in c.family_need:parts.append("%s × %d"%[market.TYPES[k],c.family_need[k]])
		family_view.get_node("Order").text="Семейный заказ · %d с\n"%ceili(c.family_clock)+" + ".join(parts)

func short_material(id:String)->bool:
	var c=market.campaign
	match id:
		"mill":return market.output<6 and (market.inputs[0]<2 or market.inputs[1]<2)
		"jam":return market.jam_output<6 and market.jam_input<3
		"kettle":return market.goods[5+c.recipe]<market.LIMIT[market.storage_tier]
		"perfume":return market.goods[7]<market.LIMIT[market.storage_tier]
	return false

func family_arrives()->void:
	family_view=Node3D.new()
	add_child(family_view)
	family_view.position=FAMILY_AT
	var art:=Art.new()
	art.slab(Vector3.UP*.61,.94,.76,.09,.16,Art.CREAM,Art.HONEY)
	art.shape("post",Vector3.UP*.32,Vector3(.16,.60,.16),Art.WALNUT)
	Models.instance(family_view,art.finish())
	for i in 2:
		var person:=Visual.new()
		family_view.add_child(person)
		person.dress("customer",i+2)
		person.scale=Vector3.ONE*(.78 if i else 1.)
		person.position=Vector3((i-.5)*1.3,0,.7)
		var end:=person.position
		person.position.z+=1.3
		person.rotation.y=PI
		person.locomotion(.65)
		var t:=person.create_tween()
		t.tween_property(person,"position",end,1.1)
		t.tween_callback(func():person.locomotion(0.))
	var label:Label3D=market.sign_at(FAMILY_AT+Vector3.UP*2.35,"",.0046)
	label.reparent(family_view,true)
	label.name="Order"

func deliver_family()->void:
	var c=market.campaign
	if c.family_need.is_empty() or market.game.player.position.distance_to(FAMILY_AT)>1.35:return
	for k in c.family_need.keys():
		if not market.game.player.unload(k,FAMILY_AT):continue
		c.family_need[k]-=1
		if c.family_need[k]<=0:c.family_need.erase(k)
		if c.family_need.is_empty():
			var base:=0
			for kind in c.family_total:base+=int(c.family_total[kind])*int(market.PRICES[kind])
			market.drop_cash(FAMILY_AT,2*base)
			c.family_clock=75.
			c.record_stat(1)
			c.family_total.clear()
		market.dirty=true
		return

func update_bins(id:String)->void:
	var c=market.campaign
	var kinds:Array
	var stock:Array
	var out_kind:int
	var out_count:int
	match id:
		"mill":
			kinds=[0,1];stock=market.inputs;out_kind=3;out_count=market.output
		"jam":
			kinds=[2];stock=[market.jam_input];out_kind=4;out_count=market.jam_output
		"kettle":
			kinds=[0 if c.recipe==0 else 2,8];stock=[mini(1,c.available(kinds[0],true)),mini(1,c.comb)];out_kind=5+c.recipe;out_count=mini(6,c.available(out_kind))
		_:
			kinds=[3,6 if market.daylife.state.spicy else 5];stock=[mini(1,market.daylife.amount(3)),mini(1,market.daylife.amount(kinds[1]))];out_kind=7;out_count=mini(6,c.available(7))
	if not lines.has(id):
		var line:=preload("res://scripts/packing_line.gd").new()
		add_child(line)
		line.position=market.workshop_location(id)+Vector3(0,0,.47)
		lines[id]=line
	if not bins.has(id):
		var rack:=Node3D.new()
		add_child(rack)
		rack.position=market.workshop_location(id)+Vector3(.34,.72,1.08)
		rack.rotation.y=.22
		var art:=Art.new()
		for x in [-.88,.88]:
			art.slab(Vector3(x,0,0),.95,.72,.080,.035,Art.HONEY,Art.WALNUT)
			for side in [-1,1]:art.shape("box",Vector3(x+side*.46,.07,0),Vector3(.04,.12,.72),Art.WALNUT)
			for dx in [-.20,.20]:art.shape("post",Vector3(x+dx,-.36,0),Vector3(.07,.72,.07),Art.WALNUT)
		if id=="perfume":
			art.shape("box",Vector3(.88,.09,-.30),Vector3(.86,.12,.08),Color("#ffe09a"))
		if id=="mill":
			art.shape("post",Vector3(-.84,.12,-.20),Vector3(.20,.20,.20),Art.CREAM)
		Models.instance(rack,art.finish())
		bins[id]=rack
	var rack:Node3D=bins[id]
	var signature:=str(kinds,stock,out_kind,out_count)
	if rack.get_meta("counts","")==signature:return
	rack.set_meta("counts",signature)
	while rack.get_child_count()>1:rack.get_child(-1).free()
	for i in kinds.size():
		for j in mini(stock[i],3):
			var k:int=kinds[i]
			var prop:=Models.instance(rack,District.goods(self,k,true))
			prop.scale=Vector3.ONE*.79
			prop.position=Vector3(-1.16+j*.22+i*.14,.06+i*.095,.16)
			if k<3:prop.rotation.x=-1.38
	for j in mini(out_count,6):
		var prop:=Models.instance(rack,District.goods(self,out_kind))
		prop.position=Vector3(.57+(j%3)*.30,.07,.17-floori(j/3.)*.30)
		prop.scale=Vector3.ONE*.97
