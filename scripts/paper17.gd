extends RefCounted
## Shared ink, paper and illustrated signposts for the farm journal.
const INK:=Color("#1c463c")
const SOFT:=Color("#506454")
const PINE:=Color("#174d40")
const LEAF:=Color("#28705a")
const PAPER:=Color("#fff5db")
const BROWN:=Color("#73411f")
const HONEY:=Color("#ffcf61")
const PALE:=Color("#fffdf1")
const LINE:=Color("#dcceb0")
const TEXTS:=[&"font_color",&"font_pressed_color",&"font_hover_color",&"font_hover_pressed_color",&"font_focus_color"]
static var fonts:={}
static var icons:={}
static func weight(control:Control,points:int,bold:=false)->void:
	control.add_theme_font_size_override("font_size",points)
	if not bold:return
	if not fonts.has(1):
		var face:=FontVariation.new()
		face.base_font=ThemeDB.fallback_font
		face.variation_embolden=.68
		fonts[1]=face
	control.add_theme_font_override("font",fonts[1])
# Narrow windows use the same canvas width in normal and large modes.
# Apply the reading preference to labels in the journal's active card tree.
static func large_card(node:Node)->bool:
	while node:
		if node.has_meta("large_cards"):return node.get_meta("large_cards")
		node=node.get_parent()
	return false

static func label(parent:Control,txt:String,points:int,paint:=INK,bold:=false)->Label:
	var t:=Label.new()
	t.text=txt
	t.add_theme_color_override("font_color",paint)
	weight(t,points+(3 if points<=34 and large_card(parent) else 0),bold)
	t.mouse_filter=Control.MOUSE_FILTER_IGNORE
	t.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(t)
	return t
static func box(fill:Color,edge:Color,radius:=22,lip:=3,gap:=12)->StyleBoxFlat:
	var a:=StyleBoxFlat.new()
	a.bg_color=fill
	a.border_color=edge
	a.set_border_width_all(2 if lip else 0)
	a.border_width_bottom=lip
	a.set_corner_radius_all(radius)
	a.corner_detail=10
	for side in [SIDE_LEFT,SIDE_TOP,SIDE_RIGHT,SIDE_BOTTOM]:a.set_content_margin(side,gap)
	return a
static func tint(b:Button,col:Color,muted:=Color("#626956"))->void:
	for mode in TEXTS:b.add_theme_color_override(mode,col)
	b.add_theme_color_override("font_disabled_color",muted)
static func skin(b:Button,fill:Color,edge:Color,ink:Color,radius:=23,lip:=6,pad:=13)->void:
	var base:=box(fill,edge,radius,lip,pad)
	base.set_content_margin(SIDE_LEFT,pad+4)
	base.set_content_margin(SIDE_RIGHT,pad+4)
	b.add_theme_stylebox_override("normal",base)
	var hover:StyleBoxFlat=base.duplicate()
	hover.bg_color=fill.lerp(Color("#ffdf92"),.12)
	b.add_theme_stylebox_override("hover",hover)
	var push:StyleBoxFlat=base.duplicate()
	push.bg_color=fill.darkened(.08)
	push.border_width_bottom=2
	b.add_theme_stylebox_override("pressed",push)
	b.add_theme_stylebox_override("hover_pressed",push)
	var off:StyleBoxFlat=base.duplicate()
	off.bg_color=Color("#eee9d6")
	off.border_color=Color("#d7cfb6")
	off.border_width_bottom=2
	b.add_theme_stylebox_override("disabled",off)
	var focus:=box(Color.TRANSPARENT,Color("#d29133"),radius,3,0)
	b.add_theme_stylebox_override("focus",focus)
	tint(b,ink)
static func primary(b:Button)->Button:
	skin(b,HONEY,Color("#d59136"),Color("#56331b"),25,7)
	var large:=large_card(b)
	weight(b,33 if large else 30,true)
	b.custom_minimum_size.y=103 if large else 93
	return b
