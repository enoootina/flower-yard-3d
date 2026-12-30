extends RefCounted
## Encode plain save data only. No script objects, filenames or resource loads.
const LIMIT:=4194304
var v
var host
var waiting:=false
var pending:=""
var popup:FileDialog
func setup(valley)->void:
	v=valley
	if Engine.has_singleton("YardFiles"):host=Engine.get_singleton("YardFiles")
	if OS.get_name()=="Android":print("YardFiles available ",host!=null)
func pack(file:String)->String:
	var cfg:=ConfigFile.new()
	if cfg.load(file)!=OK:return ""
	var plain:={}
	for page in ["farm","atlas"]:
		if not cfg.has_section(page):return ""
		plain[page]={}
		for key in cfg.get_section_keys(page):plain[page][key]=cfg.get_value(page,key)
	var payload:=Marshalls.raw_to_base64(var_to_bytes(plain))
	var text:="YARD13|"+payload.sha256_text()+"|"+payload
	return text if text.length()<=LIMIT else ""
func valid_farm(f:Dictionary)->bool:
	if f.is_empty():return false
	if not f.get("money") is int or f.money<0:return false
	if not f.get("campaign") is Dictionary:return false
	var c:Dictionary=f.campaign
	if not c.get("level",0) in range(7) or not c.get("sector",0) in range(5):return false
	if not c.get("guild_save",{}) is Dictionary:return false
	var state:Dictionary=c.get("guild_save",{})
	if not state.get("done",0) in range(24) or not state.get("progress",{}) is Dictionary or not state.get("history",[]) is Array:return false
	if state.get("history",[]).size()!=state.get("done",0):return false
	if not f.get("goods") is Array or f.goods.size()!=8 or not f.get("shops") is Array or f.shops.size()!=8:return false
	for i in 8:
		if not f.goods[i] is int or f.goods[i]<0:return false
		if not f.shops[i] is Array or f.shops[i].size()<4:return false
	return true
func stage(text:String,file:String)->bool:
	if text.length()>LIMIT or not text.begins_with("YARD13|"):return false
	var parts:=text.split("|",true,2)
	if parts.size()!=3 or parts[1]!=parts[2].sha256_text() or parts[2].is_empty():return false
	var data=bytes_to_var(Marshalls.base64_to_raw(parts[2]))
	if not data is Dictionary or not data.get("farm") is Dictionary or not data.get("atlas") is Dictionary:return false
	if not valid_farm(data.farm):return false
	var a:Dictionary=data.atlas
	if not a.get("region") in [0,1,2] or not a.get("profile") is Dictionary or not a.get("slots") is Dictionary:return false
	for i in a.slots:
		if not i in [0,1,2] or not a.slots[i] is Dictionary or not valid_farm(a.slots[i]):return false
	var cfg:=ConfigFile.new()
	for page in ["farm","atlas"]:
		for k in data[page]:
			if not k is String or not k.is_valid_identifier():return false
			cfg.set_value(page,k,data[page][k])
	return cfg.save(file)==OK and v.kit.valid(file)
func choose(writing:bool)->void:
	if waiting or not v.m.saving:return
	if writing:
		v.m.dirty=true
		v.m.save_game()
		pending=pack(v.m.save_path) if not v.m.dirty else ""
		if pending=="":finish("error");return
	else:pending=""
	waiting=true
	if host:
		if not host.choose(pending):finish("error")
		return
	if OS.get_name()=="Android":
		finish("error")
		return
	if not is_instance_valid(popup):
		popup=FileDialog.new()
		v.add_child(popup)
		popup.access=FileDialog.ACCESS_FILESYSTEM
		popup.filters=PackedStringArray(["*.yard ; Flower Yard"])
		popup.canceled.connect(finish.bind("cancel"))
		popup.file_selected.connect(select)
	popup.file_mode=FileDialog.FILE_MODE_SAVE_FILE if writing else FileDialog.FILE_MODE_OPEN_FILE
	popup.current_file="Flower-Yard.yard" if writing else ""
	popup.popup_centered_ratio(.8)
func select(path:String)->void:
	var writing:=not pending.is_empty()
	var f=FileAccess.open(path,FileAccess.WRITE if writing else FileAccess.READ)
	if not f:finish("error");return
	if writing:
		f.store_string(pending)
		f.flush()
		var success:bool=f.get_error()==OK and f.get_length()==pending.length()
		f.close()
		finish("saved" if success else "error")
	else:
		var s:String=f.get_as_text() if f.get_length()<=LIMIT else ""
		f.close()
		finish(s if s.begins_with("YARD13|") else "error")
func poll()->void:
	if not waiting or not host:return
	var s:String=host.takeResult()
	if s!="":finish(s)
func finish(result:String)->void:
	waiting=false
	pending=""
	var k=v.kit
	k.msg=""
	if result=="saved":k.msg="Файл сохранён. Перенесите его на другое устройство."
	elif result!="cancel":
		if result!="error" and stage(result,k.path(4)):
			k.ask(4)
			return
		k.msg="Файл недоступен или повреждён. Прогресс сохранён без изменений."
	if v.ui.page=="Копии":v.ui.rebuild()
