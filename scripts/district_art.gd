extends "res://scripts/market_art.gd"
## Shared meshes for regional crops, market architecture and exhibition scenery.
const COPPER:=Color("#bc7148")
const AQUA:=Color("#70c9be")
const PINE:=Color("#287854")
const SNOW:=Color("#eff4ef")
const BERRY:=Color("#c44957")
const PLUM:=Color("#775d95")
static var catalog:={}

static var glazing:StandardMaterial3D

static func conservatory_glass()->StandardMaterial3D:
	if not glazing:
		glazing=StandardMaterial3D.new()
		glazing.vertex_color_use_as_albedo=true
		glazing.vertex_color_is_srgb=true
		glazing.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
		glazing.albedo_color=Color(1,1,1,.75)
		glazing.roughness=.21
		glazing.metallic_specular=.73
	return glazing

static var cloth:ShaderMaterial
static func cloth_material()->ShaderMaterial:
	if not cloth:
		cloth=ShaderMaterial.new()
		cloth.shader=preload("res://shaders/festival_cloth.gdshader")
	return cloth

static func mesh_for(id:String)->Mesh:
	if not catalog.has(id):
		var a=load("res://scripts/district_art.gd").new()
		a.build_piece(id)
		catalog[id]=a.finish()
	return catalog[id]

static func region_of(node:Node)->int:
	while node:
		if node.has_meta("yard_region"):return int(node.get_meta("yard_region"))
		node=node.get_parent()
	return 0

# One image and one physical scale per SKU throughout the supply chain.
# A taller bundle is used only when carried in a basket or given to a buyer.
const PRODUCT_WIDTH:=[.284,.261,.268,.325,.264,.307,.277,.267]
static var product_meshes:={}
static func goods(node:Node,k:int,stem:=false)->Mesh:
	if k<0 or k>=8:return model("cargo%d"%k)
	var region:=region_of(node)
	var bundle:=stem and k<3
	var code:=8*region+k+(24 if bundle else 0)
	if not product_meshes.has(code):
		var width:float=.385 if bundle else PRODUCT_WIDTH[k]
		product_meshes[code]=preload("res://scripts/folio.gd").model(26,8*region+k,width)
	return product_meshes[code]

func leaf(at:Vector3,a:float,length:float,width:float,rise:float,tone:Color)->void:
	var d:=Vector3(cos(a),0,sin(a))
	var crosswise:=Vector3(-d.z,0,d.x)*width
	var mid:=at+d*length*.48+Vector3.UP*(rise*.52+.06)
	var tip:=at+d*length+Vector3.UP*rise
	for side in [-1,1]:
		var edge:Vector3=mid+crosswise*side-Vector3.UP*.045
		triangle(at,mid,edge,tone)
		triangle(edge,mid,tip,tone.lightened(.1))
		triangle(edge,mid,at,tone)
		triangle(tip,mid,edge,tone.lightened(.1))

func cone(at:Vector3,r:float,h:float,col:Color)->void:
	for i in 9:
		var a:=i*TAU/9.
		var b:=(i+1)*TAU/9.
		triangle(at+Vector3(cos(a)*r,0,sin(a)*r),at+Vector3(cos(b)*r,0,sin(b)*r),at+Vector3.UP*h,col.lightened(.03*(i%3)))

func fruit(region:int,k:int,p:Vector3,s:float)->void:
	if region==1 and k==2:
		shape("round",p,Vector3(.32,.44,.32)*s,HONEY)
		for i in 6:leaf(p+Vector3.UP*.15*s,i*1.05,.14*s,.035*s,.15*s,PINE)
	elif region==1:
		shape("round",p,Vector3(.33,.37,.28)*s,Color("#ffac53") if k==0 else Color("#916745"),Vector3(.13,0,.24))
		leaf(p+Vector3.UP*.14*s,.8,.14*s,.047*s,.04*s,PINE)
	elif k==0:
		for i in 3:cone(p+Vector3.UP*i*.085*s,(.18-i*.035)*s,.24*s,PINE.lightened(.08*i))
	elif k==1:
		for i in 4:leaf(p,i*1.57,.20*s,.06*s,.08*s,PINE)
		for i in 3:shape("round",p+Vector3(cos(i*2.)*.065,.075,sin(i*2.)*.065)*s,Vector3.ONE*.115*s,BERRY)
	else:
		for i in 6:
			var a:=i*TAU/6.
			shape("round",p+Vector3(cos(a)*.1,.04,sin(a)*.1)*s,Vector3(.21,.105,.17)*s,SNOW.lerp(Color("#dd9cb8"),.12*i))
		shape("round",p+Vector3.UP*.085*s,Vector3.ONE*.09*s,HONEY)

