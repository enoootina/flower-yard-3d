extends "res://scripts/procedural_meshes.gd"
## Build a single walkable surface from a plan of overlapping garden alleys.
## The outline, including the islands left for planting, is rounded BEFORE
## paving. Junctions never have a seam, transverse kerb or double floor.
const LEVEL:=.029
const CHAMFER:=.016
var beds:Array[Rect2]=[]
var palette:int
var border:=preload("res://scripts/procedural_meshes.gd").new()

func add(left:float,top:float,right:float,bottom:float)->void:
	var start:=Vector2(left,top)
	beds.append(Rect2(start,Vector2(right,bottom)-start))

func outline()->Array:
	# Use millimetres as grid keys. Adjacent runs share the same exact edges.
	var xs:={}
	var zs:={}
	for r in beds:
		for p in [r.position,r.end]:
			xs[roundi(p.x*1000.)]=true
			zs[roundi(p.y*1000.)]=true
	var x:=xs.keys()
	var z:=zs.keys()
	x.sort()
	z.sort()
	var solid:={}
	for r in beds:
		for i in range(x.find(roundi(r.position.x*1000.)),x.find(roundi(r.end.x*1000.))):
			for j in range(z.find(roundi(r.position.y*1000.)),z.find(roundi(r.end.y*1000.))):
				solid[Vector2i(i,j)]=true
	var edges:={}
	for v:Vector2i in solid:
		var b:=v+Vector2i.RIGHT
		var c:=v+Vector2i.ONE
		var d:=v+Vector2i.DOWN
		if not solid.has(v+Vector2i.UP):edges[v]=b
		if not solid.has(b):edges[b]=c
		if not solid.has(d):edges[c]=d
		if not solid.has(v+Vector2i.LEFT):edges[d]=v
	var shapes:=[]
	while not edges.is_empty():
		var origin:Vector2i=edges.keys()[0]
		var at:=origin
		var run:=PackedVector2Array()
		var direction:=Vector2i.ZERO
		while edges.has(at):
			var next:Vector2i=edges[at]
			if next-at!=direction:run.append(Vector2(x[at.x],z[at.y])*.001)
			direction=next-at
			edges.erase(at)
			at=next
		assert(at==origin,"Unpaired garden edge")
		if run.size()>2 and (run[1]-run[0]).cross(run[0]-run[-1])==0.:run.remove_at(0)
		shapes.append(run)
	return shapes

func round_plan(run:PackedVector2Array)->PackedVector2Array:
	var pts:=PackedVector2Array()
	for i in run.size():
		var p:=run[i]
		var before:=p-run[i-1]
		var after:=run[(i+1)%run.size()]-p
		var incoming:=before.normalized()
		var outgoing:=after.normalized()
		var sense:=signf(incoming.cross(outgoing))
		var limit:=minf(before.length(),after.length())*.485
		var radius:=minf(1.13 if sense<0. else 1.24,limit)
		# Both sides follow the truck centreline at its 1.50 m turning radius.
		if p.is_equal_approx(Vector2(-12.53,-14.59)):radius=2.44
		elif p.is_equal_approx(Vector2(-10.65,-12.71)):radius=.56
		var centre:=p+(outgoing-incoming)*radius
		var samples:=clampi(ceili(radius*7.),4,18)
		for j in samples+1:
			var v:=centre-outgoing.rotated(sense*PI*.5*j/samples)*radius
			pts.append(v.snapped(Vector2.ONE*.0001))
	return pts

# Sweep the rounded contours in pairs. Empty intervals (grass islands) stay
# unpaved. Shared vertices along a scan line have identical heights.
func floor_strip(p:Vector2,q:Vector2,r:Vector2,s:Vector2)->void:
	var start:=verts.size()
	for v in [p,q,r,s]:
		verts.append(Vector3(v.x,LEVEL,v.y))
		normals.append(Vector3.UP)
		colors.append(Color.WHITE)
	if q.x-p.x>.00001:indices.append_array(PackedInt32Array([start,start+1,start+2]))
	if r.x-s.x>.00001:indices.append_array(PackedInt32Array([start,start+2,start+3]))

