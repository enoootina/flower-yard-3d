extends RefCounted
## Catalogue and gameplay request the same physical models by sheet and item.
const Petals=preload("res://scripts/corolla27.gd")
const Wagon=preload("res://scripts/motor28.gd")
const Studio=preload("res://scripts/boutique28.gd")
const Wings=preload("res://scripts/quays28.gd")
const PAINT=preload("res://shaders/folio.gdshader")
const PREMISES:={20:[8,9,10,11,22,12,13,17,19],21:[14,0,20,21,16,18,30,33],22:[23,24,0,26,0,27,29,0,0],23:[28,31,32,34],24:[14,12,19,10,21,18]}
static var surfaces:={}

static func mobile(sheet:int,slot:int)->bool:
	return sheet in [12,13] or (sheet==21 and slot==1) or (sheet==22 and slot in [2,4,7,8])

static func model(sheet:int,slot:int,width:float,region:=0)->Mesh:
	var key:=Vector3i(sheet+region*100,slot,roundi(width*2048.))
	if not surfaces.has(key):surfaces[key]=build(sheet,slot,width,region)
	return surfaces[key]

static func build(sheet:int,slot:int,width:float,region:int)->Mesh:
	if mobile(sheet,slot):return Wagon.model(sheet,slot,width)
	if sheet in [8,28] or (sheet in [14,16] and slot<3) or (sheet==9 and slot==1) or (sheet==18 and slot==3):return Petals.model(sheet,slot,width)
	if sheet==26 and slot%8<4:return Petals.goods(slot,width)
	if sheet in [5,6]:return load("res://scripts/fauna28.gd").model(sheet,slot,width)
	if sheet in [18,19]:return load("res://scripts/sakura28.gd").model(sheet,slot,width)
	var b:=Studio.new()
	match sheet:
		9:b.parks(slot)
		10,15,17:
			var r:=Studio.AWNING.find(sheet)
			b.casework(r,slot)
			b.join(load("res://scripts/market_folio.gd").checkout(r,slot,1))
			for j in 3:
				b.join(model(26,r*8+slot,.477),Vector3(-.84+j*.585,1.061,.554),Basis.IDENTITY,slot<4)
			return b.crafted(width,sheet)
		11,14,16:
			var r:=region if sheet==11 else (1 if sheet==14 else 2)
			var k:=slot if sheet==11 else slot-4
			b.appliance(r,k)
		20,21,22,23,24:
			if sheet==23 and slot>3:b.showground(slot)
			else:
				var a:=Wings.new()
				a.place(PREMISES[sheet][slot])
				b.join(a.finish())
		25:
			var a=load("res://scripts/shop_rooms.gd").new()
			a.kitchen(slot+6,a.THREAD[slot],-1.6,.02)
			b.join(a.finish())
		26:b.bottle(slot/8,slot%8)
		27:b.voyage28(slot)
		_:assert(false,"Unknown model %d/%d"%[sheet,slot])
	return b.crafted(width)

static func place(parent:Node3D,sheet:int,slot:int,width:float,at:=Vector3.ZERO,yaw:=0.,region:=0)->MeshInstance3D:
	var instance:=MeshInstance3D.new()
	instance.mesh=model(sheet,slot,width,region)
	instance.name="Folio%d_%d"%[sheet,slot]
	instance.position=at
	instance.rotation.y=yaw
	parent.add_child(instance)
	return instance
