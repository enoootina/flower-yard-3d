extends "res://tests/startup.gd"
# Short optional walkthrough. A ring shows the touch point on the live game.
# Use the actual viewport, progression, pathfinding, inventory and shop prices.
var ring:=Panel.new()
var g
var guide
var m
var touches:=0
func touch(control:Button,pos:Vector2)->void:
	ring.position=pos-ring.size*.5
	ring.show()
	await settle(4)
	if not control.is_visible_in_tree() or not control.get_global_rect().has_point(pos):
		ring.hide()
		return
	for down in [true,false]:
		var e:=InputEventScreenTouch.new()
		e.pressed=down
		e.position=root.get_final_transform()*pos
		Input.parse_input_event(e)
		Input.flush_buffered_events()
		await process_frame
	touches+=1
	await settle(3)
	ring.hide()
	await settle(3)

func run()->void:
	seed(411)
	change_scene_to_file("res://scenes/title.tscn")
	await settle(12)
	var layer:=CanvasLayer.new()
	layer.layer=124
	root.add_child(layer)
	layer.add_child(ring)
	ring.mouse_filter=Control.MOUSE_FILTER_IGNORE
	ring.size=Vector2(96,96)
	var style:=StyleBoxFlat.new()
	style.bg_color=Color("#fff8cc47")
	style.border_color=Color("#fffdeb")
	style.set_border_width_all(7)
	style.set_corner_radius_all(48)
	style.shadow_color=Color("#45291885")
	style.shadow_size=6
	ring.add_theme_stylebox_override("panel",style)
	ring.hide()
	await settle(25)
	await touch(current_scene.play,current_scene.play.get_global_rect().get_center())
	await settle(18)
	g=current_scene
	m=g.market
	m.audio.set_enabled(false)
	guide=g.first17
	var last:=""
	var start:=Engine.get_process_frames()
	var before:int=m.money
	while Engine.get_process_frames()-start<24*43:
		await process_frame
		if m.campaign.sector>0:break
		if not guide.banner.is_visible_in_tree() or g.expansion.nav.target.is_finite() or guide.approach.is_finite():continue
		if guide.shown_target.is_finite() and g.player.position.distance_to(guide.shown_target)<.78:continue
		if guide.title.text!=last:
			last=guide.title.text
			print("Step ",Engine.get_process_frames()," ",last,"   wallet ",m.money," till ",m.treasury.amount)
		await settle(7)
		if guide.banner.is_visible_in_tree():await touch(guide.banner,guide.cta.get_global_rect().get_center())
	check(m.campaign.sold[0]>0 and m.shops[1].open and m.campaign.sector>0,"Reach second stall and open gate")
	await settle(23)
	var ui=m.region_menu
	await touch(ui.nav.get_child(0),ui.nav.get_child(0).get_global_rect().get_center())
	await settle(33)
	if ui.page=="Меню":
		var header:Button=ui.body.get_child(0)
		await touch(header,header.get_global_rect().get_center())
		await settle(53)
	check(ui.page=="Кампания","Finish on the current tasks")
	print("Touches ",touches," start ",before," now ",m.money," sales ",m.campaign.sold[0]," end frame ",Engine.get_process_frames())
	if not failures:print("PASS: live first sales, second shop and gate")
	m.saving=false
	current_scene=null
	g.free()
	if FileAccess.file_exists(path):DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	layer.free()
	quit(1 if failures else 0)
