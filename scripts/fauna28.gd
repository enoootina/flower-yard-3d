extends "res://scripts/procedural_meshes.gd"
## Posed versions of the garden pets and livestock. Compose in local paw,
## wing and neck coordinates, then bake each group into one opaque surface.
const INK:=Color("#342023")
const DARK:=Color("#522718")
const TAN:=Color("#b75e2d")
const WHITE:=Color("#fff3da")
const BLUE:=Color("#276d79")
const FLAX:=Color("#f9b031")
const CORAL:=Color("#d43a24")
const ROSE:=Color("#f28c77")
const HONEY:=Color("#ffa94e")
const PELT=preload("res://scripts/pelt27.gd")
static var paint:ShaderMaterial
var atlas:=PackedVector2Array()
var masks:=PackedVector2Array()

static func model(sheet:int,slot:int,width:float)->Mesh:
	var a=load("res://scripts/fauna28.gd").new()
	if sheet==5:a.pet(slot)
	elif slot<5:a.family(slot)
	elif slot==5:a.ducks()
	elif slot<8:a.songbird(slot==7)
	else:a.insects(slot)
	return a.bake(width)

func bake(width:float)->Mesh:
	var box:=AABB(verts[0],Vector3.ZERO)
	for v in verts:box=box.expand(v)
	var s:=width/maxf(.001,box.size.x) if width>0. else 1.
	var center:=Vector3(box.get_center().x,box.position.y,box.get_center().z)
	verts=Transform3D(Basis.from_scale(Vector3.ONE*s),-center*s)*verts
	return finish_fur()

func finish_fur()->Mesh:
	atlas.resize(verts.size())
	masks.resize(verts.size())
	var mesh:=finish(atlas,masks)
	if not paint:
		paint=ShaderMaterial.new()
		paint.shader=preload("res://shaders/fauna28.gdshader")
		paint.set_shader_parameter("pattern",PELT.PETS)
	mesh.surface_set_material(0,paint)
	return mesh

func pose(first:int,offset:Vector3,rotation:=Vector3.ZERO,scale:=1.)->void:
	var b:=Basis.from_euler(rotation)
	for i in range(first,verts.size()):
		verts[i]=offset+b*verts[i]*scale
		normals[i]=b*normals[i]

func append_mesh(mesh:Mesh,p:=Vector3.ZERO,r:=Vector3.ZERO,scale:=1.)->void:
	var arrays:=mesh.surface_get_arrays(0)
	var first:=verts.size()
	verts.append_array(arrays[Mesh.ARRAY_VERTEX])
	normals.append_array(arrays[Mesh.ARRAY_NORMAL])
	colors.append_array(arrays[Mesh.ARRAY_COLOR])
	for i in arrays[Mesh.ARRAY_INDEX]:indices.append(i+first)
	pose(first,p,r,scale)

func puff(at:Vector3,w:float,h:float,d:float,hue:Color,turn:=Vector3.ZERO)->void:
	shape("round",at,Vector3(w,h,d),hue,turn)

func dot_at(at:Vector3,w:float,hue:Color)->void:
	shape("petal",at,Vector3.ONE*w,hue)

func ring(first:int,n:int)->void:
	for i in n:
		var j:=first+i
		var m:=first+(i+1)%n
		indices.append_array(PackedInt32Array([j,m,j+n,m,m+n,j+n]))

# The moving frame avoids a crease at a curl's highest point.
func curl(path:Array,width:Array,dye:Color,end:Color,sides:=9,steps:=3)->void:
	var first:=verts.size()
	var along:=Vector3.BACK
	var segments:=(path.size()-1)*steps
	for i in range(segments+1):
		var t:=float(i)/segments
		var k:=mini(path.size()-2,floori(i/float(steps)))
		var u:=float(i)/steps-k
		var before:Vector3=path[maxi(k-1,0)]
		var after:Vector3=path[mini(k+2,path.size()-1)]
		var point:Vector3=path[k].cubic_interpolate(path[k+1],before,after,u)
		var tangent:Vector3=(path[k].cubic_interpolate(path[k+1],before,after,u+.01)-point).normalized()
		if absf(tangent.dot(along))>.982:
			along=Vector3.UP if absf(tangent.y)<.91 else Vector3.RIGHT
		var right:=tangent.cross(along).normalized()
		along=right.cross(tangent).normalized()
		var w:=lerpf(width[k],width[k+1],u)
		var tone:=dye.lerp(end,smoothstep(.55,.89,t))
		for j in sides:
			var a:=TAU*j/sides
			var n:=right*cos(a)+along*sin(a)
			verts.append(point+w*n)
			normals.append((n+tangent*(smoothstep(.72,1.,t)*.618-.256*(1.-smoothstep(.0,.21,t)))).normalized())
			colors.append(tone.darkened(.07-.069*n.y).lightened(.024*maxf(0.,cos(a*3.))))
		if i:ring(first+(i-1)*sides,sides)

