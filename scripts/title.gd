extends Control
## No simulation, autosave, market or movement until the first explicit press.
const PanelUI=preload("res://scripts/welcome_panel.gd")
const COVER=preload("res://art/flower_yard.webp")
const FARM="res://scenes/garden.tscn"
const NAMES:=["Цветочный дворик","Тропический остров","Зимняя оранжерея"]
var file:="user://courtyard-trade.cfg"
var play:Button
var help:Button
var popup
var text:Label
var tagline:Label
var caption:Label
var picture:=TextureRect.new()
var control_column:=VBoxContainer.new()
var busy:=false
var has_save:=false
var ready_farm:PackedScene
var wide:=false
var split:=0.
func _ready()->void:
	get_tree().quit_on_go_back=false
	var summary:=read_profile()
	add_child(picture)
	picture.texture=COVER
	picture.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	picture.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var fade:=TextureRect.new()
	fade.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var tint:=GradientTexture2D.new()
	tint.gradient=Gradient.new()
	tint.gradient.colors=PackedColorArray([Color("#103e3300"),Color("#123d32bf")])
	tint.fill_from=Vector2(.5,.67)
	tint.fill_to=Vector2(.5,1.)
	fade.texture=tint
	add_child(fade)
	fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(control_column)
	control_column.add_theme_constant_override("separation",24)
	caption=PanelUI.caption("С возвращением!" if has_save else "Ваша первая ферма",54,PanelUI.CREAM)
	control_column.add_child(caption)
	text=PanelUI.caption(summary,31,PanelUI.CREAM)
	text.add_theme_color_override("font_outline_color",Color("#254936"))
	text.add_theme_constant_override("outline_size",7)
	control_column.add_child(text)
	play=PanelUI.make_button("Продолжить" if has_save else "Играть",enter,true,59)
	play.custom_minimum_size.y=152
	var glyph:=Image.new()
	glyph.load_svg_from_string('<svg width="48" height="52" xmlns="http://www.w3.org/2000/svg"><path fill="#774021" d="M5 8Q5 1 11 4L43 22Q49 26 43 30L11 48Q5 51 5 44Z"/></svg>')
	play.icon=ImageTexture.create_from_image(glyph)
	play.icon_alignment=HORIZONTAL_ALIGNMENT_LEFT
	play.add_theme_constant_override("h_separation",16)
	for tag in ["normal","hover","pressed","disabled"]:
		play.get_theme_stylebox(tag).set_content_margin(SIDE_LEFT,44.)
	control_column.add_child(play)
	help=PanelUI.make_button("Как играть",instructions,false,39)
	control_column.add_child(help)
	tagline=PanelUI.caption("v0.15.0",23,Color("#fff5d9c9"))
	add_child(tagline)
	resized.connect(layout)
	layout()
	layout.call_deferred()
func read_profile()->String:
	var cfg:=ConfigFile.new()
	if cfg.load(file)!=OK or not cfg.has_section_key("farm","money"):return ""
	var region:int=clampi(int(cfg.get_value("atlas","region",0)),0,2)
	var c:Dictionary=cfg.get_value("farm","campaign",{})
	var level:int=8+int(c.get("guild_save",{}).get("done",0)) if c.get("free",false) else 1+int(c.get("level",0))
	has_save=true
	return NAMES[region]+("   ·   Сезон пройден" if level>30 else "   ·   Уровень %d/30"%maxi(1,level))
func layout()->void:
	if not play or size.x<=0 or size.y<=0:return
	wide=size.x/size.y>.83
	var w:float=size.x
	var h:float=size.y
	split=minf(w*.52,h*.72) if wide else w
	var art_width:=split
	var art_height:=art_width*float(COVER.get_height())/COVER.get_width()
	picture.size=Vector2(art_width,art_height)
	picture.position=Vector2(0,maxf(0.,(h-art_height)*.29))
	var space:=w-split if wide else w
	var center:=w-space*.5
	var bw:=minf(720.,space*.87)
	caption.visible=wide
	caption.add_theme_font_size_override("font_size",clampi(floori(bw/14.),35,53))
	text.visible=has_save or busy or not text.text.is_empty()
	var height:=control_column.get_combined_minimum_size().y
	var cy:=h*.50 if wide else minf(h-height*.5-110.,h*.842)
	control_column.size=Vector2(bw,height)
	control_column.position=Vector2(center-control_column.size.x*.5,cy-height*.5).round()
	tagline.position=Vector2(center-tagline.size.x*.5,h-78.)
	queue_redraw()
func _draw()->void:
	draw_rect(Rect2(Vector2.ZERO,size),Color("#134e43"))
	if wide:
		for i in 12:
			var r:=float(i)
			var pos:=Vector2(split+(size.x-split)*(.5+.5*cos(r*2.7)),size.y*(.5+.47*sin(r*2.4)))
			draw_circle(pos,55.+27.*sin(r*2.1),Color("#d5f9990b"))
	else:
		draw_rect(Rect2(Vector2.ZERO,Vector2(size.x,picture.position.y+2)),Color("#1cb7dc"))
		var y:=minf(size.y,picture.position.y+picture.size.y)
		if y<size.y:draw_rect(Rect2(0,y-1,size.x,size.y-y+1),Color("#759432"))
func instructions()->void:
	if busy or is_instance_valid(popup):return
	popup=PanelUI.new()
	add_child(popup)
func enter()->void:
	if busy or is_instance_valid(popup):return
	busy=true
	play.disabled=true
	help.disabled=true
	play.text="Загрузка…"
	play.icon=null
	# Allow the pressed state to be presented before loading the 3D assets.
	await get_tree().process_frame
	await get_tree().process_frame
	if not is_inside_tree():return
	ready_farm=load(FARM)
	if ready_farm!=null and get_tree().change_scene_to_packed(ready_farm)==OK:return
	text.text="Не удалось загрузить ферму"
	play.text="Повторить"
	play.disabled=false
	help.disabled=false
	busy=false
	layout()
func back()->void:
	if busy:return
	if is_instance_valid(popup):popup.back()
	elif get_tree().current_scene==self:get_tree().quit()
func _notification(what:int)->void:
	if what==NOTIFICATION_WM_GO_BACK_REQUEST and is_inside_tree():back()
func _input(e:InputEvent)->void:
	if e is InputEventKey and e.pressed and not e.echo:
		if e.keycode==KEY_ESCAPE:back()
		elif e.keycode in [KEY_SPACE,KEY_ENTER,KEY_KP_ENTER]:
			if is_instance_valid(popup):popup.back()
			else:enter()
		else:return
		if is_inside_tree():get_viewport().set_input_as_handled()
