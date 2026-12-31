extends RefCounted
## The warehouse is a walk-around timber building, not a projected facade.
## Reuse the stock room and its two moving hinges. The oak arch, curved
## ceramic courses and brass trim use separate areas of the studio atlas.
const Atelier=preload("res://scripts/atelier.gd")
const Botany=preload("res://scripts/orchard28.gd")
const VARNISH=preload("res://shaders/oak27.gdshader")
static var paints:={}
static var trim:Mesh
static var trained:Mesh
static var samples:={}
const ROSE:=Color("#fa5173")
const CORAL:=Color("#f67561")
const WHITE:=Color("#fff6e2")
const PINK:=Color("#ffacaf")
const LEAF:=Color("#487731")
const LIME:=Color("#9eb732")
const SPRUCE:=Color("#245938")
const SMALL_POT:=Vector3(-1.733,.017,1.25)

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
	# A flared clay crock beside the trained rose. A narrow foot, rolled
	# rim and inset shoulder catch the highlights from the left lantern.
	a.turned(SMALL_POT,[0.,0.,.117,0.,.134,.016,.121,.032,.148,.071,.168,.143,.152,.212,.133,.234,.161,.242,.169,.261,.155,.278,.13,.278,.126,.254,.0,.249],Color("#bb6036"),Vector3.ZERO,24)
	a.disk(SMALL_POT+Vector3.UP*.135,.17,.014,honey,Vector3.ZERO,24)
	a.disk(SMALL_POT+Vector3.UP*.255,.131,.013,umber,Vector3.ZERO,20)
	# Ribbed bronze collars follow the existing pots beneath the glass.
	for j in 3:
		a.disk(Vector3(1.805,.459,.551*(j-1)),.208,.023,Color("#de934a"),Vector3.ZERO,18)
	# A row of small glazed jars behind the stock display. The space in
	# front stays free for each of the five live goods supplied by Stock25.
	for j in 4:
		var pos:=Vector3(-.587+.391*j,1.206,-.139)
		var hue:Color=[Color("#f08a2b"),Color("#be3348"),Color("#9654b8"),Color("#e69629")][j]
		a.turned(pos,[.011,.0,.102,.0,.131,.046,.138,.18,.121,.226,.098,.247,.098,.276,.0,.276],hue,Vector3.ZERO,14)
		a.disk(pos+Vector3.UP*.25,.115,.011,honey)
		a.disk(pos+Vector3.UP*.287,.13,.043,gold)
		a.disk(pos+Vector3.UP*.313,.107,.013,honey)
		a.shape("round",pos+Vector3(.0,.139,.135),Vector3(.112,.097,.022),gold)
		a.shape("round",pos+Vector3(.0,.139,.145),Vector3(.091,.077,.016),hue.lightened(.413))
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
	Atelier.instance(view,flowers()).name="ClimbingRoses"
	# These are the six existing inventory nodes. Only their mesh changes,
	# so inspecting, emptying and restocking the crates still works normally.
	for i in 6:
		var crop:=view.get_node_or_null("CrateCrop%d"%i) as MeshInstance3D
		if crop:crop.mesh=crate_bunch(i,crop.transform)

static func crate_bunch(i:int,placement:Transform3D)->Mesh:
	if samples.has(i):return samples[i]
	var g:=Botany.new()
	g.quality=0
	var sku:=i/3
	# Fit one staggered row of cut flowers and a bud in each slot.
	# Leave clearance above the box rim and below the inventory shelf.
	var at:=Vector3(-.589 if sku==0 else .589,.862,.776-(i%3)*.187)
	for j in 3:
		var a:=i*1.168+j*2.39
		var point:=at+Vector3(.234*(j-1),.061+.028*(j%2)+.016*cos(i*1.914)+.021*(i%3),.028*sin(a))
		var root:=at+Vector3(.225*(j-1),-.021,.0)
		var b:=Botany.aim(Vector3(.451*sin(a),1.,.72+.251*cos(a)))
		var hue:=ROSE.lerp(PINK,.164*(j+i%3)) if sku==0 else Color("#8a47c8").lerp(Color("#dfafff"),.171*(j+i%3))
		for k in 3:
			g.blade(root,a+k*2.09,.127,.046,.035+.036*sin(a),LEAF.lerp(LIME,.222*k),0,0)
		g.branch(root,point,.011,.007,LEAF,4)
		g.blossom(sku,point,b,.121 if sku==0 else .135,hue)
		if j==1:
			var side:=point+Vector3(.073,.021,-.085)
			g.branch(root,side,.009,.006,LEAF,4)
			g.blossom(sku,side,b,.049,hue,true)
	# Mesh coordinates are local to the original tilted display slot.
	var local:=placement.affine_inverse()
	g.verts=local*g.verts
	for j in g.normals.size():g.normals[j]=local.basis*g.normals[j]
	samples[i]=g.bake()
	return samples[i]