func crop(r:int,k:int,ripe:bool)->void:
	if ripe:
		for i in (1 if r==1 and k==2 else 4):
			var a:=i*2.4
			var radius:=0. if r==1 and k==2 else (.48 if r==1 else .32)
			fruit(r,k,Vector3(cos(a)*radius,.48 if r==1 and k<2 else (.54 if r==1 else .27),sin(a)*radius),1.25 if radius==0 else 1.02)
		return
	if r==1 and k<2:
		shape("post",Vector3.UP*.31,Vector3(.12,.62,.12),WALNUT,Vector3(.08,0,.05))
		for i in 9:
			var a:=i*2.40
			if k==0:shape("round",Vector3(cos(a)*.25,.62+(i%3)*.07,sin(a)*.25),Vector3(.57,.34,.48),PINE.lightened(.035*(i%4)))
			else:leaf(Vector3.UP*.90,a,.72,.125,-.28,PINE.lightened(.05*(i%4)))
	elif r==2 and k==0:
		for i in 3:
			cone(Vector3.UP*(.045+i*.2),.53-i*.10,.53,PINE)
			cone(Vector3.UP*(.17+i*.2),.37-i*.07,.39,SNOW)
	else:
		for i in 15:leaf(Vector3.UP*.04,i*2.40,.53-.08*(i%3),.12,.15+.12*(i%4),PINE.lightened(.045*(i%4)))

func awning(x:float,y:float,z:float,width:float,accent:Color)->void:
	for side in [-1,1]:shape("post",Vector3(x+side*(width*.5-.09),y*.49,z-.26),Vector3(.075,y,.075),WALNUT)
	for i in 8:
		var at:=Vector3(x+(i-3.5)*width/8.,y,z)
		var col:=accent.lerp(Color("#a9ac8c"),.24) if i%2==0 else Color("#c4c6a9")
		shape("box",at,Vector3(width/8.+.01,.07,.63),col,Vector3(.14,0,0))
		shape("round",at+Vector3(0,-.08,.29),Vector3(width/8.,.18,.075),col)

