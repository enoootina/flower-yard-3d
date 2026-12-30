extends "res://tests/save20.gd"
# Isolated test of interrupted writes, title recovery and reversible changes.
func write_text(file:String,content:String)->void:
	var output:=FileAccess.open(file,FileAccess.WRITE)
	output.store_string(content)
	output.close()

func run()->void:
	root.size=Vector2i(390,850)
	await boot()
	await play()
	var m=current_scene.market
	var kit=current_scene.valley.kit
	m.money=9234
	m.campaign.level=3
	m.campaign.sector=3
	m.campaign.profile.gems=78
	m.goods=[9,7,5,3,1,0,0,0]
	check(kit.backup(),"manual backup")
	var backup:String=kit.path(0)
	var identity:String=kit.archive_key
	var original:=FileAccess.get_sha256(backup)
	var intact:=FileAccess.get_file_as_string(path)
	var cut:=intact.left(intact.find("money=9234")+10)+"\n"
	write_text(path+".tmp",intact)
	write_text(path,cut)
	check(Slots.read(path).is_empty(),"truncated active file is not a valid legacy farm")
	await boot()
	check(current_scene.has_save and FileAccess.get_sha256(path)==original,"recovered intact temporary file")
	await play()
	m=current_scene.market
	check(m.money==9234 and m.goods[0]==9 and m.campaign.level==3,"restored level and inventory")
	write_text(path,cut)
	await boot()
	check(current_scene.broken and current_scene.games.visible,"title offers local recovery")
	await tap(current_scene.play)
	var dialog=current_scene.popup
	var restore_button:Button
	for b in dialog.body.get_children():
		if b is Button and b.text.begins_with("Ручная"):restore_button=b
	check(restore_button!=null,"manual backup in recovery menu")
	if not restore_button:
		quit(1)
		return
	await tap(restore_button)
	check(dialog.mode=="restore" and dialog.selected.file==backup,"preview original backup")
	await tap(dialog.primary)
	await settle(12)
	m=current_scene.market
	kit=current_scene.valley.kit
	check(kit.archive_key==identity and FileAccess.get_sha256(backup)==original,"orphaned backups stay with restored farm")
	check(m.money==9234 and m.campaign.level==3 and m.campaign.profile.gems==78,"manual restore")
	var photo:String=kit.file(0)
	write_text(photo,"A")
	await home()
	await fresh()
	kit=current_scene.valley.kit
	check(kit.file(0)!=photo and not FileAccess.file_exists(kit.file(0)),"new farm has separate camera roll")
	write_text(kit.file(0),"B")
	check(FileAccess.get_file_as_string(photo)=="A","previous photo intact")
	var other:String=Slots.list_saves(path)[0].file
	m=current_scene.market
	m.money=116
	check(m.save_game(),"second farm saved")
	var portable=current_scene.valley.portable
	var package:String=portable.pack(path)
	check(not package.is_empty(),"export current and archive")
	var previous:=FileAccess.get_file_as_string(other)
	write_text(other,"[farm]\nearned=20\n")
	check(portable.pack(path).is_empty() and not portable.pack_error.is_empty(),"corrupt archive blocks incomplete export")
	check(not portable.pack(path,false).is_empty(),"current-only export still available")
	write_text(other,previous)
	m.money=4411
	check(m.save_game() and kit.copy(path,kit.path(2)),"existing undo")
	m.money=116
	check(m.save_game(),"set import target")
	portable.finish(package)
	var folder:=Slots.folder(path)
	check(DirAccess.rename_absolute(folder,folder+".before")==OK,"move archive folder")
	write_text(folder,"unavailable")
	check(not kit.restore() and Slots.read(path).money==116 and Slots.read(kit.path(2)).money==4411,"failed import preserves active and undo")
	DirAccess.remove_absolute(folder)
	DirAccess.rename_absolute(folder+".before",folder)
	if m.region_menu.modal.visible:m.region_menu.close()
	check(DirAccess.make_dir_absolute(path+".tmp")==OK,"simulate write failure")
	m.region_menu.show_page("Настройки")
	m.hud.toggle_sound()
	m.region_menu.benchmark()
	await settle()
	check(current_scene.market==m and m.dirty and m.region_menu.page=="Копии","failed write keeps active scene and warns")
	DirAccess.remove_absolute(path+".tmp")
	m.region_menu.close()
	m.campaign.level=6
	m.campaign.sector=4
	m.campaign.free=true
	m.campaign.guild.state.done=23
	m.start_new_season()
	await settle(18)
	kit=current_scene.valley.kit
	check(current_scene.market.campaign.prestige==1 and kit.valid(kit.path(9)),"saved before season")
	check(Slots.read(kit.path(9)).money==116 and Slots.read(kit.path(9)).level==31,"season backup has completed campaign")
	kit.pick=9
	check(kit.restore(),"restore previous season")
	await boot()
	await play()
	check(current_scene.market.money==116 and current_scene.market.campaign.guild.finished(),"completed season restored")
	current_scene.market.saving=false
	var legacy:String=path+".valley-0.cfg"
	write_text(legacy,"[farm]\nmoney=5678\nearned=3759\nflorist=true\njam=true\n")
	check(Slots.from_backup(path,legacy),"Restore pre-campaign save")
	await boot()
	await play()
	m=current_scene.market
	check(m.money==5678 and m.campaign.income==3759 and m.campaign.sector==2,"Legacy income and sector")
	m.campaign.level=3
	m.campaign.sector=3
	m.money=9234
	m.goods[0]=9
	m.save_game()
	portable=current_scene.valley.portable
	portable.finish(portable.pack(path,false))
	check(current_scene.valley.kit.restore(),"Successful file import")
	m.saving=false
	var full:=FileAccess.get_file_as_string(path)
	check(full.begins_with("[atlas]") and full.strip_edges().ends_with("closed22=true"),"Imported data framed")
	write_text(path+".tmp",full)
	write_text(path,"[farm]\nannex_crops=[]\nmoney=9234\n")
	await boot()
	await play()
	m=current_scene.market
	check(m.campaign.level==3 and m.goods[0]==9 and m.money==9234,"Recover old farm-first import")
	m.saving=false
	print("Recovery22 ",checks," checks, ",failures," failures")
	print("FAILED" if failures else "PASS: temporary write, manual restore, camera, exports, failed import, benchmark and new season")
	quit(1 if failures else 0)