func eye(p:Vector3,size:float,blink:=false)->void:
	var first:=verts.size()
	if blink:
		curl([Vector3(-.5,0,.0),Vector3(-.11,.261,.052),Vector3(.289,.203,.035),Vector3(.552,-.079,0)],[.034,.074,.071,.012],INK,INK,6)
	else:
		puff(Vector3.ZERO,1.,1.129,.576,INK)
		puff(Vector3(0,-.076,.064),.871,.906,.548,Color("#a35316"))
		puff(Vector3(0,.039,.127),.718,.814,.514,Color("#1c1320"))
		dot_at(Vector3(-.16,.226,.36),.285,Color.WHITE)
		dot_at(Vector3(.19,-.181,.312),.139,WHITE)
	pose(first,p,Vector3(0,.26*signf(p.x),0),size)

func bell(p:Vector3,r:float)->void:
	puff(p,r,r,r,FLAX)
	dot_at(p+Vector3(-.186,.226,.396)*r,.278*r,WHITE)
	dot_at(p+Vector3(.03,-.21,.434)*r,.159*r,DARK)

func pet_head(dog:bool,play:bool)->void:
	var face:=verts.size()
	var amber:=TAN if dog else HONEY
	# A raised muzzle, a white bib and hand-painted tabby stripes wrap
	# the entire companion's head. Only the cheeks use the portrait dye.
	var radius:=Vector3(.289,.246,.246) if dog else Vector3(.281,.231,.217)
	var rows:=22
	var sides:=40
	for i in range(rows+1):
		var altitude:=lerpf(-1.568,1.568,float(i)/rows)
		for j in sides:
			var longitude:=TAU*j/sides
			var n:=Vector3(cos(longitude)*cos(altitude),sin(altitude),sin(longitude)*cos(altitude))
			var snout:=exp(-15.*(n.x*n.x+(n.y+.2)*(n.y+.2)))*maxf(0.,n.z)
			verts.append(n*radius+Vector3.BACK*snout*(.091 if dog else .045))
			normals.append((n/radius).normalized())
			colors.append(amber)
		if i:ring(face+(i-1)*sides,sides)
	var end:=verts.size()
	atlas.resize(end)
	masks.resize(end)
	for i in range(face,end):
		var p:=verts[i]
		var q:=p/radius
		var uv:=Vector2(q.x,-q.y)*(Vector2(88.,79.) if dog else Vector2(93.,76.))
		uv=uv.rotated(-.371 if dog else -.439)+(Vector2(739.,573.) if dog else Vector2(796.,162.))
		var weight:=smoothstep(.034,.12,p.z)*(1.-smoothstep(.772,.989,Vector2(q.x,q.y).length()))
		atlas[i]=uv/Vector2(1536,1024)
		masks[i]=Vector2(weight if dog or not play else .0,.0)
		var pale:=smoothstep(-.141,.135,-q.y-.209+.489*exp(-22.*q.x*q.x))
		var stripe:=.0
		if not dog:
			stripe=smoothstep(.382,.657,q.y)*(1.-smoothstep(.043,.121,absf(absf(q.x)-.336*q.y)))
			if absf(q.x)>.604:
				var cheek:=absf(q.y-.123+.092*q.z)
				stripe=maxf(stripe,1.-smoothstep(.048,.115,absf(cheek-.153)))
		colors[i]=amber.lerp(TAN,stripe*.721).lerp(WHITE,pale*smoothstep(-.2,.445,q.z))
		colors[i]=colors[i].darkened(.109*clampf(.42-q.y,0.,1.))
	for s in [-1,1]:
		if dog:
			for j in 5:
				var z:=.087-.051*j
				var x:float=(.217+.011*sin(2.177*j))*s
				var hair:=DARK.lerp(TAN,.48+.112*j)
				curl([Vector3(x,.159,z),Vector3(x*1.269,.044,z),Vector3(x*1.281,-.06,z),Vector3(x*1.541,-.169,z),Vector3(x*1.443,-.231,z),Vector3(x*1.123,-.237,z)],[.048,.078,.073,.081,.068,.011],hair,DARK,10,5)
			curl([Vector3(.23*s,.111,.177),Vector3(.288*s,.017,.155),Vector3(.309*s,-.106,.151),Vector3(.378*s,-.177,.135)],[.022,.032,.031,.003],TAN,DARK)
			curl([Vector3(.219*s,.146,.119),Vector3(.284*s,.051,.157),Vector3(.267*s,-.052,.171),Vector3(.349*s,-.156,.18),Vector3(.373*s,-.209,.136)],[.016,.028,.021,.027,.003],TAN,TAN.lightened(.168))
		else:
			var anchor:=Vector3(.153*s,.129,-.014)
			for inner in [false,true]:
				var first:=verts.size()
				for row in 9:
					var f:=row/8.
					for k in 14:
						var a:=k*TAU/14.
						var d:=.108*(1.-.989*pow(f,1.51))
						var p:=Vector3(d*cos(a),f*.214,.51*d*sin(a))
						if inner:p=p*.709+Vector3(0,.025,.024)
						var n:=Vector3(cos(a),.24+.52*f,sin(a)*1.62).normalized()
						verts.append(anchor+p+Vector3(.056*s*f,0,-.038*f))
						normals.append(n)
						colors.append((ROSE if inner else HONEY).lightened(.194*f))
					if row:ring(first+(row-1)*14,14)
			for j in 3:
				var w:=.028*(j-1)
				curl([Vector3(.124*s,w-.061,.213),Vector3(.246*s,w*1.614-.044,.242),Vector3(.361*s,w*2.7-.048,.249)],[.0024,.0021,.00072],WHITE,WHITE,5)
			if play:
				curl([Vector3(.065*s,.082,.201),Vector3(.094*s,.104,.191),Vector3(.129*s,.09,.18)],[.004,.012,.002],TAN,DARK,6)
				eye(Vector3(.111*s,.026,.197),.106,true)
				puff(Vector3(.061*s,-.071,.208),.149,.119,.099,WHITE)
				curl([Vector3(.0,-.093,.248),Vector3(.039*s,-.104,.249),Vector3(.077*s,-.081,.249)],[.005,.006,.003],INK,INK,6)
	if play and not dog:
		puff(Vector3(0,-.043,.264),.062,.039,.035,ROSE)
		puff(Vector3(0,-.101,.229),.131,.064,.035,DARK)
		puff(Vector3(0,-.117,.244),.059,.028,.016,ROSE)

