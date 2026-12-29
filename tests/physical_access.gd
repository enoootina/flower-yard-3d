extends "res://tests/regional_progression.gd"
# Conservative walk grid, based on the avatar capsule and solid structures.
const DELTA:=.20
const ORIGIN:=Vector2(-12.2,-11.2)
const SPAWN:=Vector3(-7.65,0,1.12)
var checked:=0

func grid()->AStarGrid2D:
	var nav:=AStarGrid2D.new()
	var high:float=c.EAST[c.sector]-.24
	nav.region=Rect2i(0,0,floori((high-ORIGIN.x)/DELTA)+1,floori((17.25-ORIGIN.y)/DELTA)+1)
	nav.cell_size=Vector2.ONE*DELTA
	nav.offset=ORIGIN
	nav.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_NEVER
	nav.update()
	var walls:Array=garden.footprints.duplicate()
	if not m.daylife.state.gate:walls.append(Rect2(m.daylife.GATE.x-1.,m.daylife.GATE.z-.125,2.,.25))
	for block in walls:
		var padded:Rect2=block.grow(.30)
		var lower:=Vector2i(((padded.position-ORIGIN)/DELTA).ceil())
		var upper:=Vector2i(((padded.end-ORIGIN)/DELTA).floor())
		nav.fill_solid_region(Rect2i(lower,upper-lower+Vector2i.ONE).intersection(nav.region),true)
	return nav

func cell(at:Vector3)->Vector2i:return Vector2i(((Vector2(at.x,at.z)-ORIGIN)/DELTA).round())

func can_walk(nav:AStarGrid2D,at:Vector3,radius:Vector2)->bool:
	var center:=cell(at)
	var start_cell:=cell(SPAWN)
	for dx in [0,-1,1,-2,2,-3,3]:
		for dz in [0,-1,1,-2,2]:
			var pos:=center+Vector2i(dx,dz)
			if not nav.is_in_boundsv(pos) or nav.is_point_solid(pos):continue
			var diff:Vector2=(nav.get_point_position(pos)-Vector2(at.x,at.z)).abs()
			if diff.x>radius.x or diff.y>radius.y:continue
			if nav.get_id_path(start_cell,pos).size()>0:return true
	return false

func scan()->void:
	var nav:=grid()
	for id in m.pads:
		var at:Vector3=m.pads[id].position
		check(can_walk(nav,at,Vector2(.59,.39)),"Pad %s inaccessible on stage %d at %s"%[id,c.level+1,str(at)])
		checked+=1
	for k in 8:
		if m.shops[k].open:
			check(can_walk(nav,m.desk(k),Vector2(.64,.64)),"Cannot reach shop %d"%k)
			checked+=1
	if c.level==6:
		check(can_walk(nav,garden.fountain_view.position+Vector3.BACK*2.9,Vector2(.7,.7)),"Festival board")
		checked+=1

func purchase(id:String)->void:
	scan()
	super.purchase(id)

func start()->void:
	super.start()
	scan()
	if c.free:print("Physical access routes checked: ",checked)
