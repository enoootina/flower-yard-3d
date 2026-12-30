extends RefCounted
## Screen-space priority for farm labels. Keep the underlying game signals,
## stock and touch regions independent of whether a label fits this frame.
var taken:Array[Rect2]=[]
var usable:=Rect2()
var unit:=1.
var cam:Camera3D
var visible_boxes:Array[Rect2]=[]

func reserve(control:Control)->void:
	if is_instance_valid(control) and control.is_visible_in_tree():
		taken.append(control.get_global_rect().grow(6.))

func box(at:Vector3,span:Vector2)->Rect2:
	var s:=span*unit
	return Rect2(cam.unproject_position(at)-s*.5,s)

func fits(rect:Rect2)->bool:
	if not usable.encloses(rect):return false
	for other in taken:
		if rect.intersects(other):return false
	taken.append(rect.grow(6.))
	visible_boxes.append(rect)
	return true

func face(plate:Sprite3D)->Rect2:
	return box(plate.global_position,Vector2(3.6*plate.scale.x,1.28*plate.scale.y))

func fixed(plate)->void:
	if not plate.visible:return
	plate.visible=fits(face(plate))
	plate.lettering.visible=plate.visible

func pad_group(pad,eligible:bool)->void:
	if eligible:
		var whole:=Rect2()
		for item in pad.signs:
			if item is Sprite3D:
				var sub:=face(item)
				whole=whole.merge(sub) if whole.has_area() else sub
		eligible=whole.has_area() and fits(whole)
	for item in pad.signs:
		if item.visible!=eligible:item.visible=eligible

func display(g)->void:
	var m=g.market
	var hud=g.controls
	if not m or not m.truck_sign or g.has_meta("filming"):return
	cam=g.camera
	var screen:Rect2=cam.get_viewport().get_visible_rect()
	unit=screen.size.y/cam.size
	var c=m.campaign
	var all_labels:bool=c.profile.get("labels",false)
	var guide=g.first17
	var top:=196.
	if hud.depot_near or not hud.pad_title.is_empty() or c.rare_hold>0. or c.boost>0.:top=284.
	if c.rush_left>0.:top+=58.
	if g.machines.active!="":top=maxf(450.,top)
	usable=screen.grow_individual(-10.-hud.inset.x,-top-hud.inset.y,-10.-hud.end_inset.x,-139.-hud.end_inset.y)
	taken.clear()
	visible_boxes.clear()
	for ctl in [guide.banner,g.estate.mini,g.book.launch,g.book.upgrades,g.book.reset,g.book.tray,g.pause_menu.pause_key,g.expansion.nav.bell,m.life.help_button,m.life.day_button,m.daylife.context]:
		reserve(ctl)
	var player:Vector3=g.player.global_position
	taken.append(box(player+Vector3.UP*1.12,Vector2(.94,1.44)))
	# Only the first customer at a counter shows a product request. Leave the
	# order visible and suppress lower priority price tags behind it.
	for shop in m.shops:
		if not shop.open:continue
		for lane in shop.lanes:
			if lane.is_empty():continue
			var guest=lane.front()
			if is_instance_valid(guest) and guest.bubble.visible:
				taken.append(box(guest.bubble.global_position,guest.bubble.mesh.size))
	if m.truck_sign.visible:
		var board:Sprite3D=m.truck_sign.get_meta("board")
		var delivery:bool=m.daylife.towing or player.distance_squared_to(m.loading_point())<24. or c.focus.distance_squared_to(m.loading_point())<6.
		var show:bool=(all_labels or delivery) and fits(face(board))
		m.truck_sign.visible=show
		board.visible=show
	# Do not show three workshop recipes at once if their work radii overlap.
	var chosen:=""
	var distance:=10.24
	for id in m.readouts:
		if not m.workshop_built(id):continue
		var cost:=player.distance_squared_to(m.workshop_location(id))
		if cost<distance:
			distance=cost
			chosen=id
	for id in m.readouts:
		var plate=m.readouts[id]
		plate.visible=id==chosen and fits(face(plate))
		plate.lettering.visible=plate.visible
		if id=="perfume" and m.bottle_badge:m.bottle_badge.visible=plate.visible and m.bottle_time>0.
	if m.pads.has("gate") and m.pads.gate.visible:pad_group(m.pads.gate,m.pads.gate.wants_signs25)
	var near=m.nearest_pad
	if is_instance_valid(near) and near.visible and near.code!="gate":
		var pinned:bool=c.focus.is_equal_approx(near.position) or guide.shown_target.is_equal_approx(near.position) and guide.banner.visible
		var extra:bool=near.code.begins_with("lane") or near.code.begins_with("seller")
		var close:bool=player.distance_squared_to(near.position)<(2.56 if extra else 6.25)
		pad_group(near,near.wants_signs25 and (pinned or close or all_labels))
	fixed(m.treasury.signboard)
	fixed(m.depot_plate)
	if m.daylife.board.visible:m.daylife.board.visible=fits(box(m.daylife.board.global_position,Vector2(3.4,.56)))