func paws(hip:Vector3,foot_at:Vector3,rear:bool,dog:bool)->void:
	var amber:=TAN if dog else HONEY
	var knee:=foot_at.lerp(hip,.418)+Vector3(0,0,-.041 if rear else .012)
	var cream:=foot_at.lerp(knee,.478)
	var dip:=foot_at+Vector3.UP*.049
	puff(hip,.166,.187,.178,amber)
	curl([hip,knee,cream,dip],[.083,.076,.064,.053],amber,WHITE,12)
	puff(foot_at+Vector3(0,.067,.034),.178,.128,.21,WHITE)
	for j in 3:
		puff(foot_at+Vector3(.048*(j-1),.049,.101-.012*absf(j-1)),.078,.093,.11,WHITE)
	if dog:
		for j in 3:
			var p:=hip.lerp(knee,.37+.114*j)
			dot_at(p+Vector3(.032*(1-j),.0,.068),.035-.004*j,TAN.lightened(.197))

func spaniel_tail()->void:
	curl([Vector3.ZERO,Vector3(0,.169,-.153),Vector3(.03,.34,-.163),Vector3(.043,.457,-.071),Vector3(.029,.514,.074),Vector3(.011,.489,.141)],[.047,.082,.107,.099,.063,.008],TAN,WHITE,12,4)
	for s in [-1,1]:
		curl([Vector3(0,.107,-.148),Vector3(.064*s,.254,-.215),Vector3(.069*s,.425,-.174),Vector3(.063*s,.517,-.039),Vector3(.055*s,.536,.091)],[.025,.04,.052,.044,.002],TAN,WHITE)

