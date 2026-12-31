extends RefCounted
## Atlas regions stay in source pixels. The same geometry can be turned and
## animated freely. Each mesh only ever samples one of the four original sheets.
const SHEETS:=[
	preload("res://art/folio/01.webp"),preload("res://art/folio/02.webp"),
	preload("res://art/folio/03.webp"),preload("res://art/folio/04.webp")]
static var swatches:Dictionary={}

static func material(page:int)->ShaderMaterial:
	if not swatches.has(page):
		var m:=ShaderMaterial.new()
		m.shader=preload("res://shaders/couture28.gdshader")
		m.set_shader_parameter("folio",SHEETS[page-1])
		m.set_shader_parameter("gardener",page<=2)
		swatches[page]=m
	return swatches[page]

# Left and right eye centres give each sitter their own axis and scale.
# The guest order keeps the postman and baker in the saved game slots 0 and 1.
const CREW:={"gatherer":0,"porter":1,"seller":2,"driver":3,"mill":4,"jam":5,"kettle":6,"perfume":7}
const STAFF:=[
	Vector4(274,86,301,98),Vector4(568,62,594,54),Vector4(936,92,967,83),Vector4(1282,62,1307,54),
	Vector4(209,573,237,583),Vector4(569,587,595,577),Vector4(933,565,959,557),Vector4(1311,572,1336,557)]
const GUESTS:=[
	Vector4(387,74,409,68),Vector4(872,84,895,78),Vector4(644,84,666,76),Vector4(162,119,186,109),
	Vector4(1148,71,1170,64),Vector4(1404,117,1426,108),Vector4(117,554,141,544),Vector4(379,625,404,617),
	Vector4(617,565,641,557),Vector4(880,550,902,542),Vector4(1134,565,1159,556),Vector4(1366,560,1388,550)]
const CREW_HAIR:=["8d391e","392326","301923","c29b80","2c2026","e6c6b0","573026","4b261d"]
const GUEST_HAIR:=["512e1d","301b14","8e3d1a","c4a48c","341e1c","271e28","735448","743422","602d19","38231d","492416","f5d9b7"]
const CREW_SKIN:=["ffa678","ee9463","c46a3e","f6a378","f99c72","f8a780","e78d62","f7ae7b"]
const GUEST_SKIN:=["ffb17a","ffb588","ffb48c","ffb17a","b66641","ffaf81","eda773","ffb290","ffac81","e39063","ffae80","ffb785"]

static func hair_color(role:String,variant:int)->Color:
	if role=="farmer":return Color("#49271a")
	if role=="customer":return Color(GUEST_HAIR[variant])
	return Color(CREW_HAIR[CREW.get(role,0)])

static func skin_color(role:String,variant:int)->Color:
	if role=="farmer":return Color("#ffb489")
	if role=="customer":return Color(GUEST_SKIN[variant])
	return Color(CREW_SKIN[CREW.get(role,0)])

# Height, half width, depth radius. A forward chin and a shallow eye socket
# make a continuous curved cheek right through the nose, brow and temples.
const PROFILE:=[
	[.018,.006,.008],[.033,.079,.094],[.06,.165,.161],[.104,.244,.234],
	[.142,.3,.28],[.175,.343,.332],[.206,.379,.372],[.237,.405,.397],
	[.266,.422,.416],[.291,.431,.427],[.319,.439,.435],[.35,.446,.441],
	[.385,.45,.444],[.422,.452,.445],[.455,.451,.445],[.491,.448,.444],
	[.525,.444,.437],[.558,.435,.428],[.598,.42,.411],[.65,.396,.385],
	[.714,.346,.333],[.79,.245,.238],[.861,.01,.01]]

static func offset(x:float,y:float)->float:
	var bridge:=Vector2(x/.061,(y-.314)/.106)
	var nose:=Vector2(x/.071,(y-.258)/.041)
	var eye:=Vector2((absf(x)-.19)/.125,(y-.385)/.086)
	var lip:=Vector2(x/.14,(y-.172)/.037)
	var cheek:=Vector2((absf(x)-.231)/.11,(y-.268)/.073)
	return .028*exp(-bridge.length_squared())+.065*exp(-nose.length_squared())-.012*exp(-eye.length_squared())+.017*exp(-lip.length_squared())+.022*exp(-cheek.length_squared())

static func chin(y:float)->float:
	return .256*pow(1.-smoothstep(-.05,.26,y),1.33)

static func depth(x:float,y:float)->float:
	for k in range(1,PROFILE.size()):
		var h=PROFILE[k]
		if y>h[0]:continue
		var l=PROFILE[k-1]
		var t:=inverse_lerp(l[0],h[0],y)
		var width:=lerpf(l[1],h[1],t)
		return chin(y)+offset(x,y)+lerpf(l[2],h[2],t)*sqrt(maxf(.003,1.-x*x/(width*width)))
	return .0

