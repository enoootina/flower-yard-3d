extends RefCounted
var g
var data:Dictionary={}
var shared:Dictionary={}
var buildings=preload("res://scripts/architecture16.gd").new()
var town=preload("res://scripts/town16.gd").new()
var cargo=preload("res://scripts/cargo16.gd").new()
var story=preload("res://scripts/chapter16.gd").new()
var touch=preload("res://scripts/input16.gd").new()
var company=preload("res://scripts/business16.gd").new()
var ready:=false
const CARGO:=["Автопарк","Автомаршруты","Личный транспорт"]
const STORY:=["История","Афиша","Заказ главы"]
const BUSINESS:=["Компания","Гербарий","Поглощения","Бессрочные заказы","Мой бренд","Загородный сад"]
const SETTINGS:=["Расположение кнопок","Камера и сбор"]
func setup(game)->void:
	g=game
	if not g.expansion.data.get("v16") is Dictionary:g.expansion.data.v16={}
	if not g.expansion.shared.get("v16") is Dictionary:g.expansion.shared.v16={}
	data=g.expansion.data.v16
	shared=g.expansion.shared.v16
	for sys in [buildings,town,cargo,story,touch,company]:sys.setup(g)
	ready=true
func handles(page:String)->bool:
	return page in ["Здания","Сотрудники"] or page in CARGO or page in STORY or page in BUSINESS or page in SETTINGS
func panel(ui,page:String)->void:
	if page=="Здания":buildings.panel(ui,page)
	elif page=="Сотрудники":town.panel(ui,page)
	elif page in CARGO:cargo.panel(ui,page)
	elif page in STORY:story.panel(ui,page)
	elif page in BUSINESS:company.panel(ui,page)
	else:touch.panel(ui,page)
func tick(dt:float)->void:
	if not ready:return
	town.tick(dt)
	buildings.tick(dt)
	touch.tick(dt)
	cargo.tick(dt)
	story.tick(dt)
	company.tick(dt)
