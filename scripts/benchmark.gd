extends Node
## A disposable farm benchmarks the actual renderer and save path on the device.
const CUSTOMER_COUNT:=144
const STAFF_COUNT:=12
const QUICK_SECONDS:=10.
const WARM_SECONDS:=900.
const MIN_FRAMES:=4
var farm
var label:=Label.new()
var done:=false
var quick_result:=""
var warm_result:=""
var start_size:=Vector2i.ZERO
var last_size:=Vector2i.ZERO
var resize_count:=0
var battery_start:Dictionary
var save_ok:=false
var save_file:=""
var quick_fps:=0.
var quick_p95:=0.
var quick_frames:=0
var start:int
var previous:int
var write_ms:=0.
var active_usec:=0
var sampling_from:=-1
var returning:=false
var suspended:=false
var frame_ms:Array[float]=[]
func _ready()->void:
	farm=load("res://scenes/garden.tscn").instantiate()
	farm.persist_trade=false
	# Apply display/audio preferences before the disposable scene initialises.
	var tree:=get_tree()
	if tree.has_meta("benchmark_profile"):
		farm.market.campaign.profile.merge(tree.get_meta("benchmark_profile"),true)
		tree.remove_meta("benchmark_profile")
	if tree.has_meta("benchmark_adaptive"):
		farm.expansion.data["adaptive"]=tree.get_meta("benchmark_adaptive")
		tree.remove_meta("benchmark_adaptive")
	save_file="user://benchmark-%d-%d.cfg"%[OS.get_process_id(),Time.get_ticks_usec()]
	farm.trade_save_path=save_file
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
	fill_queues()
	for i in STAFF_COUNT/2:
		m.hire("porter")
		m.hire("gatherer")
	m.spawn_clock=WARM_SECONDS+100.
	farm.player.position=Vector3(4,0,6)
	farm.controls.get_parent().hide()
	farm.controls.set_process_input(false)
	m.region_menu.set_process(false)
	var overlay:=CanvasLayer.new()
	add_child(overlay)
	var panel:=PanelContainer.new()
	overlay.add_child(panel)
	var shade:=StyleBoxFlat.new()
	shade.bg_color=Color("#162f30e8")
	shade.set_corner_radius_all(26)
	shade.set_content_margin_all(22)
	panel.add_theme_stylebox_override("panel",shade)
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	panel.offset_top=90
	panel.offset_left=-476
	panel.offset_right=476
	var rows:=VBoxContainer.new()
	panel.add_child(rows)
	rows.add_theme_constant_override("separation",16)
	rows.add_child(label)
	label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size",29)
	label.add_theme_color_override("font_color",Color("#fff6e2"))
	var back:=Button.new()
	rows.add_child(back)
	back.text="Вернуться на свою ферму"
	back.custom_minimum_size.y=74
	back.pressed.connect(return_to_farm)
	start_size=window_size()
	last_size=start_size
	get_viewport().size_changed.connect(window_changed)
	battery_start=read_battery()
	refresh_report()
	start=Time.get_ticks_usec()
	previous=start

func fill_queues()->void:
	var m=farm.market
	while m.visitors.size()<CUSTOMER_COUNT and m.client_spawn(true):
		var guest=m.visitors.back()
		guest.vip=false
		guest.patience=0.

func window_size()->Vector2i:
	if DisplayServer.get_name()=="headless":return get_window().size
	return DisplayServer.window_get_size()

func window_changed()->void:
	observe_size(window_size())

func observe_size(size:Vector2i)->void:
	if size==last_size or size.x<=0 or size.y<=0:return
	last_size=size
	resize_count+=1
	# Retain completed reports but never mix render sizes in one sample.
	reset_window()
	refresh_report()

func reset_window()->void:
	frame_ms.clear()
	sampling_from=-1
	previous=Time.get_ticks_usec()

func preset()->String:
	var quality:int=farm.living15.quality
	var mode:String=["Низкая","Средняя","Высокая","Ультра"][clampi(quality,0,3)]
	if farm.market.campaign.profile.get("battery",false):mode="Экономия"
	elif farm.living15.auto:mode+=" · авто"
	return "%s · цель %d FPS"%[mode,farm.frame_limit()]

func refresh_report()->void:
	var lines:=PackedStringArray(["%s · %d × %d · изменений размера %d"%[OS.get_model_name(),last_size.x,last_size.y,resize_count]])
	if quick_result.is_empty():
		lines.append("Тест · %d покупателя · %d работников"%[farm.market.visitors.size(),farm.market.workers.size()])
		lines.append(preset())
		lines.append("Первый замер через 10 секунд")
	else:
		lines.append(quick_result)
		lines.append("Сохранение %.1f мс"%write_ms if save_ok else "Не удалось записать тестовое сохранение")
		lines.append(warm_result if not warm_result.is_empty() else "Оставьте тест на 15 минут для сравнения после прогрева.")
	label.text="\n".join(lines)

# A null receiver only reads the last public Android battery broadcast.
# Resolve the bridge at runtime so older Godot exports need no Java plugin.
func android_battery()->Dictionary:
	if not Engine.has_singleton("JavaClassWrapper") or not Engine.has_singleton("AndroidRuntime"):return {}
	var bridge=Engine.get_singleton("JavaClassWrapper")
	var runtime=Engine.get_singleton("AndroidRuntime")
	if not bridge.has_method("get_exception") or not runtime.has_method("getApplicationContext"):return {}
	var context=runtime.getApplicationContext()
	if bridge.get_exception()!=null or context==null:return {}
	var filters=bridge.wrap("android.content.IntentFilter")
	if bridge.get_exception()!=null or filters==null:return {}
	var query=filters.IntentFilter("android.intent.action.BATTERY_CHANGED")
	if bridge.get_exception()!=null or query==null:return {}
	var status=context.registerReceiver(null,query)
	if bridge.get_exception()!=null or status==null:return {}
	var present=status.getBooleanExtra("present",true)
	if bridge.get_exception()!=null or not present:return {}
	var level=status.getIntExtra("level",-1)
	if bridge.get_exception()!=null:return {}
	var scale=status.getIntExtra("scale",-1)
	if bridge.get_exception()!=null:return {}
	var result:={}
	if scale>0 and level>=0 and level<=scale:result.charge=100.*level/scale
	var tenths=status.getIntExtra("temperature",-1000)
	if bridge.get_exception()==null and tenths>=-600 and tenths<=1300:result.temp=tenths/10.
	return result

