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

# Every complete write has a header and a final marker. A clean EOF in
# the middle of a ConfigFile (e.g. just after money) can still parse as OK.
static func write_game(cfg:ConfigFile,path:String)->bool:
	# A restore may be sourced from an older, farm-first ConfigFile.
	# Always publish the header before money, even on the first write.
	if cfg.get_sections().is_empty() or cfg.get_sections()[0]!="atlas":
		var ordered:=ConfigFile.new()
		ordered.set_value("atlas","format22",1)
		for section in cfg.get_sections():
			for key in cfg.get_section_keys(section):
				ordered.set_value(section,key,cfg.get_value(section,key))
		cfg=ordered
	cfg.set_value("atlas","format22",1)
	if cfg.has_section_key("farm","closed22"):cfg.erase_section_key("farm","closed22")
	cfg.set_value("farm","closed22",true)
	var temp:=path+".tmp"
	var stream:=FileAccess.open(temp,FileAccess.WRITE)
	if not stream:return false
	var bytes:=cfg.encode_to_text().to_utf8_buffer()
	stream.store_buffer(bytes)
	stream.flush()
	var ok:=stream.get_error()==OK and stream.get_length()==bytes.size()
	stream.close()
	return ok and DirAccess.rename_absolute(temp,path)==OK

static func owner(cfg:ConfigFile)->String:
	var profile=cfg.get_value("atlas","profile",{})
	if not profile is Dictionary:return ""
	var key=profile.get(ID)
	return key if key is String and key.length()==20 and key.is_valid_hex_number(false) else ""

static func repair(path:String)->bool:
	var cfg:=ConfigFile.new()
	var exists:=FileAccess.file_exists(path)
	var loaded:=exists and cfg.load(path)==OK
	if loaded and not summary(cfg).is_empty():return false
	var tmp:=path+".recovered"
	var pending:=path+".tmp"
	var candidate:=ConfigFile.new()
	var ready:=FileAccess.file_exists(pending) and candidate.load(pending)==OK and not summary(candidate).is_empty()
	if ready and loaded and not owner(cfg).is_empty() and owner(cfg)!=owner(candidate):ready=false
	# Recover only complete writes. In particular, never infer a new region
	# from an interrupted modern save whose entire farm section was lost.
	if ready:
		if DirAccess.copy_absolute(ProjectSettings.globalize_path(pending),ProjectSettings.globalize_path(tmp))!=OK:return false
		if FileAccess.get_sha256(pending)!=FileAccess.get_sha256(tmp):return false
	elif loaded and owner(cfg).is_empty() and interrupted(cfg):
		new_region(cfg)
		cfg.set_value("farm","closed22",true)
		if cfg.save(tmp)!=OK:return false
	else:return false
	if read(tmp).is_empty():return false
	if exists:
		var keep:=path+".before-recovery-"+new_id()
		if DirAccess.copy_absolute(ProjectSettings.globalize_path(path),ProjectSettings.globalize_path(keep))!=OK:return false
		if FileAccess.get_sha256(path)!=FileAccess.get_sha256(keep):return false
	if DirAccess.rename_absolute(tmp,path)!=OK:return false
	if ready:DirAccess.remove_absolute(pending)
	return true

static func read(path:String)->Dictionary:
	var cfg:=ConfigFile.new()
	if cfg.load(path)!=OK:return {}
	return summary(cfg)

static func is_modern(cfg:ConfigFile)->bool:
	# Imports made before 0.22 could start with the farm, followed by
	# the atlas. A truncated prefix can have crops but no owner yet.
	return cfg.has_section_key("atlas","format22") or cfg.has_section_key("farm","annex_crops") or not owner(cfg).is_empty()

