extends RefCounted
## Model-space work clothes and limbs for the farmer's own rest pose.
## Coordinates below are in metres, with positive Z towards the toes.
## The two sides share patterns, not handed transforms on the final skin.

static func build(a,sk:Skeleton3D,outfit:int,custom:Array,shirt:Color,shoe:Color)->void:
	for side in [-1,1]:
		var suffix:=".l" if side==1 else ".r"
		blouse(a,sk,side,suffix,outfit,custom[1]<0,shirt)
		arm(a,sk,side,suffix,outfit,shirt)
		boot(a,sk,side,suffix,outfit,custom[3]<0,shoe)

# Profiles are lofted from bottom to top. Tangents follow the actual cut
# of the cloth including its gathers, tapered joints and curved seams.
static func surface(a,start:int,steps:int)->void:
	var rows:=int((a.verts.size()-start)/steps)
	for j in rows:
		var low:=start+maxi(0,j-1)*steps
		var high:=start+mini(rows-1,j+1)*steps
		for i in steps:
			var p:=start+j*steps+i
			var q:=start+j*steps+(i+1)%steps
			var u:Vector3=a.verts[q]-a.verts[start+j*steps+(i+steps-1)%steps]
			var v:Vector3=a.verts[high+i]-a.verts[low+i]
			var normal:=v.cross(u).normalized()
			if normal.is_zero_approx():normal=Vector3.UP
			a.normals.append(normal)
			if j:
				a.indices.append_array(PackedInt32Array([p-steps,q-steps,p,q-steps,q,p]))

static func cap(a,start:int,steps:int,top:bool)->void:
	for i in range(1,steps-1):
		var left:=start+i
		var right:=left+1
		a.indices.append_array(PackedInt32Array([start,left,right] if top else [start,right,left]))

static func blend(a,index:int,second:int,t:float)->void:
	if t<=.00001:return
	var k:=index*4
	a.bone_ids[k+1]=second
	a.weights[k+1]=t
	a.weights[k]=1.-t

# y, x, z, width radius, depth radius. Each puff is pinched at the
# turned cuff. A row just inside each hem keeps its fold in sharp relief.
const BLOUSE:=[
	[1.252,.174,-.013,.028,.034],[1.257,.174,-.013,.041,.046],
	[1.268,.174,-.013,.040,.044],[1.282,.174,-.013,.050,.056],
	[1.307,.175,-.012,.053,.064],[1.325,.175,-.011,.052,.065],
	[1.352,.166,-.009,.046,.062],[1.384,.153,-.005,.050,.064],
	[1.421,.145,.000,.053,.065],[1.453,.139,.000,.049,.058],
	[1.479,.134,.000,.037,.043],[1.494,.124,.000,.020,.024],
	[1.498,.119,.000,.006,.006]]
const CUFF:=[
	[1.225,.176,-.014,.033,.036],[1.226,.176,-.014,.046,.048],
	[1.231,.176,-.014,.049,.052],[1.242,.175,-.014,.047,.051],
	[1.261,.172,-.013,.049,.053],[1.268,.171,-.013,.048,.052],
	[1.271,.171,-.013,.044,.048],[1.271,.171,-.013,.037,.041]]

static func blouse(a,sk:Skeleton3D,side:int,suffix:String,outfit:int,stock:bool,shirt:Color)->void:
	var begin:int=a.verts.size()
	for hem in [false,true]:
		var profile:Array=CUFF if hem else BLOUSE
		var start:int=a.verts.size()
		var steps:=16 if hem else 20
		for j in profile.size():
			var row:Array=profile[j]
			var y:float=row[0]
			var t:=clampf((1.495-y)/.235,0.,1.)
			var lower:=1.-smoothstep(1.26,1.34,y)
			for i in steps:
				var phase:=TAU*i/steps
				var x:=cos(phase)*side
				var z:=sin(phase)
				var pleat:=sin(phase*6.+1.8*t)+.46*cos(phase*4.-3.*t)
				var fold:=.008*pleat if hem else (.019+.054*lower)*pleat
				var flare:=1.+(lower*.32 if outfit==1 else .0)
				var rx:float=row[3]*x*(1.+fold)*flare
				var rz:float=row[4]*z*(1.+fold)*flare
				var p:=Vector3((row[1]+rx)*side,y+rx*.31*lower,row[2]+rz)
				a.verts.append(p)
				var tint:=shirt.lightened(.11) if hem else shirt
				var crease:=.93+(.07+.05*lower)*pleat-.18*maxf(-x,0.)
				if hem:crease=[.54,.70,.9,.98,.98,.88,.62,.49][j]
				elif j<4:crease*=[.48,.57,.70,.9][j]
				if outfit==1 and hem:tint=Color("#ffe6cb")
				var pigment:=tint*Color(crease,crease,crease)
				a.colors.append(pigment)
				var tex:=Vector2(752.-t*14.-x*10.,285.+t*66.)
				if hem:tex=Vector2(743.-x*13.,359.+(1.27-y)*278.+x*3.)
				if outfit==1:tex=Vector2(206.-t*22.-x*12.,297.+t*64.)
				if outfit==2:tex=Vector2(721.-t*23.-x*16.,286.+t*75.)
				if outfit==3:tex=Vector2(1221.-t*43.-x*18.,284.+t*73.+x*8.)
				var dye:=.56 if stock else .09
				if outfit==3 and stock:dye=.98 if not hem else .07
				if hem and outfit==1:dye=.04
				a.paint(a.verts.size()-1,tex,dye*minf(1.,crease))
		surface(a,start,steps)
	a.bind_to(sk,"upperarm"+suffix)
	var chest:=sk.find_bone("chest")
	for k in range(begin,a.verts.size()):
		var p:Vector3=a.verts[k]
		var fixed:float=1.-smoothstep(.096,.176,absf(p.x))
		blend(a,k,chest,fixed*smoothstep(1.343,1.442,p.y))

