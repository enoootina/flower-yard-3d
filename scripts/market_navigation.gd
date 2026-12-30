extends NavigationRegion3D
## Flat, walkable courtyard. Exclude grown footprints up front so new stalls
## never invalidate routes in the middle of a sale.
const CELL:=.38
const Roads=preload("res://scripts/avenues.gd")
const ORIGIN:=Vector2(-12.17,-15.20)
func configure(obstacles: Array[Rect2]) -> void:
	floor_cells.clear()
	var nav:=NavigationMesh.new()
	var verts:=PackedVector3Array()
	const WIDTH:=126
	const DEPTH:=106
	for iz in DEPTH:
		for ix in WIDTH:
			var point:=Vector2(ORIGIN.x+(ix+.5)*CELL,ORIGIN.y+(iz+.5)*CELL)
			if point.y>22.55 and absf(point.x)>1.24 and absf(point.x-Roads.GATES[1])>1.24:continue
			var blocked:=false
			for ob in obstacles:
				if ob.grow(.27).has_point(point):
					blocked=true
					break
			if not blocked:
				floor_cells[Vector2i(ix,iz)]=true
	# Retain the fine grid for local avoidance. Merge identical rows and
	# columns for global paths, keeping every obstacle edge and matching
	# polygon neighbours. Full-sized maps would otherwise exhaust Godot's
	# polygon search limit before reaching the opposite gate.
	var xs:Array[int]=[0]
	var zs:Array[int]=[0]
	for ix in range(1,WIDTH):
		for iz in DEPTH:
			if floor_cells.has(Vector2i(ix-1,iz))!=floor_cells.has(Vector2i(ix,iz)):
				xs.append(ix)
				break
	for iz in range(1,DEPTH):
		for ix in WIDTH:
			if floor_cells.has(Vector2i(ix,iz-1))!=floor_cells.has(Vector2i(ix,iz)):
				zs.append(iz)
				break
	xs.append(WIDTH)
	zs.append(DEPTH)
	for iz in zs:
		for ix in xs:
			verts.append(Vector3(ORIGIN.x+ix*CELL,0,ORIGIN.y+iz*CELL))
	nav.vertices=verts
	var stride:=xs.size()
	for z in zs.size()-1:
		for x in xs.size()-1:
			if floor_cells.has(Vector2i(xs[x],zs[z])):
				var a:=z*stride+x
				nav.add_polygon(PackedInt32Array([a,a+1,a+stride+1,a+stride]))
	navigation_mesh=nav

const PERSONAL_SPACE:=.75
const PASSING_GAP:=.61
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
	var step:=next-p
	var slide:=Vector3.ZERO
	for x in range(-1,2):
		for z in range(-1,2):
			for other in groups.get(key+Vector2i(x,z),[]):
				if other==actor:continue
				var away:Vector3=p-other.position
				away.y=0
				var dist:=away.length()
				if dist>=PERSONAL_SPACE:continue
				if dist<.001:away=Vector3.RIGHT if actor.get_instance_id()<other.get_instance_id() else Vector3.LEFT
				var normal:=away.normalized()
				push+=normal*(1.-dist/PERSONAL_SPACE)
				# At aisle junctions slide around the next customer instead
				# of letting a forward stride overpower simple repulsion.
				if actor.role!="customer" or other.role!="customer":continue
				var gap:=PASSING_GAP if actor.leaving!=other.leaving else .54
				var blocked:=gap-dist-step.dot(normal)
				if blocked<=0.:continue
				var side:=Vector3(-normal.z,0.,normal.x)
				var amount:=minf(blocked,step.length())
				var shift:=amount*(1.15 if not actor.leaving and other.leaving else .9)
				if side.dot(step)<-.001:shift=-shift
				slide+=normal*amount*.85+side*shift
	var offset:=slide+push.limit_length(1.)*minf(dt,.06)*1.25
	# Keep forward progress even in a dense group sharing one waypoint.
	if actor.role=="customer":offset=offset.limit_length(step.length()*.8)
	var result:=next+offset
	var cell:=Vector2i(floori((result.x-ORIGIN.x)/CELL),floori((result.z-ORIGIN.y)/CELL))
	return result if floor_cells.has(cell) else next
