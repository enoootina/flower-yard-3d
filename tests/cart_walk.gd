extends SceneTree
# Record actual controls and player movement on a disposable courier profile.
var g
var p
var d
var m
var elapsed:=0.
var arrived:=-1.
var event:=-1
var departure:Vector2
var first:=true
var axis:=Vector2.ZERO
var title
func _initialize():call_deferred("start")
func start():
	title=load("res://scenes/title.tscn").instantiate()
	title.file="user://tour-dry-%s.cfg"%OS.get_process_id()
	root.add_child(title)
	first=false
func shot(id:int)->void:
	event=id
	print("Shot ",id)
	match id:
		1:
			title.free()
			g=load("res://scenes/garden.tscn").instantiate()
			g.persist_trade=false
			g.set_meta("filming",true)
			root.add_child(g)
			m=g.market
			if DisplayServer.get_name()=="headless":m.audio.set_enabled(false)
			d=m.daylife
			p=g.player
			m.campaign.sector=4
			m.campaign.level=2
			m.money=3200
			m.refresh_pads()
			m.bought(m.pads.open2)
			m.apply_sector()
			m.region_menu.close()
			m.truck_pause=0.
			m.freight_clock=65.
			m.freight_goal=[8,4,0,0,0,0,0,0]
			d.ensure_cart()
			p.position=d.cart.position-Vector3.BACK*d.cart.OFFSET
			p.look.rotation.y=0.
			frame(13.8)
			m.region_menu.home()
		2:m.region_menu.show_page("Доставка")
		3:
			m.goods=[8,4,0,0,0,0,0,0]
			m.region_menu.show_page("Моя тележка")
		4:
			m.region_menu.close()
			m.goods=[8,4,0,0,0,0,0,0]
			p.position=d.cart.position-Vector3.BACK*d.cart.OFFSET
			d.towing=true
			var h:Vector3=p.position.direction_to(m.loading_point())
			departure=Vector2(h.x,h.z).rotated(p.camera_yaw)
			g.controls.get_parent().hide()
			frame(7.)
		5:
			print("Crates ",d.state.cart.size()," towing ",d.towing)
			if not d.towing or d.state.cart.size()!=12:quit(1)
			axis=departure*.72
		6:
			print("At dock ",p.position," / ",d.cart.position," / ",d.context.text)
			g.controls.get_parent().show()
			frame(11.9)
		7:
			d.interact()
			print("Unload ",m.loaded," remaining ",d.state.cart.size())
			if not d.state.cart.is_empty():quit(1)
		8:
			g.controls.get_parent().hide()
			frame(7.7)
			axis=Vector2.RIGHT.rotated(p.camera_yaw)*.76
		9:axis=Vector2.UP.rotated(p.camera_yaw)*.88
		10:
			axis=Vector2.ZERO
			g.controls.get_parent().show()
			frame(12.)
			g.pause_menu.pause()
		11:
			print("PASS: handcart tour, title, menu, loading, movement, unloading, pause")
			paused=false
			quit()
func frame(span:float)->void:
	g.set_meta("shot_size",span)
	g.camera.size=span
	g.focus=p.position+Vector3(0,.84,0)+p.look.global_basis.z*.46
	g.set_meta("shot_focus",g.focus)
	g.position_camera()
func _process(dt:float)->bool:
	if first:return false
	elapsed+=dt
	if event<0:shot(0)
	elif event==0 and elapsed>=2.4:shot(1)
	elif event==1 and elapsed>=4.8:shot(2)
	elif event==2 and elapsed>=6.8:shot(3)
	elif event==3 and elapsed>=9.1:shot(4)
	elif event==4 and elapsed>=11.4:shot(5)
	elif event==5:
		if d.can_unload_cart():
			axis=Vector2.ZERO
			arrived=elapsed
			shot(6)
		elif elapsed>19.:
			print("Did not arrive ",p.position,d.cart.position)
			quit(1)
	elif event==6 and elapsed>=arrived+1.6:shot(7)
	elif event==7 and elapsed>=arrived+3.1:shot(8)
	elif event==8 and elapsed>=arrived+4.0:shot(9)
	elif event==9 and elapsed>=arrived+5.6:shot(10)
	elif event==10 and elapsed>=arrived+7.5:shot(11)
	if event in [5,8,9]:
		g.set_meta("shot_focus",p.position+Vector3(0,.8,0)+p.look.global_basis.z*.50)
	for pair in [["ui_right",axis.x],["ui_left",-axis.x],["ui_down",axis.y],["ui_up",-axis.y]]:
		if pair[1]>.005:Input.action_press(pair[0],pair[1])
		else:Input.action_release(pair[0])
	return false
