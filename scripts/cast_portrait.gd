extends RefCounted
## The head, ears, cheeks and lips use the same local space as the player.
## Profiles are indexed by job and saved guest id, independent of gallery order.
const Head=preload("res://scripts/hero_portrait.gd")
const Hair=preload("res://scripts/cast_hair.gd")
const Cloth=preload("res://scripts/couture28.gd")
const GOLD:=Color("#e9a43c")
const DARK:=Color("#472a25")
# Jaw breadth, eye width and height, nose projection, eye and brow colour.
const TEAM:=[
	[.94,.97,.99,.97,"794521","843d1b"],[1.13,.91,.77,1.16,"553324","352122"],
	[1.00,1.01,1.01,1.03,"5a331b","29161a"],[1.08,.88,.74,1.25,"56726e","dcc5a7"],
	[.91,.96,.93,.93,"694420","35232a"],[1.09,.92,.82,1.06,"537578","b0917c"],
	[1.16,.90,.76,1.18,"744326","4a291c"],[.92,.98,.93,1.04,"67917b","4b291b"]]
const GUEST:=[
	[.98,.96,.90,.95,"516d7c","593320"],[1.16,.87,.74,1.24,"693d1c","371b14"],
	[.94,.96,1.,.945,"588962","8c3c1b"],[1.06,.90,.80,1.05,"5c422c","ad9689"],
	[.99,.96,.94,1.05,"5e361f","34221b"],[.95,1.01,1.,.97,"67341a","2a2029"],
	[1.065,.89,.75,1.22,"597477","624233"],[1.03,1.037,1.056,.86,"815128","7f391b"],
	[.945,1.01,1.01,.92,"57808a","562c18"],[1.14,.90,.74,1.22,"774321","3b231b"],
	[.96,.97,.95,1.025,"788146","492617"],[1.075,.85,.73,1.26,"677c83","dec8b6"]]
static var materials:Dictionary={}

static func profile(role:String,v:int)->Array:
	return GUEST[v] if role=="customer" else TEAM[Cloth.CREW.get(role,0)]

static func material(role:String,v:int)->ShaderMaterial:
	var key:=role+str(v) if role=="customer" else role
	if not materials.has(key):
		var m:=Cloth.material(1).duplicate() as ShaderMaterial
		var data:=profile(role,v)
		var skin:=Cloth.skin_color(role,v)
		m.set_shader_parameter("gardener",false)
		m.set_shader_parameter("cast_face",true)
		m.set_shader_parameter("complexion",Vector3(skin.r/.996,skin.g/.702,skin.b/.525))
		m.set_shader_parameter("eye_tone",Color(data[4]))
		m.set_shader_parameter("brow_tone",Color(data[5]))
		materials[key]=m
	return materials[key]

static func build(a,role:String,v:int,mood:String,blink:bool)->void:
	var skin:=Cloth.skin_color(role,v)
	var hair:=Cloth.hair_color(role,v)
	if role=="driver":hair=Color("#dac5b6")
	if role=="customer" and v==3:hair=Color("#cdb5a8")
	var guest:=role=="customer"
	var male:=v in [0,1,4,6,9,11] if guest else role in ["porter","driver","kettle"]
	var data:=profile(role,v)
	Head.face(a,mood,blink,false)
	# Scale the features around their own centres. The continuous mouth
	# contour follows the jaw, including the teeth and inside of the lips.
	var tint:=Vector3(skin.r,skin.g/.702,skin.b/.525)
	for i in a.verts.size():
		var p:Vector3=a.verts[i]
		var ax:=absf(p.x)
		var fill:Vector2=a.dye[i]
		var c:Color=a.colors[i]
		var jaw:=1.-smoothstep(.043,.142,p.y)
		p.x*=1.+(data[0]-1.)*jaw
		var nose:=exp(-pow(p.x/.022,2.)-pow((p.y-.106)/.025,2.))*smoothstep(.080,.127,p.z)
		p.z+=.022*(data[3]-1.)*nose
		if p.z>.04 and fill.x>.0 and p.y>.105:
			var pad:=smoothstep(.107,.132,p.y)*(1.-smoothstep(.177,.214,p.y))
			var uv:=Vector2((p.x-.057*signf(p.x))*(1./data[1]-1.),(.149-p.y)*(1./data[2]-1.))
			var shift:=uv.rotated(.117)*438.*pad
			a.atlas[i]+=shift/Vector2(1536.,1024.)
		if male and ax>.082 and p.y>.138 and p.y<.183:
			a.dye[i].x*=1.-smoothstep(.082,.097,ax)
		if male and p.y>.175 and p.y<.224:
			a.dye[i].x*=smoothstep(.003,.023,absf(p.y-.20))
		if c.r<.24 and fill.y<=1.:
			if p.y>.20 or p.z<.02:c=hair.darkened(.24)
		else:
			var weight:=.78 if fill.y>1. else 1.
			c=c.lerp(Color(c.r*tint.x,c.g*tint.y,c.b*tint.z),weight)
			if role=="porter" and p.z>.03 and fill.y<=1.:
				var stubble:float=(1.-smoothstep(.041,.085,p.y))*.46
				c=c.lerp(Color("#754135"),stubble)
		a.colors[i]=c
		a.verts[i]=p
	Hair.build(a,role,v,hair)
	if male:
		var brow:=Color(data[5])
		for side in [-1.,1.]:
			var path:=[]
			for k in 8:
				var u:=k/7.
				var x:float=side*(.026+.056*u)
				var y:=.191+.010*sin(PI*u)+(.004 if mood=="sad" else -.004)*(1.-u)
				path.append(Vector3(x,y,Head.surface(x,y)+.002))
			stroke(a,path,[.002,.005,.0055,.005,.0046,.0038,.0026,.0003],brow,5)
	if role in ["kettle"] or (guest and v in [6,9]):
		beard(a,hair,guest and v==6)
	if role in ["driver","kettle"] or (guest and v in [1,6,9,11]):
		moustache(a,hair,mood=="joy")
	if role=="perfume" or (guest and v in [3,6]):
		glasses(a,GOLD if role=="perfume" else DARK)
	if not male and (role in ["seller","perfume","mill"] or guest and v in [2,3,5,8,10]):
		for side in [-1,1]:
			var p:=Vector3(.123*side,.087,.063)
			if role=="seller" or v==8:
				ring(a,p-Vector3.UP*.012,.013,.017,.0026,GOLD,14)
			else:a.shape("petal",p,Vector3(.014,.017,.014),Color("#fff4d8") if v==3 else GOLD)
	# Tapered upper lashes for the larger open eyes.
	if not male and not blink and mood!="joy":
		for side in [-1.,1.]:
			for k in 2:
				var x:float=side*(.057+(.028-.004*k)*data[1])
				var y:float=.15+(.006+.005*k)*data[2]
				var p:=Vector3(x,y,Head.surface(x,y)+.002)
				stroke(a,[p-Vector3.UP*.002,p+Vector3(.006*side,.004,.002),p+Vector3(.013*side,.010+.003*k,.001)],[.0024,.0022,.0002],Color("#351b1b"),4)