func necklace(front:Vector3,dog:bool,slope:float)->void:
	puff(front+Vector3.DOWN*.058,.389,.429,.355,WHITE)
	var first:=verts.size()
	for row in [[-.029,.195],[.002,.214],[.057,.211],[.068,.193]]:
		for j in 28:
			var theta:=TAU*j/28.
			verts.append(Vector3(cos(theta)*row[1],row[0],sin(theta)*row[1]))
			normals.append(Vector3(cos(theta),row[0]*9.-.184,sin(theta)).normalized())
			colors.append((BLUE if dog else CORAL).lightened(.126 if row[0]>.05 else .013))
	for row in 3:ring(first+row*28,28)
	pose(first,front,Vector3(slope,0,0))
	var pendant:=front+Vector3(0,-.065,.228)
	rod(front+Vector3(0,.019,.212),pendant,.018,DARK)
	if dog:
		for i in 5:
			var theta:=TAU*i/5.
			dot_at(pendant+Vector3(.043*sin(theta),.043*cos(theta),.011),.057,FLAX)
	bell(pendant,.064 if dog else .089)

# Separate rigid parts use the same local hinge coordinates as the
# animated house and estate companions. Only the gallery is normalised.
static func companion(key:String,kind:int)->Mesh:
	var a=load("res://scripts/fauna28.gd").new()
	var dog:=kind==1
	match key:
		"leg":a.paws(Vector3.UP*.044,Vector3.DOWN*.213,false,dog)
		"tail":
			if dog:a.spaniel_tail()
			else:
				var coat=load("res://scripts/tea_room_art.gd").new()
				coat.tabby_tail()
				a.append_mesh(coat.finish())
		"pet":
			a.coat_body(dog)
			a.necklace(Vector3(0,.387,.21),dog,.0)
			var head:int=a.verts.size()
			a.pet_head(dog,false)
			a.pose(head,Vector3(0,.622,.254),Vector3(-.386,.0,.052 if dog else -.045))
	return a.finish_fur()

func coat_body(dog:bool)->void:
	if dog:
		puff(Vector3(0,.316,-.019),.446,.444,.716,TAN)
		puff(Vector3(0,.237,.036),.42,.352,.61,WHITE)
	else:
		var coat=load("res://scripts/tea_room_art.gd").new()
		coat.cat_coat(false)
		append_mesh(coat.finish())

func pet(slot:int)->void:
	var dog:=slot>=3
	var play:=slot%3==0
	var sit:=slot%3==1
	var art=load("res://scripts/tea_room_art.gd")
	var start:=verts.size()
	var amber:=TAN if dog else HONEY
	var torso:=verts.size()
	coat_body(dog)
	var incline:=.398 if play else (-.711 if sit else -.064)
	var delta_y:=.082 if sit else (.069 if play and dog else .0)
	var b:=Basis(Vector3.RIGHT,incline)
	var origin:=Vector3(0,.307,-.021)
	pose(torso,origin-b*origin+Vector3.UP*delta_y,Vector3(incline,0,0))
	var front:=Vector3(0,.351+delta_y,.218)+Vector3.UP*(-.107 if play else (.202 if sit else .02))
	necklace(front,dog,incline*.37)
	var head:=verts.size()
	pet_head(dog,play)
	var head_turn:=.381 if play else (.116 if sit else (-1.821 if not dog else -.269))
	var gaze:=.167 if sit else (.24 if dog else -.069)
	pose(head,front+Vector3(0,.235,.061),Vector3(-gaze,head_turn,.199 if sit else .046))
	for side in [-1,1]:
		for rear in [false,true]:
			var foot_at:=Vector3(side*.139,.0,-.18 if rear else .227)
			var hip:=foot_at+Vector3.UP*.289
			if rear and sit:
				hip.z=-.109
				foot_at.z=.063
				puff(Vector3(.176*side,.174,-.049),.252,.34,.316,amber)
			elif play:
				foot_at.z+=(-.28 if rear else .296)+.057*side
				hip.y+=.136 if rear else -.039
				if dog and rear:hip.y+=.059
			elif sit:hip.y+=.253
			else:
				var step:float=side*(-1. if rear else 1.)
				foot_at.z+=.141*step
				if step>0.:foot_at.y+=.111
			paws(hip,foot_at,rear,dog)
	var tail:=verts.size()
	if sit:
		curl([Vector3(0,.24,-.26),Vector3(-.293,.135,-.238),Vector3(-.365,.082,-.086),Vector3(-.341,.069,.086),Vector3(-.285,.072,.16),Vector3(-.253,.076,.151)],[.054,.069,.088,.087,.067,.013],amber,WHITE,12)
	else:
		if dog:spaniel_tail()
		else:append_mesh(art.part("tail",0))
		pose(tail,Vector3(0,.312+(.16 if play else .0),-.27),Vector3(-.283,0,.16 if play else -.236))
	var yaw:float=[-.837,-.104,2.351,-.668,-.097,1.181][slot]
	pose(start,Vector3.ZERO,Vector3(0,yaw,0))
	if slot==0:
		var water:=Vector3(-.526,-.004,.502)
		puff(water,.76,.023,.541,Color("#699abb"))
		for j in 3:
			var path:=[]
			var radii:=[]
			for i in 30:
				var t:=TAU*i/29.
				path.append(water+Vector3(cos(t),.0,sin(t)*.77)*(.096+j*.068)+Vector3.UP*.017)
				radii.append(.004)
			curl(path,radii,Color("#bfe9ff"),WHITE,5,1)

