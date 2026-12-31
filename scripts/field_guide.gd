extends Control
## Quick access drawer and two-finger camera. No separate input layer over the joystick.
const PAGES:=["Все занятия","Прилавки","Запасы","Производство","Команда","Моя тележка","Дневник","Настройки","Долина","Фотокамера"]
const SHORT:=["Найти","Лавки","Склад","Мастерские","Команда","Тележка","Дневник","Настройки","Рыбалка","Фото"]
const ICONS:=["find","shop","box","honey","crew","cart","book","gear","valley","photo"]
const PAGE_ICONS:={"Усадьба":"home","Дом и одежда":"home","Постройки":"home","Календарь":"book","Скрещивание":"flower","Карта сада":"route","Карта двора":"route","Экспедиции":"route","Заказы 📜":"book","Люди и доставка":"crew","Двор":"tractor","Производство":"gear","Управление":"gear","Таланты 💎":"star","Достижения 🏆":"star","Лавки":"flower"}
static var textures:={}
static func icon(key:String)->Texture2D:
	if textures.has(key):return textures[key]
	var svg:='<svg width="64" height="64" viewBox="0 0 64 64" xmlns="http://www.w3.org/2000/svg"><g stroke="#463931" stroke-width="2.6" stroke-linecap="round" stroke-linejoin="round">'
	match key:
		"valley":svg+='<path d="M4 47L22 11L31 26L40 8L60 47Z" fill="#70c49a"/><path d="M13 29L22 11L32 29L23 24Z M32 24L40 8L49 25L40 20Z" fill="#fff5c3"/><path d="M6 48Q26 38 57 53L38 58Z" fill="#64d9ed"/>'
		"photo":svg+='<rect x="5" y="16" width="54" height="38" rx="8" fill="#fadb9e"/><circle cx="32" cy="35" r="13" fill="#6593a7"/><path d="M20 15L23 9H41L44 15Z" fill="#d36a66"/><circle cx="50" cy="24" r="3" fill="#fff3cd"/>'
		"route":svg+='<path d="M5 18L23 10L40 17L59 9V48L40 56L23 49L5 56Z" fill="#ffecbd"/><path d="M23 11V48M40 17V55" stroke="#d59452"/><path d="M13 44Q26 26 36 37M46 34C32 20 34 6 46 6S61 19 46 34" fill="#f06462"/><circle cx="46" cy="17" r="5" fill="#fff9cd"/>'
		"tractor":svg+='<path d="M11 41V14H31L36 30H55V44Z" fill="#79c980"/><path d="M15 17V28H29L26 17Z" fill="#b9f4f6"/><path d="M42 29V16M7 12H33" stroke="#ffb34e" stroke-width="6"/><circle cx="20" cy="43" r="14" fill="#4a5354"/><circle cx="20" cy="43" r="7" fill="#ffd367"/><circle cx="49" cy="47" r="9" fill="#444d52"/><circle cx="49" cy="47" r="5" fill="#ffa55c"/>'
		"party":svg+='<path d="M10 26H54V54H10Z" fill="#ef767c"/><path d="M7 22H57V32H7Z" fill="#ffc650"/><path d="M27 22H37V55H27Z" fill="#ffe490"/><path d="M32 22C7 24 11 -3 25 10L32 22C58 22 51 -2 39 10Z" fill="#ffa1bb"/>'
		"home":svg+='<path d="M11 24H53V54H11Z" fill="#fff0b5"/><path d="M4 28L32 6L60 28L55 33L32 17L9 33Z" fill="#f07068"/><path d="M25 54V35H39V54" fill="#72bfac"/><circle cx="30" cy="45" r="1" fill="#fff"/>'
		"crew":svg+='<path d="M29 51Q28 33 45 33Q59 33 59 51Z" fill="#d792ee"/><circle cx="45" cy="23" r="10" fill="#ffdb9d"/><path d="M5 56Q4 32 22 32Q39 32 39 56Z" fill="#58c3ae"/><circle cx="22" cy="22" r="13" fill="#ffda94"/><path d="M6 17H37L30 8H14Z" fill="#f9aa46"/>'
		"book":svg+='<rect x="11" y="6" rx="6" width="43" height="52" fill="#e58e4a"/><rect x="16" y="8" rx="3" width="36" height="46" fill="#ffefbb"/><path d="M23 28H45M23 36H42M23 44H38"/><path d="M32 6V21L38 17L44 21V6Z" fill="#fc7469"/>'
		"gear","camera":
			svg+='<circle cx="32" cy="32" r="22" fill="#7ed6cc"/><circle cx="32" cy="32" r="11" fill="#fff0bf"/>'
			for i in 4:svg+='<path d="M32 5V17" transform="rotate(%d,32,32)" stroke="#ffce6b" stroke-width="7"/>'%(90*i)
		"star":svg+='<path d="M32 4L41 21L60 25L47 39L49 57L32 49L15 57L17 39L4 25L23 21Z" fill="#ffce55"/>'
		"menu":
			for i in [0,1,2]:svg+='<rect x="8" y="%d" width="48" height="10" rx="5" fill="#ffe19c"/>'%(11+16*i)
		"bouquet":
			svg+='<path d="M7 17L31 57L56 17L37 29L24 25Z" fill="#ffefb6"/><path d="M31 55L15 25M31 55L30 19M33 53L49 22" stroke="#598645" stroke-width="4"/>'
			for n in 3:svg+='<circle cx="%d" cy="%d" r="11" fill="%s"/>'%[15+16*n,20 if n!=1 else 12,["#fd8ba1","#fff3b9","#bf91ff"][n]]
			svg+='<path d="M31 42L19 36V49L43 36V49Z" fill="#e95663"/>'
		"jam","honey","royal":
			var shade:String={"jam":"#de4766","honey":"#f5a725","royal":"#b579de"}[key]
			svg+='<rect x="13" y="12" width="38" height="45" rx="10" fill="%s"/><rect x="10" y="8" width="44" height="12" rx="4" fill="#ffda91"/><rect x="13" y="26" width="38" height="21" fill="#fff5c9"/><path d="M24 37L32 29L40 37L32 44Z" fill="%s"/>'%[shade,shade]
		"perfume":
			svg+='<rect x="23" y="5" width="18" height="11" rx="3" fill="#ffbf51"/><path d="M24 16H40V22Q60 28 51 51L44 57H20L13 51Q4 28 24 22Z" fill="#edb1ed"/><path d="M18 37Q30 29 47 37L43 50H21Z" fill="#b46cc7"/><path d="M19 30L23 27" stroke="white" stroke-width="5"/>'
		"launch":
			for i in 4:svg+='<rect x="%d" y="%d" width="21" height="21" rx="7" fill="%s"/>'%[7+(i%2)*28,7+(i/2)*28,["#ffbd67","#88dcc8","#ec87ad","#ffe69f"][i]]
		_:
			for i in 6:svg+='<ellipse cx="32" cy="17" rx="10" ry="12" transform="rotate(%d,32,32)" fill="%s"/>'%[i*60,{"purple":"#cda2ef","red":"#ff7357","honey":"#ffcb52"}.get(key,"#ff89a1")]
			svg+='<circle cx="32" cy="32" r="10" fill="#ffdb68"/>'
	var pic:=Image.new()
	pic.load_svg_from_string(svg+"</g></svg>")
	textures[key]=ImageTexture.create_from_image(pic)
	return textures[key]

