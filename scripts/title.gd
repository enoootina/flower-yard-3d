extends Control
## No market, timers or save writes until the user chooses an action.
const PanelUI=preload("res://scripts/welcome_panel.gd")
const Guide=preload("res://scripts/field_guide.gd")
const Slots=preload("res://scripts/start17_slots.gd")
const Dialog=preload("res://scripts/start17_dialog.gd")
const COVER=preload("res://art/flower_yard.webp")
const FARM="res://scenes/garden.tscn"
const NAMES:=Slots.NAMES
var file:="user://courtyard-trade.cfg"
var play:Button
var new_game:Button
var settings:Button
var games:Button
var models:Button
var help:Button
var popup
var text:Label
var tagline:Label
var caption:Label
var picture:=TextureRect.new()
var control_column:=Panel.new()
var busy:=false
var has_save:=false
var broken:=false
var archives:=[]
var copies:=[]
var ready_farm:PackedScene
var wide:=false
var split:=0.
var bottom:=[]
var previous_back:=-500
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
	tint.gradient.colors=PackedColorArray([Color("#103e3300"),Color("#123d32ce")])
	tint.fill_from=Vector2(.5,.67)
	tint.fill_to=Vector2(.5,1.)
	fade.texture=tint
	add_child(fade)
	fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(control_column)
	var frame:=PanelUI.face(Color("#fff7df"),Color("#e5b16a"),50)
	frame.shadow_size=18
	frame.shadow_color=Color("#392c204d")
	frame.shadow_offset=Vector2(0,12)
	control_column.add_theme_stylebox_override("panel",frame)
	caption=PanelUI.caption("С возвращением!" if has_save else "Ваша первая ферма",47,PanelUI.GREEN)
	control_column.add_child(caption)
	text=PanelUI.caption(summary,32,PanelUI.GREEN)
	control_column.add_child(text)
	play=PanelUI.make_button("Продолжить" if has_save else ("Моя ферма" if broken else "Новая игра"),enter,true,51)
	play.custom_minimum_size.y=129
	var glyph:=Image.new()
	glyph.load_svg_from_string('<svg width="48" height="52" xmlns="http://www.w3.org/2000/svg"><path fill="#774021" d="M5 8Q5 1 11 4L43 22Q49 26 43 30L11 48Q5 51 5 44Z"/></svg>')
	play.icon=ImageTexture.create_from_image(glyph)
	for key in ["normal","hover","pressed","disabled"]:
		play.get_theme_stylebox(key).set_content_margin(SIDE_LEFT,36.)
	play.add_theme_constant_override("h_separation",20)
	control_column.add_child(play)
	if has_save or broken:
		new_game=shortcut("Новая игра","flower",dialog.bind("new"))
	else:new_game=play
	settings=shortcut("Настройки","gear",dialog.bind("settings"))
	help=shortcut("Как играть","book",instructions)
	games=PanelUI.make_button("Мои игры",dialog.bind("list"),false,33)
	games.icon=Guide.icon("home")
	games.custom_minimum_size.y=95.
	games.add_theme_constant_override("h_separation",15)
	control_column.add_child(games)
	games.visible=not archives.is_empty() or not copies.is_empty()
	if broken and not copies.is_empty():
		play.text="Восстановить"
		caption.text="Есть копии вашей фермы"
	models=PanelUI.make_button("3D-модели",open_studio,false,37)
	models.name="Models"
	var cube:=Image.new()
	cube.load_svg_from_string('<svg width="61" height="61" viewBox="0 0 64 64" xmlns="http://www.w3.org/2000/svg"><g stroke="#fff1bc" stroke-width="2.8" stroke-linejoin="round"><path fill="#ffc957" d="M32 6L55 18L32 30L9 18Z"/><path fill="#52b592" d="M9 18L32 30V56L9 43Z"/><path fill="#2b7569" d="M32 30L55 18V43L32 56Z"/></g></svg>')
	models.icon=ImageTexture.create_from_image(cube)
	models.add_theme_constant_override("h_separation",12)
	models.custom_minimum_size.y=99.
	add_child(models)
	tagline=PanelUI.caption("v0.29.4",23,Color("#fff5d9"))
	add_child(tagline)
	resized.connect(reflow)
	reflow()
var settling:=0
func reflow()->void:
	# A size change can arrive before the first font and icon measures.
	# Let the new parent bounds and button minimum sizes settle as well.
	layout()
	settling=3
	set_process(true)
func _process(_delta:float)->void:
	if settling<=0:
		set_process(false)
		return
	settling-=1
	layout()
func shortcut(label:String,symbol:String,action:Callable)->Button:
	var b:=PanelUI.make_button(label,action,false,32)
	b.icon=Guide.icon(symbol)
	b.icon_alignment=HORIZONTAL_ALIGNMENT_CENTER
	b.vertical_icon_alignment=VERTICAL_ALIGNMENT_TOP
	b.add_theme_constant_override("v_separation",0)
	b.add_theme_constant_override("h_separation",16)
	b.custom_minimum_size.y=105.
	b.clip_text=true
	b.add_theme_constant_override("icon_max_width",64)
	control_column.add_child(b)
	bottom.append(b)
	return b
func read_profile()->String:
	var state:=Slots.read(file)
	if state.is_empty() and Slots.repair(file):
		state=Slots.read(file)
	has_save=not state.is_empty()
	broken=not has_save and FileAccess.file_exists(file)
	archives=Slots.list_saves(file)
	copies=Slots.backups(file)
	if has_save:return state.summary
	if broken:return "Не удалось открыть сохранение"
	return "Первая ферма   ·   30 монет на старте"