static func journal(ui,rows:VBoxContainer,bar:HBoxContainer)->void:
	var base:=box(PAPER,Color("#edc687"),42,9,24)
	base.shadow_color=Color("#0c251d70")
	base.shadow_size=22
	base.shadow_offset=Vector2(0,12)
	ui.modal.add_theme_stylebox_override("panel",base)
	var head:=PanelContainer.new()
	var bg:=box(PINE,Color("#113f32"),28,5,11)
	head.add_theme_stylebox_override("panel",bg)
	rows.add_child(head)
	rows.move_child(head,0)
	bar.reparent(head,false)
	bar.custom_minimum_size.y=91
	skin(ui.root_button,Color("#316c58"),Color("#477f64"),PALE,21,3,8)
	skin(ui.back_button,Color("#316c58"),Color("#477f64"),PALE,21,3,8)
	weight(ui.status,34,true)
	weight(ui.current_detail,24)
	ui.status.add_theme_color_override("font_color",PALE)
	ui.current_detail.add_theme_color_override("font_color",Color("#ffdf96"))
	ui.status.autowrap_mode=TextServer.AUTOWRAP_OFF
	ui.status.clip_text=true
	ui.status.custom_minimum_size=Vector2(0,46)
	ui.status.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	ui.current_detail.max_lines_visible=2
	ui.body.add_theme_constant_override("separation",13)
	var theme:=Theme.new()
	theme.set_color("font_color","Label",INK)
	theme.set_font_size("font_size","Label",26)
	ui.body.theme=theme
	var sc:VScrollBar=ui.scroll.get_v_scroll_bar()
	sc.add_theme_stylebox_override("scroll",box(Color("#f3e7c9"),LINE,7,0,6))
	for id in ["grabber","grabber_highlight","grabber_pressed"]:sc.add_theme_stylebox_override(id,box(Color("#87a88b"),LEAF,8,0,6))
	skin(ui.return_button,LEAF,Color("#154a3c"),PALE,25,7,14)
	weight(ui.return_button,32,true)
	ui.return_button.custom_minimum_size.y=95
	primary(ui.next_level_button)
static func note(ui,title:String,detail:String,id:String)->PanelContainer:
	var panel:=PanelContainer.new()
	ui.body.add_child(panel)
	panel.add_theme_stylebox_override("panel",box(Color("#e1efd9"),Color("#bbd7b4"),24,3,18))
	panel.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var row:=HBoxContainer.new()
	panel.add_child(row)
	row.mouse_filter=Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation",18)
	var art:=TextureRect.new()
	art.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	art.custom_minimum_size=Vector2(88,86)
	art.texture=ui.Guide.pictogram(ui,id)
	art.mouse_filter=Control.MOUSE_FILTER_IGNORE
	row.add_child(art)
	var lines:=VBoxContainer.new()
	lines.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	lines.mouse_filter=Control.MOUSE_FILTER_IGNORE
	row.add_child(lines)
	lines.add_theme_constant_override("separation",6)
	if not title.is_empty():label(lines,title,30,INK,true)
	if not detail.is_empty():label(lines,detail,26,Color("#395943"))
	return panel
static func seal(id:String)->Texture2D:
	if icons.has(id):return icons[id]
	if not ART.has(id):return null
	var pic:=Image.new()
	var svg:='<svg xmlns="http://www.w3.org/2000/svg" width="100" height="100" viewBox="0 0 100 100"><ellipse fill="#533623" opacity=".14" cx="50" cy="85" rx="38" ry="6"/><g stroke="#493627" stroke-linejoin="round" stroke-linecap="round" stroke-width="3.5">'+str(ART[id])+'</g></svg>'
	if pic.load_svg_from_string(svg,1.8)!=OK:return null
	icons[id]=ImageTexture.create_from_image(pic)
	return icons[id]