var g
var ui
var e
var c
var m
var hud
var launch:=Button.new()
var upgrades:=Button.new()
var reset:=Button.new()
var tray:=PanelContainer.new()
var open:=false
var anim:=0.
var fingers:={}
# Screen angles are clockwise. Use increments across ±PI and ignore twist
# jitter until it is clear the gesture isn't just a pinch or a translation.
var bearing:=0.
var previous_angle:=0.
var twist:=0.
var turning:=false
var orbit:=0.
var zoom_draw:=0.
var drag_draw:=Vector3.ZERO
var mouse_turn:=false
const TURN_START:=.108
var gesture:=false
var anchor:=Vector2.ZERO
var distance:=0.
var centre_cam:=Vector3.ZERO
var zoom:=0.
var free:=false
var where:=-1
var timer:=0.
var seen_screen:=Vector2.ZERO

func skin(b:Button,id:String,max_size:=48)->void:
	b.icon=icon(id)
	b.add_theme_constant_override("icon_max_width",max_size)
	b.add_theme_constant_override("h_separation",10)
	b.focus_mode=Control.FOCUS_NONE
func setup(game)->void:
	g=game
	hud=g.controls
	m=g.market
	e=g.estate
	ui=m.region_menu
	c=m.campaign
	orient()
	hud.add_child(self)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	for btn in [launch,upgrades,reset]:
		add_child(btn)
		btn.custom_minimum_size=Vector2(102,100)
		btn.icon_alignment=HORIZONTAL_ALIGNMENT_CENTER
		btn.focus_mode=Control.FOCUS_NONE
		var face:=StyleBoxFlat.new()
		face.bg_color=Color("#15483ef5")
		face.set_corner_radius_all(31)
		face.set_border_width_all(3)
		face.border_color=Color("#f8ce89")
		for mode in ["normal","hover","pressed"]:btn.add_theme_stylebox_override(mode,face)
	for btn in [launch,upgrades]:
		btn.vertical_icon_alignment=VERTICAL_ALIGNMENT_TOP
		btn.add_theme_constant_override("icon_max_width",52)
		btn.add_theme_font_size_override("font_size",22)
		btn.add_theme_color_override("font_color",Color("#fff6d8"))
		btn.add_theme_constant_override("v_separation",0)
	launch.icon=icon("launch")
	launch.text="Быстро"
	launch.custom_minimum_size=Vector2(116,100)
	upgrades.icon=ui.Guide.pictogram(ui,"up")
	upgrades.text="Улучшения"
	upgrades.custom_minimum_size=Vector2(140,120)
	upgrades.pressed.connect(go.bind("Управление"))
	skin(reset,"camera",65)
	launch.tooltip_text="Быстрые действия"
	reset.tooltip_text="Вернуть камеру к герою"
	reset.hide()
	reset.pressed.connect(reset_view)
	launch.pressed.connect(toggle)
	add_child(tray)
	var panel:=StyleBoxFlat.new()
	panel.bg_color=Color("#143e38fa")
	panel.border_color=Color("#f3c68a")
	panel.set_corner_radius_all(32)
	panel.set_border_width_all(3)
	panel.set_content_margin_all(18)
	tray.add_theme_stylebox_override("panel",panel)
	var grid:=GridContainer.new()
	grid.columns=2
	grid.add_theme_constant_override("v_separation",12)
	grid.add_theme_constant_override("h_separation",12)
	tray.add_child(grid)
	for n in PAGES.size():
		var b:Button=ui.button(grid,SHORT[n],go.bind(PAGES[n]))
		b.custom_minimum_size=Vector2(214,124)
		b.vertical_icon_alignment=VERTICAL_ALIGNMENT_TOP
		b.icon_alignment=HORIZONTAL_ALIGNMENT_CENTER
		b.add_theme_font_size_override("font_size",27)
		skin(b,ICONS[n],64)
		b.icon=ui.Guide.pictogram(ui,ICONS[n])
		b.set_meta("target",PAGES[n])
		if n==0:
			ui.Paper.skin(b,ui.Paper.HONEY,Color("#d59136"),ui.Paper.INK,21,5,6)
			b.add_theme_constant_override("icon_max_width",60)
	tray.hide()
	skin(hud.toggle,"crew",49)
	skin(e.hub,"home",48)
	skin(ui.nav.get_child(0),"menu",44)
	arrange()
	get_viewport().size_changed.connect(arrange)