func rod(a:Vector3,b:Vector3,w:float,tone:Color)->void:
	curl([a,b],[w*.5,w*.5],tone,tone,6,1)

func herd(species:int,baby:bool,turn:float,tilt:float)->void:
	var ranch=load("res://scripts/ranch_art.gd")
	var hue:=Color(ranch.COAT[species])
	var center:Vector3=Vector3.UP*(ranch.HIPS[species]+.18)
	if baby and species==1:
		chick()
		return
	append_mesh(ranch.asset("body",species))
	for pair in 2:
		append_mesh(ranch.asset("feet",species,pair),Vector3.UP*ranch.HIPS[species])
	if species==4:
		for s in [-1,1]:
			var at:=Vector3(.154*s,.134,-.102)
			puff(at,.268,.268,.406,hue)
			puff(at+Vector3(0,-.067,.169),.194,.127,.234,WHITE)
			puff(center+Vector3(.154*s,.107,.163),.163,.464,.155,hue,Vector3(-.406,0,0))
		puff(center+Vector3(0,-.061,.188),.376,.397,.337,WHITE)
	var first:=verts.size()
	if baby:
		var young=ranch.new()
		young.animal_head(species,hue,true)
		append_mesh(young.finish())
	else:append_mesh(ranch.asset("head",species))
	var size:float=[.763,.393,.543,.499,.538][species]
	var at:=Vector3(0,size*.28,size*.25)
	if species==4:
		for s in [-1,1]:
			for j in 3:
				var y:=.025*j-.06
				var p:=at+Vector3(.076*s,y,.233)
				curl([p,p+Vector3(.15*s,.011*j,.008),p+Vector3(.207*s,.019*j-.03,-.014)],[.0024,.0021,.00069],WHITE,WHITE,5)
	if species==1:
		dot_at(at+Vector3(0,-.066,.244),.059,DARK)
		puff(at+Vector3(0,-.086,.199),.126,.052,.095,FLAX)
	pose(first,ranch.NECK[species],Vector3(tilt,turn,.105 if baby else -.089),1.173 if baby else 1.)

func chick()->void:
	puff(Vector3(0,.239,0),.431,.391,.49,FLAX)
	puff(Vector3(0,.431,.091),.434,.402,.405,Color("#ffd35c"))
	puff(Vector3(0,.201,.068),.351,.296,.391,Color("#ffdd82"))
	for s in [-1,1]:
		eye(Vector3(.095*s,.454,.263),.08)
		puff(Vector3(.196*s,.221,-.067),.103,.173,.287,Color("#ffc244"),Vector3(.529,0,0))
		puff(Vector3(.069*s,.036,.048),.086,.066,.15,Color("#e5761d"))
	puff(Vector3(0,.403,.292),.134,.071,.131,Color("#ec771f"))
	for i in 3:
		puff(Vector3(.034*(i-1),.612,.011),.041,.088,.093,HONEY,Vector3(.45,0,-.22*(i-1)))