static func face(a,role:String,variant:int,skin:Color,mood:String,blink:bool)->void:
	var farmer:=role=="farmer"
	var eyes:=Vector4(806,166,856,172)
	if role=="customer":eyes=GUESTS[variant]
	elif not farmer:eyes=STAFF[CREW.get(role,0)]
	var mid:=Vector2((eyes.x+eyes.z)*.5,(eyes.y+eyes.w)*.5)
	var axis:=Vector2(eyes.z-eyes.x,eyes.w-eyes.y)
	var down:=Vector2(-axis.y,axis.x)
	var scale_y:=3.22
	if role=="customer":
		scale_y=[4.58,4.87,3.98,3.53,3.93,4.28,4.62,3.59,3.61,4.46,3.89,4.17][variant]
	elif not farmer:scale_y=[3.78,4.03,3.55,3.87,3.24,3.57,3.59,3.27][CREW.get(role,0)]
	var count:=56 if farmer else 44
	var closed:=blink or mood=="joy"
	var sad:=mood=="sad"
	var first:int=a.verts.size()
	a.form(Vector3.ZERO,PROFILE,skin,count)
	for i in range(first,a.verts.size()):
		var p:Vector3=a.verts[i]
		var x:=absf(p.x)
		var y:=p.y
		var front:=smoothstep(.097,.254,p.z)
		var px:=p.x/(.383 if farmer else .374)
		var py:=(.385-y)*(scale_y if y<.385 else minf(scale_y,3.42))
		if not farmer:
			var smile:=smoothstep(.182,.803,py)
			px=px*(1.+.242*smile)+.136*signf(-axis.y)*smile
			py+=.029*smile
			if role=="perfume" or role=="customer" and variant in [0,2,5,7,8,10]:
				var corner:=smoothstep(.751,1.114,py)
				px=minf(px,.663-.177*corner)
		var at:=mid+axis*clampf(px,-1.,1.)+down*clampf(py,-.984,1.26)
		var fade:=front*(1.-smoothstep(.327,.412,x))*(1.-smoothstep(.546,.649,y))*smoothstep(.036,.104,y)
		if not farmer:
			# The other sittings are three-quarter views. Ease in the far cheek.
			var lip_fade:=smoothstep(.182,.527,py)
			var limit:=.338-.13*lip_fade-.061*smoothstep(.818,1.216,py)
			fade*=1.-smoothstep(limit-.071,limit+.003,p.x)
			fade*=1.-smoothstep(.203,.284,x)*smoothstep(.401,.701,py)
			fade*=smoothstep(.072,.144,y)
			if role=="customer" and variant==3:
				fade*=1.-.154*smoothstep(.22,.31,x)
				if not sad:
					var lips:=Vector2(x/.27,(y-.146)/.118)
					fade*=smoothstep(.851,1.098,lips.length())
					fade*=1.-smoothstep(.107,.183,x)*(1.-smoothstep(.192,.244,y))
			if role=="driver" or role=="customer" and variant in [1,11]:
				fade*=smoothstep(.12,.214,y)
		var flush:=Vector2((x-.278)/.138,(y-.269)/.09)
		var dye:=skin.lerp(Color("#ed6550"),front*.42*exp(-flush.length_squared()))
		if not farmer:
			fade*=1.-.24*(1.-smoothstep(.03,.138,absf(y-.258)))
		dye=dye.darkened(.16*smoothstep(.47,.653,y))
		# Fade only the eye or mouth patch. Preserve brows, nose and cheek
		# colour as the eyelids close or the corners of the smile drop.
		if closed:
			var lid:=Vector2((x-.193)/.155,(y-.389)/.11)
			fade*=smoothstep(.87,1.31,lid.length())
		if sad:
			var lip:=Vector2(x/.193,(y-.153)/.108)
			fade*=smoothstep(.91,1.36,lip.length())
		if p.z>0.:
			p.z+=offset(p.x,y)*front
			if front>.63 and y>.117 and y<.647:
				var dx:=depth(p.x+.003,y)-depth(p.x-.003,y)
				var dy:=depth(p.x,y+.003)-depth(p.x,y-.003)
				a.normals[i]=Vector3(-dx,-dy,.006).normalized()
		p.z+=chin(y)
		a.verts[i]=p
		a.colors[i]=dye.darkened(.13*clampf(.46-y,0.,1.))
		a.paint(i,at,fade,front)