func arrange()->void:
	if not hud:return
	cancel_pointers()
	clear_panel()
	# Landscape uses two rows. Godot 4.3 can emit size_changed before
	# children receive their final minimums, particularly after unfolding.
	var view:=get_viewport_rect().size
	var grid=tray.get_child(0)
	grid.columns=5 if view.x>view.y*1.25 else 2
	tray.reset_size()
	var right:float=view.x-hud.end_inset.x
	var y:=panel_y(view.y)
	launch.position=Vector2(right-139,maxf(205.,y-115.))
	# Keep the middle 680 pixels clear for the next step and shop hints.
	var slot:=upgrades.get_combined_minimum_size()
	upgrades.position=launch.position+Vector2((launch.custom_minimum_size.x-slot.x)*.5,-slot.y-12.)
	if upgrades.position.x<view.x*.5+348.:
		upgrades.position=Vector2(launch.position.x-slot.x-12.,385.+hud.inset.y)
	reset.position=launch.position+Vector2(0,125)
	tray.position=Vector2(right+8,y)
func panel_y(height:float)->float:
	var space:=maxf(tray.get_combined_minimum_size().y,tray.size.y)
	var bottom:float=height-hud.end_inset.y-155.
	return maxf(8.,minf(488.+hud.inset.y,bottom-space))
