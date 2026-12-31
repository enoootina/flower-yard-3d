extends RefCounted
## Physical meshes shared by the beds, baskets, displays and the studio.
const Plant=preload("res://scripts/orchard28.gd")
static var built:={}

static func garden(kind:int,closed:bool)->Mesh:
	var key:="bed%d_%d"%[kind,int(closed)]
	if not built.has(key):
		var g:=Plant.new()
		g.quality=1
		g.cluster(kind,closed,false)
		built[key]=g.bake(0.,.032)
	return built[key]

static func leaves(kind:int,basal:bool)->Mesh:
	var key:="leaf%d_%d"%[kind,int(basal)]
	if not built.has(key):
		var g:=Plant.new()
		g.foliage(kind,basal)
		built[key]=g.bake(0.,.032)
	return built[key]

static func region(region_id:int,kind:int,fruit:bool)->Mesh:
	var key:="region%d_%d_%d"%[region_id,kind,int(fruit)]
	if not built.has(key):
		var g:=Plant.new()
		g.quality=0
		g.regional(region_id,kind,int(fruit))
		built[key]=g.bake(0.,.021)
	return built[key]

static func bloom(kind:int,width:float)->Mesh:
	var key:=Vector3i(0,kind,roundi(width*4096.))
	if not built.has(key):
		var g:=Plant.new()
		g.quality=0
		var hue:Color=[Plant.PINK,Plant.PLUM,Plant.RED][kind]
		g.blossom(kind,Vector3.ZERO,Basis.IDENTITY,1.,hue)
		built[key]=g.bake(width)
	return built[key]

static func goods(slot:int,width:float)->Mesh:
	return piece(26,slot,width,2 if width>.55 else 0)

static func model(sheet:int,slot:int,width:float)->Mesh:
	if sheet==26:return goods(slot,width)
	# Tiny table arrangements reuse the lower-detail cut flower.
	return piece(sheet,slot,width,2 if width>.61 else 0)

static func decorate(sheet:int,slot:int,width:float)->Mesh:
	return piece(sheet,slot,width,0)

static func piece(sheet:int,slot:int,width:float,q:int)->Mesh:
	var key:=Vector3i(sheet+q*100,slot,roundi(width*4096.))
	if built.has(key):return built[key]
	var g:=Plant.new()
	g.quality=q
	var wind:=.0
	match sheet:
		8:
			if slot%3==0:
				g.cluster(slot/3,false,true)
			else:
				g.stemmed(slot/3,slot%3==2)
		9,18:
			g.orchard(1 if sheet==18 else 0)
			wind=.011
		14,16:g.regional(1 if sheet==14 else 2,slot,2)
		26:g.picked(slot)
		28:g.hybrid(slot)
		_:assert(false,"Unknown botanical model")
	var model_mesh:=g.bake(width,wind)
	model_mesh.resource_name="Botanical_%02d_%02d"%[sheet,slot]
	built[key]=model_mesh
	return model_mesh
