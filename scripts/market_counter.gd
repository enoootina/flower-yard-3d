extends Node3D
const District=preload("res://scripts/district_art.gd")
## Children are unsold units only. Once sold, the very same models leave the tray.
const Art=preload("res://scripts/market_art.gd")
const Models=preload("res://scripts/procedural_meshes.gd")
const Produce=preload("res://scripts/produce.gd")
var kind:=0
var restock_pause:=0.0
static var bouquet:Mesh
func sync(count:int,arrival:bool,customer:Node3D=null)->void:
	while get_child_count()<count:
		var i:=get_child_count()
		var item:=display_item()
		var layer:=floori(i/5.)
		var column:int=[2,0,4,1,3][i%5]
		var target:=Vector3((column-2)*.245,.045+.13*layer,.27-layer*.19)
		var size:=1.03 if kind<3 else .72
		if kind<=3 and District.region_of(self)==0:item.rotation=Vector3(-.54,(i%5-2)*.075+.13,0)
		if kind==3:
			target=Vector3((column-2)*.245,.045+layer*.13,.24-layer*.19)
		elif kind>3:target=Vector3((column-2)*.245,.025+.13*layer,.24-layer*.19)
		if i>=10 and get_meta("sidecase",false):
			target=Vector3(-1.10+((i-10)%3-1)*.19,-.066,.18-floori((i-10)/3.)*.28)
		if kind>=4:
			var contact:=Art.new()
			contact.shape("round",Vector3.ZERO,Vector3(.28,.011,.23),Color("#76694d"))
			Models.instance(item,contact.finish())
		item.position=target
		item.scale=Vector3.ONE*size
		if arrival and has_meta("arrival_origin"):
			var origin:Vector3=to_local(get_meta("arrival_origin"))
			remove_meta("arrival_origin")
			item.position=origin
			item.rotation.x=0.
			var flight:=item.create_tween()
			flight.tween_method(func(t:float):
				item.position=origin.lerp(target,t)+Vector3.UP*.47*sin(t*PI)
				if kind<=3 and District.region_of(self)==0:item.rotation.x=-.54*t,0.,1.,.26)
			flight.tween_property(item,"rotation:z",.085 if kind>=4 else -.12,.085)
			flight.tween_property(item,"rotation:z",0.,.16)
			item.set_meta("entry",flight)
		elif arrival:
			item.position+=Vector3(0,.27,-.28)
			item.scale*=.64
			var entry:=item.create_tween().set_parallel(true)
			entry.tween_property(item,"position",target,.24).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			entry.tween_property(item,"scale",Vector3.ONE*size,.24)
			item.set_meta("entry",entry)
	if customer:restock_pause=.90
	var delay:=0.
	while get_child_count()>count:
		var item:=get_child(-1) as Node3D
		if item.has_meta("entry"):
			var entry:Tween=item.get_meta("entry")
			if entry:entry.kill()
		item.reparent(get_parent(),true)
		var start:=item.global_position
		# This tray is off-centre and can be rotated. Resolve the buyer's
		# actual queue mark in tray space before routing the sale.
		var side:=clampf(to_local(customer.global_position).x,-.74,1.00) if customer else 0.
		var counter_edge:=to_global(Vector3(side,.28,.64))
		var receiver:WeakRef=weakref(customer) if customer else null
		var flight:=item.create_tween()
		flight.tween_interval(.12+delay)
		flight.tween_method(func(t:float):
			var buyer:Node3D=receiver.get_ref() if receiver else null
			var end:Vector3=buyer.skin.shopping_hand.global_position if buyer else start+Vector3.UP*.13
			var handoff:=smoothstep(.41,1.,t)
			var picked:=start.lerp(counter_edge,smoothstep(0.,.39,t))
			item.global_position=picked.lerp(end,handoff)+Vector3.UP*(.20*sin(PI*handoff)+.12*sin(PI*t))
			item.scale=Vector3.ONE*lerpf(.98,.65 if buyer and buyer.order>1 else .90,handoff)
			item.rotation.z=lerpf(0.,-.33,handoff),0.,1.,.56)
		flight.tween_callback(func():
			var buyer:Node3D=receiver.get_ref() if receiver else null
			if is_instance_valid(buyer):buyer.receive_item(item)
			else:item.queue_free())
		delay+=.036

func display_item()->Node3D:
	if District.region_of(self)>0:return Models.instance(self,District.goods(self,kind))
	if kind<3:return Models.instance(self,Art.model("sheaf%d"%kind))
	if kind==3:
		if not bouquet:
			var art:=Art.new()
			for i in 3:
				var x:=(i-1)*.08
				art.shape("post",Vector3(x*.5,.23,0),Vector3(.028,.47,.028),Color("#468556"),Vector3(0,0,-x))
				art.flower_head(i,Vector3(x,.46,.046*(i%2)),.42)
			art.shape("post",Vector3.UP*.19,Vector3(.18,.06,.12),Color("#ffce88"))
			bouquet=art.finish()
		return Models.instance(self,bouquet)
	return Produce.place(self,kind)
