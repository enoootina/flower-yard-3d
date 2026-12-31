extends RefCounted
## The warehouse is a walk-around timber building, not a projected facade.
## Reuse the stock room and its two moving hinges. The oak arch, curved
## ceramic courses and brass trim use separate areas of the studio atlas.
const Atelier=preload("res://scripts/atelier.gd")
const Folio=preload("res://scripts/folio.gd")
const VARNISH=preload("res://shaders/oak27.gdshader")
static var paints:={}
static var trim:Mesh
static var pansies:Mesh

static func paint(part:int)->ShaderMaterial:
	if not paints.has(part):
		var m:=ShaderMaterial.new()
		m.shader=VARNISH
		m.set_shader_parameter("atlas",load("res://art/folio/07.webp"))
		m.set_shader_parameter("part",part)
		paints[part]=m
	return paints[part]

static func brasswork()->Mesh:
	if trim:return trim
	var a:=Atelier.new()
	var oak:=Color("#a45c30")
	var honey:=Color("#f9ad55")
	var gold:=Color("#efaa41")
	var umber:=Color("#6b3627")
	var moss:=Color("#496735")
	# Laminated arch over the lintel. The tenons, bolt heads and inner
	# shadow line are all real geometry so they catch the porch lamps.
	for j in 17:
		var t:=float(j)/17.
		var q:=float(j+1)/17.
		var p0:=Vector3(-1.138+2.276*t,1.58+.293*sin(t*PI),.834)
		var p1:=Vector3(-1.138+2.276*q,1.58+.293*sin(q*PI),.834)
		a.bar(p0,p1,.083,oak)
		a.bar(p0+Vector3(0,.028,.034),p1+Vector3(0,.028,.034),.018,honey)
	for side in [-1,1]:
		var s:=float(side)
		for y in [.357,.519,1.829,1.937]:
			a.shape("post",Vector3(1.13*s,y,.914),Vector3(.048,.019,.048),gold,Vector3(PI*.5,0,0))
		a.soft(Vector3(1.125*s,1.114,.877),Vector3(.032,1.56,.04),honey,.009)
		a.soft(Vector3(1.322*s,.354,.856),Vector3(.24,.054,.096),umber,.013)
		# Copper rain chain below either gutter, bent to reach the pillar.
		var p:=Vector3(1.586*s,1.973,1.011)
		for v in [Vector3(1.586*s,1.858,1.011),Vector3(1.471*s,1.796,.934),Vector3(1.471*s,.29,.934),Vector3(1.49*s,.207,1.012)]:
			a.bar(p,v,.055,oak)
			a.shape("round",v,Vector3.ONE*.064,gold)
			p=v
		for h in [.66,1.41]:
			a.shape("post",Vector3(1.471*s,h,.934),Vector3(.082,.036,.082),gold)
	# Inside planks, four recessed slats and raised edges of the shelf.
	for j in 11:
		var p:=Vector3((j-5)*.212,1.08,-.626)
		a.soft(p,Vector3(.208,1.552,.047),oak.darkened(.19+.03*(j%3)),.008)
	for j in 5:
		a.soft(Vector3((j-2.)*.427,1.134,.633),Vector3(.42,.053,.022),honey,.008)
	for j in 10:
		var t:=float(j)*2.3999632
		var p:=Vector3(-1.431-.143*sin(j*.483),.483+.153*j,1.03)
		for k in 3:
			a.shape("petal",p+Vector3(.13*cos(t+2.1*k),.085*sin(t+2.1*k),.02),Vector3(.246,.102,.069),moss.lightened(.038*((j+k)%3)),Vector3(.73,.26,t+2.1*k))
		if j%2==0:
			for k in 5:
				var u:=k*TAU/5.0
				a.shape("round",p+Vector3(.055*cos(u),.055*sin(u),.091),Vector3(.094,.093,.055),Color("#f7777c").lightened(.068*k))
			a.shape("round",p+Vector3.BACK*.125,Vector3.ONE*.066,gold)
	trim=a.finish()
	trim.surface_set_material(0,paint(0))
	return trim

static func dress(view:Node3D)->void:
	var shell:=view.get_node_or_null("Barn") as MeshInstance3D
	var roof:=view.get_node_or_null("Roof") as MeshInstance3D
	if not shell or not roof:return
	shell.material_override=paint(0)
	roof.material_override=paint(1)
	for leaf in [view.get_node("Left"),view.get_node("Right")]:
		leaf.material_override=paint(2)
	Atelier.instance(view,brasswork()).name="CopperAndCarving"
	# Botanical ground cover stays outside the moving door arc.
	Folio.place(view,8,2,.48,Vector3(-1.389,.01,1.321),.57)
	Folio.place(view,8,5,.36,Vector3(2.139,.021,1.36),-.11)
	# Potted plants under glass are separate from the live stock on the shelf.
	for j in 3:
		var pot:=Folio.place(view,8,1,.431,Vector3(1.869,.269,.518*(j-1)),.25+j*.28)
		pot.scale.y=1.27
