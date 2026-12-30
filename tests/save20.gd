extends "res://tests/start17.gd"
# Isolated test paths are assigned by startup.redirect to both title and game.
# Use the title's real confirmation actions and boot the old interrupted state.
func boot()->void:
	if current_scene and current_scene.get_script()!=Start:current_scene.market.saving=false
	change_scene_to_file("res://scenes/title.tscn")
	await settle(12)
func play()->void:
	await tap(current_scene.play)
	await settle(12)
func fresh()->void:
	await tap(current_scene.new_game)
	await tap(current_scene.popup.primary)
	await settle(12)
func archived()->void:
	await tap(current_scene.games)
	await tap(current_scene.popup.body.get_child(0))
	await tap(current_scene.popup.primary)
	await settle(12)
func run()->void:
	root.size=Vector2i(658,1536)
	await boot()
	await play()
	var m=current_scene.market
	m.money=53427
	m.campaign.free=true
	m.campaign.level=6
	m.campaign.sector=4
	m.campaign.profile.mastered[0]=true
	m.campaign.profile.gems=55
	m.campaign.guild.remember()
	var kit=current_scene.valley.kit
	var manual_a:String=kit.path(0)
	m.travel(2)
	# No await between travel and reading the on-disk file.
	var cfg:=ConfigFile.new()
	check(Slots.read(path).get("money")==30 and Slots.read(path).region==2,"first trip is immediately resumable")
	check(cfg.load(path)==OK and cfg.get_value("atlas","slots")[0].money==53427,"previous region committed")
	check(cfg.get_value("atlas","profile").gems==25,"fare charged once")
	check(not Slots.repair(path),"healthy world requires no repair")
	await settle(12)
	check(current_scene.valley.kit.path(0)==manual_a,"travelling keeps the game key")
	# Simulate a 0.19 first trip interrupted before its first autosave.
	cfg.erase_section("farm")
	var profile:Dictionary=cfg.get_value("atlas","profile")
	profile.erase(Slots.ID)
	cfg.set_value("atlas","profile",profile)
	check(cfg.save(path)==OK,"write legacy interrupted atlas")
	var sha:=FileAccess.get_sha256(path)
	await boot()
	check(current_scene.has_save and not current_scene.broken and current_scene.play.text=="Продолжить","interrupted game repaired on title")
	if not current_scene.has_save:
		quit(1)
		return
	var backed:=false
	for entry in DirAccess.get_files_at(path.get_base_dir()):
		if entry.begins_with(path.get_file()+".before-recovery-"):
			backed=FileAccess.get_sha256(path.get_base_dir().path_join(entry))==sha
	check(backed,"recovery retained original bytes")
	await play()
	m=current_scene.market
	check(m.campaign.region==2 and m.campaign.profile.gems==25 and m.money==30,"resume new region without double charging")
	m.travel(0)
	await settle(12)
	m=current_scene.market
	check(m.money==53427 and m.campaign.profile.gems==25,"return with progress")
	kit=current_scene.valley.kit
	manual_a=kit.path(0)
	m.money=1111
	check(kit.backup(),"backup A")
	var safety_a:String=kit.path(2)
	check(kit.copy(manual_a,kit.path(5)),"stage an old shared manual backup")
	sha=FileAccess.get_sha256(kit.path(5))
	m.money=2222
	await home()
	await fresh()
	kit=current_scene.valley.kit
	check(not kit.valid(kit.path(0)) and kit.path(0)!=manual_a and kit.path(2)!=safety_a,"B has its own backup slots")
	check(kit.valid(kit.path(5)) and kit.label(5).contains("1111"),"legacy manual is still reachable")
	check(kit.backup(),"backup B")
	check(Slots.read(manual_a).money==1111 and FileAccess.get_sha256(kit.path(5))==sha,"manual B left A and the old shared backup intact")
	current_scene.market.money=3333
	await home()
	await archived()
	kit=current_scene.valley.kit
	check(current_scene.market.money==2222 and kit.path(0)==manual_a and Slots.read(manual_a).money==1111,"archive A restored with its own backup")
	var portable=current_scene.valley.portable
	var bundle:String=portable.pack(path)
	var single:String=portable.pack(path,false)
	check(bundle.begins_with("YARD13|") and bundle.length()>single.length(),"backward-compatible multi-game envelope")
	check(portable.stage(single,path+".single") and portable.incoming.is_empty(),"old single-game envelope")
	check(Slots.read(path+".single").money==2222,"single-game payload intact")
	var other:=path+".other"
	path=other
	await boot()
	await play()
	current_scene.market.money=4444
	await home()
	await fresh()
	m=current_scene.market
	m.money=93
	m.save_game()
	kit=current_scene.valley.kit
	portable=current_scene.valley.portable
	var original:=FileAccess.get_sha256(path)
	var local:String=Slots.list_saves(path)[0].file
	var original_archive:=FileAccess.get_sha256(local)
	# Intact checksum but a corrupt nested farm must reject the entire bundle.
	var data=bytes_to_var(Marshalls.base64_to_raw(bundle.get_slice("|",2)))
	data.archives20[0].farm.money=-1
	var payload:=Marshalls.raw_to_base64(var_to_bytes(data))
	check(not portable.stage("YARD13|"+payload.sha256_text()+"|"+payload,kit.path(4)),"corrupt archive rejected")
	portable.finish(bundle)
	check(kit.pick==4 and portable.incoming.size()==1,"import requests approval")
	check(FileAccess.get_sha256(path)==original and Slots.list_saves(path).size()==1,"staging does not publish games")
	check(kit.restore(),"import bundle")
	check(Slots.read(path).money==2222 and Slots.read(kit.path(2)).money==93,"active and undo intact")
	var archives:=Slots.list_saves(path)
	check(archives.size()==2 and archives.map(func(a):return a.money).has(3333),"imported archived game")
	check(FileAccess.get_sha256(local)==original_archive,"other device's archive untouched")
	check(archives.size()==2 and archives[0].number!=archives[1].number,"archive rows have unique numbers")
	await boot()
	await play()
	kit=current_scene.valley.kit
	portable=current_scene.valley.portable
	portable.finish(bundle)
	check(kit.restore() and Slots.list_saves(path).size()==2,"re-import avoids identical archives")
	# Unknown damage is never auto-repaired and must not lock valid archives.
	cfg.clear()
	cfg.set_value("atlas","region",0)
	cfg.save(path)
	sha=FileAccess.get_sha256(path)
	await boot()
	check(current_scene.broken and current_scene.games.visible and sha==FileAccess.get_sha256(path),"unknown damage retained")
	var target:int=current_scene.archives[0].money
	await archived()
	check(current_scene.get_script()!=Start and current_scene.market.money==target,"bad active game does not lock archives")
	backed=false
	for entry in DirAccess.get_files_at(Slots.folder(path)):
		if entry.begins_with("unreadable-"):backed=FileAccess.get_sha256(Slots.folder(path).path_join(entry))==sha
	check(backed,"unreadable file preserved")
	print("Save20 ",checks," checks, ",failures," failures")
	print("PASS: atomic travel, recovery, local backups, legacy compatibility, archive transfer and undo" if failures==0 else "FAILED")
	quit(1 if failures else 0)
