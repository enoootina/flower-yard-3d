extends RefCounted
## Each archive is a whole, byte-preserving farm including its atlas, three
## regions and every field introduced in earlier editions. Nothing is pruned.
const NAMES:=["Цветочный дворик","Тропический остров","Зимняя оранжерея"]
static func folder(path:String)->String:return path+".farms"
# Shared by travel, archive previews and backup names. Never use a path
# supplied in a save. Only locally assigned IDs of fixed length are allowed.
const ID:="game_key20"
static func new_id()->String:
	return ("%s/%s/%s"%[Time.get_unix_time_from_system(),Time.get_ticks_usec(),OS.get_process_id()]).sha256_text().left(20)
static func ensure_id(profile:Dictionary)->String:
	var key=profile.get(ID)
	if not key is String or key.length()!=20 or not key.is_valid_hex_number(false):
		key=new_id()
		profile[ID]=key
	return key

# Before 0.20 the first visit could leave an atlas with no playable section
# until the ten-second autosave. Store a complete new farm in the same commit
# as the fare, the previous region and the updated passport.
static func new_region(cfg:ConfigFile)->void:
	var stalls:=[]
	for i in 8:stalls.append([i==0,1,false,0])
	cfg.set_value("farm","money",30)
	cfg.set_value("farm","campaign",{"level":0,"sector":0,"starting_difficulty":1})
	cfg.set_value("farm","goods",[0,0,0,0,0,0,0,0])
	cfg.set_value("farm","shops",stalls)
	cfg.set_value("farm","layout_version",2)
	cfg.set_value("farm","avenues_version",1)
	cfg.set_value("farm","receipt_version",1)
	cfg.set_value("farm","linear_prices",true)

static func interrupted(cfg:ConfigFile)->bool:
	if cfg.has_section("farm"):return false
	var region=cfg.get_value("atlas","region",-1)
	var profile=cfg.get_value("atlas","profile",{})
	var regions=cfg.get_value("atlas","slots",{})
	if not region is int or region not in [0,1,2] or not profile is Dictionary or not regions is Dictionary:return false
	if regions.is_empty() or regions.has(region):return false
	var allowed=profile.get("unlocked")
	if not allowed is Array or allowed.size()!=3 or allowed[region]!=true:return false
	for i in regions:
		if i not in [0,1,2] or not regions[i] is Dictionary or not regions[i].get("money") is int or not regions[i].get("campaign") is Dictionary:return false
	return true

static func repair(path:String)->bool:
	var cfg:=ConfigFile.new()
	if cfg.load(path)!=OK or not interrupted(cfg):return false
	new_region(cfg)
	var tmp:=path+".recovered"
	if cfg.save(tmp)!=OK or read(tmp).is_empty():return false
	# Keep the original file available for diagnostics, even if renaming fails.
	var keep:=path+".before-recovery-"+new_id()
	if DirAccess.copy_absolute(ProjectSettings.globalize_path(path),ProjectSettings.globalize_path(keep))!=OK:return false
	if FileAccess.get_sha256(path)!=FileAccess.get_sha256(keep):return false
	return DirAccess.rename_absolute(tmp,path)==OK

static func read(path:String)->Dictionary:
	var cfg:=ConfigFile.new()
	if cfg.load(path)!=OK or not cfg.has_section_key("farm","money"):return {}
	var campaign=cfg.get_value("farm","campaign",{})
	var region=cfg.get_value("atlas","region",0)
	var wallet=cfg.get_value("farm","money")
	if not campaign is Dictionary or not region is int or region<0 or region>=3 or not wallet is int:return {}
	var guild=campaign.get("guild_save",{})
	if not guild is Dictionary or not guild.get("done",0) is int or not campaign.get("level",0) is int:return {}
	var level:int=8+int(guild.get("done",0)) if campaign.get("free",false) else 1+int(campaign.get("level",0))
	var progress:String="Сезон пройден" if level>30 else "Уровень %d/30"%maxi(1,level)
	var profile=cfg.get_value("atlas","profile",{})
	var gems=profile.get("gems",0) if profile is Dictionary else 0
	return {"gems":gems if gems is int else 0,"summary":NAMES[region]+"   ·   "+progress,"money":wallet,"region":region,"level":level}
static func list_saves(path:String)->Array:
	var out:=[]
	var dir:=DirAccess.open(folder(path))
	if dir:
		var files:=dir.get_files()
		files.sort()
		files.reverse()
		for leaf in files:
			if not leaf.begins_with("farm-") or not leaf.ends_with(".cfg"):continue
			var file:=folder(path).path_join(leaf)
			var info:=read(file)
			if not info.is_empty():
				info.file=file
				info.label=leaf.trim_prefix("farm-").left(19).replace("T","  ").replace("_",":")
				info.number=out.size()+1
				out.append(info)
	return out
static func switch(path:String,selected:="")->bool:
	if selected!="" and (selected.get_base_dir()!=folder(path) or read(selected).is_empty()):return false
	var previous:=""
	if FileAccess.file_exists(path):
		# Save an unreadable active file too. Never discard it or let it
		# prevent an explicit switch to a working archive.
		var prefix:="unreadable-" if read(path).is_empty() else "farm-"
		if DirAccess.make_dir_recursive_absolute(folder(path))!=OK:return false
		var clock:=Time.get_datetime_string_from_system().replace(":","_")
		var base:=folder(path).path_join(prefix+clock+"-"+str(Time.get_ticks_usec()))
		previous=base+".cfg"
		var count:=0
		while FileAccess.file_exists(previous):
			count+=1
			previous=base+"-"+str(count)+".cfg"
		if DirAccess.rename_absolute(path,previous)!=OK:return false
	if selected!="" and DirAccess.rename_absolute(selected,path)!=OK:
		# Even if restoring the active name fails, the previous game is
		# discoverable in My Games on restart. Never destroy either save.
		if previous!="":DirAccess.rename_absolute(previous,path)
		return false
	return true
