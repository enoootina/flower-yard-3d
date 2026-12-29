extends Node
## A disposable farm benchmarks the actual renderer and save path on the device.
var farm
var label:=Label.new()
var done:=false
var quick_result:=""
var start_size:=Vector2i.ZERO
var start:int
var previous:int
var write_ms:=0.
var frame_ms:Array[float]=[]
func _ready()->void:
	farm=load("res://scenes/garden.tscn").instantiate()
	farm.persist_trade=false
	add_child(farm)
	var m=farm.market
	m.campaign.sector=4
	m.campaign.level=6
	m.campaign.free=true
	m.campaign.structures={"hive":true,"kettle":true,"perfume":true}
	m.campaign.fountain=3
	m.florist=true
	m.jam=true
	m.refresh_facilities()
	m.apply_sector()
	for k in m.shops.size():
		m.shops[k].width=3
		if not m.shops[k].open:
			m.shops[k].open=true
			m.open_booth(k)
		else:m.mark_queue(k)
	for i in 144:m.client_spawn(true)
	for i in 6:
		m.hire("porter")
		m.hire("gatherer")
	for guest in m.visitors:guest.vip=false;guest.patience=0.
	m.spawn_clock=1000.
	farm.player.position=Vector3(4,0,6)
	farm.controls.get_parent().hide()
	farm.controls.set_process_input(false)
	m.region_menu.set_process(false)
	var overlay:=CanvasLayer.new()
	add_child(overlay)
	var rows:=VBoxContainer.new()
	overlay.add_child(rows)
	rows.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	rows.offset_top=90
	rows.offset_left=-360
	rows.offset_right=360
	rows.add_child(label)
	label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size",29)
	label.text="Тест · 144 покупателя · 12 работников"
	var back:=Button.new()
	rows.add_child(back)
	back.text="Вернуться на свою ферму"
	back.custom_minimum_size.y=74
	back.pressed.connect(func():get_tree().change_scene_to_file("res://scenes/garden.tscn"))
	start_size=DisplayServer.window_get_size()
	start=Time.get_ticks_usec()
	previous=start

func _process(_dt:float)->void:
	if done:return
	var now:=Time.get_ticks_usec()
	var elapsed:=(now-start)/1000000.
	if farm.market.visitors.size()<144 and farm.market.client_spawn(true):
		var guest=farm.market.visitors.back()
		guest.vip=false
		guest.patience=0.
	if elapsed>2. and (elapsed<11. or elapsed>=890.):frame_ms.append((now-previous)/1000.)
	previous=now
	if elapsed>5. and write_ms==0.:
		var m=farm.market
		m.save_path="user://benchmark-farm.tmp.cfg"
		m.saving=true
		var t:=Time.get_ticks_usec()
		m.save_game()
		write_ms=maxf(.001,(Time.get_ticks_usec()-t)/1000.)
		m.saving=false
		DirAccess.remove_absolute(m.save_path)
	if DisplayServer.window_get_size()!=start_size:
		start_size=DisplayServer.window_get_size()
		start=now
		write_ms=0.
		quick_result=""
		frame_ms.clear()
		return
	if frame_ms.size()<2 or (elapsed<10. if quick_result.is_empty() else elapsed<900.):return
	done=not quick_result.is_empty()
	frame_ms.sort()
	var median:=frame_ms[frame_ms.size()/2]
	label.text="%s · %s\n%.1f FPS (медиана) · p95 %.1f мс\nСохранение %.1f мс"%[OS.get_model_name(),DisplayServer.window_get_size(),1000./maxf(.01,median),frame_ms[floori((frame_ms.size()-1)*.95)],write_ms]
	var result:=label.text
	if not done:
		quick_result=result
		label.text+="\nДля прогретого замера оставьте тест на 15 мин."
		frame_ms.clear()
	else:label.text=quick_result+"\nЧерез 15 мин:\n"+result
	print(label.text)
