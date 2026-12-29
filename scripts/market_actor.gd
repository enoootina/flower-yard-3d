extends Node3D
const District=preload("res://scripts/district_art.gd")
const Visual=preload("res://scripts/character_visual.gd")
const CAPACITY:=8
var cart:=false
var cart_view:Node3D
var delivering:=false
var outfit:=-1
var role: String
var skin:=Visual.new()
var nav:=NavigationAgent3D.new()
var badge:=Label3D.new()
var bubble:=MeshInstance3D.new()
var paper:=StandardMaterial3D.new()
var target:=Vector3.INF
var bag:Array=[]
var actions:=0
var rest:=""
var cooldown:=0.0
var job:Dictionary={}
var shop_id:=-1
var lane:=0
var order:=1
var leaving:=false
var entry_step:=0
var exit_step:=0
var patience:=0.
var vip:=false:
	set(value):
		vip=value
		if role=="customer":skin.vip_attire(value)
static var paper_bag:Mesh
var order_fill:MeshInstance3D
var order_view:MeshInstance3D
var parcel:Node3D
var purchased:=false
var turn:=0
var pack:=Node3D.new()
var pack_key:=""
func setup(job_role:String,at:Vector3,saved_outfit:=-1) -> void:
	role=job_role
	position=at
	add_child(skin)
	if role=="customer":
		outfit=saved_outfit if saved_outfit>=0 and saved_outfit<Visual.CUSTOMER_COLORS.size() else randi_range(0,Visual.CUSTOMER_COLORS.size()-1)
	skin.dress(role,outfit)
	add_child(nav)
	nav.path_desired_distance=.17
	nav.target_desired_distance=.15
	nav.path_postprocessing=NavigationPathQueryParameters3D.PATH_POSTPROCESSING_CORRIDORFUNNEL
	add_child(badge)
	badge.position.y=2.08
	badge.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	badge.pixel_size=.007
	badge.outline_size=9
	badge.outline_modulate=Color("#554451")
	badge.visible=false
	var card:=QuadMesh.new()
	card.size=Vector2(1.58,.60)
	paper.albedo_texture=preload("res://art/trade_bubble.svg")
	paper.billboard_mode=BaseMaterial3D.BILLBOARD_ENABLED
	paper.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	paper.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	paper.render_priority=1
	card.material=paper
	bubble.mesh=card
	bubble.position.y=2.04
	bubble.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	badge.render_priority=2
	badge.font_size=48
	badge.pixel_size=.005
	add_child(bubble)
	bubble.hide()
	skin.add_child(pack)
	pack.position=Vector3(0,.49,-.56)
	if role in ["gatherer","porter"]:
		var basket:=preload("res://scripts/market_art.gd").model("basket")
		preload("res://scripts/procedural_meshes.gd").instance(skin,basket,Vector3(0,.49,-.56))

var idle_time:=0.
func wait_in_line(index:int,dt:float)->void:
	idle_time+=dt
	var beat:=fmod(idle_time+outfit*.9,6.8)
	var glance:=.42*sin(PI*clampf((beat-1.2)/2.2,0.,1.))
	rotation.y=lerp_angle(rotation.y,PI+glance*(1. if index%2 else -.65),1.-exp(-4.*dt))
	skin.rotation.z=.022*sin(idle_time*1.6+outfit)
	if index==0 and beat<dt:skin.action(&"Interact")

func walk(goal:Vector3,dt:float,speed:float) -> bool:
	if position.distance_to(goal)<.23:
		if role!="customer":position=get_parent().routes.separated_step(self,position,dt)
		skin.locomotion(0)
		return true
	if NavigationServer3D.map_get_iteration_id(nav.get_navigation_map())==0: return false
	if not target.is_finite() or target.distance_squared_to(goal)>.015:
		target=goal
		nav.target_position=goal
	skin.rotation.z=lerpf(skin.rotation.z,0.,minf(1.,dt*7.))
	var next:=nav.get_next_path_position()
	var step:=next-position
	if step.length()>.012:
		position=get_parent().routes.separated_step(self,position.move_toward(next,dt*speed),dt)
		rotation.y=lerp_angle(rotation.y,atan2(step.x,step.z),1-exp(-11*dt))
		skin.locomotion(speed/3.)
	else: skin.locomotion(0)
	return position.distance_to(goal)<.23

