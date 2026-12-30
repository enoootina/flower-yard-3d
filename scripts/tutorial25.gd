extends RefCounted
## The lesson follows the real order and building state, including restored
## farms. No separate tutorial inventory, economy or completion flags.
var skip:=Button.new()
var ring:=MeshInstance3D.new()
var clock:=0.
var frame:=-1
var stage:=0
var first_crop:=Vector3.INF
var carried_at_start:=0
var radius:=1.

static func band(inside:float,outside:float,tint:Color)->TorusMesh:
	var mesh:=TorusMesh.new()
	mesh.outer_radius=outside
	mesh.inner_radius=inside
	mesh.rings=36
	mesh.ring_segments=5
	var ink:=StandardMaterial3D.new()
	ink.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	ink.albedo_color=tint
	mesh.material=ink
	return mesh

func build(q)->void:
	var art=preload("res://scripts/paper17.gd")
	skip.name="HideSteps"
	skip.focus_mode=Control.FOCUS_NONE
	skip.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	skip.tooltip_text="Скрыть обучение. Его можно вернуть в настройках."
	art.skin(skip,Color("#efecd4"),Color("#c4bf99"),art.INK,18,3,3)
	q.banner.add_child(skip)
	skip.pressed.connect(q.skip_lesson)
	# Two low-poly rings on the ground, with no collision or input target.
	# The existing world arrow continues to show off-screen directions.
	q.g.add_child(ring)
	ring.name="StepTarget"
	ring.mesh=band(.91,1.,Color("#ffdd70"))
	ring.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var rim:=MeshInstance3D.new()
	ring.add_child(rim)
	rim.mesh=band(.99,1.035,Color("#245f4c"))
	rim.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ring.hide()

func arrange(q,compact:bool)->void:
	var next_frame:=1 if compact else 0
	if frame==next_frame:return
	frame=next_frame
	skip.text="×" if compact else "Скрыть"
	skip.add_theme_font_size_override("font_size",37 if compact else 24)
	skip.position=Vector2(594,7) if compact else Vector2(526,86)
	skip.size=Vector2(69,69) if compact else Vector2(133,58)
	q.title.position.y=0 if compact else 36
	q.purpose.position.y=45 if compact else 0
	q.detail.visible=not compact
	q.badge.position.y=11 if compact else 46
	q.cta.position=Vector2(452,5) if compact else Vector2(526,10)
	q.cta.size=Vector2(133,72)
	q.purpose.size=Vector2(362 if compact else 435,35)
	q.title.size=Vector2(362 if compact else 435,44)
	q.detail.size=Vector2(434,70)
	q.timer=0.

func progress(plan)->int:
	if plan.c.level!=0 or plan.c.free or plan.c.sector!=0:return 0
	if plan.m.shops[1].open:return 5
	if plan.kind=="buy" and plan.pad=="open1":return 4
	if plan.c.sold[0]>0:return 3
	if plan.kind=="sell":return 2
	if plan.kind=="gather" and plan.crop==0:return 1
	return 0

func purpose(q)->String:
	var plan=q.plan
	stage=progress(plan)
	var subtitle:String=plan.context
	match stage:
		1:subtitle="Заказ   ·   "+q.m.TYPES[0]+" × 2"
		2:subtitle="Заказ собран"
		3:
			if q.m.pads.has("open1"):
				var price:int=q.m.pads.open1.remaining
				subtitle="На лавку   ·   %d/%d"%[mini(q.m.money+q.m.treasury.amount,price),price]
		4:subtitle="Вторая лавка"
		5:subtitle="Участок   ·   Бесплатно"
	if stage>0:return "Шаг %d/5   ·   "%stage+subtitle
	return subtitle if subtitle!="" else "Уровень %d   ·   %d%%"%[q.c.guild.number(),q.c.percent()]

func dismiss()->void:
	ring.hide()
	first_crop=Vector3.INF

func target(q)->void:
	var pos:Vector3=q.shown_target
	if not pos.is_finite() or (q.c.focus.is_finite() and q.c.focus!=pos) or q.m.daylife.departure_time>0.:
		ring.hide()
		return
	radius=.72 if q.plan.kind=="gather" else (1.05 if q.plan.kind in ["gate","buy"] else .79)
	ring.position=pos+Vector3.UP*.135
	ring.show()

func pulse(q,dt:float)->void:
	if not ring.visible:return
	if q.c.focus.is_finite() and q.c.focus!=q.shown_target:
		ring.hide()
		return
	clock=fmod(clock+dt,TAU)
	var r:=radius*(1. if q.c.profile.get("calm",false) else 1.+.055*sin(clock*4.))
	ring.scale=Vector3(r,.78,r)

func start_walk(q)->void:
	first_crop=Vector3.INF
	if progress(q.plan)!=1 or not q.nav.target.is_finite():return
	first_crop=q.nav.target
	carried_at_start=q.plan.carried(0)

func finish_pair(q)->void:
	# Continue only the very first requested harvest, once. Never route
	# into a sale or a payment, or take control back from the joystick.
	if not first_crop.is_finite():return
	if q.nav.target!=first_crop or q.hud.stick_value().length()>.05 or q.c.sold[0]!=0 or not q.c.profile.get("auto15",true):
		first_crop=Vector3.INF
		return
	if q.plan.carried(0)<=carried_at_start:return
	first_crop=Vector3.INF
	if q.plan.full() or q.plan.ready_for_sale(0):return
	var next:Vector3=q.plan.nearest(0)
	if next.is_finite() and next!=q.nav.target:
		q.nav.go(next)
		q.timer=0.
