extends ScrollContainer
## Own touch gestures before a row button can capture them. Mouse wheel,
## scrollbar and keyboard keep ScrollContainer's native behaviour.
const SLOP := 12.0
var held_stock:Button
var finger := -1
var start := Vector2.ZERO
var initial_scroll := 0
var dragging := false

func _ready() -> void:
	horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	visibility_changed.connect(func(): finger = -1)

func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	# Godot 4.3 can dispatch a second mouse click emulated from the same
	# touch. Only the deferred click below may activate a scrollable row.
	if event is InputEventMouseButton and event.device == -1 and event.button_index == MOUSE_BUTTON_LEFT:
		var mouse: Vector2 = make_input_local(event).position
		var bar := get_v_scroll_bar()
		if finger >= 0 or (bar.visible and Rect2(Vector2.ZERO, size).has_point(mouse) and not bar.get_rect().has_point(mouse)):
			get_viewport().set_input_as_handled()
		return
	if not (event is InputEventScreenTouch or event is InputEventScreenDrag):
		return
	var owner_viewport:=get_viewport()
	var local := make_input_local(event)
	var point: Vector2 = local.position
	if event is InputEventScreenTouch and event.pressed:
		if finger >= 0 or not Rect2(Vector2.ZERO, size).has_point(point):
			return
		var bar := get_v_scroll_bar()
		if not bar.visible or bar.get_rect().has_point(point):
			return
		held_stock=null
		for btn in get_tree().get_nodes_in_group("stock_pulls"):
			if btn.is_visible_in_tree() and btn.get_global_rect().has_point(event.position):
				held_stock=btn
				btn.button_down.emit()
				break
		finger = event.index
		start = point
		initial_scroll = scroll_vertical
		dragging = false
	elif finger < 0 or event.index != finger:
		return
	elif event is InputEventScreenDrag:
		if start.distance_to(point) > SLOP:
			dragging = true
			if is_instance_valid(held_stock):
				held_stock.set_meta("repeated",true)
				held_stock.button_up.emit()
				held_stock=null
		if dragging:
			scroll_vertical = initial_scroll + roundi(start.y - point.y)
	else:
		finger = -1
		if is_instance_valid(held_stock):
			if event.canceled:held_stock.set_meta("repeated",true)
			held_stock.button_up.emit()
			held_stock=null
		elif not event.canceled and not dragging and start.distance_to(point) <= SLOP:
			# Deliver a genuine GUI click only once the gesture is known to be a tap.
			for down in [true, false]:
				var click := InputEventMouseButton.new()
				click.position = event.position
				click.global_position = event.position
				click.button_index = MOUSE_BUTTON_LEFT
				click.pressed = down
				click.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
				owner_viewport.push_input(click, true)
				if not is_inside_tree():break
	# A menu action can synchronously switch to the title scene.
	if is_instance_valid(owner_viewport):owner_viewport.set_input_as_handled()
