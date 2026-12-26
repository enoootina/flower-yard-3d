extends NavigationRegion3D
## Flat, walkable courtyard. Exclude grown footprints up front so new stalls
## never invalidate routes in the middle of a sale.
const CELL:=.30
func configure(obstacles: Array[Rect2]) -> void:
	var nav:=NavigationMesh.new()
	var verts:=PackedVector3Array()
	const WIDTH:=84
	const DEPTH:=77
	for iz in DEPTH+1:
		for ix in WIDTH+1:
			verts.append(Vector3(-7.8+ix*CELL,0,-7.65+iz*CELL))
	nav.vertices=verts
	for iz in DEPTH:
		for ix in WIDTH:
			var point:=Vector2(-7.8+(ix+.5)*CELL,-7.65+(iz+.5)*CELL)
			if point.y>12.50 and absf(point.x)>1.24:continue
			var blocked:=false
			for ob in obstacles:
				if ob.grow(.27).has_point(point):
					blocked=true
					break
			if not blocked:
				floor_cells[Vector2i(ix,iz)]=true
				var a:=iz*(WIDTH+1)+ix
				nav.add_polygon(PackedInt32Array([a,a+1,a+WIDTH+2,a+WIDTH+1]))
	navigation_mesh=nav

const PERSONAL_SPACE:=.75
var groups:Dictionary={}
var floor_cells:Dictionary={}

func index_actors(crew:Array,customers:Array)->void:
	groups.clear()
	for actors in [crew,customers]:
		for actor in actors:
			var p:Vector3=actor.position
			var key:=Vector2i(floori(p.x/PERSONAL_SPACE),floori(p.z/PERSONAL_SPACE))
			if not groups.has(key):groups[key]=[]
			groups[key].append(actor)

func separated_step(actor:Node3D,next:Vector3,dt:float)->Vector3:
	var p:=actor.position
	var key:=Vector2i(floori(p.x/PERSONAL_SPACE),floori(p.z/PERSONAL_SPACE))
	var push:=Vector3.ZERO
	for x in range(-1,2):
		for z in range(-1,2):
			for other in groups.get(key+Vector2i(x,z),[]):
				if other==actor:continue
				var away:Vector3=p-other.position
				away.y=0
				var dist:=away.length()
				if dist>=PERSONAL_SPACE:continue
				if dist<.001:away=Vector3.RIGHT if actor.get_instance_id()<other.get_instance_id() else Vector3.LEFT
				push+=away.normalized()*(1.-dist/PERSONAL_SPACE)
	var result:=next+push.limit_length(1.)*minf(dt,.06)*1.25
	var cell:=Vector2i(floori((result.x+7.8)/CELL),floori((result.z+7.65)/CELL))
	return result if floor_cells.has(cell) else next
