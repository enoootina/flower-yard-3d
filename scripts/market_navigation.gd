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
				var a:=iz*(WIDTH+1)+ix
				nav.add_polygon(PackedInt32Array([a,a+1,a+WIDTH+2,a+WIDTH+1]))
	navigation_mesh=nav