func order_goods(k:int,stock:int)->void:
	var cam:=get_viewport().get_camera_3d()
	if not cam:return
	if not order_view:
		order_view=MeshInstance3D.new()
		order_view.mesh=District.goods(self,k)
		add_child(order_view)
		order_view.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var rail:=QuadMesh.new()
		rail.size=Vector2(1.02,.067)
		var ink:=StandardMaterial3D.new()
		ink.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		ink.albedo_color=Color("#419970")
		rail.material=ink
		order_fill=MeshInstance3D.new()
		order_fill.mesh=rail
		order_fill.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(order_fill)
	var fill:=clampf(float(stock)/maxi(1,order),0.,1.)
	order_fill.visible=fill>0.
	order_fill.global_basis=cam.global_basis * Basis.from_scale(Vector3(maxf(.01,fill),1,1))
	order_fill.global_position=global_position+Vector3.UP*2.08+cam.global_basis.x*(fill-1.)*.51-cam.global_basis.y*.17+cam.global_basis.z*.18
	order_view.show()
	order_view.global_position=global_position+Vector3.UP*2.08-cam.global_basis.x*.45+cam.global_basis.z*.38
	order_view.global_basis=Basis.IDENTITY.scaled(Vector3.ONE*1.1)

func tag(value:String,tint:Color) -> void:
	if order_view and value.is_empty():
		order_view.hide()
		order_fill.hide()
	if value==badge.text and badge.visible==not value.is_empty():return
	badge.text=value
	bubble.visible=not value.is_empty()
	paper.albedo_color=Color("#b099fc") if value=="Zzz!" else Color.WHITE
	badge.modulate=tint.darkened(.44) if role=="customer" else Color.WHITE
	badge.outline_size=2 if role=="customer" else 7
	badge.outline_modulate=Color("#fff7dd") if role=="customer" else Color("#675198")
	badge.visible=not value.is_empty()

func carry_purchase(kind:int)->void:
	if purchased:return
	purchased=true
	if not paper_bag:
		var bag:=preload("res://scripts/market_art.gd").new()
		bag.slab(Vector3(0,.18,0),.35,.27,.30,.055,Color("#f7d8a2"),Color("#bd8352"))
		for x in [-.10,.10]:
			bag.shape("post",Vector3(x,.23,0),Vector3(.026,.15,.026),Color("#855638"))
		bag.shape("box",Vector3(0,.30,0),Vector3(.22,.03,.03),Color("#855638"))
		paper_bag=bag.finish()
	parcel=preload("res://scripts/procedural_meshes.gd").instance(skin,paper_bag,Vector3(.40,.54,.16))
	if kind<=3:
		parcel.mesh=District.goods(self,kind,true)
		parcel.rotation.z=-.49
	elif kind==7:
		var box:=preload("res://scripts/market_art.gd").new()
		box.slab(Vector3.UP*.14,.38,.29,.26,.04,Color("#99799e"),Color("#765975"))
		box.shape("box",Vector3.UP*.28,Vector3(.06,.018,.30),Color("#efc888"))
		parcel.mesh=box.finish()
	parcel.scale=Vector3.ONE*.01
	var receive:=parcel.create_tween()
	receive.tween_interval(.24)
	receive.tween_property(parcel,"scale",Vector3.ONE,.14).set_trans(Tween.TRANS_SINE)
	if kind<=3 or kind==7:return
	var item:=District.goods(self,kind,kind<3)
	preload("res://scripts/procedural_meshes.gd").instance(parcel,item,Vector3(0,.13,.015)).rotation.z=-.18

func admire_purchase()->void:
	if not parcel:return
	skin.locomotion(0.)
	skin.action(&"Interact")
	var home:=parcel.position
	var t:=parcel.create_tween()
	t.tween_property(parcel,"position",Vector3(.24,1.03,.30),.30).set_trans(Tween.TRANS_SINE)
	t.tween_interval(.47)
	t.tween_property(parcel,"position",home,.32).set_trans(Tween.TRANS_SINE)
