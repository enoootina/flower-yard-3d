extends Node3D
const Art=preload("res://scripts/market_art.gd")
const Badge=preload("res://scripts/market_badge.gd")
const GATE_RADIUS:=.735
signal paid(pad)
var code:String
var price:int
var remaining:int
var hold:=0.0
var pulse:=0.0
var wait_exit:=false
var caption:Label3D
var object_label:Label3D
var emblem:MeshInstance3D
var meter:MeshInstance3D
var phase:=0.0
var signs:Array[Node3D]=[]
var wants_signs25:=false
var title:String
func setup(id:String,at:Vector3,label:String,cost:int) -> void:
	code=id
	position=at
	title=label
	price=cost
	remaining=cost
	if id=="gate":
		threshold()
		return
	if id.begins_with("open"):
		var stake:=Art.new()
		for i in 7:
			var a:=i*2.4
			stake.shape("round",Vector3(cos(a)*.24,.15,sin(a)*.14),Vector3(.44,.20,.27),Color("#68965b"),Vector3(0,-a,.2))
		stake.slab(Vector3.UP*.09,.86,.54,.08,.10,Color("#967454"),Art.WALNUT)
		Art.instance(self,stake.finish())
	else:Art.instance(self,Art.model("platform"))
	if id=="open1":
		var plan:=Art.new()
		for x in [-.53,.53]:
			plan.shape("post",Vector3(x,.41,-.26),Vector3(.055,.77,.055),Art.WALNUT)
		plan.slab(Vector3(0,.81,-.26),1.30,.42,.055,.05,Color("#ae9fc4"),Art.CREAM)
		Art.instance(self,plan.finish())
	var key:="cargo3"
	if id.begins_with("open"):key="cargo"+id.trim_prefix("open")
	elif id.begins_with("seller") or id.begins_with("hire_"):key="hat"
	elif id.begins_with("lane"):key="cart"
	elif id=="store":key="crate"
	elif id=="coffee":key="coffee"
	elif id=="jam":key="cargo4"
	elif id=="hive":key="cargo8"
	elif id=="kettle":key="cargo5"
	elif id=="perfume":key="cargo7"
	elif id=="fountain":key="fountain"
	emblem=Art.instance(self,Art.model(key),Vector3(0,.88,-.12))
	emblem.scale=Vector3.ONE*(.64 if key=="crate" else (2.1 if key.begins_with("cargo") and key!="cargo4" else 1.15))
	var nameplate:=Badge.new()
	var short_title:String={"store":"Склад","mill":"Флорист","jam":"Варенье","coffee":"Кофе","kettle":"Медоварня","perfume":"Парфюмерия","hive":"Пасека","fountain":"Фонтан"}.get(id,label)
	if id.begins_with("seller"):short_title="Продавец"
	if id.begins_with("lane"):short_title="Очередь"
	var ink:=minf(.225,2.50/maxi(1,short_title.length()))
	if id.begins_with("seller") or id.begins_with("lane"):
		# This is a recruit or lane cost, never the price of an item on display.
		var at_sign:=Vector3(.51,2.54,-.27) if id.begins_with("seller") else Vector3(0,1.91,-.12)
		nameplate.setup(self,at_sign,2.42,.46,short_title,ink)
		object_label=nameplate.lettering
		caption=object_label
		signs=[nameplate,object_label]
	else:
		nameplate.setup(self,Vector3(0,1.52,-.12),1.59,.34,short_title,ink)
		object_label=nameplate.lettering
		var badge:=Badge.new()
		badge.setup(self,Vector3(0,.42,.42),1.25,.48,"",.37)
		caption=badge.lettering
		signs=[nameplate,object_label,badge,caption]
	var bar:=Art.new()
	bar.slab(Vector3(.58,.015,0),1.16,.071,.025,.02,Art.CREAM,Art.HONEY)
	meter=Art.instance(self,bar.finish(),Vector3(-.58,.2,.40))
	meter.hide()
	refresh()

