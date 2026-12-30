extends RefCounted
## Transient drill-down state belongs to this menu visit, never to the save slot.
const ACTIONS:=["Кампания","Районы","Производства","Автопарк","Автомаршруты","Предприятие"]

static func inner(ui)->bool:
	var x=ui.market.game.expansion
	var f=ui.market.game.edition.cargo
	match ui.page:
		"Районы":return x.section19!=""
		"Предприятие":return x.details19 or not x.sites19.is_empty()
		"Автопарк":return f.truck19>=0
		"Автомаршруты":return f.choosing or f.options19
		"Производства":return x.work_list19
	return false

static func back(ui)->void:
	var x=ui.market.game.expansion
	var f=ui.market.game.edition.cargo
	match ui.page:
		"Районы":
			if x.section19!="map" or x.group<0:x.section19=""
			x.group=-1
		"Предприятие":
			if x.details19:x.details19=false
			elif not x.sites19.is_empty():x.choice=x.sites19.pop_back()
		"Автопарк":f.truck19=-1
		"Автомаршруты":
			if f.choosing:f.choosing=false
			else:f.options19=false
		"Производства":x.work_list19=false
	ui.scroll.scroll_vertical=0
	ui.rebuild()

static func remember(ui)->Dictionary:
	var x=ui.market.game.expansion
	var f=ui.market.game.edition.cargo
	var item:={"name":ui.page,"offset":ui.scroll.scroll_vertical}
	match ui.page:
		"Районы":
			item.section=x.section19
			item.zone=x.group
		"Предприятие":
			item.n=x.choice
			item.more=x.details19
			item.sites=x.sites19.duplicate()
		"Автопарк":item.truck=f.truck19
		"Производства":item.list=x.work_list19
	return item

static func restore(ui,prior:Dictionary)->void:
	var x=ui.market.game.expansion
	var f=ui.market.game.edition.cargo
	match prior.name:
		"Районы":
			x.section19=prior.get("section","")
			x.group=prior.get("zone",-1)
		"Предприятие":
			x.choice=prior.get("n",x.choice)
			x.details19=prior.get("more",false)
			x.sites19=prior.get("sites",[])
		"Автопарк":f.truck19=prior.get("truck",-1)
		"Производства":x.work_list19=prior.get("list",false)

static func enter(ui,title:String,going_back:bool)->void:
	if going_back:return
	var x=ui.market.game.expansion
	var f=ui.market.game.edition.cargo
	match title:
		"Районы":
			x.section19=""
			x.group=-1
		"Предприятие":
			x.details19=false
			x.sites19.clear()
		"Автопарк":f.truck19=-1
		"Производства":x.work_list19=false
		"Автомаршруты":
			f.choosing=false
			f.options19=false
			if not f.editing19:f.Garage.draft(f)
