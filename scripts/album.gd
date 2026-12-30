extends RefCounted
## Local operations are scoped to this farm's save file. A restore always
## writes a recoverable copy of the active farm before replacing it.
const Slots=preload("res://scripts/start17_slots.gd")
var archive_key:=""
const LABELS:=["Вручную","Начало дня","До восстановления","Перед обновлением","Из файла","Старая ручная копия","Старая копия дня","Старая точка возврата","До обновления игры","Перед новым сезоном"]
const PIECES:=["Шляпа","Рубашка","Комбинезон","Сапоги","Платок"]
const FABRICS:=[["Розы","Кепка","Берет","Косы"],["Лён","Небо","Корица","Мята"],["Слива","Океан","Брусника","Олива"],["Коньяк","Лаванда","Коралл","Уголь"],["Золото","Лилия","Вишня","Голубика"]]
var v
var m
var g
var ui
var photo:=false
var pick:=-1
var msg:=""
var selected:=0
var receipt:=""
var pose:=0
var picture:ImageTexture
var origin:=-1
func setup(valley)->void:
	v=valley
	m=v.m
	g=v.g
	ui=v.ui
	archive_key=Slots.ensure_id(v.c.profile)
func wear()->void:
	g.player.body.separate(v.data.clothes if v.data.style else [-1,-1,-1,-1,-1])
func dress(k:int,color:int)->void:
	var tag:=k*4+color
	if color>=0 and not v.data.owned.has(tag):
		if v.zone!=0 or v.village.near(v.local())!=3 or m.money<19:return
		m.change_money(-19)
		v.data.owned.append(tag)
	# An older profile may still remember a hidden combination.
	if not v.data.style:v.data.clothes.fill(-1)
	v.data.clothes[k]=color
	v.data.style=true
	wear()
	v.e.save()
	ui.rebuild()
func collection()->void:
	ui.info("Гардероб   ·   Сочетайте предметы из разных комплектов",29)
	ui.info("Купленные вещи доступны на всех фермах. Измените один предмет или вернитесь к своему костюму.",24)
	for i in 5:
		var col:int=v.data.clothes[i] if v.data.style else -1
		ui.info(PIECES[i]+"   ·   "+(FABRICS[i][col] if col>=0 else "Из комплекта"),27)
		var grid:=GridContainer.new()
		grid.columns=2
		grid.add_theme_constant_override("h_separation",10)
		ui.body.add_child(grid)
		for j in 4:
			var own:bool=v.data.owned.has(i*4+j)
			var b:Button=ui.button(grid,FABRICS[i][j]+("  ✓" if j==col else ("" if own else "  ·  19")),dress.bind(i,j))
			b.size_flags_horizontal=Control.SIZE_EXPAND_FILL
			b.disabled=j==col or (not own and (v.zone!=0 or v.village.near(v.local())!=3 or m.money<19))
		if col>=0:v.option("Вернуть из комплекта",dress.bind(i,-1))
	v.option("Вернуть весь комплект",standard)
func standard()->void:
	v.data.style=false
	v.data.clothes.fill(-1)
	wear()
	v.e.save()
	ui.rebuild()
func path(n:int)->String:
	# Files created before 0.20 had no owner. Keep them available as
	# read-only legacy entries instead of assigning them to the wrong game.
	var local:=n<4 or n==9
	var index:=5 if n==9 else (n-5 if n>=5 else n)
	var base:String=m.save_path+("."+archive_key if local else "")+".valley-"+str(index)+".cfg"
	return base+".v13" if index==3 and FileAccess.file_exists(base+".v13") else base
func valid(file:String)->bool:
	if not FileAccess.file_exists(file):return false
	return not Slots.read(file).is_empty()
func copy(source:String,dest:String)->bool:
	if not valid(source):return false
	var tmp:=dest+".write"
	if DirAccess.copy_absolute(ProjectSettings.globalize_path(source),ProjectSettings.globalize_path(tmp))!=OK:return false
	if FileAccess.get_sha256(source)!=FileAccess.get_sha256(tmp):return false
	return DirAccess.rename_absolute(tmp,dest)==OK
func auto_copy()->void:
	if not m.saving or m.save_path!=m.SAVE or not valid(m.save_path):return
	var prev:=ConfigFile.new()
	if prev.load(m.save_path)!=OK:return
	if not prev.get_value("atlas","profile",{}).has("guild_best") and not path(3).ends_with(".v13"):copy(m.save_path,path(3)+".v13")
	check_day()