func family(slot:int)->void:
	var animal:int=[0,2,3,1,4][slot]
	var spread:float=[.354,.318,.316,.264,.217][slot]
	var adult:=verts.size()
	herd(animal,false,.166 if slot!=3 else -.206,.176 if slot in [1,4] else -.042)
	var yaw:float=[.552,.514,.791,.831,.524][slot]
	pose(adult,Vector3(-spread,.0,-.103),Vector3(0,yaw,0))
	var first:=verts.size()
	herd(animal,true,-.143,-.188)
	var pos:Vector3=[Vector3(.697,0,.331),Vector3(.593,0,.335),Vector3(.708,0,.253),Vector3(.458,0,.167),Vector3(.454,0,.211)][slot]
	var scale:float=[.524,.544,.562,.743,.56][slot]
	pose(first,pos,Vector3(0,-.673,0),scale)
	if slot==3:
		var sibling:=verts.size()
		chick()
		pose(sibling,Vector3(-.043,0,.532),Vector3(0,.65,0),.654)
		puff(Vector3(.29,.084,.603),.164,.185,.145,WHITE)
		for j in 11:
			var t:=TAU*j/11.
			puff(Vector3(.287+.14*cos(t),.039,.592+.103*sin(t)),.042,.038,.262,HONEY,Vector3(.0,1.3-t,.052))
	if slot==2:
		for k in 4:
			puff(Vector3(.286+.061*k,.077,.489-.039*k),.219,.17+.048*(k%2),.159,Color("#786d69").lightened(.058*k))

func duck(hen:bool)->void:
	var plumage:=Color("#ae7552") if hen else Color("#654238")
	var neck:=Color("#c99153") if hen else Color("#187563")
	var feathers:=Color("#76503c") if hen else Color("#c8b6a8")
	puff(Vector3(0,.349,0),.536,.502,.807,plumage)
	puff(Vector3(0,.305,-.032),.529,.443,.73,Color("#e5c4a4"))
	puff(Vector3(0,.589,.236),.293,.469,.246,neck)
	if not hen:puff(Vector3(0,.56,.248),.309,.065,.247,WHITE)
	puff(Vector3(0,.799,.257),.467,.435,.44,neck)
	puff(Vector3(0,.76,.507),.244,.082,.231,FLAX)
	puff(Vector3(0,.714,.494),.203,.048,.207,Color("#984620"))
	puff(Vector3(0,.691,.495),.202,.042,.216,FLAX)
	for s in [-1,1]:
		eye(Vector3(.127*s,.82,.427),.095)
		puff(Vector3(.099*s,.093,.017),.051,.193,.06,FLAX)
		puff(Vector3(.109*s,.034,.077),.139,.058,.203,FLAX)
		for k in 5:
			var at:=Vector3((.238-.029*k)*s,.372+.016*k,.03-.093*k)
			puff(at,.133,.212,.382,feathers.lightened(.057*k),Vector3(.337,.086*s,.051))
			puff(at+Vector3(.029*s,.056,.022),.135,.153,.245,plumage.lightened(.03*k),Vector3(.46,.13*s,.071))
			if k<3:puff(at+Vector3(.032*s,.019,-.017),.121,.064,.186,Color("#4f5682") if not hen else TAN,Vector3(.34,.113*s,0))

func ducks()->void:
	for s in [-1,1]:
		var first:=verts.size()
		duck(s>0)
		pose(first,Vector3(.553*s,0,-.122),Vector3(.0,-.85*s,.0))
		var young:=verts.size()
		chick()
		pose(young,Vector3(.191*s,0,.491),Vector3(.0,-.59*s,.0),.683)

func songbird(yellow:bool)->void:
	var dye:=Color("#ffb928") if yellow else Color("#dc4339")
	var breast:=Color("#ffdd61") if yellow else Color("#ff8c63")
	var bird:=verts.size()
	puff(Vector3(0,.348,0),.481,.523,.605,dye,Vector3(-.37,0,0))
	puff(Vector3(0,.317,.087),.427,.409,.532,breast,Vector3(-.241,0,0))
	puff(Vector3(0,.571,.173),.437,.42,.415,dye)
	puff(Vector3(0,.548,.412),.117,.076,.183,FLAX,Vector3(-.29,0,0))
	puff(Vector3(0,.492,.409),.104,.057,.151,HONEY,Vector3(.357,0,0))
	for k in 5:
		var x:float=(k-2)*.049
		puff(Vector3(x,.253-.019*absf(k-2),-.371),.104,.129,.589,DARK.lightened(.047*(k%2)),Vector3(-.372,-x,.0))
	for s in [-1,1]:
		eye(Vector3(.139*s,.597,.318),.086)
		var base:=Vector3(.075*s,.028,.011)
		rod(base,base+Vector3(.012*s,.174,-.042),.028,TAN)
		for j in 3:
			rod(base,base+Vector3(.037*(j-1),-.019,.072),.022,TAN)
		for i in 6:
			var p:=Vector3((.221-.016*i)*s,.298+.027*i,-.041-.05*i)
			puff(p,.091,.117,.446,INK.lerp(TAN,(.274 if yellow else .457)+.064*(i%2)),Vector3(-.485+i*.121,.136*s,.0))
			puff(p+Vector3(.019*s,.03,.046),.091,.081,.224,WHITE if yellow and i in [3,4] else TAN,Vector3(-.272,.083*s,0))
	pose(bird,Vector3(-.092,.131,0),Vector3(-.067,.874,.061))
	curl([Vector3(-.639,0,.068),Vector3(-.387,.087,.027),Vector3(.014,.092,.032),Vector3(.362,.181,.036),Vector3(.613,.328,.017)],[.035,.039,.037,.026,.008],DARK,TAN)
	for i in 6:
		var p:=Vector3(.422+.143*cos(i*2.39),.299+.144*sin(i*2.39),.075)
		puff(p,.093,.25,.056,Color("#70943b").lightened(.057*(i%3)),Vector3(.411,0,i*2.39-1.08))
	for n in 2:
		var p:=Vector3(.338+n*.185,.208+.098*n,.177)
		for i in 5:
			var t:=TAU*i/5.
			puff(p+Vector3(.062*cos(t),.062*sin(t),.0),.115,.093,.053,Color("#ffd7bc") if yellow else WHITE,Vector3(0,0,t))
		bell(p+Vector3(0,0,.031),.067)

