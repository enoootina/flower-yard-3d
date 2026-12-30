extends ScrollContainer
## Own touch gestures before a row button can capture them. Mouse wheel,
## scrollbar and keyboard keep ScrollContainer's native behaviour.
const SLOP := 12.0
var held_stock:Button
var held_button_id:=0
var held_caption:=""
var held_intent:=[]
var finger := -1
var back_control:Button
var back_finger:=-1
var start := Vector2.ZERO
var initial_scroll := 0
var dragging := false

func _ready() -> void:
	horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	visibility_changed.connect(cancel_gesture)
	get_viewport().size_changed.connect(cancel_gesture)

func _notification(what:int)->void:
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT,NOTIFICATION_APPLICATION_PAUSED,NOTIFICATION_WM_WINDOW_FOCUS_OUT]:cancel_gesture()

# A list can be reused by many pages. A gesture belongs to the buttons
# that were present on touch-down, even if the new list fits without scrolling.
func cancel_gesture()->void:
	back_finger=-1
	finger=-1
	dragging=false
	held_button_id=0
	held_intent=[]
	held_caption=""
	var stock:=held_stock
	held_stock=null
	if is_instance_valid(stock):
		stock.set_meta("repeated",true)
		stock.button_up.emit()

func button_at(node:Node,at:Vector2)->Button:
	if node is Control and not node.is_visible_in_tree():return null
	for child in node.get_children():
		var b:=button_at(child,at)
		if b:return b
	if node is Button and node.get_global_rect().has_point(at):return node
	return null

func button_intent(button:Button)->Array:
	var owner_node:Control=button.get_meta("intent_owner",button)
	return owner_node.get_meta("intent",[])

func unchanged(at:Vector2)->bool:
	var b:=button_at(self,at)
	if not b:return held_button_id==0
	return b.get_instance_id()==held_button_id and not b.disabled and b.text==held_caption and button_intent(b)==held_intent

func over_back(point:Vector2)->bool:
	return is_instance_valid(back_control) and back_control.is_visible_in_tree() and not back_control.disabled and back_control.get_global_rect().has_point(point)

func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	# Godot 4.3 can dispatch a second mouse click emulated from the same
	# touch. Only the deferred click below may activate a scrollable row.
	if event is InputEventMouseButton and event.device == -1 and event.button_index == MOUSE_BUTTON_LEFT:
		var mouse: Vector2 = make_input_local(event).position
		var bar := get_v_scroll_bar()
		if finger >= 0 or back_finger>=0 or (Rect2(Vector2.ZERO, size).has_point(mouse) and not (bar.visible and bar.get_rect().has_point(mouse))):
			get_viewport().set_input_as_handled()
		return
	if not (event is InputEventScreenTouch or event is InputEventScreenDrag):
		return
	var owner_viewport:=get_viewport()
	var local := make_input_local(event)
	var point: Vector2 = local.position
	# On Android only the first finger is reliably emulated as mouse.
	# Capture a second fingertip on Back explicitly. Leaving the button,
	# changing the page or a cancelled event must discard the action.
	if back_finger>=0:
		owner_viewport.set_input_as_handled()
		if event.index!=back_finger:return
		if not over_back(event.position):
			back_finger=-1
		elif event is InputEventScreenTouch and not event.pressed:
			back_finger=-1
			if not event.canceled:back_control.pressed.emit()
		return
	if event is InputEventScreenTouch and event.pressed:
		if finger>=0:
			# A second finger can press Back in a different control.
			# Neither touch may be delivered later as a purchase.
			cancel_gesture()
			if over_back(event.position):
				back_finger=event.index
				owner_viewport.set_input_as_handled()
			elif Rect2(Vector2.ZERO,size).has_point(point):owner_viewport.set_input_as_handled()
			return
		if not Rect2(Vector2.ZERO,size).has_point(point):return
		var bar := get_v_scroll_bar()
		if bar.visible and bar.get_rect().has_point(point):
			return
		# A drag starting on the button layout preview belongs to the preview,
		# not to the underlying list even when the last row needs scrolling.
		for chip in get_tree().get_nodes_in_group("layout_drag"):
			if chip.is_visible_in_tree() and is_ancestor_of(chip) and chip.get_global_rect().has_point(event.position):return
		var b:=button_at(self,event.position)
		held_button_id=(b.get_instance_id() if not b.disabled else -1) if b else 0
		held_caption=b.text if b else ""
		held_intent=button_intent(b) if b else []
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
			if event.canceled or start.distance_to(point)>SLOP or not held_stock.get_global_rect().has_point(event.position):held_stock.set_meta("repeated",true)
			held_stock.button_up.emit()
			held_stock=null
		elif not event.canceled and not dragging and start.distance_to(point) <= SLOP and unchanged(event.position):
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