func check_day()->void:
	if not m.saving or m.save_path!=m.SAVE:return
	var day:=Time.get_date_string_from_system(true)
	if receipt==day:return
	var saved:=Time.get_date_string_from_unix_time(FileAccess.get_modified_time(path(1))) if FileAccess.file_exists(path(1)) else ""
	if saved==day or copy(m.save_path,path(1)):receipt=day
func backup()->bool:
	if not m.saving:return false
	m.dirty=true
	m.save_game()
	var ok:bool=not m.dirty and copy(m.save_path,path(0))
	msg="Копия сохранена" if ok else "Не удалось записать копию"
	if ui.modal.visible:ui.rebuild()
	return ok
func label(n:int)->String:
	var cfg:=ConfigFile.new()
	if not valid(path(n)) or cfg.load(path(n))!=OK:return LABELS[n]+"   ·   Нет копии"
	var date:=Time.get_datetime_string_from_unix_time(FileAccess.get_modified_time(path(n))+Time.get_time_zone_from_system().bias*60,true)
	return "%s   ·   %s\n%s   ·   %d монет"%[LABELS[n],date.left(16),v.c.REGIONS[cfg.get_value("atlas","region",0)],cfg.get_value("farm","money")]
func ask(n:int)->void:
	if not valid(path(n)):return
	pick=n
	ui.show_page("Восстановление")
func restore()->bool:
	if not m.saving or pick<0 or pick>=LABELS.size() or not valid(path(pick)):return false
	var source:=path(pick)
	var staged:String=m.save_path+".staged"
	if not copy(source,staged):return false
	# Imports and older copies belong to this game after replacement.
	# Retain the key so the pre-restore safety copy stays reachable.
	var replacement:=ConfigFile.new()
	if replacement.load(staged)!=OK:return false
	var profile:Dictionary=replacement.get_value("atlas","profile",{})
	profile[Slots.ID]=archive_key
	replacement.set_value("atlas","profile",profile)
	if not replacement.has_section_key("farm","campaign"):replacement.set_value("farm","campaign",{})
	if not Slots.write_game(replacement,staged) or not valid(staged):return false
	if not m.save_game():return false
	if pick==4:return v.portable.commit(staged)
	return publish(staged)

# Save the undo point only after every archive is ready. A failed
# replacement rolls back the undo slot as well as the imported archives.
func publish(staged:String)->bool:
	var undo:=path(2)
	var next:=undo+".next"
	var old:=undo+".prior"
	if not copy(m.save_path,next):return false
	var had_prior:=FileAccess.file_exists(undo)
	if had_prior and DirAccess.rename_absolute(undo,old)!=OK:return false
	if DirAccess.rename_absolute(next,undo)==OK:
		if DirAccess.rename_absolute(staged,m.save_path)==OK:
			if had_prior:DirAccess.remove_absolute(old)
			return true
		if not had_prior:DirAccess.remove_absolute(undo)
	if had_prior:DirAccess.rename_absolute(old,undo)
	return false
func reload()->void:
	if restore():
		m.saving=false
		g.get_tree().reload_current_scene.call_deferred()
	else:
		msg="Не удалось проверить сохранение"
		ui.show_page("Копии")
func file(id:int,legacy:=false)->String:
	return m.save_path+("" if legacy else "."+archive_key)+".album%d.png"%id
func snap()->void:
	if photo or m.daylife.photo_time>0:return
	ui.close()
	var hud:CanvasLayer=g.controls.get_parent()
	photo=true
	g.controls.release()
	var sign:bool=g.guide.visible
	var old:bool=hud.visible
	var state:bool=g.controls.modal_layer.visible
	g.guide.hide()
	hud.hide()
	g.controls.modal_layer.hide()
	if pose:g.player.body.action(&"Cheer" if pose==1 else &"Interact")
	await g.get_tree().create_timer(.47).timeout
	if not is_instance_valid(g):return
	if DisplayServer.get_name()!="headless":
		await RenderingServer.frame_post_draw
		var shot:Image=g.get_viewport().get_texture().get_image()
		if shot and not shot.is_empty():
			if maxi(shot.get_width(),shot.get_height())>2048:
				var ratio:=2048./maxi(shot.get_width(),shot.get_height())
				shot.resize(roundi(shot.get_width()*ratio),roundi(shot.get_height()*ratio))
			picture=ImageTexture.create_from_image(shot)
			selected=(v.data.get("photo_serial",0) as int)%6
			if shot.save_png(file(selected))==OK:
				v.data.photo_serial=selected+1
				v.e.save()
				msg="Снимок в альбоме  ·  "+str(selected+1)+"/6"
			else:msg="Не удалось сохранить снимок"
	hud.visible=old
	g.controls.modal_layer.visible=state
	g.guide.visible=sign
	photo=false
	ui.show_page("Фотокамера")