static func summary(cfg:ConfigFile)->Dictionary:
	if not cfg.has_section_key("farm","money"):return {}
	if not cfg.get_value("atlas","profile",{}) is Dictionary or not cfg.get_value("atlas","slots",{}) is Dictionary:return {}
	var sealed:=cfg.has_section_key("atlas","format22")
	if sealed and cfg.get_value("farm","closed22",false)!=true:return {}
	# Before version 22, new regions and the first save of a season could
	# be sparse. They always contained a campaign when they had an owner.
	if is_modern(cfg):
		if not cfg.has_section_key("farm","campaign"):return {}
		if cfg.has_section_key("farm","annex_crops"):
			for field in ["goods","shops","spawn","player"]:
				if not cfg.has_section_key("farm",field):return {}
			for field in ["goods","shops"]:
				var values=cfg.get_value("farm",field)
				if not values is Array or values.size()!=8:return {}
	var campaign=cfg.get_value("farm","campaign",{})
	var region=cfg.get_value("atlas","region",0)
	var wallet=cfg.get_value("farm","money")
	if not campaign is Dictionary or not region is int or region<0 or region>=3 or not wallet is int or wallet<0:return {}
	if not campaign.get("level",0) in range(7) or not campaign.get("sector",0) in range(5):return {}
	var guild=campaign.get("guild_save",{})
	if not guild is Dictionary or not guild.get("done",0) is int or not guild.get("done",0) in range(24):return {}
	var level:int=8+int(guild.get("done",0)) if campaign.get("free",false) else 1+int(campaign.get("level",0))
	var progress:String="Сезон пройден" if level>30 else "Уровень %d/30"%maxi(1,level)
	var profile=cfg.get_value("atlas","profile",{})
	var gems=profile.get("gems",0) if profile is Dictionary else 0
	return {"gems":gems if gems is int else 0,"summary":NAMES[region]+"   ·   "+progress,"money":wallet,"region":region,"level":level}
static func list_saves(path:String,rejected:Array=[])->Array:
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
			if info.is_empty():
				rejected.append(leaf)
			else:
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

# Only enumerate local backup names. Never take a path from imported data.
const COPIES:={"0":"Ручная","1":"Начало дня","2":"До восстановления","3":"До обновления","5":"Перед сезоном"}
static func backups(path:String)->Array:
	var out:=[]
	var prefix:=path.get_file()+"."
	for leaf in DirAccess.get_files_at(path.get_base_dir()):
		if not leaf.begins_with(prefix):continue
		var token:=leaf.trim_prefix(prefix)
		var key:=""
		if token.length()>20 and token.substr(20,1)=="." and token.left(20).is_valid_hex_number(false):
			key=token.left(20)
			token=token.substr(21)
		var index:=token.trim_prefix("valley-").trim_suffix(".v13").trim_suffix(".cfg")
		if not index in COPIES or token not in ["valley-"+index+".cfg","valley-"+index+".cfg.v13"]:continue
		var file:=path.get_base_dir().path_join(leaf)
		var info:=read(file)
		if info.is_empty():continue
		info.file=file
		info.kind=COPIES[index]
		info.modified=FileAccess.get_modified_time(file)
		info.label=Time.get_datetime_string_from_unix_time(info.modified+Time.get_time_zone_from_system().bias*60,true).left(16)
		info.number=0
		info.backup=true
		info.key=key
		out.append(info)
	out.sort_custom(func(a,b):return a.modified>b.modified)
	return out

static func from_backup(path:String,selected:String)->bool:
	var copy:={}
	for candidate in backups(path):
		if candidate.file==selected:copy=candidate
	if copy.is_empty():return false
	var cfg:=ConfigFile.new()
	if cfg.load(selected)!=OK:return false
	var key:=owner(cfg)
	# If the original game is still playable, give the clone independent
	# backups and photos. A lost game can recover its original owner key.
	var taken:bool=key.is_empty() or key!=copy.key
	for other in [path]+list_saves(path).map(func(entry):return entry.file):
		var other_cfg:=ConfigFile.new()
		if other_cfg.load(other)==OK and not summary(other_cfg).is_empty() and owner(other_cfg)==key:taken=true
	if taken:
		var profile:Dictionary=cfg.get_value("atlas","profile",{})
		profile[ID]=new_id()
		cfg.set_value("atlas","profile",profile)
	if not cfg.has_section_key("farm","campaign"):cfg.set_value("farm","campaign",{})
	if DirAccess.make_dir_recursive_absolute(folder(path))!=OK:return false
	var staged:=folder(path).path_join("restore-"+new_id()+".cfg")
	if not write_game(cfg,staged) or read(staged).is_empty():return false
	if switch(path,staged):return true
	DirAccess.remove_absolute(staged)
	return false
