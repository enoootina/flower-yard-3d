extends SceneTree
# Traverse the actual buttons from a fresh, isolated farm.
var ui
var g
var checks:=0
var failures:=0

func _initialize()->void:call_deferred("run")
func check(ok:bool,what:String)->void:
	checks+=1
	if not ok:
		failures+=1
		push_error(what)
func text_in(node:Node)->String:
	var result:String=node.text if node is Button or node is Label else ""
	for item in node.get_children():result+="\n"+text_in(item)
	return result
func find_button(prefix:String)->Button:
	for b in ui.body.get_children():
		if b is Button and b.text.begins_with(prefix):return b
	return null
func choose(prefix:String)->void:
	var button:=find_button(prefix)
	check(button!=null and not button.disabled,ui.page+" missing button "+prefix)
	if button and not button.disabled:button.pressed.emit()
func fits()->void:
	for i in 5:await process_frame
	check(ui.body.size.x<=ui.scroll.size.x+1.,ui.page+" page width "+str(ui.body.size))
	check(root.get_visible_rect().encloses(ui.modal.get_global_rect()),ui.page+" modal clipped")
func run()->void:
	root.size=Vector2i(390,850)
	g=load("res://scenes/garden.tscn").instantiate()
	g.trade_save_path="user://places17_%d.cfg"%OS.get_process_id()
	g.persist_trade=false
	root.add_child(g)
	g.set_physics_process(false)
	g.player.set_physics_process(false)
	var m=g.market
	var e=g.estate
	var v=g.valley
	var o=v.outlands
	ui=m.region_menu
	m.audio.set_enabled(false)
	m.money=40
	m.campaign.profile.ui15=2
	ui.close()
	var farm:Vector3=g.player.position
	e.open_hub()
	await fits()
	check(e.hub.text.begins_with("Дом и сад") and "Войти в сад" in ui.body.get_child(0).text,"plain label and first action")
	choose("Войти в сад")
	check(e.inside and e.walk_goal==e.GROVES[0] and m.money==40,"route to first flower")
	for i in 2:
		g.player.position=e.ORIGIN+e.walk_goal
		e.handle_input(0.)
		check(e.data.stock[i]==1,"collect flower %s"%i)
		e.open_hub()
		if i==0:
			check(e.walk_goal==e.GROVES[1],"automatic second flower hint")
			choose("Показать куст")
	choose("Грядки и скрещивание")
	await fits()
	var gems:int=m.campaign.profile.gems
	choose("Посадить")
	check(e.data.beds[0].duration==19. and e.data.stock[0]==0,"first recipe")
	e.timers(20.)
	ui.refresh()
	choose("Грядка 1")
	check(m.campaign.profile.gems==gems+3,"first hybrid reward")
	e.leave()
	e.open_hub()
	choose("Дом и одежда")
	await fits()
	check("1 → 2" in text_in(ui.body) and "Веранда" in text_in(ui.body),"upgrade preview")
	choose("К улучшению")
	check(e.inside and m.money==40 and e.data.home==1,"free transfer to upgrade screen")
	var offer:=find_button("Улучшить дом")
	check(offer and offer.disabled and "Не хватает 70" in offer.text,"shortfall")
	m.money=110
	ui.refresh()
	choose("Улучшить дом")
	check(e.data.home==2 and m.money==0 and e.capacity()==2 and is_equal_approx(e.grow_time(3,2),17.48),"upgrade and time")
	ui.show_page("Дом и одежда")
	choose("Войти в дом")
	e.open_hub()
	choose("Комнаты")
	choose("К улучшению")
	check(e.inside and not e.rooms.active and ui.page=="Дом и одежда" and "320" in text_in(ui.body),"rooms link to house")
	e.leave()
	ui.show_page("Долина")
	await fits()
	choose("На рыбалку")
	check(v.zone==0 and v.village.prompt(v.target)=="Забросить","route to working fishing spot")
	g.player.position=v.ORIGIN+v.target
	v.use()
	v.village.bit=0.
	v.use()
	e.open_hub()
	choose("К рынку")
	check(v.village.prompt(v.target)=="Рынок","route to market")
	e.open_hub()
	choose("Пастбища")
	e.open_hub()
	choose("Загоны и корм")
	await fits()
	check("15,0 → 13,7" in text_in(ui.body) and "Не хватает 90" in text_in(ui.body),"pen preview")
	m.money=1000
	ui.rebuild()
	choose("Улучшить загон")
	check(v.ranch.data.lv[0]==2 and m.money==910,"pen purchase")
	e.open_hub()
	choose("Продать продукцию")
	check(v.ranch.tab==2,"sales shortcut")
	e.open_hub()
	choose("Загоны и корм")
	check(v.ranch.tab==0,"reset sales tab")
	e.open_hub()
	choose("Окрестности")
	choose("Фруктовая долина")
	e.open_hub()
	choose("Фруктовая долина")
	await fits()
	choose("Яблоки")
	check(v.zone==3 and o.prompt(v.target)=="Яблоки","apple target")
	ui.show_page("Окрестности")
	choose("Торговый городок")
	g.player.position=v.ORIGIN+o.points.shop
	v.use()
	check("7,0 → 4,8" in text_in(ui.body),"branch preview")
	choose("Открыть филиал")
	check(o.d.shops==2 and m.money==730,"branch purchase")
	ui.close()
	g.player.position=v.ORIGIN+o.points.garage
	v.use()
	choose("Автомобиль")
	check("Время поездки" in text_in(ui.body),"engine preview")
	choose("Улучшить двигатель")
	check(o.d.tune[0]==2 and m.money==480,"engine purchase")
	e.open_hub()
	choose("Вернуться на ферму")
	check(v.zone==-1 and not e.inside and g.player.position==farm,"same farm position")
	var path:String=g.trade_save_path
	g.free()
	if FileAccess.file_exists(path):DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	print("Places checks ",checks," failures ",failures)
	if failures==0:print("PASS: free garden and fishing, flower recipe, room, upgrade previews, sales and return")
	quit(1 if failures else 0)
