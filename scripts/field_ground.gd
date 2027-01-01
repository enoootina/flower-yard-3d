extends RefCounted

const Paths=preload("res://scripts/path_mason.gd")
const LAWN:=-.026
const FARM=preload("res://scripts/avenues.gd").BOUNDS

# Each of the two garden walks is a curved double row of stepping stones.
# Use the centre lines from the builder so the narrow joints between slabs
# cannot make an actor dip with every step. Cache once per farm.
static func cache_steps(paving:MeshInstance3D)->void:
	var steps:=paving.get_parent().find_child("GardenSteps",true,false) as MeshInstance3D
	var rows:Array=[]
	if steps and steps.mesh:
		rows=steps.get_meta(&"rows",[])
		paving.set_meta(&"step_level",steps.mesh.get_aabb().end.y)
	paving.set_meta(&"step_rows",rows)

static func level(paving:MeshInstance3D,at:Vector2)->float:
	if not paving or not paving.mesh or not paving.mesh.has_meta(&"walk_bounds"):return .0
	# Allow room for the station approaches beyond the fences. Remote
	# districts and interiors have their own zero-height floor.
	if not FARM.grow(8.).has_point(at):return .0
	if not paving.has_meta(&"step_rows"):cache_steps(paving)
	for row:PackedVector2Array in paving.get_meta(&"step_rows"):
		if absf(at.x-row[0].x)>3. or at.y>row[0].y+.58 or at.y<row[-1].y-.58:continue
		for i in range(1,row.size()):
			var near_point:=Geometry2D.get_closest_point_to_segment(at,row[i-1],row[i])
			if at.distance_squared_to(near_point)<.58*.58:return paving.get_meta(&"step_level")
	return Paths.LEVEL if Paths.paved(paving.mesh,at) else LAWN