static func stroke(a,path:Array,radii:Array,col:Color,steps:int)->void:
	var start:int=a.verts.size()
	for i in path.size():
		var dir:Vector3=(path[mini(path.size()-1,i+1)]-path[maxi(0,i-1)]).normalized()
		var up:=Vector3.BACK.slide(dir).normalized()
		if up.length_squared()<.2:up=Vector3.UP.slide(dir).normalized()
		var across:=up.cross(dir)
		for j in steps:
			var t:=TAU*j/steps
			var n:=cos(t)*up+sin(t)*across
			a.verts.append(path[i]+n*radii[i])
			a.normals.append(n)
			a.colors.append(col.darkened(.15-.12*n.y))
			a.paint(a.verts.size()-1,Vector2.ZERO,0.,.39)
		if i:Head.join(a,start+(i-1)*steps,steps)

static func ring(a,c:Vector3,w:float,h:float,wire:float,col:Color,steps:int)->void:
	var path:=[]
	var radii:=[]
	for i in steps+1:
		var t:=TAU*i/steps
		var p:=c+Vector3(w*cos(t),h*sin(t),0)
		if w>.025:p.z-=.026*pow(p.x/.105,2.)
		path.append(p)
		radii.append(wire)
	stroke(a,path,radii,col,5)

static func glasses(a,col:Color)->void:
	for s in [-1.,1.]:
		ring(a,Vector3(s*.056,.148,.154),.046,.042,.0033,col,23)
		stroke(a,[Vector3(s*.10,.151,.131),Vector3(s*.125,.15,.092),Vector3(s*.129,.141,.029)],[.0038,.0032,.0027],col,5)
	stroke(a,[Vector3(-.011,.146,.153),Vector3(0,.154,.157),Vector3(.011,.146,.153)],[.003,.003,.003],col,6)

static func moustache(a,hair:Color,joy:bool)->void:
	var lift:=.003 if joy else .001
	for s in [-1.,1.]:
		var path:=[]
		for row in [[.0,.085,.136],[.011,.088,.141],[.024,.088,.14],[.037,.084,.134],[.051,.083,.127],[.061,.089,.123],[.063,.094,.12]]:
			path.append(Vector3(s*row[0],row[1]+lift,row[2]))
		stroke(a,path,[.005,.009,.010,.009,.0065,.0035,.0003],hair.lightened(.09),8)

static func beard(a,hair:Color,short:bool)->void:
	var base:int=a.verts.size()
	const N:=24
	for row in 6:
		for i in N:
			var t:float=(i/float(N-1)-.5)*2.
			var angle:=t*1.41
			var w:=absf(t)
			var line:=.038+.091*pow(w,1.54)
			var bottom:=(-.006 if short else -.024)+.066*w*w
			var h:=row/5.
			var p:=Vector3(sin(angle)*(.081+.030*h),lerpf(bottom,line,h),.016+cos(angle)*(.074+.036*h))
			var swell:=sin(h*PI)*(.025 if short else .04)
			p+=Vector3(sin(angle),0,cos(angle))*(swell+.002*cos(angle*27.))
			var n:=Vector3(sin(angle),h*1.5-.91,cos(angle)).normalized()
			a.verts.append(p)
			a.normals.append(n)
			a.colors.append(hair.lightened(.05+.04*sin(angle*26.)).darkened(.14*(1.-h)))
			a.paint(a.verts.size()-1,Vector2.ZERO,0.,-.72-.7*absf(t))
			if i and row:
				var q:=base+row*N+i
				a.indices.append_array(PackedInt32Array([q-N-1,q-1,q-N,q-N,q-1,q]))
