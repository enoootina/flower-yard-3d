extends RefCounted
const District=preload("res://scripts/district_art.gd")
const Models=preload("res://scripts/procedural_meshes.gd")
static func place(parent:Node3D,k:int)->Node3D:
	return Models.instance(parent,District.goods(parent,k))
