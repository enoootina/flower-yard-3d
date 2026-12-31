extends "res://scripts/atelier.gd"
## Miniatures share an opaque surface. A material id in the fourth colour
## channel distinguishes brass, luminous glass, oak, glaze and canvas.
const GOLD:=Color(1.,.726,.279,.15)
const GLOW:=Color(1.,.87,.52,.33)
const SHADE:=Color(.314,.14,.116,.5)
const TONES:=[
	["eb4875","9463ca","e53326","428680","c92c4c","ffac18","c23921","8851c6"],
	["ec5540","289989","ffb400","ef5858","f65072","ce8345","e69a19","00a4a8"],
	["276552","c91d43","f17e91","12756f","c1243c","ef972a","168281","244893"]]
static var finishes:={}
var print_uv:=PackedVector2Array()

static func paint(mesh:Mesh,sheet:=0)->Mesh:
	if not finishes.has(sheet):
		var m:=ShaderMaterial.new()
		m.shader=preload("res://shaders/craft28.gdshader")
		if sheet:m.set_shader_parameter("badge",load("res://art/folio/%02d.webp"%sheet))
		finishes[sheet]=m
	mesh.surface_set_material(0,finishes[sheet])
	return mesh

func join(piece:Mesh,p:=Vector3.ZERO,turn:=Basis.IDENTITY,force:=true)->void:
	var it:=turn.inverse().transposed()
	for surface in piece.get_surface_count():
		var a:=piece.surface_get_arrays(surface)
		var base:=verts.size()
		verts.append_array(Transform3D(turn,p)*a[Mesh.ARRAY_VERTEX])
		for i in a[Mesh.ARRAY_VERTEX].size():
			normals.append((it*a[Mesh.ARRAY_NORMAL][i]).normalized())
			var c:Color=a[Mesh.ARRAY_COLOR][i] if a[Mesh.ARRAY_COLOR]!=null else Color.WHITE
			if force:c.a=1.
			colors.append(c)
		if a[Mesh.ARRAY_INDEX]!=null:
			for i in a[Mesh.ARRAY_INDEX]:indices.append(base+i)
		else:
			for i in a[Mesh.ARRAY_VERTEX].size():indices.append(base+i)

func crafted(width:=0.,sheet:=0)->Mesh:
	var rig:=Transform3D.IDENTITY
	if width>0.:
		var b:=AABB(verts[0],Vector3.ZERO)
		for v in verts:b=b.expand(v)
		var k:=width/maxf(.001,b.size.x)
		rig=Transform3D(Basis.from_scale(Vector3.ONE*k),-Vector3(b.get_center().x,b.position.y,b.get_center().z)*k)
		verts=rig*verts
	if print_uv.size():
		print_uv.resize(verts.size())
		return paint(finish(print_uv,print_uv),sheet)
	var model:=paint(finish(),sheet)
	model.set_meta("rig",rig)
	return model

# Round enamel inset. Only the small illustration inside its brass bezel
# uses the reference artwork. The frame, planks and canvas have real depth.
func enamel(p:Vector3,r:float,source:Vector2,diam:float)->void:
	var base:=verts.size()
	print_uv.resize(base)
	for j in 2:
		for i in 32:
			var a:=TAU*i/32.
			var xy:=Vector2(cos(a),sin(a))*float(j)
			verts.append(p+Vector3(xy.x*r,xy.y*r,.042*(1-j)))
			normals.append(Vector3(.23*xy.x,.23*xy.y,1.).normalized())
			colors.append(Color(1.,1.,1.,.0))
			print_uv.append((source+xy*Vector2(.5,-.5)*diam)/Vector2(720.,480.))
			if j:indices.append_array(PackedInt32Array([base+i,base+32+(i+1)%32,base+32+i]))

func cord(chain:PackedVector3Array,r:float,c:Color,sides:=6)->void:
	var start:=verts.size()
	var up:=Vector3.BACK
	for i in chain.size():
		var d:=(chain[mini(i+1,chain.size()-1)]-chain[maxi(i-1,0)]).normalized()
		if absf(up.dot(d))>.98:up=Vector3.UP
		var forward:=d.cross(up).normalized()
		up=forward.cross(d)
		for j in sides:
			var a:=TAU*j/sides
			var n:=forward*cos(a)+up*sin(a)
			verts.append(chain[i]+n*r)
			normals.append(n)
			colors.append(c)
			if not i:continue
			var l:=start+i*sides+j
			var h:=start+i*sides+(j+1)%sides
			indices.append_array(PackedInt32Array([l-sides,h-sides,l,l,h-sides,h]))

func lamp28(p:Vector3,s:=1.)->void:
	var q:=Vector3.UP*s
	turned(p,[0.,-.16*s,.089*s,-.133*s,.136*s,.102*s,.08*s,.14*s,0.,.14*s],GLOW,Vector3.ZERO,6)
	for i in 6:
		var dir:=Vector3(cos(i*PI/3.),0,sin(i*PI/3.))*s
		bar(p+dir*.09-q*.124,p+dir*.136+q*.113,.019*s,SHADE)
	turned(p,[.16*s,.097*s,.16*s,.128*s,.044*s,.212*s,.021*s,.252*s,0.,.252*s],SHADE,Vector3.ZERO,6)
	disk(p+q*.115,.164*s,.025*s,GOLD,Vector3.ZERO,6)
	disk(p-q*.132,.108*s,.04*s,GOLD,Vector3.ZERO,6)
	shape("round",p-q*.183,Vector3(.071,.113,.071)*s,GOLD)