# Only public, read-only battery values. No permissions, shell commands or
# CPU thermal zones. A missing reading is distinct from a measured zero.
func battery_number(path:String)->int:
	if not FileAccess.file_exists(path):return -10000
	var file:=FileAccess.open(path,FileAccess.READ)
	if file==null:return -10000
	var value:=file.get_line().strip_edges()
	file.close()
	return int(value) if value.is_valid_int() else -10000

func read_battery()->Dictionary:
	if OS.get_name()=="Android":
		var broadcast:=android_battery()
		if not broadcast.is_empty():return broadcast
	if OS.get_name() not in ["Android","Linux"]:return {}
	for pack in ["battery","BAT0","BAT1"]:
		var folder:String="/sys/class/power_supply/"+pack+"/"
		if battery_number(folder+"present")==0:continue
		var charge:=battery_number(folder+"capacity")
		var tenths:=battery_number(folder+"temp")
		var result:={}
		if charge>=0 and charge<=100:result.charge=float(charge)
		if tenths>=-600 and tenths<=1300:result.temp=tenths/10.
		if not result.is_empty():return result
	return {}

func battery_text(reading:Dictionary,baseline:Dictionary)->String:
	var charge:="н/д"
	var delta:="н/д"
	var temperature:="н/д"
	if reading.has("charge"):
		charge="%.0f %%"%reading.charge
		if baseline.has("charge"):delta="%+.1f п. п."%(reading.charge-baseline.charge)
	if reading.has("temp"):
		temperature="%.1f °C"%reading.temp
		if baseline.has("temp"):temperature+=" (%+.1f °C)"%(reading.temp-baseline.temp)
	return "Заряд %s (Δ %s) · Температура батареи %s"%[charge,delta,temperature]

func measure_save()->void:
	var m=farm.market
	m.saving=true
	var t:=Time.get_ticks_usec()
	m.save_game()
	write_ms=maxf(.001,(Time.get_ticks_usec()-t)/1000.)
	m.saving=false
	var config:=ConfigFile.new()
	save_ok=FileAccess.file_exists(save_file) and config.load(save_file)==OK and config.has_section_key("farm","campaign")
	clear_test_save()

func clear_test_save()->void:
	if save_file.is_empty():return
	for path in [save_file,save_file+".tmp"]:
		if FileAccess.file_exists(path):DirAccess.remove_absolute(path)

func stop()->void:
	done=true
	set_process(false)
	farm.process_mode=Node.PROCESS_MODE_DISABLED
	farm.market.saving=false
	clear_test_save()

func _notification(what:int)->void:
	if not is_inside_tree() or not is_instance_valid(farm):return
	if what==NOTIFICATION_WM_GO_BACK_REQUEST and get_tree().current_scene==self:
		return_to_farm.call_deferred()
	elif what==NOTIFICATION_APPLICATION_PAUSED:
		suspended=true
		reset_window()
	elif what==NOTIFICATION_APPLICATION_RESUMED:
		suspended=false
		reset_window()

func _unhandled_input(event:InputEvent)->void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		return_to_farm.call_deferred()

func return_to_farm()->void:
	if returning or not is_inside_tree():return
	returning=true
	stop()
	get_tree().change_scene_to_file("res://scenes/garden.tscn")

func _exit_tree()->void:
	clear_test_save()

func finish_window()->void:
	frame_ms.sort()
	var count:=frame_ms.size()
	var median:float=(frame_ms[(count-1)/2]+frame_ms[count/2])*.5
	var fps:=1000./maxf(.001,median)
	var p95:float=frame_ms[ceili(.95*count)-1]
	var quick:=quick_result.is_empty()
	var title:="Старт" if quick else "Через 15 мин"
	var result:="%s · %d × %d · %s\nМедиана %.1f FPS · p95 %.1f мс\n%s"%[title,last_size.x,last_size.y,preset(),fps,p95,battery_text(read_battery(),battery_start)]
	if quick:
		quick_fps=fps
		quick_p95=p95
		quick_frames=count
		quick_result=result
	else:
		warm_result=result
		stop()
	reset_window()
	refresh_report()
	print(label.text)

func _process(_dt:float)->void:
	if done or suspended:return
	observe_size(window_size())
	fill_queues()
	var now:=Time.get_ticks_usec()
	var gap:=now-previous
	previous=now
	if gap<=0:return
	# Some platforms do not deliver pause notifications. A long gap cannot
	# stand in for continuous rendering or count as a period of warm-up.
	if gap>2_000_000:
		reset_window()
		return
	var before:=active_usec
	active_usec+=gap
	if active_usec>=5_000_000 and write_ms==0.:measure_save()
	var quick:=quick_result.is_empty()
	var window_start:=2. if quick else WARM_SECONDS-10.
	if before<window_start*1_000_000.:return
	if sampling_from<0:sampling_from=before
	frame_ms.append(gap/1000.)
	var span:=QUICK_SECONDS-2. if quick else 10.
	if frame_ms.size()>=MIN_FRAMES and active_usec-sampling_from>=span*1_000_000.:
		finish_window()
