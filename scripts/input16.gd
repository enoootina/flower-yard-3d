extends RefCounted
## Track one long press until the same finger lifts. The existing navigation
## graph and the farmer's regular gather radius still decide every pickup.
const ZOOMS:=[.84,1.,1.14,1.29]
const MODES:=["Вблизи","Обычная","Дальше","Панорама"]
const HEIGHTS:=["Внизу","Выше","Ещё выше","Вверху зоны"]
const SLOTS:=68
var g
var m
var hud
var nav
var ui
var pref:Dictionary
var trail:=MultiMeshInstance3D.new()
var marks:=PackedVector3Array()
var clock:=0.
var picking:=-1
var chosen
var anchor:=Vector3.ZERO
var finger:=-1
var layout:=""
var reflow_frames:=0

func setup(game)->void:
	g=game
	m=g.market
	hud=g.controls
	ui=m.region_menu
	nav=g.expansion.nav
	if not g.edition.shared.get("controls") is Dictionary:g.edition.shared.controls={}
	pref=g.edition.shared.controls
	pref.merge({"zoom":1,"line":true,"pick":true,"phone":[0,0,false],"wide":[0,0,false]})
	pref.zoom=clampi(pref.zoom,0,3) if pref.zoom is int else 1
	for option in ["line","pick"]:
		if not pref[option] is bool:pref[option]=true
	for key in ["phone","wide"]:
		if not pref[key] is Array or pref[key].size()!=3:pref[key]=[0,0,false]
		for i in 2:
			pref[key][i]=clampi(pref[key][i],0,3) if pref[key][i] is int else 0
		if not pref[key][2] is bool:pref[key][2]=false
	var dots:=MultiMesh.new()
	dots.transform_format=MultiMesh.TRANSFORM_3D
	var mat:=StandardMaterial3D.new()
	mat.albedo_color=Color("#ffeb88")
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	var disk:=CylinderMesh.new()
	disk.top_radius=.105
	disk.bottom_radius=.117
	disk.height=.035
	disk.radial_segments=9
	disk.rings=0
	disk.material=mat
	dots.mesh=disk
	dots.instance_count=SLOTS
	dots.visible_instance_count=0
	trail.multimesh=dots
	trail.name="GroundRoute"
	trail.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	trail.hide()
	g.add_child(trail)
	hud.get_viewport().size_changed.connect(arrange,CONNECT_DEFERRED)
	arrange()
func zoom()->float:return ZOOMS[clampi(int(pref.get("zoom",1)),0,3)]
func profile()->String:
	var sz:Vector2=g.get_viewport().get_visible_rect().size
	return "wide" if sz.x>.76*sz.y else "phone"
func arrange()->void:
	if not is_instance_valid(hud) or not hud.is_inside_tree():return
	layout=profile()
	var a:Array=pref[layout]
	for i in 2:
		var b:Control=ui.nav if i==0 else hud.toggle
		var right:=i==int(bool(a[2]))
		var edge:float=(24.+hud.end_inset.x) if right else (28.+hud.inset.x)
		var dy:float=hud.end_inset.y+clampi(a[i],0,3)*105.
		var width:=226. if i==0 else 222.
		b.grow_vertical=Control.GROW_DIRECTION_BEGIN
		b.anchor_left=1. if right else 0.
		b.anchor_right=b.anchor_left
		b.offset_left=-(edge+width) if right else edge
		b.offset_right=-edge if right else edge+width
		b.offset_top=-(126. if i==0 else 124.)-dy
		b.offset_bottom=-40.-dy
	reflow_frames=6
	pin_to_edge()
	if ui.modal.visible and ui.page=="Расположение кнопок":ui.rebuild()
func pin_to_edge()->void:
	# Godot 4.3 may resize the canvas and reflow a parent's minimum
	# height in separate frames on rotation. Anchor the actual final
	# button rectangles to the usable bottom edge of the viewport.
	var bottom:float=hud.get_viewport_rect().end.y-hud.end_inset.y-40.
	var saved:Array=pref[layout]
	for i in 2:
		var b:Control=ui.nav if i==0 else hud.toggle
		var delta:float=bottom-clampi(saved[i],0,3)*105.-b.get_global_rect().end.y
		if absf(delta)>.05:b.position.y+=delta