func insect(variant:int)->void:
	var fire:=variant==12
	var butterfly:=variant in [10,11]
	var thick:=variant==9
	var first:=verts.size()
	if butterfly:
		puff(Vector3.ZERO,.071,.569,.081,INK)
		puff(Vector3(0,.065,.028),.117,.176,.093,Color("#74401f"))
		puff(Vector3(0,.175,.0),.103,.106,.102,INK)
		for s in [-1,1]:
			curl([Vector3(0,.176,.0),Vector3(.039*s,.249,.0),Vector3(.128*s,.339,-.024),Vector3(.196*s,.346,.016)],[.008,.007,.006,.003],INK,INK,7)
			dot_at(Vector3(.193*s,.346,.016),.021,FLAX)
			wing(s,false,variant==10)
			wing(s,true,variant==10)
		pose(first,Vector3.ZERO,Vector3(-.216,-.117,.041))
		return
	var thorax:=Vector3(0,.036,.016)
	var glow:=verts.size()
	puff(Vector3(0,-.035,-.173),.286,.273,.431,Color("#ffd134") if fire else HONEY,Vector3(-.297,0,0))
	if fire:
		masks.resize(verts.size())
		for j in range(glow,verts.size()):masks[j]=Vector2(0.,1.61)
	else:
		for i in 2:
			puff(Vector3(0,-.012-.038*i,-.137-.113*i),.307-.019*i,.294-.025*i,.104,INK,Vector3(-.297,0,0))
	puff(thorax,.314,.311,.326,DARK if fire else FLAX)
	puff(Vector3(0,.103,.207),.288,.283,.283,INK if thick or fire else FLAX)
	puff(Vector3(0,.071,.266),.232,.189,.196,TAN if fire else HONEY)
	for s in [-1,1]:
		eye(Vector3(.085*s,.118,.313),.075)
		var tip:=Vector3(.167*s,.384,.261)
		curl([Vector3(.053*s,.192,.218),Vector3(.081*s,.282,.206),Vector3(.117*s,.368,.241),tip],[.014,.011,.009,.007],DARK,INK)
		dot_at(tip,.041,FLAX if fire else DARK)
		for j in 2:
			var wing_at:=Vector3(s*(.226+.043*j),.206-.068*j,-.124-.062*j)
			puff(wing_at,.49,.038,.209,Color("#eef0ec") if j==0 else Color("#becddd"),Vector3(.475,.417*s,.476*s))
			puff(wing_at+Vector3(0,.019,.0),.491,.012,.042,WHITE,Vector3(.475,.417*s,.476*s))
		for k in 3:
			var a:=Vector3(.079*s,-.067,.076-.089*k)
			curl([a,a+Vector3(.058*s,-.049,.011),a+Vector3(.062*s,-.126,-.021),a+Vector3(.084*s,-.166,.021)],[.015,.017,.013,.008],DARK,INK,6)
	curl([Vector3(-.047,.062,.357),Vector3(0,.039,.361),Vector3(.043,.061,.356)],[.002,.007,.002],INK,INK,6)
	var turn:=.824 if variant!=9 else -.77
	pose(first,Vector3.ZERO,Vector3(-.193,turn,.071))

