extends "res://tests/startup.gd"
# Inherits the per-process disposable save path. All photos come from the
# normal title and farm scenes, at the resolution chosen by the caller.
const Slots=preload("res://scripts/start17_slots.gd")
const PAGES:=["Меню","Первые шаги","Управление","Карта мира","Долина","Усадьба","Как играть","Настройки","Кампания"]
var prefix:="wide" if OS.get_cmdline_user_args().has("--wide") else "phone"
var dry_run:=DisplayServer.get_name()=="headless"

func photo(n:int,caption:String)->void:
	await settle(5)
	var file:="res://build/%s%02d.png"%[prefix,n]
	print(file,"   ",caption)
	if dry_run:return
	await RenderingServer.frame_post_draw
	var image:=root.get_texture().get_image()
	if image==null or image.is_empty():
		check(false,"Empty screenshot "+file)
		return
	check(image.get_size()==root.size,"Wrong image dimensions "+str(image.get_size()))
	check(image.save_png(file)==OK,"Failed to write "+file)

func finish()->void:
	if current_scene:
		var old:=current_scene
		if old.get_script()==preload("res://scripts/garden.gd"):old.market.saving=false
		current_scene=null
		old.free()
	await settle(2)
	for entry in Slots.list_saves(path):DirAccess.remove_absolute(entry.file)
	if DirAccess.dir_exists_absolute(Slots.folder(path)):DirAccess.remove_absolute(Slots.folder(path))
	for file in [path+".options",path]:
		if FileAccess.file_exists(file):DirAccess.remove_absolute(file)
	if failures==0:print("PASS: menu photos")
	quit(1 if failures else 0)

func run()->void:
	if dry_run:print("Headless menu check, skipping PNG writes")
	else:check(DirAccess.make_dir_recursive_absolute("res://build")==OK,"Create screenshot directory")
	# The returning player's summary is read only by the title. Start the
	# new farm through the real confirmation, with its normal defaults.
	var saved:=ConfigFile.new()
	saved.set_value("farm","money",437)
	saved.set_value("farm","campaign",{"level":2})
	check(saved.save(path)==OK,"Write disposable title profile")
	check(change_scene_to_file("res://scenes/title.tscn")==OK,"Open title")
	await settle()
	var title=current_scene
	check(title.file==path and title.has_save and title.play.text=="Продолжить","Returning player")
	if failures:
		await finish()
		return
	await photo(1,"Старт")
	await tap(title.settings)
	check(is_instance_valid(title.popup) and title.popup.mode=="settings","Title settings")
	await photo(2,"Настройки")
	title.back()
	await settle(2)
	await tap(title.new_game)
	check(is_instance_valid(title.popup) and title.popup.mode=="new","New game confirmation")
	if failures:
		await finish()
		return
	await photo(3,"Новая игра")
	await tap(title.popup.primary)
	await settle(9)
	var g=current_scene
	check(g!=null and g.get_script()==preload("res://scripts/garden.gd"),"Fresh farm opened")
	if failures:
		await finish()
		return
	check(g.market.save_path==path and g.market.money==30 and Slots.list_saves(path).size()==1,"Isolated fresh game")
	check(g.first17.banner.is_visible_in_tree(),"First task is visible")
	await photo(4,"Первая цель")
	var ui=g.market.region_menu
	for i in PAGES.size():
		var key:String=PAGES[i]
		ui.show_page("Меню")
		if key=="Управление":ui.show_page("Ферма")
		if key=="Долина":ui.show_page("Карта мира")
		if key!="Меню":ui.show_page(key)
		await photo(i+5,key)
		check(ui.modal.is_visible_in_tree() and ui.page==key and ui.body.get_child_count()>0,"Visible menu "+key)
		check(ui.status.is_visible_in_tree() and ui.status.size.y>=38 and ui.status.size.x>250 and not ui.status.text.is_empty(),"Page title has space "+key)
		check(ui.scroll.scroll_vertical==0,"Page starts at top "+key)
	await finish()