func place(node:Control,x:float,y:float,w:float,h:float)->void:
	node.size=Vector2(w,h).floor()
	node.position=Vector2(x,y).round()
func layout()->void:
	if not play or size.x<=0 or size.y<=0:return
	wide=size.x/size.y>.78
	var w:float=size.x
	var h:float=size.y
	split=minf(w*.52,h*.72) if wide else w
	var art_width:=split
	var art_height:=art_width*float(COVER.get_height())/COVER.get_width()
	picture.size=Vector2(art_width,art_height)
	picture.position=Vector2(0,maxf(0.,(h-art_height)*.29))
	# Keep the preview link in the sky between the logo and the barn.
	var mw:=maxf(334.,models.get_combined_minimum_size().x+43.)
	place(models,art_width-mw-34.,picture.position.y+art_height*.253,mw,103.)
	var space:=w-split if wide else w
	var center:=w-space*.5
	var bw:=minf(956.,space*.921)
	var tw:=bw-68.
	caption.visible=wide
	caption.add_theme_font_size_override("font_size",clampi(floori(bw/15.),36,51))
	text.add_theme_font_size_override("font_size",clampi(floori(tw/21.2),27,34))
	while text.get_combined_minimum_size().x>tw and text.get_theme_font_size("font_size")>22:
		text.add_theme_font_size_override("font_size",text.get_theme_font_size("font_size")-1)
	play.add_theme_font_size_override("font_size",clampi(floori(tw/12.),39,52))
	var start_y:=146. if wide else 34.
	var archive_h:=116. if games.visible else 0.
	var n:=bottom.size()
	var cell:=floorf((tw-14.*(n-1))/n)
	for i in n:
		var b:Button=bottom[i]
		b.icon_alignment=HORIZONTAL_ALIGNMENT_LEFT if wide else HORIZONTAL_ALIGNMENT_CENTER
		b.vertical_icon_alignment=VERTICAL_ALIGNMENT_CENTER if wide else VERTICAL_ALIGNMENT_TOP
		for key in ["normal","hover","pressed","disabled"]:
			b.get_theme_stylebox(key).set_content_margin(SIDE_LEFT,30. if wide else 9.)
		b.add_theme_font_size_override("font_size",37 if wide else clampi(floori(cell/7.7),25,34))
	var action_h:=111. if wide else 146.
	for b in bottom:action_h=maxf(action_h,ceilf(b.get_combined_minimum_size().y))
	var button_height:=maxf(144.,ceilf(play.get_combined_minimum_size().y))
	var primary_y:=start_y+70.+archive_h
	var baseline:=primary_y+button_height+20.
	var bh:=baseline+(n*(action_h+17.) if wide else action_h)+34.
	var cy:=h*.50 if wide else minf(h-bh*.5-71.,h*.824-primary_y-button_height*.5+bh*.5)
	place(control_column,center-bw*.5,cy-bh*.5,bw,bh)
	if wide:place(caption,34,44,tw,70)
	place(text,34,start_y,tw,48)
	if games.visible:place(games,34,start_y+64.,tw,95.)
	place(play,34,primary_y,tw,button_height)
	for i in n:
		var b:Button=bottom[i]
		if wide:place(b,34,baseline+(action_h+17.)*i,tw,action_h)
		else:place(b,34.+i*(cell+14.),baseline,cell,action_h)
	place(tagline,center-bw*.5,h-59.,bw,41.)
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
func open_studio()->void:
	if busy or is_instance_valid(popup):return
	# Load the gallery and its catalogue only on explicit entry.
	popup=load("res://scripts/studio27.gd").new()
	add_child(popup)

func instructions()->void:
	if busy or is_instance_valid(popup):return
	popup=PanelUI.new()
	add_child(popup)
func dialog(mode:String)->void:
	if busy or is_instance_valid(popup):return
	popup=Dialog.new()
	popup.host=self
	popup.mode=mode
	add_child(popup)
func prepare_play()->bool:
	if ready_farm==null:ready_farm=load(FARM)
	return ready_farm!=null
func enter()->void:
	if busy or is_instance_valid(popup):return
	if broken:
		dialog("broken" if copies.is_empty() else "list")
		return
	busy=true
	for b in bottom+[play,games,models]:b.disabled=true
	play.text="Загрузка…"
	play.icon=null
	await get_tree().process_frame
	await get_tree().process_frame
	if not is_inside_tree():return
	if prepare_play() and get_tree().change_scene_to_packed(ready_farm)==OK:return
	text.text="Не удалось загрузить ферму"
	play.text="Повторить"
	for b in bottom+[play,games,models]:b.disabled=false
	busy=false
	layout()
func back()->void:
	if busy:return
	if is_instance_valid(popup):popup.back()
	elif get_tree().current_scene==self:get_tree().quit()
func system_back()->void:
	var now:=Time.get_ticks_msec()
	if now-previous_back<210:return
	previous_back=now
	back()
func _notification(what:int)->void:
	if what==NOTIFICATION_WM_GO_BACK_REQUEST and is_inside_tree():system_back()
func _input(e:InputEvent)->void:
	if e is InputEventKey and e.pressed and not e.echo:
		if e.keycode==KEY_ESCAPE:system_back()
		elif e.keycode in [KEY_SPACE,KEY_ENTER,KEY_KP_ENTER]:
			if is_instance_valid(popup):popup.back()
			else:enter()
		else:return
		if is_inside_tree():get_viewport().set_input_as_handled()
