extends SceneTree
var clicks := 0

func _initialize() -> void:
	call_deferred("run")

func send(point: Vector2, phase: String) -> void:
	var event: InputEvent
	if phase=="drag":
		event=InputEventScreenDrag.new()
	else:
		event=InputEventScreenTouch.new()
		event.pressed=phase=="press"
	event.position=root.get_final_transform()*point
	event.index=0
	Input.parse_input_event(event)
	Input.flush_buffered_events()
	await process_frame

func run() -> void:
	var list:=preload("res://scripts/touch_list.gd").new()
	root.add_child(list)
	list.size=Vector2(430,300)
	var rows:=VBoxContainer.new()
	list.add_child(rows)
	for i in 12:
		var b:=Button.new()
		b.text=str(i)
		b.custom_minimum_size=Vector2(390,85)
		rows.add_child(b)
		b.pressed.connect(func():clicks+=1)
	for i in 4:await process_frame
	var p:=Vector2(190,205)
	await send(p,"press")
	await send(p-Vector2(0,125),"drag")
	await send(p-Vector2(0,125),"release")
	if list.scroll_vertical<110 or clicks!=0:
		push_error("Swipe on a button: scroll=%d actions=%d"%[list.scroll_vertical,clicks])
		quit(1)
		return
	await send(p,"press")
	await send(p,"release")
	if clicks!=1:
		push_error("Expected one tap action, got %d"%clicks)
		quit(1)
		return
	print("PASS: swipe over menu buttons scrolls without activating them; tap activates once")
	quit()
