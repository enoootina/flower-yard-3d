extends Control
## Cold-start panels never instantiate the garden scene or tick gameplay.
const Style=preload("res://scripts/welcome_panel.gd")
const Prefs=preload("res://scripts/start17_prefs.gd")
const Guide=preload("res://scripts/field_guide.gd")
const Slots=preload("res://scripts/start17_slots.gd")
const OPTIONS:=[["sound_on","Звуки игры"],["vibrate","Вибрация"],["detail","Графика"],["fps","Частота кадров"],["battery","Экономия заряда"],["calm","Меньше эффектов"],["ui15","Размер интерфейса"],["stick15","Джойстик"],["labels","Надписи на зданиях"],["portrait","Ориентация экрана"]]
var host
var mode:=""
var selected:Dictionary={}
var options:Dictionary
var card:=PanelContainer.new()
var rows:=VBoxContainer.new()
var header:=VBoxContainer.new()
var footer:=VBoxContainer.new()
var scroll:=ScrollContainer.new()
var body:=VBoxContainer.new()
var buttons:Dictionary={}
var primary:Button
var cancel:Button
var warning:Label
var pending:=false
func _ready()->void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter=Control.MOUSE_FILTER_STOP
	var dim:=ColorRect.new()
	add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color=Color("#142d26c9")
	dim.mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(card)
	var frame:=Style.face(Color("#fff7df"),Color("#e2af6a"),52)
	frame.set_content_margin_all(38.)
	card.add_theme_stylebox_override("panel",frame)
	rows.add_theme_constant_override("separation",18)
	card.add_child(rows)
	rows.add_child(header)
	rows.add_child(scroll)
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL
	body.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation",14)
	scroll.add_child(body)
	rows.add_child(footer)
	footer.add_theme_constant_override("separation",12)
	resized.connect(fit)
	options=Prefs.from_save(host.file)
	build()
func fit()->void:
	if not card.is_inside_tree() or size.x<=0:return
	var w:=minf(940.,size.x-64.)
	var h:=minf(size.y-126.,1580.) if mode=="settings" else minf(size.y-126.,1024.)
	if mode in ["new","restore","broken"]:
		h=minf(size.y-126.,maxf(685.,rows.get_combined_minimum_size().y+body.get_combined_minimum_size().y+106.))
	elif mode=="list":h=minf(h,maxf(671.,rows.get_combined_minimum_size().y+body.get_combined_minimum_size().y+105.))
	card.size=Vector2(w,h)
	card.position=((size-card.size)*.5).round()
func wipe(parent:Node)->void:
	for child in parent.get_children():
		parent.remove_child(child)
		child.queue_free()
