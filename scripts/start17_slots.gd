extends RefCounted
## Each archive is a whole, byte-preserving farm including its atlas, three
## regions and every field introduced in earlier editions. Nothing is pruned.
const NAMES:=["Цветочный дворик","Тропический остров","Зимняя оранжерея"]
static func folder(path:String)->String:return path+".farms"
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
	return {"summary":NAMES[region]+"   ·   "+progress,"money":wallet,"region":region,"level":level}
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
				info.label=leaf.trim_prefix("farm-").left(16).replace("T","   ").replace("_",":")
				out.append(info)
	return out
static func switch(path:String,selected:="")->bool:
	if selected!="" and (selected.get_base_dir()!=folder(path) or read(selected).is_empty()):return false
	var previous:=""
	if FileAccess.file_exists(path):
		if read(path).is_empty():return false
		if DirAccess.make_dir_recursive_absolute(folder(path))!=OK:return false
		var clock:=Time.get_datetime_string_from_system().replace(":","_")
		var base:=folder(path).path_join("farm-"+clock+"-"+str(Time.get_ticks_usec()))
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
