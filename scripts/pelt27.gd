extends RefCounted
## Paint the character's own fur and features onto the curved geometry.
## The animal's ears, paws, tail, collar, shoulders and nose remain separate
## from the face projection so a pet can actually turn around.
const PAINT=preload("res://shaders/pelt27.gdshader")
const PETS=preload("res://art/folio/05.webp")
const FARM=preload("res://art/folio/06.webp")
const FUR:=[Vector2(80,144),Vector2(160,636),Vector2(582,258),Vector2(1157,269),Vector2(621,808)]
static var coats:={}
static func outfit(mesh:Mesh,species:int,part:int)->void:
	var key:=Vector2i(species,part)
	if not coats.has(key):
		var m:=ShaderMaterial.new()
		m.shader=PAINT
		m.set_shader_parameter("pattern",PETS if species<0 else FARM)
		m.set_shader_parameter("species",species)
		m.set_shader_parameter("part",part)
		if species>=0:m.set_shader_parameter("swatch",FUR[species])
		coats[key]=m
	mesh.surface_set_material(0,coats[key])

static func face(a,puppy:bool)->void:
	var first:int=a.verts.size()
	var radius:=Vector3(.289,.246,.246) if puppy else Vector3(.281,.231,.217)
	var center:=Vector3(0,.622,.254)
	var tilt:=Basis(Vector3.RIGHT,-.39)*Basis(Vector3.BACK,.065 if puppy else -.057)
	var rows:=20
	var ring:=36
	for j in rows+1:
		var altitude:float=lerpf(-1.568,1.568,float(j)/rows)
		for k in ring:
			var longitude:=TAU*k/ring
			var n:=Vector3(sin(longitude)*cos(altitude),sin(altitude),cos(longitude)*cos(altitude))
			var nose:=exp(-15.*(n.x*n.x+(n.y+.2)*(n.y+.2)))*maxf(0.,n.z)
			var p:=n*radius+Vector3.BACK*nose*(.091 if puppy else .045)
			a.verts.append(center+tilt*p)
			a.normals.append(tilt*(n/radius).normalized())
			var ginger:=Color("#ce7536") if not puppy else Color("#8f4b24")
			a.colors.append(ginger.lerp(Color("#fff0d4"),smoothstep(.15,.55,-n.y)*maxf(n.z,0.)))
			if j:
				var p0:=first+(j-1)*ring+k
				var next:=first+(j-1)*ring+(k+1)%ring
				a.indices.append_array(PackedInt32Array([p0,p0+ring,next,next,p0+ring,next+ring]))
	if puppy:
		for s in [-1,1]:
			for i in 4:
				var p:=Vector3(s*(.226+.021*i),.699-.068*i,.24-.008*i)
				a.shape("round",p,Vector3(.183+.019*i,.274,.251),Color("#8f4c27").darkened(i*.066),Vector3(-.25,.04,-s*.238))
	else:
		for s in [-1.,1.]:
			var anchor:=Vector3(.149*s,.736,.219)
			for i in 9:
				var t:=float(i)/9.
				var p:=anchor+Vector3(.046*s*t,.205*t,-.067*t)
				var w:=.184*(1.-t)+.018
				a.shape("round",p,Vector3(w,.09,.082),Color("#ef9342"))
				if i<8:a.shape("round",p+Vector3(0,.004,.019),Vector3(w*.62,.055,.073),Color("#eb8771"))
			for j in 3:
				var start:=center+tilt*Vector3(.103*s,-.073+.02*j,.225)
				a.rod(start,start+Vector3(.201*s,-.042+.044*j,.021),.004,Color("#fff6e3"))