func clear_panel()->void:
	anim=0.
	open=false
	tray.hide()
func toggle()->void:
	open=not open
	hud.release()
	cancel_pointers()
func go(page:String)->void:
	clear_panel()
	if page=="Управление":ui.resume_upgrades()
	else:ui.show_page(page)
func cancel_pointers()->void:
	fingers.clear()
	gesture=false
	mouse_turn=false
	turning=false
	twist=0.
# The optional walk uses the same navigation, camera and lighting as play.
# Neither the view nor the clock override is persisted in the farm profile.
var porch_target:=Vector3.INF
var porch_arrived:=false
var porch_overview:=false
func can_visit_porch()->bool:
	return (g and g.first17.on_farm() and c.region==0 and not m.daylife.towing
			and g.machines.active=="" and e.chosen<0 and not g.valley.editor.active
			and c.profile.get("auto15",true) and m.daylife.departure_time<=0.)
func relight()->void:
	g.climate.light()
	g.paving.material_override.set_shader_parameter("wet",c.stone_wet26(m.daylife.dampness))
	g.wildlife.update_world(0.)
func visit_porch()->void:
	if not can_visit_porch():return
	reset_view()
	var destination:Vector3=m.DOCK+Vector3(-.485,0,1.578)
	g.expansion.nav.go(destination)
	if g.expansion.nav.target!=destination:return
	porch_target=destination
	porch_overview=g.overview
	g.overview=false
	c.porch_light=true
	relight()
func end_porch()->void:
	if not porch_target.is_finite():return
	if g.expansion.nav.target==porch_target:g.expansion.nav.stop()
	porch_target=Vector3.INF
	if porch_arrived:hud.get_parent().show()
	porch_arrived=false
	g.overview=porch_overview
	c.porch_light=false
	relight()
func porch_camera(dt:float)->void:
	if not porch_target.is_finite():return
	var p=g.player
	if not can_visit_porch() or hud.modal_open() or gesture or g.expansion.nav.target!=porch_target and g.expansion.nav.target.is_finite():
		reset_view()
		return
	if g.expansion.nav.target==porch_target:return
	if p.position.distance_to(porch_target)>.79 or p.motion_input.length()>.05:
		reset_view()
		return
	if not porch_arrived:
		free=true
		centre_cam=m.DOCK+Vector3(-.143,.74,.071)
		porch_arrived=true
		hud.release()
		hud.get_parent().hide()
		g.guide.hide()
		for arrow in g.route_marks:arrow.hide()
	var view:=get_viewport_rect().size
	zoom=maxf(8.06,4.40*view.y/maxf(view.x,1.))
	p.look.rotation.y=lerp_angle(p.look.rotation.y,-.224,1. if c.profile.calm else 1.-exp(-7.*dt))
func reset_view()->void:
	end_porch()
	free=false
	zoom=0.
	zoom_draw=0.
	bearing=0.
	reset.hide()
	cancel_pointers()