# Each rectangle contains just the stitched cloth. Sampling tapers around
# the side seams, keeping skin, carried goods and the backdrop off the model.
const STAFF_TOP:=[
	Vector4(209,171,262,229),Vector4(567,120,670,178),Vector4(941,183,992,217),Vector4(1271,130,1356,232),
	Vector4(203,646,224,676),Vector4(581,644,619,690),Vector4(933,629,973,697),Vector4(1314,644,1354,662)]
const GUEST_TOP:=[
	Vector4(371,115,436,200),Vector4(866,149,963,230),Vector4(634,141,687,211),Vector4(92,185,123,238),
	Vector4(1160,123,1216,223),Vector4(1381,246,1427,315),Vector4(92,611,160,658),Vector4(348,695,374,724),
	Vector4(588,633,632,691),Vector4(874,615,964,716),Vector4(1110,611,1181,713),Vector4(1360,613,1436,736)]
const STAFF_SKIRT:=[
	Vector4(220,267,284,360),Vector4.ZERO,Vector4(905,272,999,410),Vector4.ZERO,
	Vector4(152,754,245,888),Vector4(544,766,662,889),Vector4.ZERO,Vector4(1303,757,1373,888)]
const GUEST_SKIRT:={2:Vector4(586,253,689,460),3:Vector4(173,343,234,405),7:Vector4(347,800,430,851),8:Vector4(532,752,606,914)}
const STAFF_LEGS:=[
	Vector4(205,375,243,412),Vector4(520,329,575,405),Vector4.ZERO,Vector4(1259,350,1299,422),
	Vector4(157,906,187,941),Vector4.ZERO,Vector4(902,858,946,915),Vector4.ZERO]
const GUEST_LEGS:=[
	Vector4(407,290,430,396),Vector4(841,354,884,427),Vector4.ZERO,Vector4.ZERO,
	Vector4(1170,283,1203,391),Vector4(1417,345,1437,385),Vector4(151,766,188,889),Vector4(387,862,405,899),
	Vector4.ZERO,Vector4(938,758,973,874),Vector4(1147,762,1178,900),Vector4(1409,764,1438,910)]

static func sample_region(a,first:int,rect:Vector4,center:float,width:float,top:float,bottom:float,strength:float,front:=true)->void:
	if rect==Vector4.ZERO:return
	for i in range(first,a.verts.size()):
		var p:Vector3=a.verts[i]
		var u:=clampf(.5+.5*(p.x-center)/width,0.,1.)
		var v:=clampf((p.y-top)/(bottom-top),0.,1.)
		var fade:=smoothstep(.032,.169,p.z) if front else .73+.27*smoothstep(-.044,.092,p.z)
		if top>1.:fade*=smoothstep(.64,.713,p.y)
		var px:=Vector2(lerpf(rect.x,rect.z,u),lerpf(rect.y,rect.w,v))
		a.paint(i,px,strength*fade)

static func calf(a,first:int,x:float,role:String,variant:int)->void:
	var rect:Vector4=GUEST_LEGS[variant] if role=="customer" else STAFF_LEGS[CREW.get(role,0)]
	sample_region(a,first,rect,x,.157,.528,.208,.71,false)

static func jacket(a,first:int,role:String,variant:int)->void:
	var rect:Vector4=GUEST_TOP[variant] if role=="customer" else STAFF_TOP[CREW.get(role,0)]
	if role=="customer" and variant==3:
		for i in range(first,a.verts.size()):a.colors[i]=Color("#edc093").darkened(.081*absf(a.normals[i].x))
	sample_region(a,first,rect,0.,.26,1.174,.726,.27 if role=="customer" and variant==3 else (.859 if role=="customer" else .781))
	if role in ["seller","jam","perfume","mill","gatherer"] or role=="customer" and variant in [2,3,7,8]:
		for i in range(first,a.verts.size()):
			var p:Vector3=a.verts[i]
			a.dye[i].x*=1.-.49*smoothstep(.983,1.169,p.y)


static func skirting(a,first:int,hem:float,role:String,variant:int)->void:
	var rect:Vector4=GUEST_SKIRT.get(variant,Vector4.ZERO) if role=="customer" else STAFF_SKIRT[CREW.get(role,0)]
	sample_region(a,first,rect,0.,.32,.702,hem+.018,.954)
	for i in range(first,a.verts.size()):
		var p:Vector3=a.verts[i]
		var angle:=atan2(p.x,p.z)
		var pleat:float=sin(angle*10.+p.y*2.)
		var flare:float=1.-smoothstep(hem,.674,p.y)
		var stride:float=.038*pleat*flare
		if role=="customer" and variant in [2,8]:
			stride+=.107*flare
		p.x*=1.+stride
		p.z*=1.+stride
		p.y+=.008*flare*cos(5.*angle+.7)
		var d:=.236*flare*cos(angle*10.+p.y*2.)
		a.normals[i]=(a.normals[i]+Vector3(-d*cos(angle),0,d*sin(angle))).normalized()
		a.verts[i]=p