func show_image(id:int,legacy:=false)->void:
	var picture_file:=Image.load_from_file(file(id,legacy))
	if picture_file and not picture_file.is_empty():picture=ImageTexture.create_from_image(picture_file)
	selected=id
	ui.rebuild()
func camera()->void:
	ui.info("Фотоальбом   ·   6 последних кадров",30)
	ui.info("Сначала выберите ракурс двумя пальцами. Камера спрячет интерфейс на время съёмки. Снимки хранятся внутри игры.",23)
	v.option("Сделать снимок",snap)
	v.option("Поза   ·   "+["Спокойно","Ура!","Привет"][pose],func():pose=(pose+1)%3;ui.rebuild())
	if msg.begins_with("Снимок"):ui.info(msg,25)
	if picture:
		var view:=TextureRect.new()
		ui.body.add_child(view)
		view.texture=picture
		view.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		view.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		view.custom_minimum_size.y=640
	for i in 6:
		if FileAccess.file_exists(file(i)):v.option("Посмотреть снимок   ·   "+str(i+1),show_image.bind(i))
	# Existing unowned photos cannot reliably be assigned to a single farm.
	for i in 6:
		if FileAccess.file_exists(file(i,true)):v.option("Из старого альбома   ·   "+str(i+1),show_image.bind(i,true))
func zone_shift(w)->void:
	if m.workers.has(w):set_area((int(w.get_meta("assignment",0))+1)%4,w)

func set_area(index:int,w)->void:
	if not m.workers.has(w) or index<0 or index>3 or index==w.get_meta("assignment",0):return
	w.set_meta("assignment",index)
	if w.bag.is_empty():w.job={}
	v.e.save()
	ui.rebuild()

func management()->void:
	var nav=m.game.expansion.nav
	nav.team_bar()
	var state:Dictionary=m.daylife.state
	v.option("Забирать выручку каждые 3 с   ·   "+("Вкл" if state.get("collect_till",false) else "Выкл"),func():state.collect_till=not state.get("collect_till",false);v.e.save();ui.rebuild())
	if v.c.free:
		v.option("Убирать вредителей каждые 9 с   ·   "+("Вкл" if v.c.profile.get("patrol",true) else "Выкл"),func():v.c.profile.patrol=not v.c.profile.get("patrol",true);v.e.save();ui.rebuild())
		ui.info("Сборщики лечат по одному кусту. Монеты дают только за ручной уход.",23)
	if not m.workers.any(func(w):return w.role in ["gatherer","porter"]):
		ui.tip17("Кому назначить участок","Сборщику можно выбрать часть поля, а грузчику — куда нести товар в первую очередь.","crew")
		if nav.at_team_desk():nav.recruitment()
		else:ui.info("Наймите сборщика или грузчика на ферме.",24)
		return
	ui.info("Сборщик работает только на своём участке. Для грузчика выбранное место будет первым в очереди.",25)
	for w in m.workers:
		if w.role not in ["gatherer","porter"]:continue
		var choices:=["Всё поле","Запад","Центр","Восток"] if w.role=="gatherer" else ["Везде","Погрузка","Цеха","Лавки"]
		ui.info(w.get_meta("worker_name","")+"  ·  "+m.crew.ROLES[w.role],28)
		nav.choose(choices,w.get_meta("assignment",0),set_area.bind(w),"Area_"+w.get_meta("cargo_id"))