func build_piece(id:String)->void:
	var parts:=id.split("_")
	if parts[0]=="crop":
		crop(int(parts[1]),int(parts[2]),parts[3]=="1")
	elif parts[0]=="unit":
		var r:=int(parts[1])
		var k:=int(parts[2])
		if k<3:fruit(r,k,Vector3.UP*.17,1.)
		elif k==3:
			for i in 7:
				var a:=i*TAU/7.
				fruit(r,i%3,Vector3(cos(a)*.13,.14,sin(a)*.13),.50)
			if r==1:shape("round",Vector3.UP*.085,Vector3(.38,.17,.38),AQUA)
		else:
			var col:Color=[Color("#dd865e"),CREAM,AQUA,PLUM][k-4] if r==1 else [BERRY,HONEY,PINE,Color("#70a5bb")][k-4]
			shape("round",Vector3.UP*.18,Vector3(.32,.35,.32),col)
			shape("post",Vector3.UP*.19,Vector3(.321,.075,.321),CREAM)
			shape("post",Vector3.UP*.37,Vector3(.18,.09,.18),WALNUT)
	elif id=="loading_canopy":
		for x in [-.91,.91]:
			for z in [-.59,.59]:
				shape("post",Vector3(x,.89,z),Vector3(.12,1.78,.12),WALNUT)
			shape("box",Vector3(x,1.74,0),Vector3(.14,.13,1.48),WALNUT)
		for i in 9:
			shape("box",Vector3((i-4)*.249,1.82,0),Vector3(.25,.095,1.61),AQUA.darkened(.19) if i%2 else CREAM,Vector3(.13,0,0))
		slab(Vector3.UP*.15,2.2,1.45,.15,.09,HONEY,WALNUT)
	elif id=="sidecase":
		for x in [-.28,.28]:
			for z in [-.32,.32]:shape("post",Vector3(x,.40,z),Vector3(.070,.80,.070),WALNUT)
		slab(Vector3.UP*.77,.68,.82,.16,.045,CREAM,HONEY)
		for side in [-1,1]:
			shape("box",Vector3(side*.32,.81,0),Vector3(.045,.12,.80),WALNUT)
	elif id=="orchard":
		shape("post",Vector3(-.25,1.12,-.60),Vector3(.30,2.28,.30),WALNUT,Vector3(0,0,.11))
		for i in 7:
			var a:=i*2.40
			var at:=Vector3(-.33+.71*cos(a),2.08+.28*sin(2.*a),-.63+.60*sin(a))
			shape("round",at,Vector3(1.05,.69,1.03),PINE.lightened(.18+.05*(i%3)))
			for j in 4:
				var b:=j*2.4+i
				shape("round",at+Vector3(.38*cos(b),.21,.38*sin(b)),Vector3(.26,.17,.22),Color("#f5b5b4") if j%2 else CREAM)
		for x in [-1.05,1.05]:
			for tier in 3:
				slab(Vector3(x,.25+tier*.20,.52),.68,.56,.18,.06,HONEY.lightened(.07*tier),COPPER)
			slab(Vector3(x,.74,.52),.80,.69,.095,.07,CREAM,WALNUT)
			shape("box",Vector3(x,.32,.82),Vector3(.24,.073,.035),WALNUT)
	elif id=="glasslights":
		for i in 5:
			shape("box",Vector3(-.96+i*.48,1.34,-.81),Vector3(.44,1.62,.08),[AQUA,PLUM,Color("#d6979d")][i%3])
	elif id=="mill":
		for i in 7:
			var angle:=(i-3)*.17
			var tip:=Vector3(-.72+sin(angle)*.95,1.72+cos(angle)*.85,.15)
			shape("post",tip-Vector3(sin(angle),cos(angle),0)*.39,Vector3(.056,.8,.056),PINE,Vector3(0,0,-angle))
			flower_head(i%3,tip,.89)
		for x in [-1.37,1.37]:
			for z in [-.87,.46]:
				shape("post",Vector3(x,1.08,z),Vector3(.135,2.16,.135),WALNUT)
			shape("box",Vector3(x,2.14,-.2),Vector3(.18,.16,1.66),HONEY)
		for i in 8:
			var x:=(i-3.5)*.39
			shape("box",Vector3(x,2.27,-.20),Vector3(.16,.14,1.83),WALNUT.lightened(.12))
			if i%2==0:
				shape("post",Vector3(x,1.92,-.72),Vector3(.035,.67,.035),HONEY)
				for j in 3:flower_head((i+j)%3,Vector3(x+(j-1)*.095,1.52+.05*(j%2),-.72),.74)
		shape("post",Vector3(-.72,.99,.14),Vector3(.18,.61,.18),CREAM,Vector3(0,0,PI/2))
		for i in 3:flower_head(i,Vector3(.64+(i-1)*.12,1.03,.22),.6)
	elif id=="jam" or id=="kettle" or id=="perfume":
		var tall:=id=="perfume"
		if tall:
			shape("round",Vector3(-.82,1.58,-.38),Vector3(.76,.91,.76),Color("#9adbcf"))
			shape("post",Vector3(-.82,2.3,-.38),Vector3(.15,.80,.15),AQUA)
			shape("box",Vector3(-.52,2.69,-.38),Vector3(.76,.10,.10),COPPER)
		elif id=="kettle":
			shape("round",Vector3(-.66,1.23,.12),Vector3(1.05,1.18,1.02),COPPER)
			shape("post",Vector3(-.66,1.76,.12),Vector3(.93,.09,.93),HONEY)
		if tall:
			for i in 5:
				shape("post",Vector3(-1.20+i*.48,1.34,-.80),Vector3(.064,1.70,.064),COPPER)
			for side in [-1,1]:
				shape("box",Vector3(side*.57,2.32,-.56),Vector3(1.27,.09,.69),AQUA.lightened(.12),Vector3(0,0,-side*.37))
			for i in 16:
				var a:=i*TAU/8.
				shape("round",Vector3(.44+.21*cos(a),1.43+i*.023,-.15+.18*sin(a)),Vector3(.16,.075,.16),AQUA)
			for side in [-1,1]:
				shape("post",Vector3(side*.85,.68,-.58),Vector3(.09,1.37,.09),PLUM)
			slab(Vector3(0,1.34,-.59),1.82,.38,.09,.05,PLUM,WALNUT)
		var y:=1.52 if tall else 1.18
		shape("round",Vector3(0,.88,-.12),Vector3(.95,.90,.86),COPPER if id!="jam" else BERRY)
		shape("post",Vector3(0,y,-.12),Vector3(.25,.68,.25),COPPER)
		shape("box",Vector3(.39,y+.28,-.12),Vector3(.81,.11,.13),AQUA if tall else HONEY)
		shape("post",Vector3(.77,y+.10,-.12),Vector3(.10,.43,.10),AQUA)
		for i in 3:
			shape("round",Vector3(.38+i*.19,.68,.20),Vector3(.18,.28,.18),PLUM if tall else HONEY)
			shape("post",Vector3(.38+i*.19,.87,.20),Vector3(.09,.12,.09),CREAM)
	elif id.begins_with("flags"):
		var accent:Color=[BERRY,PLUM,COPPER,PINE,BERRY,HONEY,COPPER,PLUM][int(id.right(1))]
		for i in 7:
			var x:=(i-3)*.33
			var y:=-.068*(1.-absf(x))
			var tip:=Vector3(x+.023,y-.23,0)
			triangle(Vector3(x-.13,y,0),Vector3(x+.13,y,0),tip,accent if i%2==0 else CREAM)
			triangle(Vector3(x-.072,y-.076,.003),Vector3(x+.080,y-.076,.003),tip+Vector3(0,.046,.003),CREAM if i%2==0 else accent)
	elif id=="islandstall":
		awning(0,2.18,-.78,2.72,AQUA)
		for j in 13:leaf(Vector3((j-6)*.20,2.24,-.80),PI*.5,.92,.16,-.26,PINE.lightened(.045*(j%3)))
		slab(Vector3(-1.16,.52,.52),.61,.50,.26,.055,HONEY,WALNUT)
		for j in 4:fruit(1,j%3,Vector3(-1.28+.19*(j%2),.57,.43+.17*floori(j/2.)),.43)
	elif id=="winterstall":
		awning(0,2.24,-.78,2.72,PLUM)
		slab(Vector3(0,2.33,-.77),2.79,.72,.10,.10,SNOW,Color("#b2ced4"))
		for j in 9:cone(Vector3((j-4)*.31,2.23,-.46),.08,-.14-.035*(j%3),Color("#c1e3ee"))
		for side in [-1,1]:
			shape("round",Vector3(1.22*side,1.87,-.57),Vector3(.25,.33,.23),Color("#ffd77c"))
	elif id=="islandwalk":
		for j in 12:slab(Vector3(0,.085,j*.32),1.16,.307,.055,.04,HONEY.lightened(.04*(j%3)),WALNUT)
	elif id.begins_with("stall"):
		awning(0,2.27,-.78,2.68,[Color("#709c77"),Color("#c37c4a"),PLUM][int(id.right(1))])
	elif id=="dock" or id=="pier":
		for i in 14:slab(Vector3(0,.16,(i-6.5)*.23),1.30,.215,.16,.03,HONEY,WALNUT)
		for side in [-1,1]:
			for z in [-1.4,1.4]:shape("post",Vector3(.64*side,.22,z),Vector3(.13,.5,.13),WALNUT)
	elif id=="crate":
		slab(Vector3.UP*.32,.52,.45,.32,.035,HONEY,WALNUT)
		for x in [-.19,.19]:shape("box",Vector3(x,.16,.229),Vector3(.065,.30,.03),CREAM)
	elif id=="harbour":
		# Twin lateen sails and scalloped palm-leaf shade mark the landing.
		for side in [-1,1]:
			var foot:=Vector3(side*.66,0,-1.34)
			shape("post",foot+Vector3.UP*1.45,Vector3(.115,2.90,.115),WALNUT)
			var tip:=foot+Vector3.UP*(3.03 if side<0 else 2.67)
			var tack:=foot+Vector3.UP*1.45
			var clew:=tack+Vector3(-side*.95,.12,.48)
			triangle(tip,tack,clew,CREAM if side<0 else AQUA)
			triangle(tip,clew,tack,CREAM if side<0 else AQUA)
		for j in 9:
			leaf(Vector3((j-4)*.18,1.97,-1.26),PI*.45,.83,.15,-.29,PINE.lightened(.09*(j%3)))
	elif id=="wintergallery":
		for side in [-1,1]:
			shape("box",Vector3(side*.58,2.37,-.63),Vector3(1.30,.13,.95),SNOW,Vector3(0,0,-side*.28))
			shape("post",Vector3(side*1.12,1.24,-.60),Vector3(.10,2.13,.11),WALNUT)
			shape("box",Vector3(side*.75,1.62,-.69),Vector3(.52,.56,.07),Color("#ffc877"))
			shape("box",Vector3(side*.75,1.62,-.63),Vector3(.045,.59,.035),COPPER)
	elif id=="avenue":
		# Path runs from the south lip of the basin to the promenade.
		for row in 19:
			for col in 3:
				slab(Vector3((col-1)*.52,.045,2.38+row*.36),.51,.35,.052,.045,Color("#caba9e").lightened(.025*((row+col)%3)),WALNUT)
		for side in [-1,1]:
			slab(Vector3(side*1.37,.65,2.95),.89,.77,.13,.095,HONEY,WALNUT)
			shape("post",Vector3(side*1.37,.31,2.95),Vector3(.40,.62,.40),WALNUT)
			for i in 3:
				var p:=Vector3(side*1.08,.12,3.98+i*1.42)
				slab(p,.41,.82,.16,.07,CREAM,WALNUT)
				shape("round",p+Vector3.UP*.18,Vector3(.46,.35,.76),PINE.lightened(.18))
	elif id=="square":
		for ring in 3:
			var count:=12+ring*8
			for i in count:
				var a:float=TAU*i/count
				var radius:=.82+ring*.64
				shape("box",Vector3(cos(a)*radius,.045,sin(a)*radius),Vector3(.62,.085,.52),[CREAM,Color("#c89880"),Color("#d9c8a9")][ring],Vector3(0,-a,0))
	elif id.begins_with("fair"):
		var k:=int(id.right(1))
		awning(0,1.55,-.3,1.84,[HONEY,BERRY,AQUA][k])
		slab(Vector3.UP*.67,1.72,.75,.12,.06,CREAM,WALNUT)
		for x in [-.64,.64]:shape("post",Vector3(x,.32,0),Vector3(.10,.64,.10),WALNUT)
		for i in 4:
			var p:=Vector3((i-1.5)*.32,.82,0)
			if k==0:shape("post",p,Vector3(.23,.36,.23),HONEY)
			elif k==1:flower_head(i%3,p,.6)
			else:shape("box",p,Vector3(.23,.24,.25),AQUA)
	elif id=="hive":
		for i in 30:
			var a:=i*2.4
			var p:=Vector3(cos(a)*(1.+.11*(i%6)),.08,sin(a)*(.65+.09*(i%7)))
			flower_head(i%3,p,.32)
		slab(Vector3(.85,.37,.52),.60,.45,.33,.06,HONEY,WALNUT)
	elif id=="winterbarn":
		for side in [-1,1]:
			shape("box",Vector3(.68*side,2.05,0),Vector3(1.48,.10,2.27),SNOW,Vector3(0,0,-side*.48))
			shape("box",Vector3(side*.78,.99,1.),Vector3(.34,.38,.07),Color("#ffd687"))
	return