# Each side of the wing follows the same swept ribs. Veins, dark margins
# and the pale spots are part of the coloured mesh, including its reverse.
func wing(side:int,lower:bool,azure:bool)->void:
	var border:=Color("#292044") if azure else Color("#361c1d")
	var tip:=Color("#5549d0") if azure else Color("#f96513")
	var pigment:=Color("#29cbff") if azure else Color("#ffb925")
	var path:=[Vector2(.417,-.006),Vector2(.532,.131),Vector2(.569,.285),Vector2(.568,.401),Vector2(.51,.46),Vector2(.383,.435),Vector2(.236,.36),Vector2(.123,.243),Vector2(.067,.173)]
	if lower:path=[Vector2(.421,-.016),Vector2(.469,.145),Vector2(.432,.279),Vector2(.383,.344),Vector2(.319,.377),Vector2(.224,.366),Vector2(.132,.297),Vector2(.081,.201),Vector2(.063,.107)]
	var profile:=[.0,.078,.199,.32,.49,.659,.747,.771,.791,.886,.98,1.]
	var count:=(path.size()-1)*4+1
	var sign_y:float=-1. if lower else 1.
	var anchor:=Vector2(.011,.013 if lower else .007)
	var margin:=[]
	for face in [-1,1]:
		var first:=verts.size()
		for i in profile.size():
			var r:float=profile[i]
			for j in count:
				var k:=mini(path.size()-2,floori(j/4.))
				var start:Vector2=path[k]
				var q:=start.cubic_interpolate(path[k+1],path[maxi(k-1,0)],path[mini(k+2,path.size()-1)],j*.25-k)
				var rib:=cos(PI*.5*j)
				var p:=anchor.lerp(q,r*(1.-.016*rib))
				var z:float=-.091*r*r+.04*sin(PI*r)-.009*rib*sin(PI*r)+.008*face
				var at:=Vector3(side*p.x,sign_y*p.y,z)
				verts.append(at)
				var normal:=Vector3((r-.4)*.43*side,(r-.54)*.28*sign_y,1.).normalized()
				normals.append(normal*face)
				var tone:=pigment.lerp(tip,smoothstep(.372,.832,r))
				tone=tone.lerp(border,1.-smoothstep(.0,.249,r))
				if r>.775 or j%4==0:tone=border
				elif j%4==2:tone=tone.lightened(.174)
				colors.append(tone)
				if i and j:
					var v:=first+i*count+j
					if side*sign_y*face>0.:
						indices.append_array(PackedInt32Array([v,v-count-1,v-count,v,v-1,v-count-1]))
					else:indices.append_array(PackedInt32Array([v,v-count,v-count-1,v,v-count-1,v-1]))
				if face==1 and i==9 and j%2==1:margin.append(at)
	# Close the outer margin, preserving thickness at grazing angles.
	var back:=verts.size()-2*count*profile.size()
	var front:=back+count*profile.size()
	for i in range(1,count):
		var x:=back+count*(profile.size()-1)+i
		var y:=front+count*(profile.size()-1)+i
		if side*sign_y>0.:indices.append_array(PackedInt32Array([x,x-1,y,y,x-1,y-1]))
		else:indices.append_array(PackedInt32Array([x,y,x-1,y,y-1,x-1]))
	for i in range(profile.size()-1):
		for edge in [0,count-1]:
			var x:int=back+count*i+edge
			var y:int=front+count*i+edge
			if (edge==0)==(side*sign_y>0.):
				indices.append_array(PackedInt32Array([x,y,x+count,y,y+count,x+count]))
			else:indices.append_array(PackedInt32Array([x,x+count,y,y,x+count,y+count]))
	for j in margin.size():
		var p:Vector3=margin[j]
		dot_at(p,.018 if j%2 else .028,WHITE)
		dot_at(p-Vector3.BACK*.016,.018 if j%2 else .028,WHITE)

func insects(slot:int)->void:
	if slot!=12:insect(slot)
	else:
		insect(12)
		for i in 12:
			var t:=i*2.4
			var start:=verts.size()
			dot_at(Vector3(-.041+.361*sin(t),.023+.347*cos(t),-.062+.126*sin(t*3.)),.015+.01*cos(t*4.),FLAX)
			masks.resize(verts.size())
			for v in range(start,verts.size()):masks[v]=Vector2(0.,1.3)
