extends Control
## Canvas-space pointer capture keeps the stick proportional at any Android density.
var finger := -1
var origin := Vector2.ZERO
var offset := Vector2.ZERO
var carried := 0
var inset := Vector2.ZERO
const RADIUS := 108.0

func _ready() -> void:
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	get_viewport().size_changed.connect(update_insets)
	update_insets()

func update_insets() -> void:
	var pixels := DisplayServer.window_get_size()
	if pixels.x>0 and pixels.y>0 and OS.get_name()=="Android":
		var safe := DisplayServer.get_display_safe_area()
		inset=Vector2(safe.position)*get_viewport_rect().size/Vector2(pixels)
	queue_redraw()

func stick_value() -> Vector2:
	if finger!=-1:
		return offset/RADIUS
	return Input.get_vector("ui_left","ui_right","ui_up","ui_down")

func _input(e: InputEvent) -> void:
	if e is InputEventScreenTouch:
		if e.pressed and finger==-1:
			finger=e.index
			origin=e.position
			offset=Vector2.ZERO
		elif not e.pressed and finger==e.index:
			release()
	elif e is InputEventScreenDrag and e.index==finger:
		offset=(e.position-origin).limit_length(RADIUS)
	elif e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT:
		if e.pressed and finger==-1:
			finger=-2
			origin=e.position
			offset=Vector2.ZERO
		elif not e.pressed and finger==-2:
			release()
	elif e is InputEventMouseMotion and finger==-2:
		offset=(e.position-origin).limit_length(RADIUS)
	else:
		return
	queue_redraw()

func release() -> void:
	finger=-1
	offset=Vector2.ZERO
	queue_redraw()

func _notification(what: int) -> void:
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT:
		release()

func set_count(n: int) -> void:
	carried=n
	queue_redraw()

func label_at(pos: Vector2, value: String, height: int, color: Color) -> void:
	draw_string(ThemeDB.fallback_font,pos,value,HORIZONTAL_ALIGNMENT_LEFT,-1,height,color)

func _draw() -> void:
	var w := get_viewport_rect().size.x
	var panel := Rect2(Vector2(w*.5-330,28+inset.y),Vector2(660,102))
	var style := StyleBoxFlat.new()
	style.bg_color=Color("#fff5db")
	style.set_corner_radius_all(40)
	style.shadow_color=Color("#374e3f40")
	style.shadow_size=6
	style.shadow_offset=Vector2(0,5)
	draw_style_box(style,panel)
	var center := panel.position+Vector2(70,50)
	draw_circle(center,23,Color("#d49840"))
	draw_circle(center-Vector2(2,3),18,Color("#ffcf66"))
	label_at(center+Vector2(36,15),"30",43,Color("#38594d"))
	center.x+=192
	draw_colored_polygon(PackedVector2Array([center+Vector2(-24,-6),center+Vector2(-12,-19),center+Vector2(13,-19),center+Vector2(24,-6),center+Vector2(0,24)]),Color("#62b8c2"))
	label_at(center+Vector2(36,15),"0",43,Color("#38594d"))
	center.x+=167
	draw_arc(center-Vector2(0,10),11,PI,TAU,12,Color("#8b6949"),5)
	draw_rect(Rect2(center-Vector2(21,8),Vector2(42,31)),Color("#c79b61"))
	label_at(center+Vector2(33,15),"%d / 15"%carried,43,Color("#38594d"))
	if finger!=-1:
		draw_circle(origin,RADIUS,Color("#3c695d48"))
		draw_arc(origin,RADIUS,0,TAU,60,Color("#fff5da99"),4,true)
		draw_circle(origin+offset,44,Color("#fff1d6bd"))