func _process(dt:float)->void:
	if not g:return
	var blocked:bool=g.expansion.world.active or e.inside or e.chosen>=0 or hud.modal_open()
	g.pause_menu.pause_key.visible=e.chosen<0 and not g.valley.editor.active
	launch.visible=not blocked
	if blocked and (open or tray.visible):clear_panel()
	if hud.modal_open() and not fingers.is_empty():cancel_pointers()
	reset.visible=(porch_target.is_finite() or zoom>0. or free or absf(bearing)>.001) and not open and not hud.modal_open() and e.chosen<0 and not indoors()
	if open or anim>0.:
		anim=move_toward(anim,1. if open else 0.,1. if c.profile.calm else dt*6.8)
		tray.visible=anim>.001
		var view:=get_viewport_rect().size
		var target_x:float=view.x-hud.end_inset.x+6.-(tray.size.x+35.)*smoothstep(0.,1.,anim)
		tray.position=Vector2(maxf(8.,target_x),panel_y(view.y))
	upgrades.visible=not blocked and not g.has_meta("filming") and not (tray.visible and tray.get_rect().intersects(upgrades.get_rect()))
func indoors()->bool:return "rooms" in e and e.rooms.active
func button_at(p:Vector2)->bool:
	if g and g.first17.contains(p):return true
	for b in [launch,upgrades,reset,tray,g.pause_menu.pause_key,hud.zoom_button,hud.audio_button,hud.toggle,ui.heading,ui.nav,m.daylife.context,m.life.help_button,m.life.day_button]:
		if b.is_visible_in_tree() and b.get_global_rect().has_point(p):return true
	return e.blocked(p)
func on_road()->bool:
	if g.expansion.world.active and g.expansion.world.riding:return true
	return "outlands" in g.valley and g.valley.outlands!=null and g.valley.outlands.riding
func gesture_input(event:InputEvent)->bool:
	if not g or hud.modal_open() or g.has_meta("filming") or on_road():return false
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_RIGHT:
		mouse_turn=event.pressed and not indoors() and not open and not button_at(event.position) and e.chosen<0 and not g.overview
		if mouse_turn:hud.release()
		return true
	if event is InputEventMouseMotion and mouse_turn:
		bearing=wrapf(bearing+event.relative.x*.006,-PI,PI)
		return true
	if event is InputEventMouseButton and event.pressed:
		if button_at(event.position):return true
		if open:
			clear_panel()
			return true
		if event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN] and not indoors():
			zoom=clampf((zoom if zoom>0. else g.camera.size)*(.9 if event.button_index==MOUSE_BUTTON_WHEEL_UP else 1.1),min_size(),max_size())
			return true
	if event is InputEventScreenTouch:
		var id:int=event.index
		if event.pressed:
			if button_at(event.position):return true
			if open:
				clear_panel()
				return true
			if indoors() or e.chosen>=0:return false
			fingers[id]=event.position
			if fingers.size()==2:
				end_porch()
				var both:=fingers.values()
				anchor=(both[0]+both[1])*.5
				distance=maxf(20.,both[0].distance_to(both[1]))
				previous_angle=both[0].angle_to_point(both[1])
				twist=0.
				turning=false
				zoom=clampf(g.camera.size,min_size(),max_size())
				if not free:centre_cam=g.focus+drag_draw
				gesture=true
				hud.release()
				g.player.motion_input=Vector2.ZERO
				g.overview=false
				c.profile.overview=false
				hud.update_switches()
		else:
			fingers.erase(id)
			if gesture:
				if fingers.is_empty():gesture=false
				return true
	if event is InputEventScreenDrag and fingers.has(event.index):
		fingers[event.index]=event.position
		if gesture and fingers.size()==2:
			var both:=fingers.values()
			var mid:Vector2=(both[0]+both[1])*.5
			var d:float=maxf(20.,both[0].distance_to(both[1]))
			var delta:=mid-anchor
			var angle:float=both[0].angle_to_point(both[1])
			var change:=wrapf(angle-previous_angle,-PI,PI)
			if minf(distance,d)>54. and absf(change)<PI*.66:
				if not turning:
					twist+=change
					turning=absf(twist)>TURN_START
					change=twist-signf(twist)*TURN_START
				if turning:bearing=wrapf(bearing+change,-PI,PI)
			previous_angle=angle
			var world:=Vector3(delta.x,0,delta.y/maxf(.25,g.camera.global_basis.z.y)).rotated(Vector3.UP,g.player.camera_yaw)
			centre_cam-=world*(zoom/maxf(size.y,1.))
			zoom=clampf(zoom*distance/d,min_size(),max_size())
			free=true
			clamp_centre()
			anchor=mid
			distance=d
	return gesture