func menu(page:String)->void:
	match page:
		"Бригады":management()
		"Перестановка":layout()
		"Ателье":collection()
		"Фотокамера":camera()
		"Копии":
			ui.tip17("Игра сохраняется сама","Перед важным решением сделайте ручную копию. Чтобы перенести прогресс на другой телефон, экспортируйте файл .yard. Фото и копии останутся здесь.","book")
			if not msg.is_empty():ui.info(msg)
			v.option("Обновить ручную копию" if valid(path(0)) else "Создать ручную копию",backup,m.saving)
			v.option("Экспорт всех игр  ·  .yard",v.portable.choose.bind(true),m.saving)
			v.option("Импорт из файла  ·  .yard",v.portable.choose.bind(false),m.saving)
			for i in 4:
				if valid(path(i)):v.option(label(i),ask.bind(i),m.saving)
			if valid(path(9)):v.option(label(9),ask.bind(9),m.saving)
			if DirAccess.dir_exists_absolute(Slots.folder(m.save_path)):
				v.option("Экспорт только этой игры",v.portable.choose.bind(true,false),m.saving)
			var legacy:=false
			for i in range(5,9):
				if not valid(path(i)):continue
				if not legacy:ui.info("Копии из старых версий могут относиться к другой игре.",24)
				legacy=true
				v.option(label(i),ask.bind(i),m.saving)
		"Восстановление":
			ui.info("Заменить текущую игру?\n"+label(pick))
			var note:="Прогресс этой игры останется в копии «До восстановления»."
			if pick==4 and not v.portable.incoming.is_empty():
				note+=" Архивов в файле — %d. Добавим их в «Мои игры», сохранив ваши архивы."%v.portable.incoming.size()
			if pick in range(5,9):note+=" Старая копия может относиться к другой игре."
			ui.info(note)
			v.option("Отмена",ui.show_page.bind("Копии"))
			v.option("Восстановить и перезапустить",reload)

func layout()->void:
	ui.info("Перестановка открытых лавок",30)
	ui.info("Выберите две лавки. Вместе с ними переедут продавцы, товар и очереди. После обмена двор откроется заново. Проходы и дороги останутся на месте.",24)
	if origin>=0:v.option("Отменить выбор  ·  "+m.TYPES[origin],choose.bind(-1))
	var n:=0
	for k in 8:
		if m.shops[k].open:
			n+=1
			v.option("Место %d   ·   %s"%[1+m.pitch(k),m.TYPES[k]],choose.bind(k),m.saving and k!=origin)
	if n<2:ui.info("Сначала откройте вторую лавку.")
	v.option("Долина",ui.show_page.bind("Долина"))
func choose(n:int)->void:
	if n<0 or origin<0:
		origin=n
		ui.rebuild()
		return
	if exchange(origin,n):
		m.saving=false
		g.get_tree().reload_current_scene.call_deferred()
	else:
		origin=-1
		ui.rebuild()
func exchange(a:int,b:int)->bool:
	if not m.saving or v.e.inside or a==b or not m.shops[a].open or not m.shops[b].open:return false
	m.dirty=true
	m.save_game()
	var cfg:=ConfigFile.new()
	if m.dirty or cfg.load(m.save_path)!=OK:return false
	var day:Dictionary=cfg.get_value("farm","yard_day",{})
	var order:Array=day.get("stalls",[0,1,2,3,4,5,6,7])
	var shift:Vector3=m.stall(b)-m.stall(a)
	var tmp:int=order[a]
	order[a]=order[b]
	order[b]=tmp
	day.stalls=order
	cfg.set_value("farm","yard_day",day)
	var workers:Array=cfg.get_value("farm","crew",[])
	for row in workers:
		if row.role=="seller" and row.shop in [a,b]:
			row.at=m.desk(b if row.shop==a else a)
	cfg.set_value("farm","crew",workers)
	var guests:Array=cfg.get_value("farm","guests",[])
	for guest in guests:
		if guest.shop_id not in [a,b]:continue
		var place:int=order[guest.shop_id]
		if guest.leaving and guest.exit_step>=3:
			guest.position=m.Roads.outgoing(place,guest.exit_step,guest.position)
		elif not guest.leaving and guest.entry_step<2:
			guest.position=m.Roads.entry(place)
			guest.entry_step=0
		else:guest.position+=shift if guest.shop_id==a else -shift
	cfg.set_value("farm","guests",guests)
	var temp:String=m.save_path+".layout"
	return cfg.save(temp)==OK and DirAccess.rename_absolute(temp,m.save_path)==OK
