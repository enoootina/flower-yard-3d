extends RefCounted
const District=preload("res://scripts/district_art.gd")
const Library=preload("res://scripts/model_library.gd")
const Models=preload("res://scripts/procedural_meshes.gd")
static func place(parent:Node3D,k:int)->Node3D:
	if k in [4,5,6,7]:return Models.instance(parent,preload("res://scripts/heirloom.gd").piece("bottle",District.region_of(parent),k))
	if District.region_of(parent)>0 or k==8:return Models.instance(parent,District.goods(parent,k))
	var item:=Library.place(parent,Library.FLOWERS[k%3])
	if k==3:
		for j in [1,2]:Library.place(item,Library.FLOWERS[j],Vector3((j-1.5)*.24,.08,0))
	return item
