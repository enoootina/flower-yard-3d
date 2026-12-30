extends SceneTree
# Measure real frame intervals. Do not pass --fixed-fps. The headless run is
# a logic check only. CI uses Xvfb + GL for the short renderer measurement.
const TIMEOUT_MSEC:=60000
var deadline:int
var bench
var exiting:=false

func _initialize()->void:
	deadline=Time.get_ticks_msec()+TIMEOUT_MSEC
	call_deferred("run")

func finish(error:="")->void:
	if exiting:return
	exiting=true
	if is_instance_valid(bench):
		if bench.has_method("stop") and is_instance_valid(bench.get("farm")):bench.stop()
		bench.free()
	if error.is_empty():print("PASS: benchmark, 144 customers, 12 workers, isolated save and resize")
	else:printerr("FAILED: ",error)
	quit(0 if error.is_empty() else 1)

func _process(_delta:float)->bool:
	if not exiting and Time.get_ticks_msec()>=deadline:finish("benchmark timeout")
	return false

func run()->void:
	seed(176)
	var packed:=load("res://scenes/benchmark.tscn") as PackedScene
	if packed==null:
		finish("cannot load benchmark")
		return
	bench=packed.instantiate()
	root.add_child(bench)
	var m=bench.farm.market
	if m.visitors.size()!=144 or m.workers.size()!=12:
		finish("unexpected initial crowd")
		return
	if m.save_path!=bench.save_file or m.saving:
		finish("temporary farm save is not isolated")
		return
	while bench.quick_result.is_empty():
		await process_frame
		if exiting:return
	if m.visitors.size()!=144 or m.workers.size()!=12:
		finish("crowd changed during measurement")
		return
	if bench.quick_frames<4 or bench.quick_fps<=0. or bench.quick_p95<=0. or not is_finite(bench.quick_fps):
		finish("no valid frame samples")
		return
	if not bench.save_ok or bench.write_ms<=0. or m.saving or FileAccess.file_exists(bench.save_file) or FileAccess.file_exists(bench.save_file+".tmp"):
		finish("test save failed or was left on disk")
		return
	var before:String=bench.quick_result
	var initial:int=bench.resize_count
	var original_start:int=bench.start
	var size:Vector2i=bench.last_size
	var headless:=DisplayServer.get_name()=="headless"
	var backend:="headless-logic-only" if headless else DisplayServer.get_name()
	print("BENCH backend=%s size=%dx%d customers=%d workers=%d frames=%d median_fps=%.2f p95_ms=%.2f save_ms=%.2f"%[backend,size.x,size.y,m.visitors.size(),m.workers.size(),bench.quick_frames,bench.quick_fps,bench.quick_p95,bench.write_ms])
	if headless:
		# The dummy display server cannot change its physical window.
		bench.observe_size(size+Vector2i(16,16))
	else:
		DisplayServer.window_set_size(size+Vector2i(16,16))
		while bench.resize_count==initial:
			await process_frame
			if exiting:return
	if bench.resize_count<=initial or bench.quick_result!=before or bench.start!=original_start or not bench.label.text.contains(before):
		finish("window change discarded the quick report")
		return
	# Unit checks only. The reported battery and FPS values above are live.
	var text:String=bench.battery_text({"charge":72.,"temp":27.5},{"charge":74.,"temp":27.})
	if not text.contains("-2.0 п. п.") or not text.contains("+0.5 °C") or not bench.battery_text({},{}).contains("н/д"):
		finish("incorrect battery delta or missing data indicator")
		return
	finish()
