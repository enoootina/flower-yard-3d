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
	var nose:=Vector2(x/.064,(y-.256)/.039)
	var eye:=Vector2((absf(x)-.19)/.125,(y-.385)/.086)
	return .028*exp(-bridge.length_squared())+.051*exp(-nose.length_squared())-.016*exp(-eye.length_squared())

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
	var count:=56 if farmer else 36
	var closed:=blink or mood=="joy"
	var sad:=mood=="sad"
	var first:int=a.verts.size()
	a.form(Vector3.ZERO,PROFILE,skin,count)
	for i in range(first,a.verts.size()):
		var p:Vector3=a.verts[i]
		var x:=absf(p.x)
		var y:=p.y
		var front:=smoothstep(.097,.254,p.z)
		var px:=p.x/.392
		var py:=(.385-y)*(3.22 if farmer else 2.58)
		var fade:=front*(1.-smoothstep(.327,.412,x))*(1.-smoothstep(.546,.649,y))*smoothstep(.036,.104,y)
		if not farmer:
			# The other sittings are three-quarter views. Ease in the far cheek.
			var far:=p.x*(1. if axis.y<0. else -1.)
			fade*=1.-smoothstep(.241,.372,far)
		var flush:=Vector2((x-.278)/.138,(y-.269)/.09)
		var dye:=skin.lerp(Color("#ed6550"),front*.38*exp(-flush.length_squared()))
		if closed:
			fade*=smoothstep(.096,.14,absf(y-.385))
		if sad:fade*=smoothstep(.043,.106,y-.194)
		if p.z>0.:
			p.z+=offset(p.x,y)*front
			if front>.63 and y>.117 and y<.647:
				var dx:=depth(p.x+.003,y)-depth(p.x-.003,y)
				var dy:=depth(p.x,y+.003)-depth(p.x,y-.003)
				a.normals[i]=Vector3(-dx,-dy,.006).normalized()
		p.z+=chin(y)
		a.verts[i]=p
		a.colors[i]=dye.darkened(.13*clampf(.46-y,0.,1.))
		a.paint(i,mid+axis*clampf(px,-1.,1.)+down*clampf(py,-.984,1.08),fade,front)