static func lush(g:Botany,root:Vector3,s:float,phase:float,n:=16)->void:
	for i in n:
		var a:=2.39996323*i+phase
		var shade:=SPRUCE.lerp(LEAF,.473+.421*sin(a*1.917))
		var tier:=i%3
		if tier==2:shade=shade.lerp(LIME,.381)
		var reach:=(.311-.056*tier+.041*cos(i*2.11))*s
		var lift:=(.027+.089*tier+.046*sin(i*1.84))*s
		var start:=root+Botany.axis(a)*.036*s+Vector3.UP*s*.036*tier
		g.blade(start,a,reach,.094*s,lift,shade,0,1,.261*cos(a))

static func petal_spray(g:Botany,p:Vector3,n:Vector3,r:float,hue:Color,turn:float)->void:
	var frame:=Botany.aim(n)*Basis(Vector3.UP,turn)
	g.hinge=p
	g.petals(p,frame,r,hue,4,5,.336)
	g.petals(p+frame.y*.127*r,frame,r*.796,hue.lightened(.133),4,5,.908)
	g.bead(p+frame.y*.229*r,Vector3(.239,.227,.232)*r,Color("#ec8517"),7,3,frame,Botany.WAX,Color("#ffdd4c"))
	for j in 5:
		var d:=frame*Botany.axis(j*TAU/5.)
		g.bead(p+(frame.y*.347+d*.164)*r,Vector3.ONE*r*.071,Color("#ffce39"),4,2,frame,Botany.WAX,Color("#ffefaf"))

static func rose_column(g:Botany)->void:
	# The stem wraps the outside of the left post. It turns inward above
	# the lamp and traces the timber gable on the way to the ridge.
	var bends:=[
		Vector3(-1.502,.034,.913),Vector3(-1.536,.354,.989),
		Vector3(-1.773,.591,1.024),Vector3(-1.713,.823,.971),
		Vector3(-1.663,1.053,.989),Vector3(-1.759,1.25,1.041),
		Vector3(-1.731,1.491,.946),Vector3(-1.661,1.728,.951),
		Vector3(-1.462,1.896,1.031),Vector3(-1.191,1.994,1.073),
		Vector3(-.919,2.073,1.037),Vector3(-.701,2.144,.968)]
	var gauge:=[.043,.038,.034,.036,.031,.029,.031,.024,.021,.017,.013,.008]
	g.bough(bends,gauge,Color("#845234"),7)
	for j in range(1,bends.size()):
		var p:Vector3=bends[j]
		for k in 6:
			var a:=k*2.39996+j*1.531
			var hue:=SPRUCE.lerp(LIME,.231+.225*sin(2.738*a)+.038*k)
			var start:=p+Vector3.UP*.056*sin(a*1.723)
			var v:=Botany.axis(a)
			# Keep the middle of the lamp and its brass cap exposed.
			if j in [6,7] and v.x>.12:continue
			var length:=.226+.055*sin(a*2.485)
			if j<8 and v.x>.0:length*=.629
			g.blade(start,a,length,.077,.169*sin(a*4.191)-.014,hue,0,1,.393*sin(a))
		if j in [2,3,4,5,6,8,9,10]:
			var r:=.137+.022*sin(j*2.619)
			if j>8:r*=.801
			var at:=p+Vector3(-.048 if j<8 else .017,.047,.101)
			var direction:=Vector3(.316*sin(j*2.474),.493+.213*cos(j),1.)
			g.branch(p,at,.017,.009,LEAF,5)
			if j in [2,5,8]:
				g.blossom(0,at,Botany.aim(direction),r*1.066,ROSE.lerp(CORAL,.38))
			else:
				petal_spray(g,at,direction,r,ROSE.lerp(CORAL,.395+.36*cos(j)),.427*j)
			if j%2==0:
				var pos:=at+Vector3(-.103,-.113,.01)
				g.branch(p,pos,.013,.008,LEAF,5)
				g.blossom(0,pos,Botany.aim(Vector3(-.4,.639,.6)),.048,PINK,true)
	# A smaller branch continues along the side so the flowering vine
	# remains legible from the rear and from the left of the building.
	var vine:=Vector3(-1.542,1.664,.984)
	for j in 6:
		var end:=Vector3(-1.561-.044*sin(j),1.713-.096*cos(j*2.107),.73-j*.246)
		g.branch(vine,end,.021,.016,Color("#77412c"),5)
		for k in 5:
			var a:=k*2.4+j*1.67
			g.blade(end,PI+1.6*sin(a),.202,.059,-.184+.151*sin(a*2.),LEAF.lerp(LIME,.067*k),0,0)
		if j%2==0:g.spray(end+Vector3(-.114,-.042,.016),Vector3(-.712,.557,.143),.106,ROSE.lightened(.086*j))
		vine=end

