extends SceneTree
# Tour of the real districts on a disposable late-game profile. The camera is
# directed for the recording, and only the captions belong to this test.
const PanelUI=preload("res://scripts/welcome_panel.gd")
const SEQUENCE:=[8,10,-16,12,19,-15,15,21,18,24,-25,26,-29,29,28,31,34,30]
const GALLERY:=[8,9,10,11,12,13,14,15,16,17,18,19,20,21,22,23,24,25,26,27,28,29,30,31,32,33,34,108,112,115,118,124,126,128]
var g
var x
var w
var banner:=CanvasLayer.new()
var name_tag:Label
var place:Label
var ready:=false
var cut:=-1
var age:=0.
var frame:=0
var photos:=false
var title
func _initialize()->void:
	call_deferred("start")
func start()->void:
	photos="--photos" in OS.get_cmdline_user_args()
	if photos:
		setup()
		ready=true
		return
	title=load("res://scenes/title.tscn").instantiate()
	title.file="user://regions-tour-%d.cfg"%OS.get_process_id()
	root.add_child(title)
	ready=true
func setup()->void:
	g=load("res://scenes/garden.tscn").instantiate()
	g.persist_trade=false
	g.set_meta("filming",true)
	root.add_child(g)
	x=g.expansion
	w=x.world
	var c=g.market.campaign
	c.level=6
	c.sector=4
	c.free=true
	c.guild.state.done=23
	c.guild.remember()
	g.market.money=31200
	x.economy.group.house=5
	x.economy.group.stores[0]=3
	x.economy.group.land[0]=3
	x.economy.group.manager[0]=true
	x.data.breed=[0,1,2,3,4,5]
	c.day=82.
	g.climate.light()
	g.market.region_menu.close()
	g.controls.get_parent().hide()
	if photos or DisplayServer.get_name()=="headless":g.market.audio.set_enabled(false)
	if photos:return
	root.add_child(banner)
	var strip:=Panel.new()
	banner.add_child(strip)
	strip.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	strip.offset_left=-424
	strip.offset_right=424
	strip.offset_top=85
	strip.offset_bottom=247
	var skin:=StyleBoxFlat.new()
	skin.bg_color=Color("#123e37ed")
	skin.border_color=Color("#f8cd7d")
	skin.set_border_width_all(3)
	skin.set_corner_radius_all(41)
	strip.add_theme_stylebox_override("panel",skin)
	place=PanelUI.caption("",30,Color("#ffcd74"))
	name_tag=PanelUI.caption("",47,Color("#fff6e3"))
	strip.add_child(place)
	strip.add_child(name_tag)
	place.position=Vector2(12,14)
	place.size=Vector2(824,49)
	name_tag.position=Vector2(12,60)
	name_tag.size=Vector2(824,78)
func show_site(n:int)->void:
	if w.riding:w.finish_ride(false)
	g.controls.release()
	if n<0:
		x.visit(-n,true)
		place.text="В ПУТИ    /    "+w.ZONES[w.region(-n)]
		name_tag.text={16:"На грузовике",15:"На катере",25:"На поезде",29:"На самолёте"}[-n]
		return
	if n>100:
		x.visit(n-100)
		aim(n,0.)
		return
	x.visit(n)
	if n==24:w.world_time=2.6
	if n==29:w.world_time=5.1
	if not photos:
		place.text=w.ZONES[w.zone]+"    /    "+("УРОВЕНЬ %d"%n if n<=30 else "ПОСЛЕ ФИНАЛА")
		name_tag.text=x.title(n)
		if name_tag.text.length()>23:name_tag.add_theme_font_size_override("font_size",41)
		else:name_tag.add_theme_font_size_override("font_size",47)
	aim(n,0.)
	print("Visit ",n," ",x.title(n))
func aim(n:int,amount:float)->void:
	if n<0:
		g.controls.finger=0
		var ix:=mini(4,w.boxes)
		var steer:float=clampf((w.cargo[ix].position.x-w.car_x)*1.5,-1.,1.)
		g.controls.offset=Vector2(steer*g.controls.RADIUS,0)
		return
	var focus:Vector3=w.ORIGIN+w.site_position(n)+Vector3(0,1.25,1.05)
	if n in [28,30,31,21]:focus.y=2.16
	if n in [14,15,26]:focus.z-=1.85
	if n in [24,25]:focus.z-=1.45
	g.book.orbit=deg_to_rad(-11.+amount*13.)
	var span:=15.7 if n in [10,12,15,24,25,26,29,28,34] else 14.5
	if photos:
		span=12.4 if n in [14,15,21,24,25,26,28,29,30,31] else 10.1
	else:
		span+=3.*(1.-amount)
		if n in [8,12,18,24,28,31,30]:span+=3.8
		if n==8:span+=6.*(1.-amount)
	if n>100:
		span=34.5
		g.book.orbit=deg_to_rad(-25.)
		focus=w.ORIGIN
	g.set_meta("shot_focus",focus)
	g.set_meta("shot_size",span)
	g.focus=focus
	g.camera.size=span
	g.position_camera()
func _process(dt:float)->bool:
	if not ready:return false
	if photos:
		if frame%6==0:
			cut+=1
			if cut>=GALLERY.size():
				print("PASS: district photos")
				quit()
				return true
			show_site(GALLERY[cut])
		if frame%6==5:
			var file:="res://build/zone%02d.png"%GALLERY[cut]
			if root.get_texture().get_image().save_png(file)!=OK:
				push_error("Image could not be saved")
				quit(1)
		frame+=1
		return false
	age+=dt
	var seconds:=1.78
	if cut>=0 and SEQUENCE[cut]<0:seconds=2.55
	if cut<0:seconds=1.45
	if age>=seconds:
		if cut<0:
			title.free()
			setup()
		age=0.
		cut+=1
		if cut>=SEQUENCE.size():
			print("PASS: district tour")
			quit()
			return true
		show_site(SEQUENCE[cut])
	if cut>=0:aim(SEQUENCE[cut],age/seconds)
	return false
