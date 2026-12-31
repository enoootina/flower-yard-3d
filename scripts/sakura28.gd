extends RefCounted
const Flowers=preload("res://scripts/corolla27.gd")
const House=preload("res://scripts/minka28.gd")
static var models:={}

static func model(sheet:int,slot:int,width:float)->Mesh:
	if sheet==18 and slot==3:return Flowers.model(sheet,slot,width)
	var key:=Vector3i(sheet,slot,roundi(width*4096.))
	if models.has(key):return models[key]
	var a:=House.new()
	a.sprigs.quality=0
	if sheet==18:
		match slot:
			0,1,2:a.home(slot)
			4:a.footbridge()
			5:a.bower()
	elif slot<5:a.room(slot)
	else:a.arrange(slot,Vector3.ZERO,1.)
	var m:ArrayMesh=a.build(width)
	m.resource_name="Spring_%02d_%02d"%[sheet,slot]
	models[key]=m
	return m
