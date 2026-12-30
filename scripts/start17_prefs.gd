extends RefCounted
## Title changes are recorded outside the save. An acknowledgement in the
## profile prevents a later in-game change being undone the next time we load.
const DEFAULTS:={"sound_on":true,"vibrate":true,"calm":false,"detail":1,"ultra":false,"battery":false,"before_battery":1,"before_ultra":2,"fps":60,"ui15":1,"stick15":1,"labels":false,"portrait":false}
const CAPS:=[30,60,90,120]
const MARK:="title_options17"
static func clean(profile:Dictionary)->Dictionary:
	var copy:Dictionary=DEFAULTS.duplicate()
	for k in DEFAULTS:
		var v=profile.get(k)
		if typeof(v)!=typeof(DEFAULTS[k]):continue
		if k=="fps":v=v if v in CAPS else 60
		elif v is int:v=clampi(v,0,3 if k=="stick15" else 2)
		copy[k]=v
	return copy
static func apply(path:String,profile:Dictionary)->void:
	var cfg:=ConfigFile.new()
	if cfg.load(path+".options")!=OK:return
	var serial:String=str(cfg.get_value("display","serial",""))
	if serial.is_empty() or serial==profile.get(MARK,""):return
	var values=cfg.get_value("display","options",{})
	if not values is Dictionary:return
	profile.merge(clean(values),true)
	profile[MARK]=serial
static func from_save(path:String)->Dictionary:
	var cfg:=ConfigFile.new()
	var profile:Dictionary={}
	if cfg.load(path)==OK and cfg.has_section_key("atlas","profile"):
		var saved=cfg.get_value("atlas","profile")
		if saved is Dictionary:profile=saved
	apply(path,profile)
	return clean(profile)
static func write_options(path:String,options:Dictionary)->bool:
	var cfg:=ConfigFile.new()
	var dest:=path+".options"
	cfg.set_value("display","serial","%d-%d"%[int(Time.get_unix_time_from_system()*1000000.),Time.get_ticks_usec()])
	cfg.set_value("display","options",clean(options))
	return cfg.save(dest+".tmp")==OK and DirAccess.rename_absolute(dest+".tmp",dest)==OK
static func cycle(options:Dictionary,k:String)->void:
	match k:
		"detail":
			if options.battery:return
			var grade:int=(4 if options.ultra else int(options.detail)+1)%4
			options.detail=mini(grade,2)
			options.ultra=grade==3
			if options.ultra:options.before_ultra=2
		"fps":
			if not options.battery:options.fps=CAPS[(CAPS.find(options.fps)+1)%4]
		"ui15":options.ui15=(int(options.ui15)+1)%3
		"stick15":options.stick15=(int(options.stick15)+1)%4
		"battery":
			options.battery=not options.battery
			if options.battery:
				options.before_battery=options.detail
				options.detail=0
			else:options.detail=options.before_battery
		_:if k in DEFAULTS and options[k] is bool:options[k]=not options[k]
static func label(options:Dictionary,k:String)->String:
	match k:
		"detail":return ["Низкая","Средняя","Высокая","Ультра"][0 if options.battery else (3 if options.ultra else options.detail)]
		"fps":return str(30 if options.battery else options.fps)+" кадр/с"
		"ui15":return ["Мелкий","Обычный","Крупный"][options.ui15]
		"stick15":return ["Малый","Обычный","Большой","Очень большой"][options.stick15]
		"portrait":return "Вертикально" if options.portrait else "Поворот"
		"labels":return "Все" if options.labels else "Рядом"
	return "Вкл" if options[k] else "Выкл"