static func doorway(g:Botany)->void:
	var base:=SMALL_POT+Vector3.UP*.263
	lush(g,base,.784,1.746)
	g.blossom(0,base+Vector3(-.037,.182,.036),Botany.aim(Vector3(.23,.717,.778)),.112,ROSE)
	g.spray(base+Vector3(.074,.141,.029),Vector3(.26,.671,.88),.096,PINK)
	# The right clay pot is part of the existing shell. Full cream rosettes
	# and a few unopened buds rise above its first whorl of leaves.
	var cream:=Vector3(1.754,.422,1.214)
	lush(g,cream,1.061,.274,23)
	for i in 9:
		var a:=i*2.39996323+.332
		var d:=Botany.axis(a)
		var p:=cream+d*(.231*sqrt((i+.16)/9.))+Vector3.UP*(.368-.016*i+.043*cos(i*3.976))
		p.x=maxf(p.x,1.572+.293*maxf(0.,p.z-1.189))
		var normal:=Vector3.UP+d*.682+Vector3.BACK*.397
		var hue:=WHITE.lerp(Color("#ffd28a"),.269+.214*sin(a))
		g.branch(cream,p,.014,.009,LEAF,5)
		petal_spray(g,p,normal,.132+.018*cos(a),hue,a)
		if i%2==1:g.spray(p+d*.108-Vector3.UP*.071,d+Vector3.UP*.433,.064,WHITE)
	var second:=Vector3(2.104,.263,1.131)
	lush(g,second,.648,2.117,11)
	for j in 3:
		var a:=j*2.39996+.372
		var p:=second+Botany.axis(a)*.081+Vector3.UP*(.094+.026*j)
		g.blossom(0,p,Botany.aim(Botany.axis(a)+Vector3.UP),.051,ROSE,true)

static func under_glass(g:Botany)->void:
	# Taller ornamental stems are trained at the back of the three pots.
	# The stock-dependent samples occupy the lower part in front of them.
	for j in 3:
		var base:=Vector3(1.723,.574,.551*(j-1))
		lush(g,base+Vector3(.069,.018,0),.91,.71*j,11)
		var center:=base+Vector3(.036,.493+.063*cos(j*3.147),0)
		g.bough([base,base+Vector3(-.023,.211,.027),center],[.023,.019,.012],LEAF,5)
		lush(g,center-Vector3.UP*.157,.927,.919*j,16)
		for i in 6:
			var a:=2.39996323*i+.615*j
			var d:=Botany.axis(a)
			var p:=center+Vector3(.073,.024,0)+d*.176*sqrt((i+.313)/6.)+Vector3.UP*(.193-.047*i+.027*cos(j*2.31+i))
			var hue:=ROSE.lerp(PINK,.23+.206*sin(a*2.11)+.13*j)
			var n:=Botany.aim(d*.731+Vector3(.517,1.,.514))
			g.branch(center-Vector3.UP*.213,p,.012,.007,LEAF,5)
			if i in [3,5]:g.spray(p,n.y,.123,hue)
			else:g.blossom(0,p,n,.112+.019*cos(i),hue)

static func flowers()->Mesh:
	if not trained:
		var g:=Botany.new()
		g.quality=0
		rose_column(g)
		doorway(g)
		under_glass(g)
		# Train the stem tips outside the swept radius of both shutters.
		# Include a margin for hinges, braces and a gust on the tallest leaf.
		for i in g.verts.size():
			var p:=g.verts[i]
			if p.y<.294 or p.y>1.856 or p.z<.711 or p.z>1.601:continue
			var edge:=1.363+.43*maxf(0.,p.z-.829)
			if absf(p.x)<edge:p.x=signf(p.x)*edge
			g.verts[i]=p
		trained=g.bake(.0,.009)
	return trained