func pave(loops:Array)->void:
	var heights:={}
	var lines:=[]
	for loop:PackedVector2Array in loops:
		for j in loop.size():
			var a:=loop[j-1]
			var b:=loop[j]
			if a.y==b.y:continue
			heights[a.y]=true
			heights[b.y]=true
			lines.append(Vector4(a.x,a.y,b.x,b.y) if a.y<b.y else Vector4(b.x,b.y,a.x,a.y))
	var ys:=heights.keys()
	ys.sort()
	var events:={}
	for seg:Vector4 in lines:
		var step:=(seg.z-seg.x)/(seg.w-seg.y)
		for i in range(ys.bsearch(seg.y),ys.bsearch(seg.w)):
			if not events.has(i):events[i]=[]
			var left:float=seg.x+step*(ys[i]-seg.y)
			var right:float=seg.x+step*(ys[i+1]-seg.y)
			events[i].append(Vector2(left,right))
	for i in events:
		var row:Array=events[i]
		row.sort_custom(func(a:Vector2,b:Vector2)->bool:return a.x+a.y<b.x+b.y)
		assert(row.size()%2==0)
		for j in range(0,row.size(),2):
			var a:Vector2=row[j]
			var b:Vector2=row[j+1]
			floor_strip(Vector2(a.x,ys[i]),Vector2(b.x,ys[i]),Vector2(b.y,ys[i+1]),Vector2(a.y,ys[i+1]))

func lift(p:Vector2,h:float)->Vector3:return Vector3(p.x,h,p.y)

func ribbon(a:Vector3,b:Vector3,c:Vector3,d:Vector3,tint:Color)->void:
	var base:=border.verts.size()
	var n:=(c-a).cross(b-a).normalized()
	for pt in [a,b,c,d]:
		border.verts.append(pt)
		border.normals.append(n)
		border.colors.append(tint)
	border.indices.append_array(PackedInt32Array([base,base+1,base+2,base,base+2,base+3]))

func kerbstones(pts:PackedVector2Array)->void:
	# Mitred offsets share endpoints even on tight inside turns. For each
	# block a darker riser and a thin chamfer catch the low evening light.
	var inner:=PackedVector2Array()
	var cream:Color=[Color("#f4deaf"),Color("#ffe3ae"),Color("#edf2ec")][palette]
	var brick:Color=[Color("#c48254"),Color("#bd7352"),Color("#7393a9")][palette]
	for i in pts.size():
		var u:=(pts[i]-pts[i-1]).normalized()
		var v:=(pts[(i+1)%pts.size()]-pts[i]).normalized()
		var scale:=1.+u.dot(v)
		var inset:=Vector2(-v.y-u.y,v.x+u.x)/maxf(scale,.01)
		var turn:=u.cross(v)
		var width:=.187
		if turn>.001:
			var span:=maxf(pts[i].distance_to(pts[i-1]),pts[i].distance_to(pts[(i+1)%pts.size()]))
			width=minf(width,.71*span/turn)
		inner.append(pts[i]+inset*width)
	for i in pts.size():
		var a:=pts[i-1]
		var b:=pts[i]
		var c:=inner[i]
		var d:=inner[i-1]
		ribbon(lift(a,-.045),lift(b,-.045),lift(b,.037),lift(a,.037),brick.darkened(.29))
		ribbon(lift(a,.037),lift(b,.037),lift(b.lerp(c,.13),.055),lift(a.lerp(d,.13),.055),brick)
		ribbon(lift(a.lerp(d,.81),.055),lift(b.lerp(c,.81),.055),lift(c,.031),lift(d,.031),brick.darkened(.09))
		var count:=maxi(1,roundi(a.distance_to(b)/.46))
		for j in count:
			var t:=float(j)/count
			var end:=float(j+1)/count
			var outer:=a.lerp(b,t)
			var tip:=a.lerp(b,end)
			var start:=d.lerp(c,t)
			var finish_at:=d.lerp(c,end)
			var shade:=.5+.5*sin((i+j)*14.62)
			var col:=cream.lerp(brick,.175+.22*shade)
			var x0:=lift(outer.lerp(start,.13),.055)
			var x1:=lift(tip.lerp(finish_at,.13),.055)
			var x2:=lift(tip.lerp(finish_at,.81),.055)
			var x3:=lift(outer.lerp(start,.81),.055)
			var seam:=minf(.064,.009/maxf(.001,x0.distance_to(x1)))
			ribbon(x0,x0.lerp(x1,seam),x3.lerp(x2,seam),x3,brick.darkened(.14))
			ribbon(x0.lerp(x1,seam),x1,x2,x3.lerp(x2,seam),col)

func build(region:int)->ArrayMesh:
	palette=region
	var loops:=[]
	for shape_run in outline():
		var loop:=round_plan(shape_run)
		loops.append(loop)
		kerbstones(loop)
	pave(loops)
	var surface:=finish()
	# Reuse the rounded paving contours, including the grass islands. A new
	# mesh carries its own contours whenever a gate or queue lane is opened.
	surface.set_meta(&"walk_bounds",loops)
	return surface

static func paved(mesh:Mesh,at:Vector2)->bool:
	var inside:=false
	for boundary:PackedVector2Array in mesh.get_meta(&"walk_bounds"):
		if Geometry2D.is_point_in_polygon(at,boundary):inside=not inside
	return inside