const ART:={
"tractor":'<path fill="#ef8660" d="M17 44L35 25L54 21L83 43V81H17Z"/><path fill="#d55c43" d="M64 45L83 41V81H64Z"/><path fill="#fcb55a" d="M32 43H60V81H32Z"/><path fill="#9d6040" d="M27 81V51H56V81Z"/><path fill="none" stroke="#ffe0a2" d="M30 54L53 78M53 54L30 78"/><path fill="#398a71" d="M8 47L22 22L42 11L66 16L90 43L68 48L42 23L15 51Z"/><path stroke="#a9dab1" fill="none" d="M50 17L66 34M63 21L78 37"/><path stroke="#914132" fill="#ffefab" d="M37 33H48V44H37Z"/><path stroke="#3b623c" fill="#75bb5e" d="M76 84Q52 84 59 65Q74 66 76 77Q78 58 94 60Q95 76 76 84Z"/><circle fill="#ffcc58" cx="78" cy="68" r="7"/>',
"cart":'<path fill="#91543a" d="M8 24H23L35 65H81L78 73H29L17 32H8Z"/><path fill="#65ae73" d="M55 48Q40 13 32 19Q28 29 55 48Q58 22 80 13Q85 31 55 48"/><path fill="#f98c85" d="M53 24Q37 17 42 7Q56 5 61 14Q67 7 76 10Q79 23 62 29Z"/><path fill="#f9aa58" d="M25 35H91L82 63H33Z"/><path fill="none" stroke="#ffe497" d="M34 43H84M38 52H79"/><path fill="none" d="M45 36L48 63M73 36L70 63"/><circle fill="#34645e" cx="39" cy="77" r="11"/><circle fill="#34645e" cx="77" cy="77" r="11"/><path stroke="#ffd574" stroke-width="6" d="M39 77h.1M77 77h.1"/>',
"home":'<path fill="#ffdd91" d="M18 45L48 19L80 43V82H18Z"/><path fill="#aa7149" d="M63 31V13H75V42Z"/><path fill="#f27f59" d="M8 42L47 10L92 44L82 52L48 26L16 53Z"/><path stroke="#ffbf86" fill="none" d="M21 36L47 15L74 35"/><path fill="#46a399" d="M34 81V61A12 12 0 0 1 58 61V81Z"/><circle fill="#fff5a8" stroke="none" cx="51" cy="67" r="3"/><circle fill="#e1f4d0" cx="48" cy="38" r="6"/><path fill="#7fba64" d="M9 83Q1 65 17 63Q18 49 29 60L34 83ZM62 83Q52 67 67 64Q68 46 79 58Q99 58 88 83Z"/><path stroke="#f98968" stroke-width="9" d="M74 66h.1M82 74h.1M17 71h.1"/>',
"check":'<path fill="#bf7743" d="M20 17L74 13L82 82L26 88Z"/><path fill="#fff2c2" d="M27 22L68 20L75 76L32 80Z"/><path fill="#ec9860" d="M34 14L41 13Q44 0 53 12L60 11L62 25L35 27Z"/><path fill="none" stroke="#378969" stroke-width="5" d="M35 39L40 44L50 33M37 57L42 62L52 51"/><path d="M55 39L64 38M56 59L66 58"/><path fill="#ffc650" d="M75 48L91 56L73 82L60 88L60 73Z"/><path fill="#ff8980" d="M75 48L80 41L95 50L91 56Z"/>',
"route":'<path fill="#ffe1a0" d="M9 25L37 15L63 26L88 18L94 78L66 86L38 78L7 86Z"/><path fill="#aad382" d="M9 24L37 15L38 78L7 86ZM64 26L88 18L94 78L66 86Z"/><path stroke="#64b5c5" stroke-width="7" fill="none" d="M12 57L36 42L48 61L67 66L88 47"/><path d="M19 71L29 69M39 66L45 62M54 57L58 53" fill="none" stroke-width="5"/><path fill="#e86955" d="M62 59C56 51 39 34 41 23C44 0 80 2 82 24C82 37 71 50 62 59Z"/><circle fill="#fff4c2" cx="62" cy="26" r="9"/>',
"cup":'<path fill="none" stroke="#d58325" stroke-width="10" d="M29 27H11Q10 51 35 50M72 27H89Q90 51 64 50"/><path fill="#f8b23c" d="M24 18H76Q73 51 56 56V70H66L71 80H30L35 70H44V56Q27 51 24 18Z"/><path fill="#ffe277" d="M21 12H79V23H21Z"/><path fill="#fff4a8" stroke="#ae641f" stroke-width="2.5" d="M50 26L55 34L64 35L58 42L59 51L50 46L41 51L42 42L36 35L46 34Z"/><path fill="#25765b" d="M26 75H75V86H26Z"/><path stroke="#ffdc60" d="M9 12v8M5 16h8M85 62v12M79 68h12"/>',
"star":'<path fill="#8bb756" d="M44 76L25 89L28 63L11 55L29 45L26 20L47 29L67 12L70 40L93 50L72 66L75 87Z"/><path fill="#ffb535" d="M50 5L64 32L94 37L72 60L76 89L50 75L23 89L28 58L6 36L37 32Z"/><path fill="#ffe994" stroke="none" d="M50 14L61 38L84 41L58 52L49 66L35 55L17 41L41 38Z"/><path stroke="#fff9db" stroke-width="6" d="M46 27L42 36L31 38" fill="none"/>'
}

# Some late-game pages set their own colours for the old dark panel.
# Preserve coloured emphasis while adapting text on the paper surface.
static func legibility(container:Control)->void:
	for item in container.get_children():
		if item is Label:
			item.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
			var col:Color=item.get_theme_color("font_color")
			if col.get_luminance()>.40:
				item.add_theme_color_override("font_color",BROWN if col.r>col.b*1.14 else (LEAF if col.g>col.r else INK))
		elif item is Button:
			var base=item.get_theme_stylebox("normal")
			if base is StyleBoxFlat and base.bg_color.get_luminance()>.56:
				if item.get_theme_color("font_color").get_luminance()>.40:tint(item,INK)
				if item.get_theme_color("font_disabled_color").get_luminance()>.42 and item.get_theme_stylebox("disabled").bg_color.get_luminance()>.5:
					item.add_theme_color_override("font_disabled_color",SOFT)
