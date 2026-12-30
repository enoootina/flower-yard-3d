extends SceneTree
# Tour of the real districts on a disposable late-game profile. The camera is
# directed for the recording, and only the captions belong to this test.
const PanelUI=preload("res://scripts/welcome_panel.gd")
const SEQUENCE:=[8,10,12,19,15,21,18,24,25,26,29,28,31,34,30]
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
	x.visit(n)
	if not photos:
		place.text=w.ZONES[w.zone]+"    /    "+("УРОВЕНЬ %d"%n if n<=30 else "ПОСЛЕ ФИНАЛА")
		name_tag.text=x.title(n)
		if name_tag.text.length()>23:name_tag.add_theme_font_size_override("font_size",41)
		else:name_tag.add_theme_font_size_override("font_size",47)
	aim(n,0.)
	print("Visit ",n," ",x.title(n))
func aim(n:int,amount:float)->void:
	var focus:Vector3=w.ORIGIN+w.site_position(n)+Vector3(0,1.08,1.05)
	g.book.orbit=deg_to_rad(-11.+amount*13.)
	var span:=15.7 if n in [10,12,15,24,25,26,29,28,34] else 14.5
	if photos:span=9.8
	else:span+=1.4*(1.-amount)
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
			if cut>=SEQUENCE.size():
				print("PASS: district photos")
				quit()
				return true
			show_site(SEQUENCE[cut])
		if frame%6==5:
			var file:="res://build/zone%02d.png"%SEQUENCE[cut]
			if root.get_texture().get_image().save_png(file)!=OK:
				push_error("Image could not be saved")
				quit(1)
		frame+=1
		return false
	age+=dt
	var seconds:=1.6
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
	if cut>=0:aim(SEQUENCE[cut],age/1.6)
	return false