# Continuous from the base of the fingers through wrist and elbow.
const ARM:=[
	[.870,.305,.026,.007,.024],[.881,.305,.026,.017,.036],
	[.897,.303,.026,.022,.044],[.918,.295,.026,.026,.042],
	[.936,.288,.025,.025,.036],[.953,.282,.024,.022,.030],
	[.968,.277,.024,.021,.027],[.985,.272,.022,.023,.029],
	[1.010,.263,.020,.025,.031],[1.044,.249,.016,.029,.035],
	[1.087,.232,.009,.035,.038],[1.123,.218,.001,.038,.041],
	[1.151,.208,-.008,.037,.040],[1.173,.201,-.014,.035,.037],
	[1.190,.195,-.015,.034,.036],[1.209,.188,-.015,.034,.037],
	[1.233,.181,-.014,.036,.038],[1.253,.175,-.013,.036,.037],
	[1.289,.170,-.012,.031,.034]]
# Finger base x,z, length, curl, radius. Stagger the knuckles in depth
# so the index can be seen separately from the thumb in the side view.
const DIGITS:=[
	[.304,.055,.086,.026,.0104],[.313,.034,.096,.018,.0111],
	[.311,.011,.090,.032,.0108],[.306,-.008,.076,.034,.0096],
	[.284,.049,.071,.016,.0131]]

static func arm(a,sk:Skeleton3D,side:int,suffix:String,outfit:int,shirt:Color)->void:
	var glove:=outfit==2
	var skin:=Color("#ffa87f") if not glove else Color("#ffb533")
	var start:int=a.verts.size()
	for row in ARM:
		var y:float=row[0]
		var palm:float=1.-smoothstep(.91,.982,y)
		for i in 14:
			var phi:=TAU*i/14.
			var x:=cos(phi)*side
			var z:=sin(phi)
			var r:=1.116 if glove else 1.
			var p:=Vector3((row[1]+r*row[3]*x-.009*palm*z)*side,y+.005*x,row[2]+r*row[4]*z)
			a.verts.append(p)
			var warmth:=.14+.26*palm+.29*exp(-pow((y-1.19)*28.,2.))
			var tint:=skin.lerp(Color("#ed8055"),warmth)
			if glove:tint=skin if y<1.084 else shirt
			var shade:float=.17*maxf(.0,-x)+.25*smoothstep(1.176,1.234,y)
			a.colors.append(tint.darkened(shade))
			var v:=clampf((1.214-y)/.231,0.,1.)
			var tex:=Vector2(740.-v*38.-x*7.,384.+v*86.)
			a.paint(a.verts.size()-1,tex,.40*(1.-palm) if outfit==0 else .0,.69)
	surface(a,start,14)
	if glove:
		var sleeve_z:=.003
		for pos in [[1.062,.242,.043],[1.067,.242,.051],[1.084,.238,.052],[1.097,.232,.049],[1.101,.231,.045],[1.101,.231,.038]]:
			for i in 14:
				var phi:=TAU*i/14.
				a.verts.append(Vector3(pos[1]*side+pos[2]*cos(phi),pos[0]+.012*side*cos(phi),sleeve_z+pos[2]*sin(phi)))
				a.colors.append(Color("#ffbe43") if pos[0]>1.065 else Color("#df8323"))
		surface(a,a.verts.size()-84,14)
	a.bind_to(sk,"lowerarm"+suffix)
	var upper:=sk.find_bone("upperarm"+suffix)
	var wrist:=sk.find_bone("hand"+suffix)
	for k in range(start,a.verts.size()):
		var y:float=a.verts[k].y
		if y>1.12:blend(a,k,upper,smoothstep(1.134,1.244,y))
		else:blend(a,k,wrist,1.-smoothstep(.928,1.009,y))
	for n in DIGITS.size():
		var digit:Array=DIGITS[n]
		var thumb:=n==4
		var base:int=a.verts.size()
		for j in 9:
			var t:float=[1.,.968,.887,.72,.54,.39,.22,.11,.0][j]
			var radius:float=digit[4]*[.23,.73,.96,.96,1.,1.04,1.04,.98,.69][j]*(1.11 if glove else 1.)
			var axis:float=digit[0]+.006*sin(PI*t*.84)-digit[3]*smoothstep(.44,1.18,t)
			var depth:float=digit[1]+(.005-.003*n)*t
			if thumb:
				axis=digit[0]-.004*sin(PI*t)-.003*t
				depth+=.024*t
			for i in 7:
				var phi:=TAU*i/7.
				var x:=cos(phi)*side
				var z:=sin(phi)
				var y:float=(.937 if thumb else .897)-digit[2]*t
				# Lean the tip section into its curl rather than tapering flat.
				var tilt:float=.40*smoothstep(.39,.8,t) if not thumb else -.12
				var p:=Vector3(side*(axis+radius*x),y-radius*x*tilt,depth+radius*z)
				a.verts.append(p)
				var tint:=skin.lerp(Color("#e97f59"),.26*t+.12 if not glove else .15)
				if thumb and z>.55 and j in [2,3] and not glove:tint=Color("#ffceab")
				a.colors.append(tint.darkened(.14*maxf(.0,-x)+.035*(1.-t)))
				a.paint(a.verts.size()-1,Vector2.ZERO,0.,.58)
		surface(a,base,7)
		cap(a,base,7,false)
		cap(a,a.verts.size()-7,7,true)
	a.bind_to(sk,"hand"+suffix)