func min_size()->float:
	if e.inside or g.expansion.world.active or g.voyage.active or g.valley.zone>=0:return 9.
	return 6.35
func max_size()->float:return 32. if e.inside else 70.
func clamp_centre()->void:
	if g.expansion.world.active:
		centre_cam=centre_cam.clamp(g.expansion.world.ORIGIN+Vector3(-24,.65,-18),g.expansion.world.ORIGIN+Vector3(24,.65,18))
		return
	var origin:=Vector3.ZERO
	if g.valley.zone>=0:
		var extents:=Vector3(18.35,0,13.35)
		if g.valley.zone in [1,2]:extents=Vector3(15.35,0,11.35)
		elif g.valley.zone>=3:extents=Vector3(20.32,0,15.31)
		var base:Vector3=g.valley.ORIGIN+Vector3.UP*.65
		centre_cam=centre_cam.clamp(base-extents,base+extents)
		return
	if g.voyage.active:
		centre_cam=centre_cam.clamp(g.voyage.ORIGIN+Vector3(-11.92,.65,-10.05),g.voyage.ORIGIN+Vector3(11.92,.65,10.05))
		return
	if e.inside:origin=e.ORIGIN
	var lo:Vector3=origin+(Vector3(-8.,.65,-8.) if e.inside else Vector3(-12.4,.65,-15.))
	var hi:Vector3=origin+(Vector3(8.,.65,8.) if e.inside else Vector3(c.EAST[c.sector],.65,22.))
	centre_cam=centre_cam.clamp(lo,hi)
func tick_camera(dt:float)->void:
	porch_camera(dt)
	var current:int=4+g.valley.zone if g.valley.zone>=0 else 3 if indoors() else (2 if g.voyage.active else (1 if e.inside else 0))
	if where!=current or g.valley.editor.active or g.has_meta("filming") or on_road():
		where=current
		if zoom>0 or free or absf(bearing)>.0001 or porch_target.is_finite():reset_view()
		orbit=0.
		drag_draw=Vector3.ZERO
		return
	if indoors() or e.chosen>=0 or m.daylife.departure_time>0 or m.daylife.photo_time>0:
		reset_view()
		orbit=0.
		drag_draw=Vector3.ZERO
		return
	if g.player.motion_input.length()>.05 and not gesture:free=false
	var alpha:=1. if c.profile.calm else 1.-exp(-18.*dt)
	orbit=lerp_angle(orbit,bearing,alpha)
	if absf(wrapf(bearing-orbit,-PI,PI))<.0002:orbit=bearing
	if zoom>0.:
		if zoom_draw<=0.:zoom_draw=g.camera.size
		zoom_draw=lerpf(zoom_draw,zoom,alpha)
	drag_draw=drag_draw.lerp(centre_cam-g.focus if free else Vector3.ZERO,alpha)
	if not free and drag_draw.length_squared()<.00001:drag_draw=Vector3.ZERO

func apply()->void:
	if not g or g.has_meta("filming") or g.valley.editor.active:return
	if zoom_draw>0.:g.camera.size=zoom_draw
	g.camera.position+=drag_draw