func apply()->void:
	m.save_game()
	arrange()
	if ui.modal.visible and ui.page!="Расположение кнопок":ui.rebuild()
func change(key:String)->void:
	if key=="zoom":
		pref.zoom=(int(pref.zoom)+1)%4
		g.book.reset_view()
	else:pref[key]=not pref[key]
	apply()
func reset()->void:
	pref[profile()]=[0,0,false]
	apply()
func nudge(i:int)->void:
	var v:Array=pref[profile()]
	if i==2:v[2]=not v[2]
	else:v[i]=(int(v[i])+1)%4
	apply()
func preview_input(e:InputEvent,i:int,node:Control)->void:
	# Android also emulates a mouse. One owner per gesture prevents adding
	# both drag deltas or applying the same release to a rebuilt preview.
	var touch:=e is InputEventScreenDrag or e is InputEventScreenTouch
	if not touch and not (e is InputEventMouseButton or e is InputEventMouseMotion):return
	if e is InputEventMouseButton and e.button_index!=MOUSE_BUTTON_LEFT:return
	var id:int=e.index if touch else -2
	var click:=e is InputEventScreenTouch or e is InputEventMouseButton
	if click and e.pressed:
		if not node.has_meta("owner16"):
			node.set_meta("owner16",id)
			node.set_meta("grab16",e.position)
		return
	if node.get_meta("owner16",-1)!=id:return
	if not click:
		var pos:Vector2=node.position+e.position-node.get_meta("grab16")
		node.position=pos.clamp(Vector2(5,6),Vector2(node.get_parent().size.x-node.size.x-5.,216.))
		return
	node.remove_meta("owner16")
	var v:Array=pref[profile()]
	v[i]=clampi(roundi((216.-node.position.y)/69.),0,3)
	v[2]=(node.position.x+node.size.x*.5<node.get_parent().size.x*.5) if i==0 else (node.position.x+node.size.x*.5>=node.get_parent().size.x*.5)
	apply()
func panel(host,page:String)->void:
	if page=="Камера и сбор":
		host.info("Обзор и сбор",31)
		host.button(host.body,"Камера   ·   "+MODES[clampi(int(pref.zoom),0,3)],change.bind("zoom"))
		for item in [["pick","Сбор при удержании"],["line","Цепочка меток пути"]]:
			host.button(host.body,item[1]+"   ·   "+("Вкл" if pref[item[0]] else "Выкл"),change.bind(item[0]))
		host.info("Зажмите цветок на полсекунды. Герой соберёт созревшие цветы этого сорта поблизости. Отпустите палец или сдвиньте джойстик, чтобы остановиться.",25)
		host.button(host.body,"Расположение кнопок",host.show_page.bind("Расположение кнопок"))
		host.button(host.body,"Моя тележка   ·   Настроить подбор",host.show_page.bind("Моя тележка"))
		return
	host.info("Кнопки   ·   "+("Широкий экран" if profile()=="wide" else "Узкий экран"),30)
	host.info("Перетяните кнопки на схеме или меняйте их высоту ниже. Для раскрытого экрана расположение сохраняется отдельно.",24)
	var box:=Panel.new()
	box.custom_minimum_size.y=294.
	host.body.add_child(box)
	var a:Array=pref[profile()]
	for i in 2:
		var b:=Label.new()
		box.add_child(b)
		var style:=StyleBoxFlat.new()
		style.bg_color=Color("#208065") if i==0 else Color("#926137")
		style.set_corner_radius_all(20)
		b.add_theme_stylebox_override("normal",style)
		b.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		b.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
		b.size=Vector2(198,65)
		b.add_theme_font_size_override("font_size",26)
		b.text=["Меню","Бригада"][i]
		b.mouse_filter=Control.MOUSE_FILTER_STOP
		var right:=i==int(bool(a[2]))
		b.anchor_left=1. if right else 0.
		b.anchor_right=b.anchor_left
		b.offset_left=-211. if right else 13.
		b.offset_right=-13. if right else 211.
		b.offset_top=216.-69.*int(a[i])
		b.offset_bottom=b.offset_top+65.
		b.add_to_group("layout_drag")
		b.gui_input.connect(preview_input.bind(i,b))
		host.button(host.body,b.text+"   ·   "+HEIGHTS[clampi(int(a[i]),0,3)],nudge.bind(i))
	host.button(host.body,"Поменять стороны",nudge.bind(2))
	host.button(host.body,"Вернуть исходное положение",reset)