func build()->void:
	wipe(header)
	wipe(body)
	wipe(footer)
	buttons.clear()
	primary=null
	scroll.scroll_vertical=0
	var headings:={"settings":"Настройки","new":"Начать заново?","list":"Мои игры","restore":"Сменить игру?","broken":"Сохранение недоступно"}
	var heading:=HBoxContainer.new()
	heading.alignment=BoxContainer.ALIGNMENT_CENTER
	heading.add_theme_constant_override("separation",17)
	var icon:=TextureRect.new()
	icon.texture=Guide.icon({"settings":"gear","new":"flower","list":"book","restore":"home","broken":"book"}[mode])
	icon.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	heading.add_child(icon)
	heading.add_child(Style.caption(headings[mode],49,Style.GREEN))
	header.add_child(heading)
	match mode:
		"settings":
			say(header,"Нажимайте на параметры, чтобы изменить их.",28)
			for row in OPTIONS:
				var k:String=row[0]
				if k=="portrait" and OS.get_name()!="Android":continue
				var b:=Style.make_button("",rotate_setting.bind(k),false,31)
				b.custom_minimum_size.y=95.
				b.alignment=HORIZONTAL_ALIGNMENT_LEFT
				b.add_theme_constant_override("h_separation",15)
				Style.paper(b)
				var val:=Style.caption("",29,Style.GREEN)
				b.add_child(val)
				val.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)
				val.offset_left=-362
				val.offset_right=-24
				val.offset_top=-38
				val.offset_bottom=38
				val.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
				val.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
				val.name="Choice"
				b.text=row[1]
				body.add_child(b)
				buttons[k]=b
			refresh()
		"new":
			say(body,host.text.text,36)
			say(body,"Нечитаемый файл сохраним отдельно. К нему нельзя будет вернуться через меню." if host.broken else "Текущая игра сохранится в разделе «Мои игры». Там можно будет вернуться ко всем своим фермам.",33)
			say(body,"В новой игре вы начнёте с первого уровня и 30 монетами.",30)
		"list":
			if host.has_save:
				say(header,"Сейчас   ·   "+host.text.text,28)
			say(header,"Выберите игру, к которой хотите вернуться.",28)
			for data in host.archives:
				var row:String="№ %d    %s\n%s   ·   %d мон.   ·   %d 💎"%[data.number,data.summary,data.label,data.money,data.gems]
				var item:Button=Style.make_button(row,preview.bind(data),false,29)
				Style.paper(item)
				item.custom_minimum_size.y=131
				body.add_child(item)
			if not host.copies.is_empty():
				say(body,"Резервные копии",34)
				for data in host.copies:
					var row:String="%s   ·   %s\n%s\n%d мон.   ·   %d 💎"%[data.kind,data.label,data.summary,data.money,data.gems]
					var item:Button=Style.make_button(row,preview.bind(data),false,28)
					Style.paper(item)
					item.custom_minimum_size.y=145
					body.add_child(item)
			elif host.archives.is_empty():say(body,"Пока нет других игр. Сюда попадёт ваша текущая ферма, когда вы начнёте новую игру.")
		"restore":
			if selected.get("backup",false):
				say(body,selected.summary,34)
				say(body,"Копия «"+selected.kind+"» останется в «Моих играх».",29)
			else:say(body,"№ %d    %s"%[selected.number,selected.summary],34)
			say(body,"%s   ·   %d мон.   ·   %d 💎"%[selected.label,selected.money,selected.gems],29)
			if host.broken:say(body,"Нечитаемый файл сохраним отдельно. Выбранная игра заменит его.",29)
			if host.has_save:say(body,"Текущая игра появится в списке «Мои игры». Вы сможете вернуться к ней в любой момент.",31)
		"broken":
			say(body,"Не удалось прочитать данные фермы. Файл не изменён. Выберите другую игру в «Моих играх» или начните новую.",32)
	warning=Style.caption("",29,Color("#a4422e"))
	warning.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	warning.hide()
	footer.add_child(warning)
	if mode in ["settings","new","restore"]:
		primary=Style.make_button({"settings":"Применить","new":"Начать новую игру","restore":"Открыть игру"}[mode],confirm,true,39)
		footer.add_child(primary)
	cancel=Style.make_button("Отмена" if primary else "На главный экран",back,false,35)
	cancel.custom_minimum_size.y=100
	footer.add_child(cancel)
	fit()
	fit.call_deferred()
func say(parent:Node,words:String,points:=34)->void:
	var note:=Style.caption(words,points,Color("#35574b"))
	note.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(note)
func preview(data:Dictionary)->void:
	if pending or not visible:return
	selected=data
	mode="restore"
	build()
func rotate_setting(k:String)->void:
	if pending or not visible:return
	Prefs.cycle(options,k)
	refresh()
func refresh()->void:
	for k in buttons:
		var b:Button=buttons[k]
		var val:Label=b.get_node("Choice")
		b.disabled=options.battery and k in ["detail","fps"]
		val.text=Prefs.label(options,k)+"  ›" if not b.disabled else Prefs.label(options,k)
		val.add_theme_color_override("font_color",Color("#987954") if b.disabled or (options[k] is bool and not options[k]) else Color("#176b4d"))
func confirm()->void:
	if pending or not visible:return
	pending=true
	if mode=="settings":
		if Prefs.write_options(host.file,options):
			close()
			return
	elif mode in ["new","restore"]:
		if host.prepare_play():
			var selected_path:String=selected.file if mode=="restore" else ""
			var backup:=mode=="restore" and bool(selected.get("backup",false))
			if Prefs.write_options(host.file,options) and (Slots.from_backup(host.file,selected_path) if backup else Slots.switch(host.file,selected_path)):
				host.broken=false
				close()
				host.enter()
				return
	pending=false
	warning.text="Не удалось сохранить данные. Проверьте свободное место."
	warning.show()
	fit()
func close()->void:
	hide()
	host.popup=null
	queue_free()
func back()->void:
	if not visible or pending:return
	if mode=="restore":
		mode="list"
		build()
	else:close()