func daily_gift()->void:
	var today:=Time.get_date_dict_from_system()
	var stamp:int=today.year*10000+today.month*100+today.day
	var claimed:bool=c.profile.get("parcel_date",0)>=stamp
	var streak:int=c.profile.get("parcel_count",0)
	var n:=streak%7+1
	var prize:=10+5*n
	var daily:Button=ui.primary17("Подарок сегодня получен" if claimed else "Забрать подарок   ·   День %d/7   ·   +%d монет%s"%[n,prize,"  и  3 💎" if n==7 else ""],claim.bind(stamp))
	daily.disabled=claimed

func journal()->void:
	daily_gift()
	var count:=0
	var stages:int=c.guild.total()
	for st in g.voyage.states:count+=3-st.herbarium.count(0)
	ui.info("Кампания  ·  %d/105 этапов"%[stages+g.voyage.progress()],34)
	ui.info("Фермы  %d/90    ·    Путешествия  %d/15\nДом  %d/5    ·    Сорта в саду  %d/7"%[stages,g.voyage.progress(),e.data.home,e.data.known.count(true)])
	for i in 3:
		if i!=c.region and c.guild.score(i)==0:continue
		ui.info("%s   %d/30   %s"%[c.REGIONS[i],c.guild.score(i),c.guild.stars(c.guild.Book.stars(c.guild.score(i)))],25)
	ui.button(ui.body,"Путь фермы  ·  Глава %d"%(c.guild.Book.chapter(c.guild.number())+1),ui.show_page.bind("Путь фермы"))
	g.climate.panel(ui)
	ui.info("Гербарий   ·   %d/15"%count if count else "В путешествиях можно собрать гербарий.",27)
	for i in 5:
		if g.voyage.states[i].herbarium.count(0)==3:continue
		var names:=PackedStringArray()
		for j in 3:
			var num:int=g.voyage.states[i].herbarium[j]
			names.append(g.voyage.PLANTS[i][j]+" × "+str(num) if num else "…")
		ui.info(g.voyage.NAMES[i]+"   ·   "+"  /  ".join(names))
	ui.button(ui.body,"Карта путешествий",ui.show_page.bind("Путешествия"))
	if c.profile.stats.max()>0 or c.profile.party_cups.max()>0:ui.info("Статистика всех ферм",30)
	for pair in [[0,"Собрано вручную"],[1,"Продаж в лавках"],[2,"Полных поставок"],[3,"Прогнано вредителей"],[4,"Разбужено работников"],[5,"Сот в пасеках"],[6,"Общая выручка"],[8,"Редких цветов"],[9,"Флаконов духов"]]:
		if c.profile.stats[pair[0]]>0:ui.info(pair[1]+"   ·   "+str(c.profile.stats[pair[0]]),25)
	for i in 5:
		if c.profile.party_cups[i]>0:ui.info(g.fair.THEMES[i]+"   ·   "+str(c.profile.party_cups[i]),25)
	ui.info("На этой ферме",30)
	ui.info(c.day_report())
	for k in 8:
		var btn:Button=ui.button(ui.body,"%s   ·   %d на складе   ·   %d продано"%[m.TYPES[k],m.goods[k],c.sold[k]],ui.mark.bind(m.desk(k)))
		skin(btn,["flower","purple","red","bouquet","jam","honey","royal","perfume"][k],44)
		btn.disabled=not m.shops[k].open
func claim(stamp:int)->void:
	if stamp<=c.profile.get("parcel_date",0):return
	var count:int=c.profile.get("parcel_count",0)+1
	c.profile.parcel_count=count
	c.profile.parcel_date=stamp
	m.change_money(10+5*((count-1)%7+1))
	if count%7==0:c.change_gems(3)
	m.audio.cue("coin")
	e.save()
	ui.rebuild()

func orient()->void:
	if OS.get_name()=="Android":
		DisplayServer.screen_set_orientation(DisplayServer.SCREEN_PORTRAIT if c.profile.get("portrait",false) else DisplayServer.SCREEN_SENSOR)
func flip_orientation()->void:
	c.profile["portrait"]=not c.profile.get("portrait",false)
	orient()
	m.save_game()
	ui.rebuild()