func farm()->bool:
	return not g.expansion.world.active and not g.estate.inside and g.estate.chosen<0 and g.valley.zone<0 and not g.voyage.active and not g.book.gesture and not g.book.open and not hud.modal_open() and not m.daylife.towing and g.machines.active==""
func ripe(b)->bool:return b.visible and not b.infested and b.age>=b.REGROW and not m.protected_patch(b)
func begin_harvest(pt:Vector2)->bool:
	if not pref.pick or not farm() or hud.finger==-1 or hud.offset.length()>19.:return false
	var limit:=maxf(44.,float(g.get_viewport().get_visible_rect().size.y)/g.camera.size*1.03)
	var target
	for b in g.bushes:
		if not ripe(b):continue
		var dist:float=g.camera.unproject_position(b.global_position+Vector3.UP*.56).distance_to(pt)
		if dist<limit:
			limit=dist
			target=b
	if not target:return false
	nav.stop()
	if g.player.bundles.size()>=g.player.CAPACITY:
		m.campaign.announce("Корзина полна   ·   Отнесите цветы на склад")
		return true
	picking=target.kind
	finger=hud.finger
	anchor=target.position
	choose()
	return true
func cancel()->void:
	if picking>=0:nav.stop()
	picking=-1
	chosen=null
	finger=-1
func choose()->void:
	var best:=INF
	chosen=null
	for b in g.bushes:
		if b.kind!=picking or not ripe(b) or b.position.distance_squared_to(anchor)>49.:continue
		var score:float=b.position.distance_squared_to(g.player.position)+.28*b.position.distance_squared_to(anchor)
		if score<best:
			best=score
			chosen=b
	if not chosen:
		cancel()
		return
	nav.stop()
	nav.target=chosen.position
	nav.refresh=0.
	nav.prev=g.player.position
func harvest_input()->void:
	# Resolve release and manual input before the navigation step. Use a
	# fixed touch slop here, independent of the configured joystick radius.
	if picking<0:return
	if not pref.pick or not farm() or hud.finger!=finger or hud.offset.length()>19. or g.player.bundles.size()>=g.player.CAPACITY:
		var manual:Vector2=g.player.motion_input
		cancel()
		g.player.motion_input=manual
		return
	g.player.motion_input=Vector2.ZERO
	if not ripe(chosen):choose()
	elif not nav.target.is_finite() and chosen.position.distance_to(g.player.position)>1.45:cancel()

func tick(dt:float)->void:
	if reflow_frames>0:
		reflow_frames-=1
		pin_to_edge()
	var w=g.expansion.world
	if not pref.line or hud.modal_open() or g.has_meta("filming") or (w.path.is_empty() if w.active else not nav.target.is_finite()):
		if not marks.is_empty():
			marks.clear()
			trail.multimesh.visible_instance_count=0
			trail.hide()
		clock=0.
		return
	clock-=dt
	if clock>0.:return
	clock=.075
	var pts:=PackedVector3Array()
	if w.active:
		for v in w.path:pts.append(w.ORIGIN+Vector3(v.x,0,v.y))
	else:
		for i in range(nav.ptr,nav.route.size()):pts.append(nav.route[i])
	var a:Vector3=g.player.position
	var next:=.56
	marks.clear()
	for b in pts:
		b.y=a.y
		var distance:=a.distance_to(b)
		while next<distance and marks.size()<SLOTS:
			var q:Vector3=a.lerp(b,next/distance)
			q.y=.115
			marks.append(q)
			next+=.58
		next-=distance
		if marks.size()==SLOTS:break
		a=b
	# Districts are hundreds of metres from the farm. Anchor the batch to
	# its first point to keep the instance transforms small in every scene.
	if not marks.is_empty():
		trail.position=marks[0]
		for i in marks.size():
			trail.multimesh.set_instance_transform(i,Transform3D(Basis.IDENTITY,marks[i]-marks[0]))
	trail.multimesh.visible_instance_count=marks.size()
	trail.visible=not marks.is_empty()