# A continuous floral border follows the skirt's flared surface around
# the whole hem. The raised thread remains separate from the atlas pixels.
static func embroidered_skirt(a,hem:float)->void:
	var first:int=a.verts.size()
	var rows:=[[hem-.009,.03,.024],[hem,.439,.357],[hem+.009,.458,.369],
		[hem+.017,.465,.371],[hem+.027,.466,.371],[hem+.049,.464,.366],
		[hem+.138,.446,.352],[hem+.228,.428,.338],[.468,.397,.312],
		[.583,.347,.274],[.708,.306,.242],[.766,.285,.232]]
	a.form(Vector3.ZERO,rows,Color("#8d294e"),48)
	for j in rows.size():
		for k in 48:
			var v:=first+j*48+k
			var angle:=k*TAU/48.
			var p:Vector3=a.verts[v]
			var flare:=1.-smoothstep(.207,.707,p.y)
			var pleat:=sin(12.*angle+.7)
			var q:float=1.+.018*flare*pleat
			var d:=.153*flare*cos(12.*angle+.7)
			p.x*=q
			p.z*=q
			p.y+=.007*flare*cos(6.*angle+.735)
			a.verts[v]=p
			a.normals[v]=(a.normals[v]+Vector3(d*sin(angle),0.,-d*cos(angle))).normalized()
			var hue:=Color("#852243").lerp(Color("#b33f63"),.39+pleat*.36+.09*sin(angle*3.))
			if j in [0,1,2]:hue=Color("#611732")
			if j==3:hue=Color("#df9966")
			if j==4:hue=Color("#782140")
			a.colors[v]=hue
	for i in 12:
		var theta:=TAU*i/12.
		var rose:=Color("#ffb281") if i%2 else Color("#ed7591")
		var cy:=hem+.126+.018*cos(3.*theta)
		for n in 5:
			var turn:=n*TAU/5.+i*.431
			var center:=Vector2(cos(turn),sin(turn))*.033
			stitch(a,theta,cy,center,Vector2(.029,.016),turn,rose)
		for side in [-1,1]:
			stitch(a,theta,cy,Vector2(.074*side,-.028),Vector2(.033,.014),.562*side,Color("#e7a74f"))
			stitch(a,theta,cy,Vector2(.059*side,.043),Vector2(.024,.012),.974*side,Color("#edc671"))
		stitch(a,theta,cy,Vector2.ZERO,Vector2(.016,.016),.0,Color("#ffda69"))

static func stitch(a,theta:float,cy:float,offset:Vector2,radius:Vector2,turn:float,tone:Color)->void:
	var first:int=a.verts.size()
	for i in 8:
		var t:=TAU*i/7.
		var q:=offset
		if i:q+=(Vector2(cos(t),sin(t))*radius).rotated(turn)
		var angle:=theta+q.x/.411
		var h:=cy+q.y
		var u:=cos(angle)
		var v:=sin(angle)
		var gather:=1.+.018*sin(12.*angle+.7)
		var n:=Vector3(.826*u,.161,v).normalized()
		var p:=Vector3(u*(.464-.202*(h-.167))*gather,h+.007*cos(6.*angle+.735),v*(.366-.157*(h-.167))*gather)
		a.verts.append(p+n*(.006 if i else .013))
		a.normals.append(n)
		a.colors.append(tone.darkened(.116) if i else tone.lightened(.214))
	for i in 7:
		a.indices.append_array(PackedInt32Array([first,first+1+i,first+1+(i+1)%7]))

# The left and right panels ease apart when a boot swings forward.
# The same weights drive the embroidery, preserving the original gait.
static func fit_skirt(a,sk:Skeleton3D,first:int)->void:
	var left:=sk.find_bone("foot.l")
	var right:=sk.find_bone("foot.r")
	for i in range(first,a.verts.size()):
		var p:Vector3=a.verts[i]
		var side:=smoothstep(-.18,.18,p.x)
		var lower:float=1.-smoothstep(.142,.572,p.y)
		p.z*=1.051+.163*(1.-smoothstep(.409,.697,p.y))
		p.y+=lower*.081
		a.verts[i]=p
		var amount:=.432*lower
		a.bone_ids[i*4+1]=left
		a.bone_ids[i*4+2]=right
		a.weights[i*4]=1.-amount
		a.weights[i*4+1]=amount*side
		a.weights[i*4+2]=amount*(1.-side)