# Sole, bevel, leather vamp and shaft in one profile. At a given height the
# 2nd and 3rd values are heel and toe Z. The next is the half width.
const LEATHER:=[
	[.001,-.0001,.0001,.0001,.70],[.001,-.089,.154,.073,.82],
	[.005,-.096,.159,.076,.95],[.022,-.096,.159,.076,.85],
	[.028,-.096,.159,.076,.94],[.031,-.097,.161,.077,.86],
	[.034,-.096,.160,.076,1.],[.037,-.094,.157,.075,.75],
	[.039,-.090,.151,.070,.69],[.048,-.092,.153,.071,.90],
	[.065,-.092,.152,.070,1.],[.084,-.090,.143,.067,1.02],
	[.100,-.088,.118,.063,1.],[.109,-.087,.094,.062,.76],
	[.119,-.086,.078,.061,.89],[.135,-.084,.062,.058,.94],
	[.153,-.082,.054,.058,.90],[.174,-.080,.051,.056,.97],
	[.207,-.082,.050,.054,1.],[.236,-.083,.052,.055,.92],
	[.246,-.086,.054,.063,.87],[.260,-.086,.054,.063,.90],
	[.274,-.081,.051,.059,.67],[.278,-.016,-.010,.005,.54]]

static func boot(a,sk:Skeleton3D,side:int,suffix:String,outfit:int,stock:bool,shoe:Color)->void:
	var marine:=outfit==3
	if marine and stock:shoe=Color("#fff0d9")
	var brass:=Color("#b77932")
	var cord:=Color("#81401f") if not marine else Color("#ffecd4")
	var sole:=Color("#42271f") if not marine else Color("#e8bf90")
	var welt:=Color("#ab6738") if not marine else Color("#293858")
	var start:int=a.verts.size()
	for j in LEATHER.size():
		var row:Array=LEATHER[j]
		for i in 20:
			var phi:=TAU*i/20.
			var u:=cos(phi)*side
			var v:=sin(phi)
			var z:=lerpf(row[1],row[2],.5+.5*v)
			var x:float=row[3]*u*(1.+.136*v*(1.-smoothstep(.096,.153,row[0])))
			var y:float=row[0]
			if j<=2:
				# The arch rises between the heel and the ball of the foot.
				y+=.013*smoothstep(-.044,-.026,z)*(1.-smoothstep(.002,.050,z))
			elif j>=10 and j<14:
				y+=.003*cos(phi*2.7+.3)*maxf(0.,v)
			# Dome the vamp over the toes. A slight lift in the centre of
			# the outsole gives the toe its rounded, turned-up profile.
			if j<=8:
				y+=.004*smoothstep(.085,.156,z)*(1.-absf(u))
			else:
				var arch:=smoothstep(.044,.094,y)*(1.-smoothstep(.101,.136,y))
				y-=.014*u*u*arch*smoothstep(-.02,.054,z)
				if j in [13,14]:y+=.003*maxf(v,0.)
			var p:=Vector3(side*(.127+x+.048*(z+.016)),y,z)
			a.verts.append(p)
			var tint:=sole if j<=4 else (welt if j<8 else shoe)
			var shade:float=row[4]*(1.-.085*maxf(-u,.0))
			if j>=13 and v>.90:shade*=.62
			if j>=14 and j<22 and v>.77 and v<.88:shade*=.74
			if j>=19 and j<=20:shade*=1.08 if j==20 else .91
			if j==14:shade*=.86
			var fold:=.078*sin(77.*y+.84*u)*smoothstep(.115,.19,y)
			a.colors.append(tint*Color(shade+fold,shade+fold,shade+fold))
			var tex:=Vector2(753.+23.*u,clampf(911.-435.*y,866.,894.))
			if outfit in [1,2]:tex=Vector2(680.+18.*u,929.-clampf((y-.035)/.060,.0,1.)*21.)
			if marine:tex=Vector2(1289.+30.*u,932.-clampf((y-.035)/.080,.0,1.)*21.)
			var mix:=.68 if stock else .09
			mix*=.12+.88*smoothstep(-.10,.76,v)
			if j<9:mix=.0
			elif j>=13:mix*=.17
			a.paint(a.verts.size()-1,tex,mix)
	surface(a,start,20)
	cap(a,start,20,false)
	cap(a,a.verts.size()-20,20,true)
	# Collar of the tongue and cross-lacing. Two rows of brass eyelets sit
	# in the leather, with the crossings standing proud of the tongue.
	var rows:=[Vector2(.131,.066),Vector2(.166,.054),Vector2(.207,.051)]
	for edge in [-1,1]:
		var points:Array=[]
		for j in rows.size():
			var yz:Vector2=rows[j]
			var center:=Vector3((.127+.048*(yz.y+.016))*side+.029*edge,yz.x,yz.y-.007)
			points.append(center)
			a.shape("petal",center,Vector3(.019,.020,.011),brass,Vector3(-.25,0.,0.))
			a.shape("petal",center+Vector3(.0,.0,.004),Vector3(.013,.014,.005),shoe.darkened(.68))
			if j<rows.size()-1:
				var next:Vector2=rows[j+1]
				var path:Array=[]
				for t in [.0,.22,.52,.78,1.]:
					var mid:=yz.lerp(next,t)
					var rise:float=sin(PI*t)*(.007+.002*edge)
					path.append(Vector3((.127+.048*(mid.y+.016))*side+edge*.029*(1.-2.*t),mid.x,mid.y-.001+rise))
				lace(a,path,cord,.0038)
		var flap:Array=[]
		flap.append(Vector3(.131*side+.041*edge,.098,.077))
		for q in points:flap.append(q+Vector3(.010*edge,.0,-.012))
		flap.append(Vector3(.131*side+.036*edge,.23,.032))
		lace(a,flap,shoe.darkened(.31),.003)
		# A short tie with unequal tips hangs over the top eyelets.
		var knot:=Vector3(.131*side,.202,.064)
		var tail:=[points[-1],knot+Vector3(.015*edge,.002,-.008),knot,
				knot+Vector3(.021*edge,-.008,.003),
				knot+Vector3(.032*edge,-.026,.001),
				knot+Vector3(.038*edge,-.049-.008*edge,-.005)]
		lace(a,tail,cord.lightened(.05),.0038)
		a.shape("petal",tail[-1],Vector3(.008,.015,.008),brass)
	a.shape("petal",Vector3(.131*side,.202,.064),Vector3(.017,.015,.013),cord)
	# Seam between the cap toe and quarters follows the front of the vamp.
	var toe:Array=[]
	for i in range(1,10):
		var v:Vector3=a.verts[start+13*20+i]
		toe.append(v+Vector3(0.,.0004,.0008))
	lace(a,toe,shoe.darkened(.35),.0017)
	a.bind_to(sk,"foot"+suffix)
	var shin:=sk.find_bone("lowerleg"+suffix)
	for k in range(start,a.verts.size()):
		blend(a,k,shin,smoothstep(.121,.229,a.verts[k].y))

static func lace(a,path:Array,tint:Color,radius:float)->void:
	var start:int=a.verts.size()
	for i in path.size():
		var heading:Vector3=(path[mini(i+1,path.size()-1)]-path[maxi(i-1,0)]).normalized()
		var right:=heading.cross(Vector3.BACK).normalized()
		var front:=right.cross(heading)
		for j in 6:
			var theta:=TAU*j/6.
			var radial:=right*cos(theta)+front*sin(theta)
			a.verts.append(path[i]+radial*radius)
			a.colors.append(tint)
	surface(a,start,6)