func threshold()->void:
	# A single inlaid compass on the paving, visible through the night.
	# Its arrow points physically east, including in the rotating photo view.
	var b:=Art.new()
	var pine:=Color("#146653")
	var rim:=Color("#e79c38")
	for i in 40:
		var u:=Vector3(cos(i*TAU/40.),0,sin(i*TAU/40.))
		var v:=Vector3(cos((i+1)*TAU/40.),0,sin((i+1)*TAU/40.))
		var centre:=Vector3.UP*.068
		b.triangle(centre,centre+u*.591,centre+v*.591,pine)
		for edge in [[.591,.628,Art.CREAM],[.628,.704,rim if i%2 else Art.HONEY],[.704,GATE_RADIUS,Art.WALNUT]]:
			b.triangle(centre+u*edge[0],centre+u*edge[1],centre+v*edge[1],edge[2])
			b.triangle(centre+u*edge[0],centre+v*edge[1],centre+v*edge[0],edge[2])
		var bottom:=Vector3.DOWN*.056
		b.triangle(centre+u*GATE_RADIUS,centre+u*GATE_RADIUS+bottom,centre+v*GATE_RADIUS+bottom,Art.WALNUT)
		b.triangle(centre+u*GATE_RADIUS,centre+v*GATE_RADIUS+bottom,centre+v*GATE_RADIUS,Art.WALNUT)
	var disc:=Art.instance(self,b.finish())
	disc.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var arrow:=Art.new()
	arrow.slab(Vector3(-.117,0,0),.55,.195,.015,.045,Art.CREAM,Art.HONEY)
	arrow.triangle(Vector3(.028,0,-.331),Vector3(.442,0,0),Vector3(.028,0,.331),Art.CREAM)
	emblem=Art.instance(self,arrow.finish(),Vector3.UP*.092)
	emblem.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for node in [disc,emblem]:
		var enamel:=Art.surface_material.duplicate() as StandardMaterial3D
		enamel.emission_enabled=true
		enamel.emission=Color("#ffdd86") if node==emblem else Color("#30765d")
		enamel.emission_energy_multiplier=.86 if node==emblem else .24
		node.material_override=enamel
	var plate:=Badge.new()
	plate.setup(self,Vector3(1.34,3.55,0),2.68,.46,"Новый участок",.246)
	signs=[plate,plate.lettering]
	caption=plate.lettering
	object_label=caption
	var strip:=Art.new()
	strip.slab(Vector3(.63,0,0),1.26,.105,.032,.048,Art.HONEY,Art.CREAM)
	meter=Art.instance(self,strip.finish(),Vector3(-.63,.118,.63))
	meter.hide()

func refresh() -> void:
	if code=="gate":return
	if code.begins_with("seller") or code.begins_with("lane"):
		caption.text=("Продавец" if code.begins_with("seller") else "Очередь")+" · "+str(remaining)
		caption.pixel_size=minf(.242,3.54/caption.text.length())/64.
	else:
		caption.text=str(remaining)
		caption.pixel_size=minf(.37,1.71/caption.text.length())/64.
func contains_feet(offset:Vector3)->bool:
	if code=="gate":return offset.x*offset.x+offset.z*offset.z<=GATE_RADIUS*GATE_RADIUS
	return absf(offset.x)<=.60 and absf(offset.z)<=.40

func tick(dt:float,player,market) -> void:
	var offset:Vector3=player.position-position
	# Stopping to unload must not start a purchase under the player's feet.
	if player.pushing:
		wants_signs25=false
		for sign_view in signs:sign_view.hide()
		hold=0.
		pulse=0.
		meter.hide()
		wait_exit=contains_feet(offset)
		return
	var detailed:bool=market.nearest_pad==self and offset.length_squared()<12.25 and not (market.freight_open() and market.truck_pause<=0 and player.position.distance_to(market.loading_point())<1.6)
	if code=="gate":
		var guide=market.game.first17
		var named:bool=is_instance_valid(guide.banner) and guide.banner.is_visible_in_tree() and guide.plan.kind=="gate"
		detailed=not market.game.has_meta("filming") and (not named or market.campaign.profile.get("labels",false))
	wants_signs25=detailed
	for sign_view in signs:sign_view.visible=detailed

	phase=fmod(phase+dt*2.,TAU)
	if code=="gate":
		emblem.position.x=0. if market.campaign.profile.get("calm",false) else .055*sin(phase*2.)
	else:
		emblem.position.y=(.27 if code.begins_with("open") else .88)+.044*sin(phase)
		emblem.rotation.y=.27*sin(phase*.5)
	if not contains_feet(offset):
		hold=0
		pulse=0
		wait_exit=false
	elif not wait_exit and player.motion_input.length()<.10:
		hold=minf(.45,hold+dt)
		if hold>=.45 and code=="gate":
			wait_exit=true
			paid.emit(self)
		elif hold>=.45 and market.money>0:
			pulse+=dt*maxf(100.,price/2.5)
			var payment:=mini(remaining,mini(market.money,int(pulse)))
			if payment>0:
				pulse-=payment
				remaining-=payment
				market.change_money(-payment)
				if remaining>0:refresh()
				if remaining==0:
					wait_exit=true
					paid.emit(self)
	else:
		hold=0
		pulse=0
	meter.visible=hold>0
	meter.scale.x=maxf(.001,hold/.45)
